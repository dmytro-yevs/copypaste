//! Clipboard delivery of produced text and stored items, with restore.
//!
//! One rule for every CopyPaste-originated clipboard write. Copying a stored
//! item is an own write that promotes its row (K33). Any other delivery
//! (rendered, transformed or queued content) is transient: no history row, no
//! promotion, no copy feedback, and the platform's do-not-record markers. A
//! delivery returns a token that can put back what the clipboard held before,
//! and the restore runs only while the clipboard still holds that delivery.

use std::collections::hash_map::RandomState;
use std::hash::BuildHasher;
use std::sync::{Mutex, MutexGuard};

use copypaste_core::history_actions::{self, CopyOptions};
use copypaste_core::history_error::HistoryError;
use copypaste_core::{now_ms, ClipboardPayload, IngestError};
use copypaste_ipc::clips::{ClipOp, Delivered, Delivery};
use copypaste_ipc::{content_type, ErrorCode, Item, Response, ResponseData};

use crate::deadlines::DeadlineKey;
use crate::host::WriteOptions;
use crate::messages::{storage_error, MSG_EMPTY_CONTENT, MSG_ENCRYPT, MSG_TOO_BIG};
use crate::Runtime;

/// The longest delay a caller may ask before a restore.
const MAX_RESTORE_DELAY_MS: u32 = 10 * 60 * 1000;
const RESTORE_OWNER: &str = "clipboard_restore";

/// How [`Runtime::deliver_text`] writes produced text.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(crate) struct DeliveryOptions {
    pub(crate) secret: bool,
    /// Marked do-not-record, and never given copy feedback.
    pub(crate) transient: bool,
    /// Store the text as a new history item and copy that item instead.
    pub(crate) record_in_history: bool,
    /// The text is HTML and is written as rich text.
    pub(crate) html: bool,
}

/// The outcome of one clipboard delivery.
#[derive(Debug, Clone, Default)]
pub(crate) struct ClipboardDelivery {
    /// Restores the previous clipboard; absent for an ordinary copy.
    pub(crate) token: Option<String>,
    /// The history item the clipboard now holds, when there is one.
    pub(crate) item: Option<Item>,
}

#[derive(Debug)]
pub(crate) enum DeliveryError {
    History(HistoryError),
    Ingest(IngestError),
}

impl From<HistoryError> for DeliveryError {
    fn from(error: HistoryError) -> Self {
        Self::History(error)
    }
}

impl DeliveryError {
    pub(crate) fn response(&self, id: u64) -> Response {
        match self {
            Self::History(error) => error.response(id),
            Self::Ingest(IngestError::Empty) => {
                Response::err(id, ErrorCode::InvalidRequest, MSG_EMPTY_CONTENT)
            }
            Self::Ingest(IngestError::TooLarge) => {
                Response::err(id, ErrorCode::ContentTooLarge, MSG_TOO_BIG)
            }
            Self::Ingest(IngestError::Storage(error)) => storage_error(id, "deliver", error),
            Self::Ingest(error) => {
                tracing::error!(?error, "a delivery could not be recorded");
                Response::err(id, ErrorCode::Internal, MSG_ENCRYPT)
            }
        }
    }
}

/// Who wrote the clipboard last, as far as this runtime observed, and the one
/// restore that may still run.
#[derive(Default)]
pub(crate) struct ClipboardOwner(Mutex<Owner>);

#[derive(Default)]
struct Owner {
    /// Advances on every clipboard change this runtime writes or captures.
    generation: u64,
    /// The history item the clipboard holds, when known.
    item: Option<String>,
    pending: Option<PendingRestore>,
    tokens: u64,
}

struct PendingRestore {
    token: String,
    generation: u64,
    previous: Option<String>,
}

impl ClipboardOwner {
    fn lock(&self) -> MutexGuard<'_, Owner> {
        self.0
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
    }

    /// The clipboard changed by anything but a restorable delivery: a capture,
    /// a copy, a received item, or a change a host saw without capturing it.
    pub(crate) fn changed(&self, item: Option<&str>) {
        let mut owner = self.lock();
        owner.generation = owner.generation.wrapping_add(1);
        owner.item = item.map(str::to_owned);
    }

    fn current(&self) -> Option<String> {
        self.lock().item.clone()
    }

    /// What the user's clipboard holds: while a restorable delivery is still
    /// on the clipboard, the item it replaced. `None` inside when unknown;
    /// `None` outside when nothing was observed since start.
    fn user_item(&self) -> Option<Option<String>> {
        let owner = self.lock();
        match &owner.pending {
            Some(pending) if pending.generation == owner.generation => {
                Some(pending.previous.clone())
            }
            _ => (owner.generation != 0).then(|| owner.item.clone()),
        }
    }

    fn retarget(&self, token: &str, previous: Option<String>) {
        if let Some(pending) = self.lock().pending.as_mut() {
            if pending.token == token {
                pending.previous = previous;
            }
        }
    }

    /// Record a restorable delivery; replaces any earlier pending restore.
    fn delivered(&self, previous: Option<String>, item: Option<&str>) -> String {
        let mut owner = self.lock();
        owner.generation = owner.generation.wrapping_add(1);
        owner.tokens = owner.tokens.wrapping_add(1);
        owner.item = item.map(str::to_owned);
        let token = format!(
            "{:016x}{:016x}",
            owner.tokens,
            RandomState::new().hash_one(owner.generation)
        );
        owner.pending = Some(PendingRestore {
            token: token.clone(),
            generation: owner.generation,
            previous,
        });
        token
    }

    /// The previous item to put back, if `token` names the pending restore
    /// and nothing has changed the clipboard since.
    fn take_restore(&self, token: &str) -> Option<Option<String>> {
        let mut owner = self.lock();
        let pending = owner.pending.take_if(|pending| pending.token == token)?;
        (pending.generation == owner.generation).then_some(pending.previous)
    }
}

impl Runtime {
    /// Copy a stored item. With `promote` it is an own write of a stored item:
    /// the row moves to the top and copy feedback plays. Without, it is a
    /// transient delivery that leaves history untouched and can be restored.
    pub(crate) fn deliver_item(
        &self,
        item_id: &str,
        plain_text: bool,
        promote: bool,
    ) -> Result<ClipboardDelivery, HistoryError> {
        let prepared = self.prepare_item(self.open_item(item_id)?, plain_text)?;
        let secret = prepared.item.privacy.secret;
        let previous = self.changes.clipboard.current();
        let prepared = self.write_prepared(
            prepared,
            WriteOptions {
                secret,
                transient: !promote,
            },
        )?;
        if !promote {
            let token = self.changes.clipboard.delivered(previous, Some(item_id));
            return Ok(ClipboardDelivery {
                token: Some(token),
                item: Some(prepared.item),
            });
        }
        self.host.copy_feedback();
        let item = history_actions::finish_copy(
            &self.store,
            &self.keyring,
            &|| self.settings.config(),
            prepared,
            |row| self.meta.origin_of(row),
        )?;
        self.changes.clipboard.changed(Some(&item.id));
        self.instant_clipboard
            .note_local(&self.store, item.created_at);
        self.note_local_change_since(item.created_at);
        Ok(ClipboardDelivery {
            token: None,
            item: Some(item),
        })
    }

    fn open_item(&self, item_id: &str) -> Result<history_actions::OpenedItem, HistoryError> {
        history_actions::open(&self.store, &self.keyring.item_key(), item_id)
    }

    fn prepare_item(
        &self,
        opened: history_actions::OpenedItem,
        plain_text: bool,
    ) -> Result<history_actions::PreparedCopy, HistoryError> {
        let origin = self.meta.origin_of(opened.row());
        history_actions::prepare_copy(
            &self.store,
            &self.keyring.item_key(),
            opened,
            CopyOptions {
                origin: &origin,
                local_device_id: self.meta.device_id(),
                plain_text,
                allow_content_uri: self.host.writes_content_uris(),
                max_file_size_bytes: self.settings.get().max_file_size_bytes,
            },
        )
    }

    /// Write a prepared clip. A large image this clipboard cannot hold is
    /// offered as its file instead. Returns what was written.
    fn write_prepared(
        &self,
        prepared: history_actions::PreparedCopy,
        options: WriteOptions,
    ) -> Result<history_actions::PreparedCopy, HistoryError> {
        let write = |prepared: &history_actions::PreparedCopy| {
            self.host.write_with_extras(
                &prepared.item.id,
                prepared.payload(),
                &prepared.content_type,
                prepared.extras(),
                options,
            )
        };
        let Err(error) = write(&prepared) else {
            return Ok(prepared);
        };
        if !prepared.is_large_image() {
            return Err(error.into());
        }
        let item_id = prepared.item.id.clone();
        // The image leaves memory before its file is written out.
        drop(prepared);
        let opened = self.open_item(&item_id)?.with_image_as_file();
        let prepared = self.prepare_item(opened, false)?;
        write(&prepared)?;
        Ok(prepared)
    }

    /// Put the newest live clip back on an empty clipboard when the setting
    /// asks for it. A secret or do-not-record newest clip is left alone rather
    /// than replaced by an older one. Returns whether a clip was written.
    pub fn restore_clipboard_on_start(&self) -> bool {
        if !self.settings.get().restore_clipboard_on_start
            || self.host.clipboard_is_empty() != Some(true)
        {
            return false;
        }
        let Ok(Some((item_id, _))) = self.store.newest_live_key() else {
            return false;
        };
        // Decided from the row metadata, so a secret clip is never decrypted.
        match self.store.live_clipboard_privacy(&item_id) {
            Ok(Some(privacy)) if !privacy.secret && !privacy.transient => {}
            _ => return false,
        }
        let prepared = self
            .open_item(&item_id)
            .and_then(|opened| self.prepare_item(opened, false));
        let Ok(prepared) = prepared else {
            return false;
        };
        let privacy = prepared.item.privacy;
        if privacy.secret || privacy.transient {
            return false;
        }
        let written = self
            .write_prepared(prepared, WriteOptions::copy(false))
            .is_ok();
        if written {
            self.changes.clipboard.changed(Some(&item_id));
        }
        written
    }

    /// Put produced text on the clipboard. Transient text creates no history
    /// row; recorded text becomes a new item that is then copied like one.
    pub(crate) fn deliver_text(
        &self,
        text: &str,
        options: DeliveryOptions,
    ) -> Result<ClipboardDelivery, DeliveryError> {
        if text.len() > copypaste_ipc::MAX_CONTENT_BYTES {
            return Err(HistoryError::ContentTooLarge.into());
        }
        let previous = self.changes.clipboard.current();
        if options.record_in_history {
            let item_id = self.record_text(text, options.secret)?;
            let copied = self.deliver_item(&item_id, false, true)?;
            return Ok(ClipboardDelivery {
                token: Some(self.changes.clipboard.delivered(previous, Some(&item_id))),
                item: copied.item,
            });
        }
        self.host
            .write(
                "",
                &ClipboardPayload::Text(text.to_owned().into()),
                if options.html {
                    content_type::HTML
                } else {
                    content_type::TEXT
                },
                WriteOptions {
                    secret: options.secret,
                    transient: options.transient,
                },
            )
            .map_err(HistoryError::from)?;
        if !options.transient {
            self.host.copy_feedback();
        }
        Ok(ClipboardDelivery {
            token: Some(self.changes.clipboard.delivered(previous, None)),
            item: None,
        })
    }

    pub(crate) fn record_text(&self, text: &str, secret: bool) -> Result<String, DeliveryError> {
        let settings = self.settings.config();
        let metadata = secret.then(|| copypaste_core::PayloadMetadata {
            privacy: copypaste_ipc::ClipboardPrivacy {
                secret: true,
                transient: false,
            },
            ..Default::default()
        });
        copypaste_core::ingest_into_with_capture_source_metadata_with_current_retention(
            &self.store,
            &self.keyring,
            text,
            content_type::TEXT,
            now_ms(),
            None,
            None,
            metadata.as_ref(),
            &settings,
            || self.settings.config(),
        )
        .map(|ingested| ingested.into_item().id)
        .map_err(DeliveryError::Ingest)
    }

    /// The history item the clipboard holds, as far as this runtime observed.
    pub(crate) fn clipboard_item(&self) -> Option<String> {
        self.changes.clipboard.current()
    }

    /// The history item the user's own clipboard holds, looking past this
    /// runtime's own pending delivery. Before any clipboard change was seen,
    /// the newest history item stands in for it.
    /// The plain text of a text clip, and whether it is secret.
    pub(crate) fn clip_plain_text(&self, clip_id: &str) -> Option<(String, bool)> {
        let key = self.keyring.item_key();
        let opened = history_actions::open(&self.store, &key, clip_id).ok()?;
        if !content_type::is_text(&opened.row().content_type) {
            return None;
        }
        let origin = self.meta.origin_of(opened.row());
        let prepared = history_actions::prepare_copy(
            &self.store,
            &key,
            opened,
            CopyOptions {
                origin: &origin,
                local_device_id: self.meta.device_id(),
                plain_text: true,
                allow_content_uri: false,
                max_file_size_bytes: 0,
            },
        )
        .ok()?;
        let text = prepared.payload().plain_text()?.to_owned();
        let rule_secret = self
            .store
            .item_annotations(&[clip_id.to_owned()])
            .ok()
            .and_then(|mut found| found.remove(clip_id))
            .is_some_and(|annotations| annotations.rule_secret);
        Some((text, prepared.item.privacy.secret || rule_secret))
    }

    pub(crate) fn user_clipboard_item(&self) -> Option<String> {
        self.changes.clipboard.user_item().unwrap_or_else(|| {
            self.store
                .newest_live_key()
                .ok()
                .flatten()
                .map(|(id, _)| id)
        })
    }

    /// Make `token`'s pending restore put back `previous` rather than what
    /// its own delivery replaced, so a run of deliveries restores its start.
    pub(crate) fn retarget_restore(&self, token: &str, previous: Option<String>) {
        self.changes.clipboard.retarget(token, previous);
    }

    /// Put back what the clipboard held before `token`'s delivery, unless the
    /// clipboard changed since. A previous value that is unknown or gone
    /// clears the clipboard instead. Answers whether anything was written.
    pub(crate) fn restore_clipboard(&self, token: &str) -> bool {
        let Some(previous) = self.changes.clipboard.take_restore(token) else {
            return false;
        };
        if self.host.reads_newer_copy() {
            return false;
        }
        let key = self.keyring.item_key();
        let restored = previous.as_deref().and_then(|item_id| {
            let opened = history_actions::open(&self.store, &key, item_id).ok()?;
            self.prepare_item(opened, false).ok()
        });
        let transient = |secret| WriteOptions {
            secret,
            transient: true,
        };
        let written = match restored {
            Some(prepared) => {
                let secret = prepared.item.privacy.secret;
                self.write_prepared(prepared, transient(secret)).map(Some)
            }
            None => self
                .host
                .write(
                    "",
                    &ClipboardPayload::Text(String::new().into()),
                    content_type::TEXT,
                    transient(false),
                )
                .map(|()| None)
                .map_err(HistoryError::from),
        };
        match written {
            Ok(restored) => {
                let item = restored.as_ref().map(|prepared| prepared.item.id.as_str());
                self.changes.clipboard.changed(item);
                true
            }
            Err(error) => {
                tracing::warn!(?error, "the clipboard could not be restored");
                false
            }
        }
    }

    /// Clear the clipboard after `after_ms` unless it changes first. Takes the
    /// place of any pending restore.
    pub(crate) fn schedule_clipboard_clear(&self, after_ms: i64) {
        let token = self.changes.clipboard.delivered(None, None);
        let at = self.deadlines.now().saturating_add(after_ms.max(0));
        self.deadlines.schedule(
            DeadlineKey::new(RESTORE_OWNER, ""),
            at,
            Box::new(move |runtime: &Runtime| {
                runtime.restore_clipboard(&token);
            }),
        );
    }

    /// Restore after `after_ms`, through the deadline scheduler. One restore
    /// is pending at a time; a later request replaces an earlier one.
    pub(crate) fn schedule_clipboard_restore(&self, token: String, after_ms: u32) {
        if after_ms == 0 {
            self.restore_clipboard(&token);
            return;
        }
        let at = self
            .deadlines
            .now()
            .saturating_add(i64::from(after_ms.min(MAX_RESTORE_DELAY_MS)));
        self.deadlines.schedule(
            DeadlineKey::new(RESTORE_OWNER, ""),
            at,
            Box::new(move |runtime: &Runtime| {
                runtime.restore_clipboard(&token);
            }),
        );
    }
}

pub(super) fn handle(runtime: &Runtime, id: u64, op: ClipOp) -> Response {
    match op {
        ClipOp::DeliverText {
            text,
            secret,
            delivery,
            record,
            cursor_graphemes_from_end,
        } => {
            let record = record.filter(|_| !secret);
            if delivery == Delivery::Return {
                if let Some(record) = &record {
                    match runtime.record_text(&text, false) {
                        Ok(item_id) => {
                            runtime.note_module_provenance(
                                &item_id,
                                &record.module_id,
                                &record.label,
                            );
                        }
                        Err(error) => return error.response(id),
                    }
                }
                return Response::ok(
                    id,
                    ResponseData::Delivered(Delivered {
                        text: Some(text),
                        cursor_graphemes_from_end,
                        ..Delivered::default()
                    }),
                );
            }
            match runtime.deliver_text(
                &text,
                DeliveryOptions {
                    secret,
                    transient: record.is_none(),
                    record_in_history: record.is_some(),
                    html: false,
                },
            ) {
                Ok(delivered) => {
                    if let (Some(record), Some(item)) = (&record, &delivered.item) {
                        runtime.note_module_provenance(&item.id, &record.module_id, &record.label);
                    }
                    Response::ok(
                        id,
                        ResponseData::Delivered(Delivered {
                            token: delivered.token,
                            cursor_graphemes_from_end,
                            ..Delivered::default()
                        }),
                    )
                }
                Err(error) => error.response(id),
            }
        }
        _ => crate::features::unsupported(id),
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{Arc, Mutex};

    use copypaste_core::{ClipboardWriteError, Keyring};
    use copypaste_ipc::{EventKind, Method};

    use super::*;
    use crate::host::{ClipboardWriter, InProcessHost};

    #[derive(Default)]
    struct Recording(Mutex<Vec<(String, WriteOptions)>>);

    impl ClipboardWriter for Recording {
        fn write(
            &self,
            payload: &ClipboardPayload,
            _: &str,
            options: WriteOptions,
        ) -> Result<(), ClipboardWriteError> {
            let text = match payload {
                ClipboardPayload::Text(text) => text.as_str().to_owned(),
                _ => String::from("<binary>"),
            };
            self.0.lock().unwrap().push((text, options));
            Ok(())
        }

        fn clipboard_is_empty(&self) -> Option<bool> {
            Some(self.0.lock().unwrap().is_empty())
        }
    }

    fn runtime() -> (Arc<Runtime>, Arc<Recording>, tempfile::TempDir) {
        let dir = tempfile::tempdir().unwrap();
        let clipboard = Arc::new(Recording::default());
        let runtime = Runtime::open_with_keyring(
            dir.path(),
            "delivery",
            0,
            Arc::new(InProcessHost(clipboard.clone())),
            Arc::new(Keyring::from_secret(&[7; 32])),
        )
        .unwrap();
        (Arc::new(runtime), clipboard, dir)
    }

    fn deliver(runtime: &Runtime, text: &str) -> String {
        let response = runtime.request_blocking(
            1,
            Method::Clips {
                op: ClipOp::DeliverText {
                    text: text.into(),
                    secret: false,
                    delivery: Delivery::Paste,
                    record: None,
                    cursor_graphemes_from_end: None,
                },
            },
        );
        match response.data {
            Some(ResponseData::Delivered(delivered)) => delivered.token.unwrap(),
            other => panic!("unexpected {other:?}"),
        }
    }

    fn capture(runtime: &Runtime, text: &str) -> String {
        let item = copypaste_core::ingest::ingest(
            &runtime.store,
            &runtime.keyring,
            text,
            content_type::TEXT,
            &runtime.settings.config(),
        )
        .unwrap()
        .into_item();
        runtime.note_capture(item.created_at, &item.id);
        item.id
    }

    #[test]
    fn a_large_image_the_clipboard_cannot_hold_is_offered_as_its_file() {
        struct NoImages(crate::tests::RecordingClipboard);
        impl crate::host::ClipboardWriter for NoImages {
            fn write(
                &self,
                payload: &ClipboardPayload,
                content_type: &str,
                options: WriteOptions,
            ) -> Result<(), ClipboardWriteError> {
                if matches!(payload, ClipboardPayload::Image { .. }) {
                    return Err(ClipboardWriteError::Failed);
                }
                self.0.write(payload, content_type, options)
            }
        }
        let clipboard = Arc::new(NoImages(Default::default()));
        let (runtime, dir) = crate::tests::fixture_with(clipboard.clone());
        let folder = dir
            .path()
            .join(copypaste_core::file_transfer::CLIPBOARD_VALUES_FOLDER)
            .join("value");
        std::fs::create_dir_all(&folder).unwrap();
        let path = folder.join("Clipboard image.png");
        std::fs::write(&path, b"a large image").unwrap();
        let path = path.to_str().unwrap();
        let row = copypaste_core::file_reference::import(
            &runtime.store,
            &runtime.keyring,
            path,
            "Clipboard image.png",
            content_type::IMAGE_PNG,
            &runtime.settings.config(),
            None,
        )
        .unwrap();

        runtime.deliver_item(&row.id, false, true).unwrap();

        assert_eq!(*clipboard.0 .0.lock().unwrap(), [format!("file:{path}")]);
    }

    #[test]
    fn startup_restores_the_newest_clip_only_onto_an_empty_clipboard() {
        let (runtime, clipboard, _dir) = runtime();
        capture(&runtime, "older");
        let newest = capture(&runtime, "newest");
        assert!(!runtime.restore_clipboard_on_start(), "off by default");
        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                restore_clipboard_on_start: Some(true),
                ..Default::default()
            })
            .unwrap();
        let before = runtime.store.count().unwrap();

        assert!(runtime.restore_clipboard_on_start());
        assert_eq!(clipboard.0.lock().unwrap()[0].0, "newest");
        assert_eq!(runtime.store.count().unwrap(), before);
        assert!(
            !runtime.restore_clipboard_on_start(),
            "the clipboard is no longer empty"
        );

        clipboard.0.lock().unwrap().clear();
        runtime.request_blocking(
            2,
            Method::SetSecret {
                id: newest,
                secret: true,
            },
        );
        assert!(
            !runtime.restore_clipboard_on_start(),
            "a secret newest clip stays off"
        );
        assert!(clipboard.0.lock().unwrap().is_empty());
    }

    #[test]
    fn a_transient_delivery_adds_no_history_row_and_emits_no_change() {
        let (runtime, clipboard, _dir) = runtime();
        capture(&runtime, "kept");
        let mut events = runtime.subscribe_events();
        let before = runtime.store.count().unwrap();
        deliver(&runtime, "rendered output");
        assert_eq!(runtime.store.count().unwrap(), before);
        assert!(events.try_recv().is_err());
        let writes = clipboard.0.lock().unwrap();
        assert_eq!(writes.len(), 1);
        assert_eq!(writes[0].0, "rendered output");
        assert!(writes[0].1.transient && !writes[0].1.secret);
    }

    #[test]
    fn a_recorded_module_delivery_is_kept_with_its_provenance_unless_secret() {
        use copypaste_core::storage::organization::{ProvenanceKind, Record, RecordKey};
        let (runtime, _clipboard, _dir) = runtime();
        let deliver = |text: &str, secret: bool, delivery: Delivery| {
            runtime.request_blocking(
                1,
                Method::Clips {
                    op: ClipOp::DeliverText {
                        text: text.into(),
                        secret,
                        delivery,
                        record: Some(copypaste_ipc::clips::DeliveryRecord {
                            module_id: "copypaste.snippets".into(),
                            label: "Address".into(),
                        }),
                        cursor_graphemes_from_end: Some(2),
                    },
                },
            )
        };
        let before = runtime.store.count().unwrap();
        let returned = deliver("typed in the keyboard", false, Delivery::Return);
        assert!(matches!(
            returned.data,
            Some(ResponseData::Delivered(Delivered {
                cursor_graphemes_from_end: Some(2),
                ..
            }))
        ));
        deliver("pasted on the desktop", false, Delivery::Paste);
        let item = runtime
            .clipboard_item()
            .expect("the pasted delivery is recorded");
        deliver("a secret", true, Delivery::Paste);
        assert_eq!(runtime.store.count().unwrap(), before + 2);
        let Some(Record::ClipNote(note)) = runtime
            .store
            .organization_record(RecordKey::ClipNote(&item))
            .unwrap()
        else {
            panic!("a provenance note");
        };
        assert_eq!(note.provenance.unwrap().kind, ProvenanceKind::Module);
    }

    #[test]
    fn a_restore_puts_back_the_previous_item_only_while_the_delivery_is_current() {
        let (runtime, clipboard, _dir) = runtime();
        capture(&runtime, "previous clip");
        let token = deliver(&runtime, "pasted text");
        assert!(runtime.restore_clipboard(&token));
        assert!(!runtime.restore_clipboard(&token), "a token restores once");
        assert_eq!(
            clipboard.0.lock().unwrap().last().unwrap().0,
            "previous clip"
        );

        let token = deliver(&runtime, "pasted again");
        capture(&runtime, "a later copy");
        let writes = clipboard.0.lock().unwrap().len();
        assert!(!runtime.restore_clipboard(&token));
        assert_eq!(clipboard.0.lock().unwrap().len(), writes);
    }

    #[test]
    fn copying_a_stored_item_promotes_it_and_is_not_transient() {
        let (runtime, clipboard, _dir) = runtime();
        let older = capture(&runtime, "older");
        capture(&runtime, "newer");
        let mut events = runtime.subscribe_events();
        let delivered = runtime.deliver_item(&older, false, true).unwrap();
        assert!(delivered.token.is_none());
        assert_eq!(runtime.store.list(10, 0).unwrap()[0].id, older);
        assert!(!clipboard.0.lock().unwrap()[0].1.transient);
        assert_eq!(events.try_recv().unwrap().event, EventKind::Items);
    }

    #[test]
    fn copy_and_pin_replies_carry_a_bounded_preview_of_a_large_clip() {
        use copypaste_ipc::limits::LIST_PREVIEW_BYTES;
        let (runtime, clipboard, _dir) = runtime();
        let body = "y".repeat(LIST_PREVIEW_BYTES * 64);
        let id = capture(&runtime, &body);
        for method in [
            Method::Copy { id: id.clone() },
            Method::CopyPlainText { id: id.clone() },
            Method::Pin {
                id: id.clone(),
                pinned: true,
            },
        ] {
            match runtime.request_blocking(1, method).data {
                Some(ResponseData::Item(item)) => {
                    assert_eq!(item.id, id);
                    assert!(item.truncated);
                    assert!(item.content.capacity() <= LIST_PREVIEW_BYTES);
                }
                other => panic!("unexpected {other:?}"),
            }
        }
        assert_eq!(clipboard.0.lock().unwrap()[0].0.len(), body.len());
    }

    #[test]
    fn copying_a_pin_records_it_in_history_and_leaves_the_pin_in_place() {
        let (runtime, clipboard, _dir) = runtime();
        // Captured secret two minutes ago, so the pin sits outside the dedup
        // bucket of the copy below.
        let captured = now_ms() - 120_000;
        let mut secret = copypaste_core::PayloadMetadata::default();
        secret.set_secret(true, captured);
        let config = runtime.settings.config();
        let pinned = copypaste_core::ingest::ingest_text_with_rules(
            &runtime.store,
            &runtime.keyring,
            "pinned text",
            content_type::TEXT,
            captured,
            None,
            None,
            Some(&secret),
            &config,
            || runtime.settings.config(),
            &copypaste_core::rules::apply::CaptureEffects::default(),
            &[],
        )
        .unwrap()
        .into_item()
        .id;
        assert!(runtime.store.set_pinned(&pinned, true).unwrap());
        let pin = runtime.store.get(&pinned).unwrap().unwrap();

        let copied = runtime.deliver_item(&pinned, false, true).unwrap().item;
        let copied = copied.unwrap();
        assert_ne!(copied.id, pinned);
        assert!(!copied.pinned);
        assert!(copied.privacy.secret, "a secret pin records a secret row");
        assert_eq!(clipboard.0.lock().unwrap()[0].0, "pinned text");
        assert_eq!(runtime.store.get(&pinned).unwrap().unwrap(), pin);
        let ids: Vec<String> = runtime
            .store
            .list(10, 0)
            .unwrap()
            .into_iter()
            .map(|row| row.id)
            .collect();
        assert_eq!(ids, [pinned.clone(), copied.id.clone()]);

        let again = runtime.deliver_item(&pinned, false, true).unwrap().item;
        assert_eq!(again.unwrap().id, copied.id);
        assert_eq!(runtime.store.count().unwrap(), 2);
        assert_eq!(runtime.store.get(&pinned).unwrap().unwrap(), pin);
    }
}
