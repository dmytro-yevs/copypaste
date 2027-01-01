//! The desktop platform pieces the shared runtime asks of this daemon.
use std::collections::BTreeMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Instant;

use copypaste_core::{ClipboardPayload, ClipboardWriteError};
use copypaste_ipc::{
    CapabilityGuarantee, CapabilityState, CapabilityStatus, DiagnosticCounters, PlatformCapability,
};
use copypaste_runtime::{PlatformStatus, RuntimeHost, Settings, SettingsTransition, WriteOptions};

use crate::clipboard::{CapturePolicy, ClipboardSource};

pub type SharedClipboard = Arc<Mutex<Box<dyn ClipboardSource>>>;

/// Lock recovery rather than propagation: a poisoned clipboard mutex means a
/// previous pasteboard call panicked, not that the handle is unusable.
pub fn lock(clipboard: &SharedClipboard) -> MutexGuard<'_, Box<dyn ClipboardSource>> {
    clipboard
        .lock()
        .unwrap_or_else(|poisoned| poisoned.into_inner())
}

pub struct DaemonHost {
    clipboard: SharedClipboard,
    settings: Arc<Settings>,
    backend_name: &'static str,
    started_at: Instant,
    held: Mutex<Option<Held>>,
    reading: AtomicBool,
}

/// A clipboard read that waits for another program, until dropped.
pub struct ReadInProgress<'a>(&'a AtomicBool);

impl Drop for ReadInProgress<'_> {
    fn drop(&mut self) {
        self.0.store(false, Ordering::SeqCst);
    }
}

/// Content this process last captured or wrote, at the clipboard change it
/// belongs to.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Held {
    pub generation: Option<i64>,
    pub content_type: String,
    pub content_hash: String,
}

impl Held {
    /// A text or image capture, also one kept as a file for its size; other
    /// content is not tracked.
    pub fn of_capture(
        generation: Option<i64>,
        capture: &crate::clipboard::Capture,
    ) -> Option<Self> {
        if let Some(copypaste_core::FileMetadata {
            mime_type,
            transfer: Some(offer),
            ..
        }) = &capture.file_metadata
        {
            return Some(Self {
                generation,
                content_type: mime_type.clone(),
                content_hash: offer.sha256.clone(),
            });
        }
        let bytes: &[u8] = match (&capture.binary_content, &capture.file_path) {
            (None, None) if copypaste_ipc::content_type::is_text(&capture.content_type) => {
                capture.content.as_bytes()
            }
            (Some(bytes), None) if capture.file_metadata.is_none() => bytes,
            (None, Some(path)) => {
                let more = capture.more_files.iter();
                return Self::of_files(
                    generation,
                    std::iter::once(path.to_str())
                        .chain(more.map(|file| file.source_reference.as_deref())),
                );
            }
            _ => return None,
        };
        Some(Self::of_bytes(generation, &capture.content_type, bytes))
    }

    /// A stored text or image clip.
    pub fn of_stored(generation: Option<i64>, item: &copypaste_core::StoredItem) -> Option<Self> {
        let tracked = matches!(
            copypaste_ipc::content_type::classify(&item.content_type),
            copypaste_ipc::ContentClass::Text | copypaste_ipc::ContentClass::Image
        );
        tracked.then(|| Self {
            generation,
            content_type: item.content_type.clone(),
            content_hash: item.content_hash.clone(),
        })
    }

    fn of_payload(
        generation: Option<i64>,
        payload: &ClipboardPayload,
        content_type: &str,
    ) -> Option<Self> {
        let bytes: &[u8] = match payload {
            ClipboardPayload::Text(text) => text.as_bytes(),
            ClipboardPayload::Image { bytes, .. } => bytes,
            ClipboardPayload::File { metadata, .. } => {
                let file = metadata.as_ref()?;
                let more = file.more_references.iter().map(|path| Some(path.as_str()));
                let paths = std::iter::once(file.source_reference.as_deref()).chain(more);
                return Self::of_files(generation, paths);
            }
            ClipboardPayload::Unsupported { .. } => return None,
        };
        Some(Self::of_bytes(generation, content_type, bytes))
    }

    /// Copied files are known by their paths: that is all the clipboard holds.
    fn of_files<'a>(
        generation: Option<i64>,
        paths: impl Iterator<Item = Option<&'a str>>,
    ) -> Option<Self> {
        let paths: Vec<_> = paths
            .map(|path| path.map(own_path))
            .collect::<Option<_>>()?;
        let list = paths.join("\0");
        Some(Self::of_bytes(
            generation,
            copypaste_ipc::content_type::FILE,
            list.as_bytes(),
        ))
    }

    fn of_bytes(generation: Option<i64>, content_type: &str, bytes: &[u8]) -> Self {
        Self {
            generation,
            content_type: content_type.to_owned(),
            content_hash: copypaste_core::compute_content_hash(bytes),
        }
    }

    pub fn same_content(&self, other: &Self) -> bool {
        self.content_type == other.content_type && self.content_hash == other.content_hash
    }
}

/// A path of a file this app wrote out, without the folder it is staged in,
/// which the clipboard names differently; any other path as it is.
fn own_path(path: &str) -> &str {
    let folder = path.rsplitn(3, ['/', '\\']).nth(2).unwrap_or_default();
    let staged = folder.rsplit(['/', '\\']).next().is_some_and(|name| {
        name == crate::clipboard::PASTE_FILES_FOLDER
            || name.starts_with(copypaste_core::file_transfer::COPY_FOLDER_PREFIX)
    });
    if staged {
        &path[folder.len()..]
    } else {
        path
    }
}

impl DaemonHost {
    pub fn new(clipboard: SharedClipboard, settings: Arc<Settings>) -> Self {
        let backend_name = lock(&clipboard).backend_name();
        Self {
            clipboard,
            settings,
            backend_name,
            started_at: Instant::now(),
            held: Mutex::new(None),
            reading: AtomicBool::new(false),
        }
    }

    pub fn note_reading(&self) -> ReadInProgress<'_> {
        self.reading.store(true, Ordering::SeqCst);
        ReadInProgress(&self.reading)
    }

    /// End a read that still waits for another program.
    pub fn end_reading(&self) {
        if self.reading.load(Ordering::SeqCst) {
            self.skip_current_copy();
        }
    }

    /// A poll in private mode passes the current copy over without reading it.
    fn skip_current_copy(&self) {
        let mut private_policy = self.settings.config();
        private_policy.private_mode = true;
        lock(&self.clipboard).poll_with_policy(CapturePolicy::new(&private_policy));
    }

    pub fn backend_name(&self) -> &'static str {
        self.backend_name
    }

    pub fn held(&self) -> Option<Held> {
        self.held_slot().clone()
    }

    pub fn note_held(&self, held: Option<Held>) {
        *self.held_slot() = held;
    }

    fn held_slot(&self) -> MutexGuard<'_, Option<Held>> {
        self.held.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Writes under the caller's clipboard guard and records what it wrote.
    fn write_with(
        &self,
        clipboard: &mut dyn ClipboardSource,
        item_id: &str,
        payload: &ClipboardPayload,
        content_type: &str,
        extras: &[copypaste_core::Representation],
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        let written = clipboard.write_payload(item_id, payload, content_type, extras, options);
        let held = if written.is_ok() {
            Held::of_payload(clipboard.generation(), payload, content_type)
        } else {
            None
        };
        self.note_held(held);
        written
    }
}

impl RuntimeHost for DaemonHost {
    fn write(
        &self,
        item_id: &str,
        payload: &ClipboardPayload,
        content_type: &str,
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        self.write_with(
            &mut **lock(&self.clipboard),
            item_id,
            payload,
            content_type,
            &[],
            options,
        )
    }

    fn write_with_extras(
        &self,
        item_id: &str,
        payload: &ClipboardPayload,
        content_type: &str,
        extras: &[copypaste_core::Representation],
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        self.write_with(
            &mut **lock(&self.clipboard),
            item_id,
            payload,
            content_type,
            extras,
            options,
        )
    }

    /// Received content never replaces a copy capture has not read yet, and
    /// is not rewritten when the clipboard already holds it: every other
    /// reader of the clipboard would see that rewrite as a new copy.
    fn write_received(
        &self,
        item_id: &str,
        payload: &ClipboardPayload,
        content_type: &str,
        secret: bool,
    ) -> Result<(), ClipboardWriteError> {
        let incoming = Held::of_payload(None, payload, content_type);
        let mut clipboard = lock(&self.clipboard);
        if self.reads_newer_copy() {
            return Err(ClipboardWriteError::Unchanged);
        }
        if let Some(generation) = clipboard.generation() {
            let held = self
                .held()
                .filter(|held| held.generation == Some(generation));
            let unchanged = match held {
                Some(held) => incoming.is_some_and(|incoming| held.same_content(&incoming)),
                None => clipboard.changed(),
            };
            if unchanged {
                return Err(ClipboardWriteError::Unchanged);
            }
        }
        self.write_with(
            &mut **clipboard,
            item_id,
            payload,
            content_type,
            &[],
            WriteOptions::copy(secret),
        )
    }

    fn copy_feedback(&self) {
        crate::notify::on_copy(self.settings.get().sound_on_copy, self.backend_name);
    }

    fn clipboard_is_empty(&self) -> Option<bool> {
        lock(&self.clipboard).is_empty()
    }

    fn reads_newer_copy(&self) -> bool {
        self.reading.load(Ordering::SeqCst)
    }

    /// One clipboard lock for the transport probes and both adapter counters.
    fn platform_status(&self) -> PlatformStatus {
        let clipboard = lock(&self.clipboard);
        let mut capabilities = clipboard.platform_capabilities();
        let status = PlatformStatus {
            capabilities: BTreeMap::new(),
            clipboard_available: clipboard.is_available(),
            clipboard_backend: clipboard.backend_name().to_owned(),
            counters: DiagnosticCounters {
                rejected_too_large: clipboard.rejected_too_large_count(),
                lost_intermediates: clipboard.lost_intermediates_count(),
                uptime_secs: self.started_at.elapsed().as_secs(),
            },
        };
        drop(clipboard);
        let unprobed = CapabilityStatus {
            state: CapabilityState::Error,
            backend: None,
            reason: Some("No daemon-side probe is registered for this capability.".into()),
            permissions: Vec::new(),
            guarantee: CapabilityGuarantee::None,
            mime_types: Vec::new(),
            max_bytes: None,
        };
        for kind in [
            PlatformCapability::GlobalShortcuts,
            PlatformCapability::QuickPaste,
        ] {
            capabilities.insert(kind, unprobed.clone());
        }
        capabilities.insert(PlatformCapability::SecureStorage, secure_storage());
        PlatformStatus {
            capabilities,
            ..status
        }
    }

    /// Resuming capture advances the native cursor without reading or
    /// replacing what was copied while private mode was on. Pausing it ends a
    /// read that is still waiting.
    fn settings_applied(&self, transition: &SettingsTransition) {
        if transition.resumes_capture() {
            self.skip_current_copy();
        } else if transition.config().private_mode {
            self.end_reading();
        }
    }
}

/// The device key backend this build loaded at startup. Release builds use
/// the platform keystore; debug macOS and Linux builds use a development file.
fn secure_storage() -> CapabilityStatus {
    let backend = if cfg!(target_os = "windows") {
        Some("dpapi")
    } else if cfg!(debug_assertions) {
        None
    } else if cfg!(target_os = "macos") {
        Some("keychain")
    } else if cfg!(target_os = "linux") {
        Some("secret_service")
    } else {
        None
    };
    CapabilityStatus {
        state: CapabilityState::Available,
        backend: Some(backend.unwrap_or("development_file").into()),
        reason: Some(match backend {
            Some(_) => {
                "Device key loaded at daemon startup; current lock state was not probed.".into()
            }
            None => "Development build keeps the device key in a local file.".into(),
        }),
        permissions: Vec::new(),
        guarantee: if backend.is_some() {
            CapabilityGuarantee::BestEffort
        } else {
            CapabilityGuarantee::None
        },
        mime_types: Vec::new(),
        max_bytes: None,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A clipboard whose change counter moves on every write; a write is
    /// observed at once, like a consumed self-write.
    #[derive(Clone, Default)]
    struct Board(Arc<Mutex<(i64, i64, usize)>>);

    impl Board {
        fn copy_elsewhere(&self) {
            self.0.lock().unwrap().0 += 1;
        }

        fn writes(&self) -> usize {
            self.0.lock().unwrap().2
        }
    }

    impl ClipboardSource for Board {
        fn poll(&mut self) -> Option<crate::clipboard::Capture> {
            None
        }
        fn poll_with_policy(&mut self, _: CapturePolicy<'_>) -> Option<crate::clipboard::Capture> {
            None
        }
        fn changed(&mut self) -> bool {
            let board = self.0.lock().unwrap();
            board.0 != board.1
        }
        fn generation(&mut self) -> Option<i64> {
            Some(self.0.lock().unwrap().0)
        }
        fn set_contents(&mut self, _: &str, _: WriteOptions) -> anyhow::Result<()> {
            let mut board = self.0.lock().unwrap();
            board.0 += 1;
            board.1 = board.0;
            board.2 += 1;
            Ok(())
        }
        fn backend_name(&self) -> &'static str {
            "board"
        }
    }

    #[test]
    fn a_file_this_app_staged_is_known_when_it_is_seen_again() {
        let file = |path: &str| {
            let metadata =
                copypaste_core::FileMetadata::with_source_reference("a.txt", "text/plain", path);
            let bytes = Vec::new().into();
            Held::of_payload(None, &ClipboardPayload::File { bytes, metadata }, "file").unwrap()
        };
        let seen = |path: &str| {
            let capture = crate::clipboard::Capture {
                extras: Vec::new(),
                privacy: Default::default(),
                content: String::new(),
                binary_content: None,
                file_path: Some(path.into()),
                file_metadata: None,
                more_files: Vec::new(),
                content_type: copypaste_ipc::content_type::FILE.into(),
                app_bundle_id: None,
                app_name: None,
                source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
            };
            Held::of_capture(None, &capture).unwrap()
        };
        let staged = seen("/data/paste-files/0a1b/a.txt");
        assert!(file("/data/file-copy-Xy/0a1b/a.txt").same_content(&staged));
        assert!(file("/home/me/a.txt").same_content(&seen("/home/me/a.txt")));
        assert!(!file("/other/me/a.txt").same_content(&seen("/home/me/a.txt")));
    }

    #[test]
    fn received_content_never_rewrites_the_held_copy_or_replaces_an_unread_one() {
        let board = Board::default();
        let (state, _dir) =
            crate::testutil::test_state_with_clipboard("received-held", Box::new(board.clone()));
        let write = |text: &str| {
            state.host().write_received(
                "id",
                &ClipboardPayload::Text(text.to_owned().into()),
                copypaste_ipc::content_type::TEXT,
                false,
            )
        };
        assert_eq!(write("first"), Ok(()));
        assert_eq!(write("first"), Err(ClipboardWriteError::Unchanged));
        assert_eq!(write("second"), Ok(()));
        board.copy_elsewhere();
        assert_eq!(write("third"), Err(ClipboardWriteError::Unchanged));
        assert_eq!(board.writes(), 2);
    }
}
