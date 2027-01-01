//! The real backend: `NSPasteboard`.
//!
//! CopyPaste develops on Linux, so this file neither compiles nor runs on the
//! host it is written on. The logic is manifest 01; the Cocoa spelling is not,
//! and the tests at the bottom are what settles it — they drive the real
//! general pasteboard on macOS CI, which is where `changeCount`, the `+2` of a
//! self-write and the size gate stop being API reading.
//! Anything they do not touch still is.
//!
//! Pasteboard privacy (macOS 15.4+) gates content reads only; `changeCount`
//! and type probes stay free. See `paste_access` for the Ask/Deny policy.

// objc2 0.2/0.5 marks a shifting set of pasteboard accessors `unsafe`.
// Wrapping every call and allowing the redundant ones keeps this module
// compiling across binding revisions instead of flipping with each bump.
#![allow(unused_unsafe)]

use objc2::rc::{autoreleasepool, Retained};
use std::path::Path;

use objc2_app_kit::NSPasteboard;
use objc2_foundation::{NSArray, NSData, NSString};
use tracing::{debug, info, warn};

mod attribution;
mod file;
mod paste_access;

use super::change::{clear_sentinel_on_delta_mismatch, Change, ChangeTracker, SELF_WRITE_DELTA};
use super::{Capture, CapturePolicy, ClipboardSource, WriteOptions, MAX_CAPTURE_BYTES};
#[cfg(test)]
use crate::macos_workspace::SourceIdentity as FrontmostApp;
use attribution::Attribution;

/// UTIs spelled literally rather than pulled from `NSPasteboardType*`
/// statics: the values are frozen by the OS and by nspasteboard.org, and
/// this way the module does not depend on which binding revision exports
/// which constant.
const UTI_TEXT: &str = "public.utf8-plain-text";
const UTI_FILE_URL: &str = "public.file-url";
const UTI_SOURCE: &str = "org.nspasteboard.source";
const UTI_CONCEALED: &str = "org.nspasteboard.ConcealedType";
const UTI_TRANSIENT: &str = "org.nspasteboard.TransientType";

/// Each shared content type's pasteboard type. `public.url` holds one link,
/// which travels as a one-line URI list.
const FORMATS: [(&str, &str); 11] = [
    (UTI_FILE_URL, copypaste_ipc::content_type::FILE),
    (UTI_TEXT, copypaste_ipc::content_type::TEXT),
    ("public.html", copypaste_ipc::content_type::HTML),
    ("public.rtf", copypaste_ipc::content_type::RICH_TEXT),
    ("public.url", copypaste_ipc::content_type::URI_LIST),
    ("public.png", copypaste_ipc::content_type::IMAGE_PNG),
    ("public.tiff", copypaste_ipc::content_type::IMAGE_TIFF),
    ("public.jpeg", copypaste_ipc::content_type::IMAGE_JPEG),
    ("com.compuserve.gif", copypaste_ipc::content_type::IMAGE_GIF),
    (
        "org.webmproject.webp",
        copypaste_ipc::content_type::IMAGE_WEBP,
    ),
    ("com.microsoft.bmp", copypaste_ipc::content_type::IMAGE_BMP),
];

/// The pasteboard type a shared content type is read from and written as.
fn uti_for(content_type: &str) -> Option<&'static str> {
    FORMATS
        .iter()
        .find(|(_, kind)| *kind == content_type)
        .map(|(uti, _)| *uti)
}

/// §3.12 (CopyPaste-pbre): the invariant UTI strings are process-lifetime
/// constants, built once and reused. allocating ~12 fresh Cocoa strings on
/// every changed tick.
///
/// A `thread_local` rather than a `static`: these are strong references, so
/// they are deliberately *not* in the per-tick autorelease pool, and this
/// form needs no `Send`/`Sync` claim about `NSString` from whichever
/// binding revision is in the tree.
struct Utis {
    concealed_probe: Retained<NSArray<NSString>>,
    transient_probe: Retained<NSArray<NSString>>,
    text: Retained<NSString>,
    formats: Vec<(Retained<NSArray<NSString>>, &'static str)>,
    source: Retained<NSString>,
    source_probe: Retained<NSArray<NSString>>,
}

impl Utis {
    fn new() -> Self {
        let source = NSString::from_str(UTI_SOURCE);
        // `from_vec`, not `from_slice`: the latter needs `T: IsRetainable`, and
        // `NSString` is `ImmutableWithMutableSubclass<NSMutableString>`, which
        // is not. Taking owned `Retained`s is the supported path for it.
        Self {
            concealed_probe: NSArray::from_vec(vec![NSString::from_str(UTI_CONCEALED)]),
            transient_probe: NSArray::from_vec(vec![NSString::from_str(UTI_TRANSIENT)]),
            text: NSString::from_str(UTI_TEXT),
            formats: FORMATS
                .iter()
                .map(|(uti, kind)| (NSArray::from_vec(vec![NSString::from_str(uti)]), *kind))
                .collect(),
            source_probe: NSArray::from_vec(vec![source.clone()]),
            source,
        }
    }

    /// One availability probe per shared content type.
    fn formats(&self) -> impl Iterator<Item = (&NSArray<NSString>, &'static str)> {
        self.formats.iter().map(|(probe, kind)| (&**probe, *kind))
    }
}

thread_local! {
    static UTIS: Utis = Utis::new();
}

/// `NSPasteboard`-backed clipboard source.
///
/// Holds no Cocoa objects: the general pasteboard is a cheap singleton
/// lookup performed inside each poll's autorelease pool, which keeps this
/// type unconditionally `Send` for the poll task.
pub struct MacOsClipboard {
    tracker: ChangeTracker,
    rejected_too_large: u64,
    last_attribution: Option<Attribution>,
    source_coverage: super::source_coverage::GenerationCoverage,
    staging: super::file_materialize::StagingArea,
    spill: super::spill::Spill,
    /// Whether macOS held the last copy back, so `health` costs no lookup.
    reads_blocked: bool,
}

impl MacOsClipboard {
    pub fn new(data_dir: &Path) -> std::io::Result<Self> {
        Ok(Self {
            tracker: ChangeTracker::new(),
            rejected_too_large: 0,
            last_attribution: None,
            source_coverage: Default::default(),
            staging: super::file_materialize::StagingArea::new(data_dir)?,
            spill: super::spill::Spill::new(data_dir),
            reads_blocked: !Self::paste_access().reads_allowed(),
        })
    }

    fn paste_access() -> paste_access::PasteAccess {
        autoreleasepool(|_pool| {
            let pb = unsafe { NSPasteboard::generalPasteboard() };
            paste_access::current(&pb)
        })
    }

    /// Files copied together, published as one pasteboard item per file.
    fn write_file_urls(
        &mut self,
        paths: &[std::path::PathBuf],
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        use copypaste_core::ClipboardWriteError;
        use objc2::runtime::ProtocolObject;
        use objc2_app_kit::NSPasteboardWriting;
        use objc2_foundation::NSURL;

        autoreleasepool(|_pool| {
            let objects = paths
                .iter()
                .map(|path| {
                    let path = NSString::from_str(path.to_str()?);
                    let url = unsafe { NSURL::fileURLWithPath(&path) };
                    Some(ProtocolObject::<dyn NSPasteboardWriting>::from_retained(
                        url,
                    ))
                })
                .collect::<Option<Vec<_>>>()
                .ok_or(ClipboardWriteError::Failed)?;
            let objects = NSArray::from_vec(objects);
            let pb = unsafe { NSPasteboard::generalPasteboard() };
            let pre = unsafe { pb.changeCount() } as i64;
            self.tracker
                .sentinel
                .arm(unsafe { pb.clearContents() } as i64);
            if !unsafe { pb.writeObjects(&objects) } || !mark(&pb, options) {
                self.tracker.sentinel.clear();
                return Err(ClipboardWriteError::Failed);
            }
            let actual = unsafe { pb.changeCount() } as i64;
            if actual != pre + SELF_WRITE_DELTA {
                if clear_sentinel_on_delta_mismatch() {
                    self.tracker.sentinel.clear();
                }
                debug!(
                    expected = pre + SELF_WRITE_DELTA,
                    actual, "another app wrote to the pasteboard during our write"
                );
            }
            Ok(())
        })
    }
}

impl MacOsClipboard {
    /// Write several pasteboard types in one generation: `clearContents`,
    /// one `setData` each, then the markers.
    fn write_forms(
        &mut self,
        forms: &[(&str, &[u8])],
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        use copypaste_core::ClipboardWriteError;
        autoreleasepool(|_pool| {
            let pb = unsafe { NSPasteboard::generalPasteboard() };
            let pre = unsafe { pb.changeCount() } as i64;
            self.tracker
                .sentinel
                .arm(unsafe { pb.clearContents() } as i64);
            let written = forms.iter().all(|(uti, bytes)| {
                let data = unsafe {
                    NSData::dataWithBytes_length(bytes.as_ptr().cast_mut().cast(), bytes.len())
                };
                unsafe { pb.setData_forType(Some(&data), &NSString::from_str(uti)) }
            });
            if !written || !mark(&pb, options) {
                self.tracker.sentinel.clear();
                return Err(ClipboardWriteError::Failed);
            }
            let actual = unsafe { pb.changeCount() } as i64;
            if actual != pre + SELF_WRITE_DELTA {
                if clear_sentinel_on_delta_mismatch() {
                    self.tracker.sentinel.clear();
                }
                debug!(
                    expected = pre + SELF_WRITE_DELTA,
                    actual, "another app wrote to the pasteboard during our write"
                );
            }
            Ok(())
        })
    }
}

impl ClipboardSource for MacOsClipboard {
    fn platform_capabilities(
        &self,
    ) -> std::collections::BTreeMap<
        copypaste_ipc::PlatformCapability,
        copypaste_ipc::CapabilityStatus,
    > {
        paste_access::capabilities(Self::paste_access(), self.backend_name())
    }

    fn health(&self) -> super::ClipboardHealth {
        super::ClipboardHealth {
            available: self.is_available(),
            names_sources: true,
            blocker: self.reads_blocked.then_some(paste_access::PERMISSION),
        }
    }

    /// Type names only: reading them does not request pasteboard contents.
    fn is_empty(&self) -> Option<bool> {
        autoreleasepool(|_pool| {
            let pb = unsafe { NSPasteboard::generalPasteboard() };
            Some(unsafe { pb.types() }.is_none_or(|types| types.count() == 0))
        })
    }

    fn poll(&mut self) -> Option<Capture> {
        let settings = copypaste_ipc::ConfigData::default();
        self.poll_with_policy(CapturePolicy::new(&settings))
    }

    fn poll_with_policy(&mut self, policy: CapturePolicy<'_>) -> Option<Capture> {
        // I-17: one autorelease pool around the entire Cocoa interaction.
        // Without it, autoreleased NSString/NSData accumulate on the async
        // worker thread and reserved memory grows without bound.
        autoreleasepool(|_pool| {
            let pb = unsafe { NSPasteboard::generalPasteboard() };

            // I-1: the change-count comparison is the first thing we do; an
            // unchanged pasteboard performs zero reads and zero allocations.
            // Sample history BEFORE changeCount. A later activation cannot be
            // acknowledged as belonging to this already-observed generation.
            let observation = crate::macos_workspace::source_observation();
            let count = unsafe { pb.changeCount() } as i64;
            let checkpoint = self.tracker.checkpoint();
            match self.tracker.observe(count) {
                Change::Unchanged => {
                    self.source_coverage.unchanged(count, observation);
                    return None;
                }
                Change::SelfWrite => {
                    self.source_coverage.consume(count, observation, None, true);
                    debug!(change_count = count, "suppressed our own pasteboard write");
                    return None;
                }
                Change::Fresh { lost_intermediates } => {
                    if lost_intermediates > 0 {
                        // §3.1/§3.2: telemetry only. NSPasteboard keeps no
                        // history, so the intermediates are gone — but the
                        // surviving value is captured below, never replaced
                        // by a "burst happened" result.
                        warn!(
                            lost = lost_intermediates,
                            change_count = count,
                            "pasteboard burst: intermediate values are irrecoverable"
                        );
                    }
                }
            }

            // Private mode must be a capture gate, not merely an ingest choice:
            // acknowledge the change without reading either attribution or data.
            if policy.settings.private_mode {
                self.source_coverage.consume(count, observation, None, true);
                return None;
            }
            // Ask or Deny: a read would alert on every copy or be refused.
            self.reads_blocked = !paste_access::current(&pb).reads_allowed();
            if self.reads_blocked {
                self.source_coverage.consume(count, observation, None, true);
                return None;
            }

            let privacy = UTIS.with(|utis| copypaste_ipc::ClipboardPrivacy {
                secret: unsafe { pb.availableTypeFromArray(&utis.concealed_probe) }.is_some(),
                transient: unsafe { pb.availableTypeFromArray(&utis.transient_probe) }.is_some(),
            });
            if unsafe { pb.changeCount() } as i64 != count || !privacy.allows(policy.settings) {
                self.source_coverage
                    .consume(count, observation, None, false);
                return None;
            }

            let decision = observation
                .and_then(|sample| {
                    crate::macos_workspace::source_decision(
                        self.source_coverage.boundary(),
                        count,
                        sample,
                    )
                })
                .unwrap_or_else(|| {
                    super::source_coverage::Decision::unavailable(count, observation)
                });
            let current_count = unsafe { pb.changeCount() } as i64;
            let coverage = self.source_coverage;
            self.source_coverage.consume(
                count,
                observation,
                Some(&decision),
                current_count == count,
            );
            let read_valid = || {
                decision.fence(crate::macos_workspace::source_observation(), unsafe {
                    pb.changeCount()
                }
                    as i64)
            };
            let captured = decision.materialize(
                &policy.settings.excluded_app_bundle_ids,
                || {
                    let observation = crate::macos_workspace::source_observation();
                    (unsafe { pb.changeCount() } as i64, observation)
                },
                || {
                    let offered = UTIS.with(|utis| {
                        let mut offered = Vec::new();
                        for (probe, content_type) in utis.formats() {
                            if !read_valid() {
                                return None;
                            }
                            if unsafe { pb.availableTypeFromArray(probe) }.is_some() {
                                offered.push(content_type);
                            }
                        }
                        Some(offered)
                    })?;
                    let plan = copypaste_core::representations::read_plan(offered);
                    if plan.is_empty() || !read_valid() {
                        return None;
                    }
                    let app = UTIS.with(|utis| {
                        attribution::read(
                            &pb,
                            &utis.source,
                            &utis.source_probe,
                            decision.identity.as_ref(),
                        )
                    });
                    if !read_valid() {
                        return None;
                    }
                    self.note_attribution(&decision, app.as_ref());
                    let app_bundle_id = app.as_ref().and_then(|app| app.bundle_id.clone());
                    let app_name = app.and_then(|app| app.name);
                    // Declared sources may add a denial, never remove the
                    // pre-read foreground coverage gate.
                    if app_bundle_id
                        .as_ref()
                        .is_some_and(|id| policy.settings.excluded_app_bundle_ids.contains(id))
                    {
                        return None;
                    }
                    let source_policy =
                        super::SourcePolicyEvidence::MacOs(decision.coverage.clone());
                    if plan == [copypaste_ipc::content_type::FILE] {
                        let uti = NSString::from_str(UTI_FILE_URL);
                        let mut files = match file::resolve(
                            &pb,
                            &uti,
                            policy.limit_bytes(copypaste_ipc::content_type::FILE),
                            read_valid,
                        ) {
                            Ok(result) => result,
                            Err(reason) => {
                                if matches!(
                                    reason,
                                    file::FileInputError::Read(
                                        super::file_capture::FileReadError::TooLarge
                                    )
                                ) {
                                    self.rejected_too_large += 1;
                                }
                                file::reject(reason);
                                return None;
                            }
                        };
                        info!("file capture materialized");
                        let metadata = files.remove(0);
                        let mut capture = Capture::text(String::new());
                        capture.privacy = privacy;
                        capture.file_path = metadata
                            .source_reference
                            .as_ref()
                            .map(std::path::PathBuf::from);
                        capture.file_metadata = Some(metadata);
                        capture.more_files = files;
                        capture.content_type = copypaste_ipc::content_type::FILE.to_string();
                        capture.app_bundle_id = app_bundle_id;
                        capture.app_name = app_name;
                        capture.source_policy = source_policy;
                        return read_valid().then_some(capture);
                    }

                    let mut read = Vec::with_capacity(plan.len());
                    let mut oversized = None;
                    for content_type in plan {
                        let uti = NSString::from_str(uti_for(content_type)?);
                        let Some(data) = (unsafe { pb.dataForType(&uti) }) else {
                            continue;
                        };
                        if !read_valid() {
                            return None;
                        }
                        // I-18 (CopyPaste-1f5c): `length` is a field read, `to_vec` on a
                        // multi-GiB item is a multi-GiB allocation. Check first.
                        let len = unsafe { data.length() };
                        let cap = usize::try_from(policy.limit_bytes(content_type))
                            .unwrap_or(MAX_CAPTURE_BYTES);
                        if len > cap {
                            oversized.get_or_insert((content_type, data, len, cap));
                            continue;
                        }
                        let bytes = unsafe { data.bytes() }.to_vec();
                        if !read_valid() {
                            return None;
                        }
                        let bytes = if content_type == copypaste_ipc::content_type::URI_LIST {
                            [bytes.as_slice(), b"\r\n"].concat()
                        } else {
                            bytes
                        };
                        read.push(copypaste_core::Representation::new(content_type, bytes));
                    }
                    let assembled = copypaste_core::representations::assemble(
                        read,
                        copypaste_core::representations::Limits::new(policy.settings),
                    );
                    let mut capture = match (assembled, oversized) {
                        (Some(assembled), _) => Capture::from_assembled(assembled, privacy),
                        (None, Some((content_type, data, len, cap))) => {
                            match self.spill.store(
                                content_type,
                                unsafe { data.bytes() },
                                policy.settings,
                            ) {
                                Some(capture) => capture.with_privacy(privacy),
                                None => {
                                    self.rejected_too_large += 1;
                                    // I-39 / §6.5: counted, not silently dropped.
                                    warn!(
                                        bytes = len,
                                        cap,
                                        "pasteboard representation exceeds the size cap; dropped"
                                    );
                                    return None;
                                }
                            }
                        }
                        (None, None) => return None,
                    };
                    capture.app_bundle_id = app_bundle_id;
                    capture.app_name = app_name;
                    capture.source_policy = source_policy;
                    read_valid().then_some(capture)
                },
            );
            // A foreground change during the read invalidates it, but the
            // copy is still current: read it again rather than lose it.
            if captured.is_none() && !read_valid() && unsafe { pb.changeCount() } as i64 == count {
                self.tracker.reoffer(count, checkpoint);
                self.source_coverage = coverage;
                debug!(
                    change_count = count,
                    "clipboard read invalidated by a foreground change; retrying"
                );
            }
            captured
        })
    }

    fn generation(&mut self) -> Option<i64> {
        autoreleasepool(|_pool| {
            Some(unsafe { NSPasteboard::generalPasteboard().changeCount() } as i64)
        })
    }

    fn changed(&mut self) -> bool {
        autoreleasepool(|_pool| {
            let pb = unsafe { NSPasteboard::generalPasteboard() };
            let observation = crate::macos_workspace::source_observation();
            let count = unsafe { pb.changeCount() } as i64;
            let changed = !self.tracker.is_current(count);
            if !changed {
                self.source_coverage.unchanged(count, observation);
            }
            changed
        })
    }

    fn set_contents(&mut self, text: &str, options: WriteOptions) -> anyhow::Result<()> {
        // I-17 again: the paste-back path needs the pool as much as the poll.
        autoreleasepool(|_pool| {
            let pb = unsafe { NSPasteboard::generalPasteboard() };
            let pre = unsafe { pb.changeCount() } as i64;

            let value = NSString::from_str(text);
            let ok = UTIS.with(|utis| unsafe {
                // §3.3 step 2, armed from the count `clearContents` returns
                // rather than a predicted one, and before `setString` makes the
                // content visible. A poll landing between the two sees an empty
                // pasteboard, which yields nothing and keeps polling.
                self.tracker.sentinel.arm(pb.clearContents() as i64);
                pb.setString_forType(&value, &utis.text) && mark(&pb, options)
            });
            if !ok {
                // §3.3 step 5.
                self.tracker.sentinel.clear();
                // I-9 / the privacy contract: no paths, no content.
                return Err(anyhow::anyhow!("the pasteboard rejected the write"));
            }

            // CopyPaste-8yzf: a third-party write landing in the middle leaves
            // the armed count below the current one, where it can never match.
            // There is nothing to repair — reported, not corrected, because
            // correcting it is what would suppress their content as ours.
            let actual = unsafe { pb.changeCount() } as i64;
            if actual != pre + SELF_WRITE_DELTA {
                if clear_sentinel_on_delta_mismatch() {
                    self.tracker.sentinel.clear();
                }
                debug!(
                    expected = pre + SELF_WRITE_DELTA,
                    actual, "another app wrote to the pasteboard during our write"
                );
            }
            Ok(())
        })
    }

    fn set_binary_contents(
        &mut self,
        _item_id: &str,
        content_type: &str,
        bytes: &[u8],
        metadata: Option<&copypaste_core::FileMetadata>,
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        use copypaste_core::ClipboardWriteError;

        let uti = uti_for(content_type).ok_or(ClipboardWriteError::UnsupportedContent)?;
        let file_paths = if content_type == copypaste_ipc::content_type::FILE {
            let metadata = metadata.ok_or(ClipboardWriteError::Failed)?;
            let paths = self
                .staging
                .materialize_all(bytes, metadata)
                .map_err(|_| ClipboardWriteError::Failed)?;
            if paths.len() > 1 {
                return self.write_file_urls(&paths, options);
            }
            paths
        } else {
            Vec::new()
        };
        let file_url = file_paths
            .first()
            .map(|path| url::Url::from_file_path(path).map_err(|_| ClipboardWriteError::Failed))
            .transpose()?;
        let bytes = file_url
            .as_ref()
            .map_or(bytes, |url| url.as_str().as_bytes());
        self.write_forms(&[(uti, bytes)], options)
    }

    fn set_representations(
        &mut self,
        _item_id: &str,
        forms: &[(&str, &[u8])],
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        let links: Vec<String> = forms
            .iter()
            .filter(|(kind, _)| *kind == copypaste_ipc::content_type::URI_LIST)
            .map(|(_, bytes)| {
                copypaste_core::representations::uri_list_text(&String::from_utf8_lossy(bytes))
                    .lines()
                    .next()
                    .unwrap_or_default()
                    .to_owned()
            })
            .collect();
        let mut links = links.iter();
        let typed: Vec<(&str, &[u8])> = forms
            .iter()
            .filter_map(|&(kind, bytes)| {
                let uti = uti_for(kind).filter(|_| kind != copypaste_ipc::content_type::FILE)?;
                if kind == copypaste_ipc::content_type::URI_LIST {
                    return links
                        .next()
                        .filter(|link| !link.is_empty())
                        .map(|link| (uti, link.as_bytes()));
                }
                Some((uti, bytes))
            })
            .collect();
        if typed.first().map(|(uti, _)| *uti) != forms.first().and_then(|(kind, _)| uti_for(kind)) {
            return Err(copypaste_core::ClipboardWriteError::UnsupportedContent);
        }
        self.write_forms(&typed, options)
    }

    fn backend_name(&self) -> &'static str {
        "nspasteboard"
    }

    fn rejected_too_large_count(&self) -> u64 {
        self.rejected_too_large
    }

    fn lost_intermediates_count(&self) -> u64 {
        self.tracker.lost_intermediates
    }
}

/// The nspasteboard.org markers a write carries: concealed for a secret (the
/// one capture reads as `privacy.secret`), transient for a paste delivery.
fn marker_types(options: WriteOptions) -> impl Iterator<Item = &'static str> {
    [
        (options.secret, UTI_CONCEALED),
        (options.transient, UTI_TRANSIENT),
    ]
    .into_iter()
    .filter_map(|(present, uti)| present.then_some(uti))
}

/// Adds the markers `options` asks for to the contents just written after
/// `clearContents`.
fn mark(pb: &NSPasteboard, options: WriteOptions) -> bool {
    marker_types(options).all(|uti| {
        let empty = unsafe { NSData::dataWithBytes_length(std::ptr::null_mut(), 0) };
        unsafe { pb.setData_forType(Some(&empty), &NSString::from_str(uti)) }
    })
}

// Tests — the half of manifest 01 that only a Mac can answer
//
// `super::change` made the state machine testable anywhere. What stayed
// untestable is this file: whether `changeCount` moves at all without a window
// server, whether `clearContents` + `setString:forType:` is really the +2 of
// §4. Each is an assumption about the bindings, and each one wrong breaks a
// rule the manifest records a production bug for.
//
// `#[ignore]`: the general pasteboard is the machine's own clipboard, so a run
// replaces whatever was copied. Serialised for the reason §5 gives — it is a
// process-global singleton — by a mutex here as well as `--test-threads=1` in
// CI, so a plain `cargo test -- --ignored` is not silently racy.

#[cfg(test)]
mod tests {
    use std::sync::{Mutex, MutexGuard};

    use objc2::{rc::Retained, runtime::ProtocolObject};
    use objc2_app_kit::NSPasteboardWriting;
    use objc2_foundation::{NSData, NSURL};

    use super::*;

    static PASTEBOARD: Mutex<()> = Mutex::new(());

    fn serialised() -> MutexGuard<'static, ()> {
        PASTEBOARD.lock().unwrap_or_else(|held| held.into_inner())
    }

    fn test_clipboard() -> (tempfile::TempDir, MacOsClipboard) {
        let data_dir = tempfile::tempdir().unwrap();
        let clipboard = MacOsClipboard::new(data_dir.path()).unwrap();
        (data_dir, clipboard)
    }

    fn change_count() -> i64 {
        autoreleasepool(|_| unsafe { NSPasteboard::generalPasteboard().changeCount() as i64 })
    }

    /// What another application does: `clearContents` and then one `setData`
    /// per representation it offers.
    fn write_types(reps: &[(&str, &[u8])]) {
        autoreleasepool(|_| unsafe {
            let pb = NSPasteboard::generalPasteboard();
            let _ = pb.clearContents();
            for &(uti, bytes) in reps {
                let data = NSData::with_bytes(bytes);
                let _ = pb.setData_forType(Some(&data), &NSString::from_str(uti));
            }
        });
    }

    /// Whether the pasteboard offers a UTI — the same question the poll asks,
    /// so a test can assert its own precondition instead of trusting the
    /// return value of `setData:forType:`.
    fn offers(uti: &str) -> bool {
        autoreleasepool(|_| unsafe {
            let types = NSArray::from_vec(vec![NSString::from_str(uti)]);
            NSPasteboard::generalPasteboard()
                .availableTypeFromArray(&types)
                .is_some()
        })
    }

    fn write_text(text: &str) {
        write_types(&[(UTI_TEXT, text.as_bytes())]);
        assert!(offers(UTI_TEXT), "the pasteboard refused a test write");
    }

    fn write_file_urls(paths: &[&std::path::Path]) {
        autoreleasepool(|_| unsafe {
            let objects: Vec<Retained<ProtocolObject<dyn NSPasteboardWriting>>> = paths
                .iter()
                .map(|path| {
                    let path = NSString::from_str(path.to_str().unwrap());
                    ProtocolObject::from_retained(NSURL::fileURLWithPath(&path))
                })
                .collect();
            let objects = NSArray::from_vec(objects);
            let pb = NSPasteboard::generalPasteboard();
            let _ = pb.clearContents();
            assert!(
                pb.writeObjects(&objects),
                "the file URLs were not put on the pasteboard"
            );
        });
    }

    fn clear() {
        autoreleasepool(|_| unsafe {
            let _ = NSPasteboard::generalPasteboard().clearContents();
        });
    }

    #[test]
    #[ignore = "drives the real NSPasteboard; isolated audit VM only"]
    fn privacy_markers_are_presence_based_and_independently_configurable() {
        let _serial = serialised();
        let (_data, mut clipboard) = test_clipboard();
        let mut settings = copypaste_ipc::ConfigData::default();
        for (marker, secret) in [
            ("org.nspasteboard.ConcealedType", true),
            ("org.nspasteboard.TransientType", false),
        ] {
            settings.skip_secret = true;
            settings.skip_transient = true;
            write_types(&[(UTI_TEXT, b"synthetic privacy fixture"), (marker, b"")]);
            assert!(offers(marker));
            assert!(clipboard
                .poll_with_policy(CapturePolicy::new(&settings))
                .is_none());
            if secret {
                settings.skip_secret = false;
            } else {
                settings.skip_transient = false;
            }
            // A rejected clipboard value must not replay merely because policy changed.
            assert!(clipboard
                .poll_with_policy(CapturePolicy::new(&settings))
                .is_none());
            write_types(&[(UTI_TEXT, b"synthetic privacy fixture"), (marker, b"")]);
            let captured = clipboard
                .poll_with_policy(CapturePolicy::new(&settings))
                .expect("explicitly allowed capture");
            assert_eq!(captured.privacy.secret, secret);
            assert_eq!(captured.privacy.transient, !secret);
            assert_eq!(captured.content, "synthetic privacy fixture");
            settings.private_mode = true;
            write_types(&[(UTI_TEXT, b"synthetic paused fixture"), (marker, b"")]);
            assert!(clipboard
                .poll_with_policy(CapturePolicy::new(&settings))
                .is_none());
            settings.private_mode = false;
        }
        clear();
    }

    #[test]
    fn a_transient_write_carries_the_transient_marker_beside_any_concealed_one() {
        let markers = |secret, transient| {
            marker_types(WriteOptions { secret, transient }).collect::<Vec<_>>()
        };
        assert!(markers(false, false).is_empty());
        assert_eq!(markers(true, false), [UTI_CONCEALED]);
        assert_eq!(markers(false, true), [UTI_TRANSIENT]);
        assert_eq!(markers(true, true), [UTI_CONCEALED, UTI_TRANSIENT]);
    }

    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn a_transient_self_write_is_marked_and_not_captured_back() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        write_text("something copied earlier");
        let _ = clipboard.poll();
        let options = WriteOptions {
            secret: true,
            transient: true,
        };
        clipboard
            .set_contents("delivered by us", options)
            .expect("the write failed");
        assert!(offers(UTI_TRANSIENT) && offers(UTI_CONCEALED));
        assert!(clipboard.poll().is_none(), "our own delivery was captured");
        clear();
    }

    #[test]
    fn source_attribution_preserves_a_name_when_a_helper_has_no_bundle_id() {
        assert_eq!(
            Attribution::from_app(Some(&FrontmostApp {
                bundle_id: None,
                name: Some("Helper".to_owned()),
            })),
            Attribution::NameOnly
        );
    }

    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn file_write_uses_the_active_data_directory_and_preserves_the_filename() {
        let _lock = serialised();
        let data_dir = tempfile::tempdir().unwrap();
        let mut clipboard = MacOsClipboard::new(data_dir.path()).unwrap();
        let metadata =
            copypaste_core::FileMetadata::new("Résumé 2026.pdf", "application/pdf").unwrap();

        clipboard
            .set_binary_contents(
                "untrusted-remote-id",
                copypaste_ipc::content_type::FILE,
                b"decrypted file bytes",
                Some(&metadata),
                WriteOptions::default(),
            )
            .unwrap();

        let path = autoreleasepool(|_| unsafe {
            let file_url = NSString::from_str(UTI_FILE_URL);
            let bytes = NSPasteboard::generalPasteboard()
                .dataForType(&file_url)
                .expect("the file URL was not put on the pasteboard")
                .bytes()
                .to_vec();
            let url = url::Url::parse(&String::from_utf8(bytes).unwrap()).unwrap();
            url.to_file_path().unwrap()
        });
        assert!(path.starts_with(data_dir.path().join("paste-files")));
        assert_eq!(path.file_name().unwrap(), "Résumé 2026.pdf");
        assert_eq!(std::fs::read(path).unwrap(), b"decrypted file bytes");
    }

    /// T-21, T-4, I-1, I-2. Also the first question of all: does `changeCount`
    /// move on a headless runner?
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn a_change_by_another_app_is_captured_exactly_once() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();

        let before = change_count();
        write_text("copypaste — a check ✓");
        let after = change_count();
        assert!(
            after > before,
            "changeCount did not move for a write ({before} -> {after}); \
             nothing in this backend can work if it does not"
        );

        let capture = clipboard.poll().expect("the write must be captured");
        assert_eq!(capture.content, "copypaste — a check ✓");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
        assert_eq!(
            clipboard.lost_intermediates_count(),
            0,
            "I-2: a first poll at an arbitrary change count is not a burst"
        );

        assert!(
            clipboard.poll().is_none(),
            "T-4: an unchanged pasteboard must yield nothing"
        );
    }

    /// §4's measured self-write delta. Split from the suppression test so the
    /// OS observation and the user-visible protocol carry separate verdicts.
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn a_self_write_moves_the_count_by_the_measured_delta() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        write_text("something copied earlier");
        let _ = clipboard.poll();

        let pre = change_count();
        clipboard
            .set_contents("pasted by us", WriteOptions::default())
            .expect("the write failed");
        let actual = change_count();
        assert_eq!(
            actual - pre,
            SELF_WRITE_DELTA,
            "§4 measured clearContents + setString:forType: as one generation. \
             Observed {pre} -> {actual}; the sentinel must name {}",
            pre + SELF_WRITE_DELTA
        );
    }

    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn text_wins_when_rich_text_and_an_image_are_also_offered() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();

        write_types(&[
            (UTI_TEXT, b"plain fallback"),
            ("public.rtf", b"{\\rtf1 ignored}"),
            ("public.html", b"<p>ignored</p>"),
            ("public.png", b"ignored"),
        ]);
        assert!(
            offers(UTI_TEXT)
                && offers("public.rtf")
                && offers("public.html")
                && offers("public.png")
        );
        let capture = clipboard.poll().expect("plain text must win when offered");
        assert_eq!(capture.content, "plain fallback");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
    }

    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn an_image_wins_over_formatted_text_without_plain_text() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();

        use base64::{engine::general_purpose::STANDARD, Engine as _};
        let image = STANDARD
            .decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=")
            .unwrap();
        // What a browser publishes for a copied image.
        write_types(&[
            (
                "public.html",
                b"<img src=\"blob:https://example.invalid/1\"/>",
            ),
            ("public.png", &image),
        ]);
        assert!(offers("public.html") && offers("public.png"));
        assert!(!offers(UTI_TEXT), "Cocoa derived plain text from HTML");
        let capture = clipboard.poll().expect("the image must be captured");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::IMAGE_PNG);
        assert_eq!(capture.binary_content.as_deref(), Some(image.as_slice()));
    }

    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn a_file_url_wins_over_its_textual_filename_fallback() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        let fixture_dir = tempfile::tempdir().unwrap();
        let path = fixture_dir.path().join("fixture.bin");
        std::fs::write(&path, b"file bytes").unwrap();
        let url = url::Url::from_file_path(&path).unwrap();

        write_types(&[
            (UTI_TEXT, b"fixture.bin"),
            (UTI_FILE_URL, url.as_str().as_bytes()),
        ]);
        let capture = clipboard.poll().expect("the file URL must win");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::FILE);
        assert!(capture.binary_content.is_none());
        let source = capture
            .file_path
            .as_deref()
            .expect("a deferred local source");
        assert_eq!(source.canonicalize().unwrap(), path.canonicalize().unwrap());
        assert_eq!(std::fs::read(source).unwrap(), b"file bytes");
    }

    /// Formatted text alone is searched and synced as plain text, whether
    /// Cocoa offers a conversion or it is derived here, and the formatted
    /// original is kept beside it for paste.
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn rich_text_and_html_are_kept_beside_a_plain_text_primary() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();

        for (uti, content, content_type, visible) in [
            (
                "public.rtf",
                b"{\\rtf1 synthetic rich text}".as_slice(),
                copypaste_ipc::content_type::RICH_TEXT,
                "synthetic rich text",
            ),
            (
                "public.html",
                b"<p>synthetic html</p>".as_slice(),
                copypaste_ipc::content_type::HTML,
                "synthetic html",
            ),
        ] {
            write_types(&[(uti, content)]);
            assert!(offers(uti), "{uti} was not put on the pasteboard");
            let capture = clipboard.poll().expect("rich text must be captured");
            assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
            assert_eq!(capture.content.trim(), visible);
            assert!(capture.binary_content.is_none());
            assert!(
                capture
                    .extras
                    .iter()
                    .any(|extra| extra.content_type == content_type
                        && extra.bytes.as_slice() == content),
                "{uti} must be kept as an extra"
            );
        }
    }

    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn one_local_file_url_defers_its_bytes_and_preserves_metadata() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        let fixture_dir = tempfile::tempdir().unwrap();
        let path = fixture_dir.path().join("fixture.bin");
        std::fs::write(&path, b"synthetic file fixture").unwrap();
        let url = url::Url::from_file_path(&path).unwrap();

        write_types(&[(UTI_FILE_URL, url.as_str().as_bytes())]);
        assert!(
            offers(UTI_FILE_URL),
            "the file URL was not put on the pasteboard"
        );
        let capture = clipboard.poll().expect("a local file URL must be captured");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::FILE);
        assert!(capture.binary_content.is_none());
        let source = capture
            .file_path
            .as_deref()
            .expect("a deferred local source");
        assert_eq!(source.canonicalize().unwrap(), path.canonicalize().unwrap());
        assert_eq!(
            capture.file_metadata,
            copypaste_core::FileMetadata::with_source_reference(
                "fixture.bin",
                "application/octet-stream",
                path.to_string_lossy(),
            )
        );
        assert_eq!(std::fs::read(source).unwrap(), b"synthetic file fixture");
        std::fs::write(&path, b"changed after capture").unwrap();
        assert_eq!(std::fs::read(source).unwrap(), b"changed after capture");

        write_types(&[(UTI_FILE_URL, b"https://example.invalid/fixture.bin")]);
        assert!(
            clipboard.poll().is_none(),
            "a non-local URL must not produce a file capture"
        );

        let second = fixture_dir.path().join("second.bin");
        std::fs::write(&second, b"second fixture").unwrap();
        write_file_urls(&[path.as_path(), second.as_path()]);
        let capture = clipboard
            .poll()
            .expect("files copied together must be captured as one clip");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::FILE);
        assert_eq!(
            capture
                .file_metadata
                .as_ref()
                .map(|file| file.filename.as_str()),
            Some("fixture.bin")
        );
        assert_eq!(
            capture
                .more_files
                .iter()
                .map(|file| file.filename.as_str())
                .collect::<Vec<_>>(),
            ["second.bin"]
        );
    }

    #[test]
    #[ignore = "drives the real NSPasteboard and native NSURL resolution"]
    fn native_url_path_and_asserted_file_reference_preserve_owned_fixture_bytes() {
        use std::ffi::{CStr, OsString};
        use std::os::unix::{ffi::OsStringExt, fs::MetadataExt};

        let _lock = serialised();
        let fixture_dir = tempfile::tempdir().unwrap();
        for (filename, len, reference) in [
            ("noextension", 32, false),
            ("Résumé space λ %#", 87, false),
            ("reference-file", 32, true),
        ] {
            let path = fixture_dir.path().join(filename);
            let bytes = vec![if reference { 9 } else { 7 }; len];
            std::fs::write(&path, &bytes).unwrap();
            autoreleasepool(|_| unsafe {
                let mut url = NSURL::fileURLWithPath(&NSString::from_str(path.to_str().unwrap()));
                if reference {
                    url = url
                        .fileReferenceURL()
                        .expect("native reference URL must exist");
                    assert!(
                        url.isFileReferenceURL(),
                        "path URL cannot qualify reference resolution"
                    );
                } else {
                    assert!(!url.isFileReferenceURL());
                }
                let expected_url = url
                    .filePathURL()
                    .expect("native URL must resolve to a path URL");
                assert!(!expected_url.isFileReferenceURL());
                let expected_path = std::path::PathBuf::from(OsString::from_vec(
                    CStr::from_ptr(expected_url.fileSystemRepresentation().as_ptr())
                        .to_bytes()
                        .to_vec(),
                ));
                let objects: Retained<NSArray<ProtocolObject<dyn NSPasteboardWriting>>> =
                    NSArray::from_vec(vec![ProtocolObject::from_retained(url)]);
                let pb = NSPasteboard::generalPasteboard();
                let _ = pb.clearContents();
                assert!(pb.writeObjects(&objects));
                let [metadata] =
                    file::resolve(&pb, &NSString::from_str(UTI_FILE_URL), 1024, || true)
                        .unwrap()
                        .try_into()
                        .unwrap();
                assert_eq!(
                    metadata.filename,
                    expected_path.file_name().unwrap().to_str().unwrap()
                );
                assert_eq!(metadata.source_reference.as_deref(), expected_path.to_str());
                let locator = std::path::Path::new(metadata.source_reference.as_deref().unwrap());
                assert!(locator.is_absolute());
                assert_eq!(std::fs::read(locator).unwrap(), bytes);
                let locator_metadata = std::fs::metadata(locator).unwrap();
                let fixture_metadata = std::fs::metadata(&path).unwrap();
                assert_eq!(
                    (locator_metadata.dev(), locator_metadata.ino()),
                    (fixture_metadata.dev(), fixture_metadata.ino())
                );
            });
        }
    }
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn native_file_plus_another_item_is_explicitly_unsupported() {
        let _lock = serialised();
        let fixture_dir = tempfile::tempdir().unwrap();
        let path = fixture_dir.path().join("single-file");
        std::fs::write(&path, b"bytes").unwrap();
        autoreleasepool(|_| unsafe {
            let url = NSURL::fileURLWithPath(&NSString::from_str(path.to_str().unwrap()));
            let objects: Retained<NSArray<ProtocolObject<dyn NSPasteboardWriting>>> =
                NSArray::from_vec(vec![
                    ProtocolObject::from_retained(url),
                    ProtocolObject::from_retained(NSString::from_str("second item")),
                ]);
            let pb = NSPasteboard::generalPasteboard();
            let _ = pb.clearContents();
            assert!(pb.writeObjects(&objects));
            assert_eq!(pb.pasteboardItems().unwrap().len(), 2);
            assert_eq!(
                file::resolve(&pb, &NSString::from_str(UTI_FILE_URL), 1024, || true),
                Err(file::FileInputError::NativeObjectUnavailable)
            );
        });
    }

    /// T-8, T-9 and the Fix-4 / "DUP-ON-COPY" pair, asserted as behaviour
    /// rather than as arithmetic: whatever the delta turns out to be, our own
    /// write must not come back, and the next genuine copy must.
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn our_own_write_is_suppressed_and_the_next_genuine_copy_is_not() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        write_text("something copied earlier");
        let _ = clipboard.poll();

        clipboard
            .set_contents("pasted by us", WriteOptions::default())
            .expect("the write failed");
        if let Some(capture) = clipboard.poll() {
            panic!(
                "T-8: our own paste-back came back as a capture ({:?}) — this is \
                 the duplicate-on-copy bug, and the sentinel is now armed at a \
                 count no write of ours will reach",
                capture.content
            );
        }

        write_text("a genuine copy");
        assert_eq!(
            clipboard
                .poll()
                .expect(
                    "T-9: a genuine copy was swallowed — a sentinel that was never \
                     consumed suppresses whichever real copy lands on it"
                )
                .content,
            "a genuine copy"
        );
    }

    /// §3.2, the manifest's highest-value rule: a burst must never be returned
    /// *instead of* the surviving value. T-5, T-6.
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn a_burst_reports_its_losses_and_still_returns_the_survivor() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        write_text("seed");
        let _ = clipboard.poll();

        write_text("one");
        write_text("two");
        write_text("latest");

        let capture = clipboard
            .poll()
            .expect("§3.2: the surviving clipboard value must still be captured");
        assert_eq!(capture.content, "latest");
        let lost = clipboard.lost_intermediates_count();
        assert!(lost > 0, "the burst must be reported as telemetry");

        write_text("after-burst");
        assert_eq!(
            clipboard
                .poll()
                .expect("T-6: normal capture resumes")
                .content,
            "after-burst"
        );
        assert_eq!(clipboard.lost_intermediates_count(), lost);
    }

    /// I-18, I-39, T-30, T-33. A text over the inline cap is kept as a file
    /// within the file limit. Past that limit §6.5 requires both rejection
    /// and a visible counter; an oversized item may not vanish silently.
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn text_over_the_cap_becomes_a_file_or_is_rejected_and_counted_and_the_boundary_is_kept() {
        let _lock = serialised();
        let (data_dir, mut clipboard) = test_clipboard();

        let oversized = vec![b'a'; MAX_CAPTURE_BYTES + 1];
        write_types(&[(UTI_TEXT, &oversized)]);
        assert!(offers(UTI_TEXT), "the oversized write never landed");
        let capture = clipboard
            .poll()
            .expect("T-30: over the inline cap by one byte, within the file limit");
        assert_spilled(&capture, data_dir.path(), "Clipboard text.txt", &oversized);
        assert_eq!(clipboard.rejected_too_large_count(), 0);

        let small_files = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MIN_FILE_SIZE_BYTES,
            ..Default::default()
        };
        write_types(&[(UTI_TEXT, &oversized)]);
        assert!(offers(UTI_TEXT), "the oversized write never landed");
        assert!(
            clipboard
                .poll_with_policy(CapturePolicy::new(&small_files))
                .is_none(),
            "T-30: over the inline cap and the file limit"
        );
        assert_eq!(
            clipboard.rejected_too_large_count(),
            1,
            "I-39: a rejection must be counted, not only logged"
        );

        let at_the_cap = vec![b'a'; MAX_CAPTURE_BYTES];
        write_types(&[(UTI_TEXT, &at_the_cap)]);
        assert!(offers(UTI_TEXT), "the boundary write never landed");
        let capture = clipboard.poll().expect("T-33: len == cap is accepted");
        assert_eq!(capture.content.len(), MAX_CAPTURE_BYTES);
        assert_eq!(clipboard.rejected_too_large_count(), 1);
    }

    /// An image over the image limit is kept as a file within the file limit
    /// and rejected and counted past it.
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn image_only_changes_are_captured_and_use_the_image_limit() {
        let _lock = serialised();
        let (data_dir, mut clipboard) = test_clipboard();
        let settings = copypaste_ipc::ConfigData {
            max_image_size_bytes: copypaste_ipc::MIN_IMAGE_SIZE_BYTES,
            ..Default::default()
        };

        use base64::{engine::general_purpose::STANDARD, Engine as _};
        let image = STANDARD
            .decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=")
            .unwrap();
        write_types(&[("public.png", &image)]);
        assert!(offers("public.png"), "the image-only write never landed");
        let capture = clipboard
            .poll_with_policy(CapturePolicy::new(&settings))
            .expect("a native PNG must be captured");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::IMAGE_PNG);
        assert_eq!(capture.content, "");
        assert_eq!(capture.binary_content.as_deref(), Some(image.as_slice()));

        let oversized = vec![0; copypaste_ipc::MIN_IMAGE_SIZE_BYTES as usize + 1];
        write_types(&[("public.png", &oversized)]);
        assert!(offers("public.png"), "the image-only write never landed");
        let capture = clipboard
            .poll_with_policy(CapturePolicy::new(&settings))
            .expect("an image over its limit is kept within the file limit");
        assert_spilled(&capture, data_dir.path(), "Clipboard image.png", &oversized);
        assert_eq!(clipboard.rejected_too_large_count(), 0);

        let small_files = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MIN_FILE_SIZE_BYTES,
            ..settings
        };
        write_types(&[("public.png", &oversized)]);
        assert!(offers("public.png"), "the image-only write never landed");
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&small_files))
            .is_none());
        assert_eq!(clipboard.rejected_too_large_count(), 1);
        assert!(
            clipboard
                .poll_with_policy(CapturePolicy::new(&small_files))
                .is_none(),
            "the cursor must advance for a rejected image"
        );
    }

    /// A value too large to keep inline, captured as a private file of
    /// `name` that holds exactly `bytes`.
    fn assert_spilled(capture: &Capture, data_dir: &std::path::Path, name: &str, bytes: &[u8]) {
        assert_eq!(capture.content_type, copypaste_ipc::content_type::FILE);
        let metadata = capture.file_metadata.as_ref().expect("a spilled file");
        assert_eq!(metadata.filename, name);
        let path = capture.file_path.as_deref().expect("a spilled file path");
        assert!(crate::clipboard::spill::Spill::owns(data_dir, path));
        assert_eq!(std::fs::read(path).unwrap(), bytes);
    }

    /// An empty pasteboard is a change like any other: nothing to capture, and
    /// the cursor still moves (I-3).
    #[test]
    #[ignore = "drives the real NSPasteboard"]
    fn a_cleared_pasteboard_yields_nothing_and_keeps_polling() {
        let _lock = serialised();
        let (_data_dir, mut clipboard) = test_clipboard();
        write_text("before the clear");
        let _ = clipboard.poll();

        clear();
        assert!(clipboard.poll().is_none());
        assert!(clipboard.poll().is_none());

        write_text("after the clear");
        assert_eq!(
            clipboard.poll().expect("capture must resume").content,
            "after the clear"
        );
    }
}
