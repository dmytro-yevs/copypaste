//! The Windows backend: the system clipboard and `GetClipboardSequenceNumber`.
//!
//! `arboard` exposes no sequence number, no
//! arbitrary registered format and no size before read — so polling it means
//! reading the clipboard's *content* every tick, which is what I-1 forbids and
//! what the do-not-record formats exist to prevent. `clipboard-win` is
//! arboard's own Windows layer, one level down, and has all three.
//!
//! The state machine is [`super::change`], covered on every host. The ignored
//! tests below drive the real Windows clipboard and are release-gate tests.

use std::borrow::Cow;
use std::ffi::c_void;
use std::num::NonZeroU32;
use std::ptr::NonNull;
use std::time::{Duration, Instant};

use clipboard_win::{raw, Clipboard};
use copypaste_core::ClipboardWriteError;
use tracing::{debug, warn};
use windows_sys::Win32::Foundation::HWND;
use windows_sys::Win32::UI::WindowsAndMessaging::{SendMessageTimeoutW, SMTO_NORMAL, WM_NULL};

mod attribution;
mod notifications;
mod read;
mod staging;
mod transcode;
#[cfg(test)]
mod two_writers;

use super::change::{Change, ChangeTracker};
use super::spill::Spill;
use super::windows_attribution::{is_excluded, Attribution};
use super::{Capture, CapturePolicy, ClipboardSource, WriteOptions};
use read::{Reading, Source};

/// `OpenClipboard` fails while another process holds the clipboard open, which
/// is ordinary on a machine running a second clipboard tool. Retried inside the
/// crate, and a change we still could not open is left unacknowledged so the
/// next tick sees it again — dropping it would lose a copy the user made, which
/// is the outcome the privacy contract ranks worst.
const OPEN_ATTEMPTS: usize = 10;

/// How often one poll asks a writer that has not rendered its copy.
const WRITER_PROBES: usize = 5;
/// How long each of them waits for the answer.
const WRITER_PROBE_TIMEOUT_MS: u32 = 10;
/// How long a copy whose writer never answers is retried.
const WRITER_PATIENCE: Duration = Duration::from_secs(30);

/// The largest sequence-number delta a one-format write of ours may claim as
/// its own; each further format it places widens the claim by one.
///
/// `GetClipboardSequenceNumber` counts representation changes, not logical
/// writes. A real Windows run observed five increments from `set_string` as
/// Windows published and synthesised its text formats. The bound leaves room
/// for additional system-provided representations while still refusing a
/// clearly unrelated burst (CopyPaste-8yzf).
const MAX_SELF_WRITE_DELTA: i64 = 16;

pub struct WindowsClipboard {
    tracker: ChangeTracker,
    rejected_too_large: u64,
    formats: read::RegisteredFormats,
    staging: Option<staging::StagingArea>,
    spill: Option<Spill>,
    attribution: Attribution,
    sequence_unavailable_logged: bool,
    notifications: Option<notifications::ClipboardNotifications>,
    /// The change whose writer does not answer, and since when.
    unanswered: Option<(i64, Instant)>,
    /// The change the last reported burst came after.
    burst_reported_after: Option<i64>,
}

impl WindowsClipboard {
    pub fn new() -> std::io::Result<Self> {
        let notifications = match notifications::ClipboardNotifications::start() {
            Ok(listener) => Some(listener),
            Err(error) => {
                warn!(%error, "clipboard notifications unavailable; using polling");
                None
            }
        };
        Ok(Self {
            tracker: ChangeTracker::new(),
            rejected_too_large: 0,
            formats: read::RegisteredFormats::register(),
            staging: None,
            spill: None,
            attribution: Attribution::default(),
            sequence_unavailable_logged: false,
            notifications,
            unanswered: None,
            burst_reported_after: None,
        })
    }

    pub fn with_data_dir(data_dir: &std::path::Path) -> std::io::Result<Self> {
        let mut clipboard = Self::new()?;
        clipboard.staging = Some(staging::StagingArea::new(data_dir)?);
        clipboard.spill = Some(Spill::new(data_dir));
        Ok(clipboard)
    }

    /// The change count. `None` means the process cannot read it at all, which
    /// is a broken backend rather than an idle clipboard, so it is said once.
    fn sequence_number(&mut self) -> Option<i64> {
        match raw::seq_num() {
            Some(count) => {
                self.sequence_unavailable_logged = false;
                Some(i64::from(count.get()))
            }
            None => {
                if !self.sequence_unavailable_logged {
                    self.sequence_unavailable_logged = true;
                    warn!("the clipboard sequence number is unavailable; capture is suspended");
                }
                None
            }
        }
    }

    /// Open the clipboard once its data can be read without waiting for a
    /// writer that does not answer. A read of a format that is not rendered
    /// yet holds the clipboard until the writer renders it, for up to 30 s.
    ///
    /// The writer is asked before the clipboard is opened: .NET renders a copy
    /// right after announcing it, and fails when it is open at that moment.
    fn open_rendered(&mut self) -> Option<Clipboard> {
        for _ in 0..WRITER_PROBES {
            let answered = writer().filter(|(owner, _)| serves_messages(owner.as_ptr()));
            let clipboard = open_clipboard()?;
            let current = writer();
            if current.is_none() || current == answered || self.formats.flushed() {
                return Some(clipboard);
            }
        }
        self.note_unanswered();
        None
    }

    /// The copy stays pending, so the next poll asks its writer again, until
    /// the writer has had [`WRITER_PATIENCE`].
    fn note_unanswered(&mut self) {
        let Some(count) = self.sequence_number() else {
            return;
        };
        let since = match self.unanswered {
            Some((change, since)) if change == count => since,
            _ => Instant::now(),
        };
        self.unanswered = Some((count, since));
        if since.elapsed() >= WRITER_PATIENCE {
            self.tracker.observe_copies(count, changes_per_copy());
            warn!("the application did not provide its clipboard copy; it was not captured");
        }
    }

    fn reject_too_large(&mut self, bytes: u64, cap: u64) {
        self.rejected_too_large += 1;
        // I-39 / §6.5: counted and readable, not only logged. I-9: sizes, never
        // content and never a format name.
        warn!(
            bytes,
            cap, "clipboard representation exceeds the size cap; dropped"
        );
    }

    fn reject_decoded_too_large(&mut self, megabytes: u32) {
        self.rejected_too_large += 1;
        // A decoder limit proves the allocation exceeds the configured budget,
        // but it cannot safely report an exact decoded length before decoding.
        warn!(
            megabytes,
            "clipboard image exceeds the decoded-memory cap; dropped"
        );
    }

    /// §3.3 step 2, from an observed count rather than a predicted one.
    ///
    /// [`super::change::SelfWriteSentinel::arm`] records why that asymmetry
    /// matters: a cell armed *above* our write swallows whichever genuine copy
    /// lands there, one at or below it is merely inert. Windows offers no
    /// equivalent of the count `clearContents` returns, so the count is read
    /// back after the clipboard is closed.
    ///
    /// Arming after the write is safe here only because a poll cannot run in
    /// between: `AppState::clipboard` hands out one mutex guard, and the caller
    /// holds it for the whole of `set_contents`. Do not move this behind a
    /// second lock without restoring the ordering.
    fn arm_self_write(&mut self, before: Option<i64>, allowance: i64) {
        let Some(after) = self.sequence_number() else {
            // §3.3 step 5: better to re-capture our own paste-back once than to
            // leave a cell armed at a count that may swallow a real copy.
            self.tracker.sentinel.clear();
            return;
        };
        if before.is_some_and(|before| after - before > allowance) {
            // Another application wrote during ours, so the change now on the
            // clipboard is theirs. Reported, not corrected: correcting it is
            // what would drop their copy (CopyPaste-8yzf).
            self.tracker.sentinel.clear();
            debug!("another application wrote to the clipboard during our write");
            return;
        }
        self.tracker.sentinel.arm(after);
    }

    /// Write `forms` as one clipboard generation: empty, each format in
    /// order, then the markers `options` asks for.
    fn write(&mut self, forms: &[Outgoing<'_>], options: WriteOptions) -> anyhow::Result<()> {
        let before = self.sequence_number();
        let clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS)
            // I-9 / the privacy contract: no paths, no content, no user name.
            .map_err(|_| anyhow::anyhow!("the clipboard could not be opened"))?;
        let written = place(forms, options);
        drop(clipboard);
        // The sequence number is read after `CloseClipboard`, which is where
        // Windows has finished publishing the change.
        if written.is_err() {
            // Deliberately no `sentinel.clear()` here. The sentinel is armed
            // only on success, so there is nothing of ours to undo, and
            // clearing would disarm an *earlier* paste-back that has not been
            // polled yet — which is how a genuine copy gets swallowed.
            return Err(anyhow::anyhow!("the clipboard rejected the write"));
        }
        let extra_formats = i64::try_from(forms.len().saturating_sub(1)).unwrap_or(i64::MAX);
        self.arm_self_write(before, MAX_SELF_WRITE_DELTA.saturating_add(extra_formats));
        Ok(())
    }

    /// One copy's forms as a capture: assembled when any fits inline, else its
    /// first oversized form kept as a file, else counted as rejected.
    fn assembled(
        &mut self,
        count: i64,
        policy: CapturePolicy<'_>,
        privacy: copypaste_ipc::ClipboardPrivacy,
        forms: read::Forms,
    ) -> Option<Capture> {
        let read::Forms {
            read,
            oversized,
            decoded_too_large,
        } = forms;
        let limits = copypaste_core::representations::Limits::new(policy.settings);
        if let Some(assembled) = copypaste_core::representations::assemble(read, limits) {
            return Some(Capture::from_assembled(assembled, privacy));
        }
        let Some(mut oversized) = oversized else {
            if let Some(megabytes) = decoded_too_large {
                self.reject_decoded_too_large(megabytes);
            }
            return None;
        };
        let bytes = match oversized.bytes.take() {
            Some(bytes) => Some(bytes),
            None => self.read_again(count, &oversized, policy),
        };
        let kept = bytes.and_then(|bytes| {
            self.spill
                .as_ref()?
                .store(oversized.content_type(), &bytes, policy.settings)
        });
        match kept {
            Some(capture) => Some(capture.with_privacy(privacy)),
            None => {
                self.reject_too_large(oversized.size, oversized.cap);
                None
            }
        }
    }

    /// Copy a form refused inline once more, to keep it as a file. Only from
    /// the change being captured: a newer one is the next poll's.
    fn read_again(
        &mut self,
        count: i64,
        oversized: &read::Oversized,
        policy: CapturePolicy<'_>,
    ) -> Option<Vec<u8>> {
        self.spill.as_ref()?;
        let clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).ok()?;
        if self.sequence_number() != Some(count) {
            return None;
        }
        read::copy_for_file(oversized, Spill::limit(policy.settings), clipboard)
    }
}

/// The most one copy moves the sequence number: once when it empties the
/// clipboard, and once for each format when it is placed and when rendered.
fn changes_per_copy() -> i64 {
    1 + 2 * i64::from(format_count())
}

fn format_count() -> i32 {
    // SAFETY: a plain query of the clipboard format count.
    unsafe { windows_sys::Win32::System::DataExchange::CountClipboardFormats() }
}

fn open_clipboard() -> Option<Clipboard> {
    let clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).ok();
    if clipboard.is_none() {
        debug!("the clipboard could not be opened; the change is retried");
    }
    clipboard
}

/// The window that renders the current copy, and the copy's number. Without a
/// window nothing is left to render.
fn writer() -> Option<(NonNull<c_void>, Option<NonZeroU32>)> {
    raw::get_owner().map(|owner| (owner, raw::seq_num()))
}

/// Whether the thread that would render the copy handles messages now.
fn serves_messages(window: HWND) -> bool {
    // SAFETY: WM_NULL carries no pointers, and the result is not wanted.
    unsafe {
        SendMessageTimeoutW(
            window,
            WM_NULL,
            0,
            0,
            SMTO_NORMAL,
            WRITER_PROBE_TIMEOUT_MS,
            std::ptr::null_mut(),
        ) != 0
    }
}

/// One clipboard format of a write, prepared before the clipboard is opened
/// so that no decode or transcode holds it.
enum Outgoing<'a> {
    Text(Cow<'a, str>),
    /// `raw::set_html` builds the CF_HTML byte-offset header around it.
    Html(u32, Cow<'a, str>),
    Native(u32, Cow<'a, [u8]>),
    /// A bitmap for applications without the image's encoded formats.
    Bitmap(Vec<u8>),
    Files(Vec<String>),
}

impl Outgoing<'_> {
    /// Add this format to the open, already emptied clipboard.
    fn set(&self) -> clipboard_win::SysResult<()> {
        match self {
            Self::Text(text) => raw::set_string_with(text, clipboard_win::options::NoClear),
            Self::Html(format, html) => raw::set_html(*format, html),
            Self::Native(format, bytes) => raw::set_without_clear(*format, bytes),
            Self::Bitmap(bitmap) => raw::set_bitmap(bitmap),
            Self::Files(paths) => raw::set_file_list(paths.as_slice()),
        }
    }
}

fn place(forms: &[Outgoing<'_>], options: WriteOptions) -> clipboard_win::SysResult<()> {
    // The writes below add to the clipboard without clearing it, so the
    // previous owner's other representations would survive beside ours.
    raw::empty()?;
    for form in forms {
        form.set()?;
    }
    mark(options)
}

/// The clipboard formats one stored form is offered as: plain text as
/// `CF_UNICODETEXT`, HTML as CF_HTML, RTF NUL-terminated as its readers
/// expect, the first link as `UniformResourceLocatorW`, and an image in each
/// encoding Windows names followed by a bitmap.
fn outgoing<'a>(
    formats: &read::RegisteredFormats,
    content_type: &str,
    bytes: &'a [u8],
) -> Result<Vec<Outgoing<'a>>, ClipboardWriteError> {
    use copypaste_ipc::content_type as kind;
    let format = |source| formats.format(source).ok_or(ClipboardWriteError::Failed);
    Ok(match content_type {
        kind::TEXT => vec![Outgoing::Text(String::from_utf8_lossy(bytes))],
        kind::HTML => vec![Outgoing::Html(
            format(Source::Html)?,
            String::from_utf8_lossy(bytes),
        )],
        kind::RICH_TEXT => vec![Outgoing::Native(
            format(Source::RichText)?,
            Cow::Owned([bytes, b"\0"].concat()),
        )],
        kind::URI_LIST => {
            let link = read::link_native(bytes).ok_or(ClipboardWriteError::Failed)?;
            vec![Outgoing::Native(format(Source::Link)?, Cow::Owned(link))]
        }
        _ if matches!(
            kind::classify(content_type),
            copypaste_ipc::ContentClass::Image
        ) =>
        {
            let image =
                transcode::paste_image(bytes, content_type, copypaste_ipc::MAX_DECODED_IMAGE_MB)
                    .ok_or(ClipboardWriteError::Failed)?;
            let mut forms = image
                .encoded
                .into_iter()
                .map(|(encoding, encoded)| {
                    let source = read::source(encoding).ok_or(ClipboardWriteError::Failed)?;
                    Ok(Outgoing::Native(format(source)?, encoded))
                })
                .collect::<Result<Vec<_>, ClipboardWriteError>>()?;
            forms.push(Outgoing::Bitmap(image.bitmap));
            forms
        }
        _ => return Err(ClipboardWriteError::UnsupportedContent),
    })
}

/// The documented monitor, history and cloud clipboard exclusion formats.
/// Capture reads the monitor exclusion as `privacy.secret` and the history
/// opt-out as `privacy.transient`.
const EXCLUSION_FORMATS: [&str; 3] = [
    "ExcludeClipboardContentFromMonitorProcessing",
    "CanIncludeInClipboardHistory",
    "CanUploadToCloudClipboard",
];

/// A secret and a transient delivery are both kept out of monitors, clipboard
/// history and cloud clipboard; an ordinary copy is not.
fn exclusion_formats(options: WriteOptions) -> &'static [&'static str] {
    if options.secret || options.transient {
        &EXCLUSION_FORMATS
    } else {
        &[]
    }
}

/// Adds the exclusion formats `options` asks for to the contents just
/// written, each with the value 0.
fn mark(options: WriteOptions) -> clipboard_win::SysResult<()> {
    let off = 0u32.to_le_bytes();
    for name in exclusion_formats(options) {
        let format =
            raw::register_format(name).ok_or_else(clipboard_win::ErrorCode::last_system)?;
        raw::set_without_clear(format.get(), &off)?;
    }
    Ok(())
}

impl ClipboardSource for WindowsClipboard {
    /// Counting formats needs no clipboard ownership and reads no data.
    fn is_empty(&self) -> Option<bool> {
        Some(format_count() == 0)
    }

    fn change_signal(&self) -> Option<std::sync::Arc<super::ChangeSignal>> {
        self.notifications
            .as_ref()
            .map(|listener| listener.signal())
    }
    fn poll(&mut self) -> Option<Capture> {
        let settings = copypaste_ipc::ConfigData::default();
        self.poll_with_policy(CapturePolicy::new(&settings))
    }

    fn poll_with_policy(&mut self, policy: CapturePolicy<'_>) -> Option<Capture> {
        // I-1: one syscall and no allocation on an unchanged clipboard, which
        // is neither opened nor probed.
        let count = self.sequence_number()?;
        if self.tracker.is_current(count) {
            return None;
        }

        // Everything below reads from the clipboard, so it must be open first.
        // The cursor has deliberately not moved yet: a clipboard we could not
        // open is a change we have not seen.
        let clipboard = if policy.settings.private_mode {
            open_clipboard()?
        } else {
            self.open_rendered()?
        };
        // Nobody else can change the clipboard while it is open.
        let count = self.sequence_number()?;

        let checkpoint = self.tracker.checkpoint();
        match self.tracker.observe_copies(count, changes_per_copy()) {
            Change::Unchanged => return None,
            Change::SelfWrite => {
                debug!(change_count = count, "suppressed our own clipboard write");
                return None;
            }
            Change::Fresh { lost_intermediates } => {
                // A copy that is read again is still behind the same change.
                let after = Some(checkpoint.0);
                if lost_intermediates > 0 && self.burst_reported_after != after {
                    self.burst_reported_after = after;
                    // §3.1/§3.2: telemetry only. The clipboard keeps no
                    // history, so the intermediates are gone — but the
                    // surviving value is captured below, never replaced by a
                    // "burst happened" result.
                    warn!(
                        lost = lost_intermediates,
                        change_count = count,
                        "clipboard burst: intermediate values are irrecoverable"
                    );
                }
            }
        }

        // Private mode is a capture gate, not an ingest choice: acknowledge the
        // change without reading attribution or data.
        if policy.settings.private_mode {
            return None;
        }

        let privacy = self.formats.privacy();
        if !privacy.allows(policy.settings) {
            return None;
        }

        // Resolve attribution on every change so explicit app exclusions are
        // applied consistently.
        let source_app = self.source_app(count);
        self.attribution.note(source_app.as_ref());
        let app_bundle_id = source_app.as_ref().map(|app| app.id.clone());
        let app_name = source_app.map(|app| app.name);
        if is_excluded(
            &policy.settings.excluded_app_bundle_ids,
            app_bundle_id.as_deref(),
        ) {
            self.attribution.note_excluded(app_bundle_id.is_some());
            return None;
        }

        // The reader releases the global clipboard before decoding its bytes.
        let mut capture = match read::representations(policy, &self.formats, clipboard) {
            Reading::Files {
                path,
                metadata,
                more,
            } => {
                let mut capture = Capture::text(String::new()).with_privacy(privacy);
                capture.content_type = copypaste_ipc::content_type::FILE.to_string();
                capture.file_path = Some(path);
                capture.file_metadata = Some(metadata);
                capture.more_files = more;
                capture
            }
            Reading::Forms(forms) => self.assembled(count, policy, privacy, forms)?,
            Reading::TooLarge { bytes, cap } => {
                self.reject_too_large(bytes, cap);
                return None;
            }
            Reading::Unrendered => {
                // A writer can answer and still be too busy to render.
                if writer().is_some() {
                    self.tracker.reoffer(count, checkpoint);
                    self.note_unanswered();
                }
                return None;
            }
            Reading::Nothing => return None,
        };
        capture.app_bundle_id = app_bundle_id;
        capture.app_name = app_name;
        capture.source_policy = super::SourcePolicyEvidence::Legacy;
        Some(capture)
    }

    fn changed(&mut self) -> bool {
        match self.sequence_number() {
            Some(count) => !self.tracker.is_current(count),
            None => false,
        }
    }

    fn generation(&mut self) -> Option<i64> {
        self.sequence_number()
    }

    fn retry_required(&mut self) -> bool {
        self.sequence_number()
            .map(|count| !self.tracker.is_current(count))
            .unwrap_or(true)
    }

    fn set_contents(&mut self, text: &str, options: WriteOptions) -> anyhow::Result<()> {
        self.write(&[Outgoing::Text(Cow::Borrowed(text))], options)
    }

    fn set_binary_contents(
        &mut self,
        _item_id: &str,
        content_type: &str,
        bytes: &[u8],
        metadata: Option<&copypaste_core::FileMetadata>,
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        let forms = if content_type == copypaste_ipc::content_type::FILE {
            let metadata = metadata.ok_or(ClipboardWriteError::Failed)?;
            let staging = self.staging.as_ref().ok_or(ClipboardWriteError::Failed)?;
            let paths = staging
                .materialize_all(bytes, metadata)
                .map_err(|_| ClipboardWriteError::Failed)?
                .iter()
                .map(|path| staging::shell_path(path).to_string_lossy().into_owned())
                .collect();
            vec![Outgoing::Files(paths)]
        } else {
            outgoing(&self.formats, content_type, bytes)?
        };
        self.write(&forms, options)
            .map_err(|_| ClipboardWriteError::Failed)
    }

    fn set_representations(
        &mut self,
        _item_id: &str,
        forms: &[(&str, &[u8])],
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        use copypaste_ipc::content_type::{FILE, TEXT};
        let Some((&(primary, bytes), extras)) = forms.split_first() else {
            return Err(ClipboardWriteError::UnsupportedContent);
        };
        if primary == FILE {
            return Err(ClipboardWriteError::UnsupportedContent);
        }
        let primary_forms = outgoing(&self.formats, primary, bytes)?;
        // An extra that can no longer be offered is left out rather than
        // failing the paste of everything else.
        let extras = extras
            .iter()
            .filter(|(kind, _)| *kind != FILE && *kind != primary)
            .filter_map(|&(kind, bytes)| outgoing(&self.formats, kind, bytes).ok())
            .flatten();
        // Richer formats first, as Office and browsers order theirs: an
        // application that takes the first format it understands gets the
        // formatted one, and plain text stays there for every other.
        let offered: Vec<Outgoing<'_>> = if primary == TEXT {
            extras.chain(primary_forms).collect()
        } else {
            primary_forms.into_iter().chain(extras).collect()
        };
        self.write(&offered, options)
            .map_err(|_| ClipboardWriteError::Failed)
    }

    fn backend_name(&self) -> &'static str {
        // Contains "system" deliberately: the app decides whether a backend is
        // real by matching `/pasteboard|nspasteboard|system/i`, and a name it
        // does not recognise puts a "this is not the system clipboard" warning
        // in front of every Windows user.
        "windows-system-clipboard"
    }

    fn rejected_too_large_count(&self) -> u64 {
        self.rejected_too_large
    }

    fn lost_intermediates_count(&self) -> u64 {
        self.tracker.lost_intermediates
    }
}

// Tests — the half of manifest 01 that only Windows can answer
//
// `change` and attribution are testable anywhere. What is not is whether
// the sequence number moves at all, how far one write of ours moves it, and
// The first two wrong break §3.3 in the two ways `change` records.
//
// `#[ignore]`: these drive the machine's real clipboard, so a run replaces
// whatever the user had copied. Serialised by a mutex here as well as
// `--test-threads=1`, because the clipboard is a process-global singleton.

#[cfg(test)]
mod tests {
    use std::sync::atomic::{AtomicBool, Ordering};
    use std::sync::{Mutex, MutexGuard};

    use clipboard_win::formats;
    use image::{DynamicImage, ImageBuffer, ImageFormat, Rgb};
    use windows_sys::Win32::System::DataExchange::SetClipboardData;

    use super::*;
    use crate::clipboard::MAX_CAPTURE_BYTES;

    static CLIPBOARD: Mutex<()> = Mutex::new(());

    pub(super) fn serialised() -> MutexGuard<'static, ()> {
        CLIPBOARD.lock().unwrap_or_else(|held| held.into_inner())
    }

    #[test]
    fn a_transient_write_is_excluded_from_history_like_a_secret_one() {
        let formats = |secret, transient| exclusion_formats(WriteOptions { secret, transient });
        assert!(formats(false, false).is_empty());
        assert_eq!(formats(false, true), EXCLUSION_FORMATS);
        assert_eq!(formats(true, false), EXCLUSION_FORMATS);
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_transient_self_write_carries_the_exclusion_formats() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("something copied earlier");
        let _ = clipboard.poll();
        let transient = WriteOptions {
            secret: false,
            transient: true,
        };
        clipboard
            .set_contents("delivered by us", transient)
            .expect("the write failed");
        {
            let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
            for name in EXCLUSION_FORMATS {
                let format = raw::register_format(name).expect("register the format");
                assert!(raw::is_format_avail(format.get()), "{name} is missing");
            }
        }
        assert!(clipboard.poll().is_none(), "our own delivery was captured");
    }

    fn sequence_number() -> i64 {
        i64::from(
            raw::seq_num()
                .expect("the sequence number is unavailable")
                .get(),
        )
    }

    /// `CF_UNICODETEXT` as another application writes it: UTF-16, NUL
    /// terminated, little endian.
    fn utf16(text: &str) -> Vec<u8> {
        text.encode_utf16()
            .chain(Some(0))
            .flat_map(u16::to_le_bytes)
            .collect()
    }

    /// What another application does: open, empty, write its representations.
    fn write_formats(reps: &[(u32, &[u8])]) {
        let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
        raw::empty().expect("empty the clipboard");
        for &(format, bytes) in reps {
            raw::set_without_clear(format, bytes).expect("set a test representation");
        }
    }

    fn write_text(text: &str) {
        write_formats(&[(formats::CF_UNICODETEXT, &utf16(text))]);
        assert!(
            raw::is_format_avail(formats::CF_UNICODETEXT),
            "the clipboard refused a test write"
        );
    }

    fn png(width: u32, height: u32) -> Vec<u8> {
        encoded_image(width, height, ImageFormat::Png)
    }

    fn tiff(width: u32, height: u32) -> Vec<u8> {
        encoded_image(width, height, ImageFormat::Tiff)
    }

    fn encoded_image(width: u32, height: u32, format: ImageFormat) -> Vec<u8> {
        let image = ImageBuffer::from_pixel(width, height, Rgb([0x24u8, 0x65, 0xa8]));
        let mut bytes = Vec::new();
        DynamicImage::ImageRgb8(image)
            .write_to(&mut std::io::Cursor::new(&mut bytes), format)
            .unwrap();
        bytes
    }

    fn png_format() -> u32 {
        raw::register_format("PNG")
            .expect("register the PNG format")
            .get()
    }

    fn rtf_format() -> u32 {
        raw::register_format("Rich Text Format")
            .expect("register the RTF format")
            .get()
    }

    fn tiff_format() -> u32 {
        raw::register_format("TIFF")
            .expect("register the TIFF format")
            .get()
    }

    fn html_format() -> u32 {
        raw::register_format("HTML Format")
            .expect("register the HTML format")
            .get()
    }

    fn write_file_list(paths: &[&str]) {
        let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
        raw::empty().expect("empty the clipboard");
        raw::set_file_list(paths).expect("set a test file list");
    }

    #[tokio::test(flavor = "current_thread")]
    #[ignore = "drives the real Windows clipboard"]
    #[allow(clippy::await_holding_lock)] // one current-thread test owns the clipboard
    async fn clipboard_notification_wakes_and_sequence_captures_change() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let signal = clipboard.change_signal().expect("notification listener");
        let _ = clipboard.poll();
        while tokio::time::timeout(
            std::time::Duration::from_millis(20),
            signal.notify.notified(),
        )
        .await
        .is_ok()
        {}

        write_text("copypaste notification test");
        tokio::time::timeout(std::time::Duration::from_secs(2), signal.notify.notified())
            .await
            .expect("clipboard notification");
        assert!(clipboard.changed());
        assert_eq!(
            clipboard.poll().unwrap().content,
            "copypaste notification test"
        );
        assert!(clipboard.poll().is_none());
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_copy_is_read_only_while_its_writer_can_render_it() {
        use windows_sys::Win32::UI::WindowsAndMessaging::{
            CreateWindowExW, DefWindowProcW, DispatchMessageW, GetMessageW, SetWindowLongPtrW,
            GWLP_WNDPROC, HWND_MESSAGE, WM_RENDERFORMAT,
        };
        unsafe extern "system" fn render(window: HWND, message: u32, w: usize, l: isize) -> isize {
            static REFUSED: AtomicBool = AtomicBool::new(false);
            if message == WM_RENDERFORMAT && !REFUSED.swap(true, Ordering::Relaxed) {
                return 0;
            }
            if message == WM_RENDERFORMAT {
                raw::set_without_clear(w as u32, &utf16("rendered on request")).unwrap();
                return 0;
            }
            DefWindowProcW(window, message, w, l)
        }
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("seed");
        clipboard.poll();
        for lost in ["one", "two", "three"] {
            write_text(lost);
        }
        let (copied, wait_copied) = std::sync::mpsc::channel();
        let (serve, wait_serve) = std::sync::mpsc::channel::<()>();
        std::thread::spawn(move || unsafe {
            let (none, class) = (std::ptr::null_mut(), utf16("STATIC"));
            let class = class.as_ptr().cast();
            let window = CreateWindowExW(
                0,
                class,
                none as _,
                0,
                0,
                0,
                0,
                0,
                HWND_MESSAGE,
                none,
                none,
                none as _,
            );
            SetWindowLongPtrW(window, GWLP_WNDPROC, render as *const () as isize);
            raw::open_for(window).unwrap();
            raw::empty().unwrap();
            // No data: the format is rendered when it is asked for.
            SetClipboardData(formats::CF_UNICODETEXT, none);
            raw::close().unwrap();
            copied.send(()).unwrap();
            let _ = wait_serve.recv();
            let mut message = std::mem::zeroed();
            while GetMessageW(&mut message, none, 0, 0) > 0 {
                DispatchMessageW(&message);
            }
        });
        wait_copied.recv().unwrap();
        let started = Instant::now();
        assert!(clipboard.poll().is_none());
        assert!(
            started.elapsed() < Duration::from_secs(5),
            "the read waited"
        );
        assert!(clipboard.retry_required(), "the copy was given up");
        serve.send(()).unwrap();
        let (_, log) = copypaste_runtime_log::test_support::capture(|| {
            assert!(clipboard.poll().is_none(), "the first request is refused");
            assert_eq!(clipboard.poll().unwrap().content, "rendered on request");
        });
        assert_eq!(log.matches("clipboard burst").count(), 1, "{log}");
    }

    /// T-21, T-4, I-1, I-2. Also the first question of all: does the sequence
    /// number move on a headless runner?
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_change_by_another_app_is_captured_exactly_once() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();

        let before = sequence_number();
        write_text("copypaste — a check ✓");
        let after = sequence_number();
        assert!(
            after > before,
            "the sequence number did not move for a write ({before} -> {after}); \
             nothing in this backend can work if it does not"
        );

        let capture = clipboard.poll().expect("the write must be captured");
        assert_eq!(capture.content, "copypaste — a check ✓");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
        assert_eq!(
            clipboard.lost_intermediates_count(),
            0,
            "I-2: a first poll at an arbitrary sequence number is not a burst"
        );
        assert!(
            clipboard.poll().is_none(),
            "T-4: an unchanged clipboard must yield nothing"
        );
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn non_text_only_changes_are_acknowledged_without_capture() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();

        write_formats(&[(formats::CF_DIB, b"not a decoded image")]);
        assert!(clipboard.poll().is_none());
        assert!(clipboard.poll().is_none(), "the cursor must still advance");

        write_formats(&[
            (formats::CF_UNICODETEXT, &utf16("plain fallback")),
            (formats::CF_DIB, b"ignored"),
        ]);
        let capture = clipboard.poll().expect("plain text must win when offered");
        assert_eq!(capture.content, "plain fallback");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn an_image_only_change_captures_a_registered_png() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let image = png(8, 8);

        write_formats(&[(png_format(), &image)]);
        let capture = clipboard.poll().expect("a registered PNG must be captured");
        assert_eq!(capture.content, "");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::IMAGE_PNG);
        assert_eq!(capture.binary_content.as_deref(), Some(image.as_slice()));
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn text_precedes_png_and_a_registered_png_precedes_a_dib() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let image = png(8, 8);
        let bitmap = transcode::to_bitmap(&image, copypaste_ipc::MAX_DECODED_IMAGE_MB)
            .expect("the test PNG becomes a DIB");
        let text = utf16("plain fallback");

        write_formats(&[
            (formats::CF_UNICODETEXT, &text),
            (png_format(), &image),
            (formats::CF_DIB, &bitmap[14..]),
        ]);
        let capture = clipboard.poll().expect("text must win");
        assert_eq!(capture.content, "plain fallback");
        assert_eq!(capture.binary_content, None);
        assert_eq!(
            capture
                .extras
                .iter()
                .map(|form| (form.content_type.as_str(), form.bytes.as_slice()))
                .collect::<Vec<_>>(),
            [(copypaste_ipc::content_type::IMAGE_PNG, image.as_slice())],
            "the registered PNG rides along, not the bitmap"
        );

        write_formats(&[(png_format(), &image), (formats::CF_DIB, &bitmap[14..])]);
        let capture = clipboard.poll().expect("PNG must win over DIB");
        assert_eq!(capture.binary_content.as_deref(), Some(image.as_slice()));
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_native_dib_is_captured_as_a_bounded_png() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let image = png(8, 8);
        let bitmap = transcode::to_bitmap(&image, copypaste_ipc::MAX_DECODED_IMAGE_MB)
            .expect("the test PNG becomes a DIB");

        write_formats(&[(formats::CF_DIB, &bitmap[14..])]);
        let capture = clipboard.poll().expect("a native DIB must be captured");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::IMAGE_PNG);
        let captured = capture.binary_content.expect("the DIB becomes binary PNG");
        assert!(captured.starts_with(b"\x89PNG"));
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_registered_tiff_keeps_its_image_type() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let image = tiff(8, 8);

        write_formats(&[(tiff_format(), &image)]);
        let capture = clipboard
            .poll()
            .expect("a registered TIFF must be captured");
        assert_eq!(
            capture.content_type,
            copypaste_ipc::content_type::IMAGE_TIFF
        );
        assert_eq!(capture.binary_content.as_deref(), Some(image.as_slice()));
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_dib_over_the_decoded_cap_is_rejected_and_counted() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let bitmap = transcode::to_bitmap(&png(1024, 1024), copypaste_ipc::MAX_DECODED_IMAGE_MB)
            .expect("the test PNG becomes a DIB");
        let settings = copypaste_ipc::ConfigData {
            max_decoded_image_mb: copypaste_ipc::MIN_DECODED_IMAGE_MB,
            ..Default::default()
        };

        write_formats(&[(formats::CF_DIB, &bitmap[14..])]);
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&settings))
            .is_none());
        assert_eq!(clipboard.rejected_too_large_count(), 1);
    }

    fn extra(capture: &Capture, content_type: &str) -> Option<String> {
        capture
            .extras
            .iter()
            .find(|form| form.content_type == content_type)
            .and_then(|form| form.text().map(str::to_owned))
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn formatted_text_alone_is_kept_beside_its_plain_text() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        let rtf = br"{\rtf1\ansi formatted}";

        write_formats(&[(rtf_format(), rtf)]);
        let capture = clipboard.poll().expect("RTF must be captured without text");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
        assert_eq!(capture.content.trim(), "formatted");
        assert_eq!(
            extra(&capture, copypaste_ipc::content_type::RICH_TEXT).as_deref(),
            Some("{\\rtf1\\ansi formatted}")
        );

        {
            let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
            raw::empty().expect("empty the clipboard");
            raw::set_html(html_format(), "<strong>formatted</strong>").expect("set test HTML");
        }
        {
            let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
            let mut payload = Vec::new();
            raw::get_vec(html_format(), &mut payload).expect("read test HTML allocation");
            payload.extend_from_slice(&[0, 0xff, 0xfe]);
            raw::empty().expect("empty the clipboard");
            raw::set_without_clear(html_format(), &payload).expect("set padded test HTML");
        }
        let capture = clipboard
            .poll()
            .expect("HTML allocation padding must be ignored");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::TEXT);
        assert_eq!(capture.content.trim(), "formatted");
        assert_eq!(
            extra(&capture, copypaste_ipc::content_type::HTML).as_deref(),
            Some("<strong>formatted</strong>")
        );
    }

    /// Every form of one copy is captured together, and pasting it back offers
    /// every form again in one write that is not captured as a new copy.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn every_form_of_a_copy_round_trips_through_one_write() {
        use copypaste_ipc::content_type::{HTML, IMAGE_PNG, RICH_TEXT, TEXT, URI_LIST};
        let _lock = serialised();
        let html = "<p>Привіт, <b>світе</b> 🦀</p>";
        let rtf = br"{\rtf1\ansi formatted}";
        let image = png(8, 8);
        let link_format = raw::register_format("UniformResourceLocatorW")
            .expect("register the link format")
            .get();
        {
            let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
            raw::empty().expect("empty the clipboard");
            raw::set_html(html_format(), html).expect("set test HTML");
            for (format, bytes) in [
                (rtf_format(), rtf.to_vec()),
                (link_format, utf16("https://example.test/шлях")),
                (png_format(), image.clone()),
                (formats::CF_UNICODETEXT, utf16("Привіт, світе")),
            ] {
                raw::set_without_clear(format, &bytes).expect("set a test representation");
            }
        }
        let mut reader = WindowsClipboard::new().unwrap();
        let captured = reader.poll().expect("the copy must be captured");
        assert_eq!(captured.content_type, TEXT);
        assert_eq!(captured.content, "Привіт, світе");
        assert_eq!(
            captured
                .extras
                .iter()
                .map(|form| form.content_type.as_str())
                .collect::<Vec<_>>(),
            [HTML, RICH_TEXT, URI_LIST, IMAGE_PNG]
        );
        assert_eq!(extra(&captured, HTML).as_deref(), Some(html));
        assert_eq!(
            extra(&captured, URI_LIST).as_deref(),
            Some("https://example.test/шлях\r\n")
        );

        let mut writer = WindowsClipboard::new().unwrap();
        let _ = writer.poll();
        let forms: Vec<(&str, &[u8])> = std::iter::once((TEXT, captured.content.as_bytes()))
            .chain(
                captured
                    .extras
                    .iter()
                    .map(|form| (form.content_type.as_str(), form.bytes.as_slice())),
            )
            .collect();
        writer
            .set_representations("item-id", &forms, WriteOptions::default())
            .expect("every form must be offered");
        assert!(
            writer.poll().is_none(),
            "a write of every form must stay within the self-write claim"
        );
        let pasted = WindowsClipboard::new()
            .unwrap()
            .poll()
            .expect("another reader sees the written forms");
        assert_eq!(pasted.content, captured.content);
        assert_eq!(pasted.extras, captured.extras);
        let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
        assert!(
            raw::is_format_avail(formats::CF_DIB),
            "the bitmap fallback is missing"
        );
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn single_and_multiple_file_references_are_captured() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();

        write_file_list(&[r"C:\copypaste-fixture.txt"]);
        let capture = clipboard
            .poll()
            .expect("one file reference must be captured");
        assert_eq!(capture.content_type, copypaste_ipc::content_type::FILE);
        assert_eq!(capture.content, "");
        assert!(capture.binary_content.is_none());
        assert_eq!(
            capture
                .file_metadata
                .as_ref()
                .map(|metadata| metadata.filename.as_str()),
            Some("copypaste-fixture.txt")
        );
        assert_eq!(
            capture
                .file_metadata
                .as_ref()
                .and_then(|metadata| metadata.source_reference.as_deref()),
            Some(r"C:\copypaste-fixture.txt")
        );
        assert!(capture
            .file_path
            .as_ref()
            .is_some_and(|path| path.is_absolute()));

        write_file_list(&[r"C:\one.txt", r"C:\two.txt"]);
        let capture = clipboard
            .poll()
            .expect("files copied together must be captured as one clip");
        assert_eq!(
            capture
                .file_metadata
                .as_ref()
                .map(|metadata| metadata.filename.as_str()),
            Some("one.txt")
        );
        assert_eq!(
            capture
                .more_files
                .iter()
                .map(|metadata| metadata.filename.as_str())
                .collect::<Vec<_>>(),
            ["two.txt"]
        );

        write_file_list(&[r"\\server\share\remote.txt"]);
        assert!(
            clipboard.poll().is_none(),
            "UNC paths are not local captures"
        );

        write_file_list(&[r"\\?\UNC\server\share\remote.txt"]);
        assert!(
            clipboard.poll().is_none(),
            "verbatim UNC paths are not local captures"
        );
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_file_paste_back_materializes_one_owner_only_file_list_entry() {
        let _lock = serialised();
        let data_dir = tempfile::tempdir().unwrap();
        let mut clipboard = WindowsClipboard::with_data_dir(data_dir.path()).unwrap();
        let metadata =
            copypaste_core::FileMetadata::new("fixture.txt", "application/octet-stream").unwrap();

        clipboard
            .set_binary_contents(
                "item-id",
                copypaste_ipc::content_type::FILE,
                b"synthetic bytes",
                Some(&metadata),
                WriteOptions::default(),
            )
            .expect("file paste-back must publish a file list");
        let mut paths = Vec::new();
        {
            let _clipboard = Clipboard::new_attempts(OPEN_ATTEMPTS).expect("open the clipboard");
            raw::get_file_list_path(&mut paths).expect("read the file list");
        }
        assert_eq!(paths.len(), 1);
        assert_eq!(
            paths[0].file_name().and_then(|name| name.to_str()),
            Some("fixture.txt")
        );
        assert_eq!(std::fs::read(&paths[0]).unwrap(), b"synthetic bytes");
    }

    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn file_paste_back_from_a_verbatim_data_dir_is_consumable_by_windows_forms() {
        let _lock = serialised();
        let data_dir = tempfile::tempdir().unwrap();
        let verbatim = std::fs::canonicalize(data_dir.path()).unwrap();
        assert!(matches!(
            verbatim.components().next(),
            Some(std::path::Component::Prefix(prefix))
                if matches!(prefix.kind(), std::path::Prefix::VerbatimDisk(_))
        ));
        let mut clipboard = WindowsClipboard::with_data_dir(&verbatim).unwrap();
        let metadata =
            copypaste_core::FileMetadata::new("synthetic-Україна.txt", "application/octet-stream")
                .unwrap();
        clipboard
            .set_binary_contents(
                "synthetic-verbatim-file",
                copypaste_ipc::content_type::FILE,
                b"synthetic bytes",
                Some(&metadata),
                WriteOptions::default(),
            )
            .unwrap();

        // DragQueryFileW also returns verbatim paths, concealing the consumer
        // failure. Use a separate STA Windows Forms process as the recipient.
        let output = std::process::Command::new("powershell.exe")
            .args([
                "-NoProfile",
                "-STA",
                "-Command",
                r#"$ErrorActionPreference = 'Stop';
Add-Type -AssemblyName System.Windows.Forms;
$paths = [Windows.Forms.Clipboard]::GetFileDropList();
if ($paths.Count -ne 1) { throw 'Expected one Shell-consumable clipboard file'; }
if ([IO.Path]::GetFileName($paths[0]) -cne $env:COPYPASTE_TEST_FILE_NAME) {
    throw 'Clipboard file name changed';
}
if ([IO.File]::ReadAllText($paths[0]) -cne 'synthetic bytes') {
    throw 'Clipboard file bytes changed';
}"#,
            ])
            .env("COPYPASTE_TEST_FILE_NAME", &metadata.filename)
            .output()
            .expect("run an independent native clipboard consumer");
        assert!(
            output.status.success(),
            "independent Windows Forms file-drop consumer failed: {}",
            String::from_utf8_lossy(&output.stderr)
        );
    }

    /// The measurement `MAX_SELF_WRITE_DELTA` is a guess about. A delta beyond
    /// it means every paste-back is treated as somebody else's change and comes
    /// back as a capture — the duplicate-on-copy bug, in slow motion.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_self_write_moves_the_sequence_number_within_the_claimable_delta() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("something copied earlier");
        let _ = clipboard.poll();

        let before = sequence_number();
        clipboard
            .set_contents("pasted by us", WriteOptions::default())
            .expect("the write failed");
        let after = sequence_number();
        assert!(
            after - before <= MAX_SELF_WRITE_DELTA,
            "one write moved the sequence number {before} -> {after}; \
             MAX_SELF_WRITE_DELTA is {MAX_SELF_WRITE_DELTA}, so no paste-back is ever suppressed"
        );
    }

    /// T-8, T-9 and the Fix-4 / "DUP-ON-COPY" pair, asserted as behaviour: our
    /// own write must not come back, and the next genuine copy must.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn our_own_write_is_suppressed_and_the_next_genuine_copy_is_not() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("something copied earlier");
        let _ = clipboard.poll();

        clipboard
            .set_contents("pasted by us", WriteOptions::default())
            .expect("the write failed");
        if let Some(capture) = clipboard.poll() {
            panic!(
                "T-8: our own paste-back came back as a capture ({:?}) — this is the \
                 duplicate-on-copy bug, and the sentinel is now armed at a count no \
                 write of ours will reach",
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
    #[ignore = "drives the real Windows clipboard"]
    fn a_burst_reports_its_losses_and_still_returns_the_survivor() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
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
        assert!(clipboard.lost_intermediates_count() >= lost);
    }

    /// I-18, I-39, T-30, T-33. §6.5 requires the rejection counter to be
    /// asserted and user-visible.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn text_over_the_cap_is_rejected_and_counted_and_the_boundary_is_kept() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();

        write_text(&"a".repeat(MAX_CAPTURE_BYTES + 1));
        assert!(clipboard.poll().is_none(), "T-30: over the cap by one byte");
        assert_eq!(
            clipboard.rejected_too_large_count(),
            1,
            "I-39: a rejection must be counted, not only logged"
        );

        write_text(&"a".repeat(MAX_CAPTURE_BYTES));
        let capture = clipboard.poll().expect("T-33: len == cap is accepted");
        assert_eq!(capture.content.len(), MAX_CAPTURE_BYTES);
        assert_eq!(clipboard.rejected_too_large_count(), 1);
    }

    /// An empty clipboard is a change like any other: nothing to capture, and
    /// the cursor still moves (I-3).
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn a_cleared_clipboard_yields_nothing_and_keeps_polling() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("before the clear");
        let _ = clipboard.poll();

        write_formats(&[]);
        assert!(clipboard.poll().is_none());
        assert!(clipboard.poll().is_none());

        write_text("after the clear");
        assert_eq!(
            clipboard.poll().expect("capture must resume").content,
            "after the clear"
        );
    }

    /// A source-less write stays unattributed for explicit exclusion policy.
    ///
    /// A test write owns no clipboard window. It must not inherit the
    /// foreground application, because that application did not write the
    /// clipboard and could otherwise bypass a fail-closed exclusion.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn an_ownerless_capture_has_no_foreground_source_fallback() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("attributed");

        let capture = clipboard.poll().expect("the write must be captured");
        assert!(capture.app_bundle_id.is_none());
        assert!(capture.app_name.is_none());
    }

    /// DMY-158, against the real sequence number: two ownerless writes inside
    /// one poll period are two changes. They must each resolve once rather than
    /// inherit a result from the first change. `two_writers` covers real owners
    /// and their metadata separately.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn each_change_inside_one_poll_period_resolves_its_own_writer() {
        let _lock = serialised();
        let mut clipboard = WindowsClipboard::new().unwrap();
        write_text("the first copy");
        assert!(
            clipboard.poll().is_some(),
            "the first write must be captured"
        );
        write_text("the second copy, a third of a second later");
        assert!(
            clipboard.poll().is_some(),
            "the second write must be captured"
        );

        assert_eq!(
            clipboard.attribution.resolutions(),
            2,
            "the second change reused the first change's identity"
        );
        assert_eq!(clipboard.attribution.unattributed_count(), 2);
    }

    /// DMY-158 before/after comparison on equal workloads.
    ///
    /// The same-process helper writes with no clipboard owner, so this measures
    /// the cache and ownerless-resolution paths only; `two_writers` exercises
    /// process-image lookup for a real owner. The "base" path reuses one
    /// sequence number, so every call after the first is a cache hit. The
    /// "change" path uses a fresh sequence number per call, so every call
    /// resolves. Printed side by side so the cost is visible.
    #[test]
    #[ignore = "drives the real Windows clipboard"]
    fn resolving_an_ownerless_source_costs_a_bounded_number_of_microseconds() {
        const ROUNDS: usize = 200;

        let _lock = serialised();
        write_text("something to attribute");
        let mut clipboard = WindowsClipboard::new().unwrap();
        let _ = clipboard.poll();

        // Base: same sequence number, exercising the cache (old behavior).
        let mut base = Vec::with_capacity(ROUNDS);
        for _ in 0..ROUNDS {
            let started = std::time::Instant::now();
            let _ = clipboard.source_app(0);
            base.push(started.elapsed().as_micros());
        }

        // Change: fresh sequence number each round (the fix).
        let mut change = Vec::with_capacity(ROUNDS);
        for round in 0..ROUNDS {
            let started = std::time::Instant::now();
            let _ = clipboard.source_app(1000 + round as i64);
            change.push(started.elapsed().as_micros());
        }

        base.sort_unstable();
        change.sort_unstable();
        let p = |samples: &[u128], pct: usize| samples[samples.len() * pct / 100];
        println!(
            "base(cached) p50={}us p95={}us; change(per-seq) p50={}us p95={}us",
            p(&base, 50),
            p(&base, 95),
            p(&change, 50),
            p(&change, 95),
        );
        assert!(
            p(&change, 95) < 20_000,
            "one attribution took {}us; a 500 ms poll cannot carry that",
            p(&change, 95)
        );
    }
}
