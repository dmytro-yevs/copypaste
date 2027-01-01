//! X11 clipboard transport. The worker keeps ownership and serves requests.

use std::collections::BTreeMap;
use std::io::{Read, Write};
use std::os::fd::{AsRawFd, BorrowedFd};
use std::os::unix::net::UnixStream;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, AtomicU8, Ordering};
use std::sync::{mpsc, Arc, Mutex};
use std::thread::{self, JoinHandle};
use std::time::{Duration, Instant};

use rustix::event::{poll, PollFd, PollFlags, Timespec};
use x11rb::connection::Connection;
use x11rb::protocol::xfixes::{ConnectionExt as _, SelectionEvent, SelectionEventMask};
use x11rb::protocol::xproto::{
    Atom, AtomEnum, ConnectionExt as _, CreateWindowAux, EventMask, PropMode, SelectionNotifyEvent,
    WindowClass,
};
use x11rb::protocol::Event;
use x11rb::rust_connection::RustConnection;
use x11rb::wrapper::ConnectionExt as _;

use super::linux_capture_status::{
    bridge_blocker, wayland_blocker, x11_blocker, BridgeProbe, CaptureBlocker, Desktop,
    SessionFacts, X11Failure,
};
use super::{
    Capture, CapturePolicy, ChangeSignal, ClipboardHealth, ClipboardSource, SourcePolicyEvidence,
    WriteOptions,
};
use copypaste_ipc::{CapabilityGuarantee, CapabilityState, CapabilityStatus, PlatformCapability};

mod formats;
mod gnome;
mod wayland;

const KDE_PASSWORD_MANAGER_HINT: &str = "x-kde-passwordManagerHint";
const MAX_TARGETS: usize = 1024;
const TRANSFER_TIMEOUT: Duration = Duration::from_secs(2);
/// A second read is the last one, and its owner may just need the time, for
/// example to encode the same image for another reader.
const SECOND_TRANSFER_TIMEOUT: Duration = Duration::from_secs(6);
/// How long a large value of the first read may take to start in the second.
const LATE_START_TIMEOUT: Duration = Duration::from_secs(1);
/// The most one read can take while its owner keeps answering.
const TRANSFER_LIMIT: Duration = Duration::from_secs(15);
/// How long a write of our own lets a running read finish, so that the copy
/// being read is not lost. Clients give up on a request after 5 s.
const OWN_WRITE_WAIT: Duration = Duration::from_secs(2);
const REQUEST_TIMEOUT: Duration = Duration::from_secs(16);
/// How long a start waits to learn whether the X11 display works.
const X11_SETUP_TIMEOUT: Duration = Duration::from_secs(2);
const XFIXES_SELECTION_VERSION: (u32, u32) = (2, 0);
const ADAPTER_REPROBE_INTERVAL: Duration = Duration::from_secs(5);

#[derive(Clone)]
struct Atoms {
    clipboard: Atom,
    clipboard_manager: Atom,
    wm_check: Atom,
    targets: Atom,
    incr: Atom,
    kde_hint: Atom,
    property: Atom,
    /// Every name of `formats::NATIVE`, interned once.
    native: Vec<(&'static str, Atom)>,
}
impl Atoms {
    fn intern(c: &RustConnection) -> Result<Self, Box<dyn std::error::Error + Send + Sync>> {
        let a = |name: &[u8]| -> Result<Atom, Box<dyn std::error::Error + Send + Sync>> {
            Ok(c.intern_atom(false, name)?.reply()?.atom)
        };
        Ok(Self {
            clipboard: a(b"CLIPBOARD")?,
            clipboard_manager: a(b"CLIPBOARD_MANAGER")?,
            wm_check: a(b"_NET_SUPPORTING_WM_CHECK")?,
            targets: a(b"TARGETS")?,
            incr: a(b"INCR")?,
            kde_hint: a(KDE_PASSWORD_MANAGER_HINT.as_bytes())?,
            property: a(b"_COPYPASTE_CLIPBOARD")?,
            native: formats::NATIVE
                .iter()
                .map(|&(name, _)| a(name.as_bytes()).map(|atom| (name, atom)))
                .collect::<Result<_, _>>()?,
        })
    }

    fn native(&self, name: &str) -> Option<Atom> {
        self.native
            .iter()
            .find(|&&(native, _)| native == name)
            .map(|&(_, atom)| atom)
    }
}

enum Command {
    Read {
        settings: copypaste_ipc::ConfigData,
        reply: mpsc::Sender<Option<Copied>>,
    },
    Set {
        payload: Selection,
        reply: mpsc::Sender<bool>,
    },
    Stop,
}

/// One write: every form with the native names it answers to.
struct Selection {
    forms: Vec<formats::Form>,
    concealed: bool,
}

/// What this window serves while it owns the clipboard.
struct OwnedSelection {
    forms: Vec<(Vec<Atom>, Vec<u8>)>,
    concealed: bool,
}

/// Ownership metadata is sufficient to keep a policy-dropped value private
/// when a clipboard manager restores it after the original writer exits.
#[derive(Default)]
struct SelectionPrivacy {
    owner: Option<u32>,
    revision: u64,
    departed_owner: Option<u32>,
    suppressed_owner: Option<u32>,
    tainted_cache: bool,
    manager_restore: bool,
    /// The revision that is read a second time, or was.
    reread: Option<u64>,
    /// The target and requestor of the first read's value, which can still
    /// arrive for the second one.
    awaited: Option<(Atom, u32)>,
    /// The windows that receive values, one read after another. An owner may
    /// still be answering an earlier read, even after it lost the selection,
    /// and GTK sends one large value at a time to a window.
    requestors: [u32; 4],
    /// How many reads have started.
    reads: usize,
}

impl SelectionPrivacy {
    fn observe(&mut self, owner: u32, departed: bool, manager: Option<bool>) -> bool {
        self.revision = self.revision.wrapping_add(1);
        self.awaited = None;
        let previous = self.owner.replace(owner).unwrap_or(0);
        if owner == 0 {
            self.manager_restore = false;
            if departed {
                if previous != 0 {
                    self.departed_owner = Some(previous);
                }
            } else {
                self.departed_owner = None;
                self.tainted_cache = false;
            }
            self.suppressed_owner = None;
            return false;
        }
        // An uncertain manager identity cannot authorize reading a deferred
        // replacement. An intervening writer does not prove the manager has
        // finished replacing its old cache, even if we captured that writer.
        self.manager_restore = self.departed_owner.is_some() && manager != Some(false);
        let suppressed = self.tainted_cache && self.manager_restore;
        if !suppressed && manager == Some(true) {
            // A manager making a new copy while an owner is still alive (or
            // while it already owns the selection) is not an exit handoff.
            self.tainted_cache = false;
        }
        self.departed_owner = None;
        self.suppressed_owner = suppressed.then_some(owner);
        !suppressed
    }

    fn suppress_current(&mut self) {
        let owner = self.owner.unwrap_or(0);
        self.suppressed_owner = (owner != 0).then_some(owner);
        self.tainted_cache = owner != 0 || self.departed_owner.is_some();
    }

    fn suppress_snapshot(&mut self, revision: u64) {
        // The old value may remain in a manager's cache, but a delayed policy
        // decision must not suppress a newer independently owned selection.
        self.tainted_cache = true;
        if self.revision == revision || self.manager_restore {
            self.suppressed_owner = self.owner.filter(|owner| *owner != 0);
        }
    }

    fn permits_read(&self, owner: u32) -> bool {
        owner != 0 && self.owner == Some(owner) && self.suppressed_owner != Some(owner)
    }
}
struct Sender {
    commands: mpsc::Sender<Command>,
    wake: Mutex<UnixStream>,
}
impl Sender {
    fn send(&self, command: Command) -> Result<(), ()> {
        self.commands.send(command).map_err(|_| ())?;
        let _ = self.wake.lock().map_err(|_| ())?.write(&[1]);
        Ok(())
    }
}

pub(super) struct X11Clipboard {
    sender: Arc<Sender>,
    changed: Arc<ChangeFlag>,
    available: Arc<AtomicBool>,
    failure: Arc<AtomicU8>,
    worker: Option<JoinHandle<()>>,
    staging: super::file_materialize::StagingArea,
    spill: super::spill::Spill,
    rejected_too_large: Arc<AtomicU64>,
}

/// The pending-change bit. Setting it wakes the capture loop.
struct ChangeFlag {
    pending: AtomicBool,
    signal: Arc<ChangeSignal>,
}

impl ChangeFlag {
    fn store(&self, pending: bool) {
        self.pending.store(pending, Ordering::Release);
        if pending {
            self.signal.notify.notify_one();
        }
    }
}

struct WorkerAvailability {
    available: Arc<AtomicBool>,
    failure: Arc<AtomicU8>,
    signal: Arc<ChangeSignal>,
}

const X11_UNREACHABLE: u8 = 1;
const X11_XFIXES_MISSING: u8 = 2;
const X11_LOST: u8 = 3;

impl WorkerAvailability {
    /// Starts pessimistic: setup that stops before XFixes could not use the display.
    fn new(available: Arc<AtomicBool>, failure: Arc<AtomicU8>, signal: Arc<ChangeSignal>) -> Self {
        available.store(false, Ordering::Release);
        failure.store(X11_UNREACHABLE, Ordering::Release);
        Self {
            available,
            failure,
            signal,
        }
    }

    fn fail(&self, failure: u8) {
        self.failure.store(failure, Ordering::Release);
    }

    fn mark_ready(&self) {
        self.failure.store(0, Ordering::Release);
        self.available.store(true, Ordering::Release);
    }
}

fn x11_failure(code: u8) -> Option<X11Failure> {
    match code {
        X11_UNREACHABLE => Some(X11Failure::Unreachable),
        X11_XFIXES_MISSING => Some(X11Failure::XfixesMissing),
        X11_LOST => Some(X11Failure::Lost),
        _ => None,
    }
}

impl Drop for WorkerAvailability {
    fn drop(&mut self) {
        if self.available.load(Ordering::Acquire) {
            self.failure.store(X11_LOST, Ordering::Release);
        }
        self.available.store(false, Ordering::Release);
        // The capture loop re-reads availability and resumes timed retries.
        self.signal.notify.notify_one();
    }
}

impl X11Clipboard {
    pub(super) fn new(data_dir: &Path, signal: Arc<ChangeSignal>) -> std::io::Result<Self> {
        // Create the cleanup owner before exposing a worker which can accept a
        // file payload. A spawned worker must never outlive unowned plaintext.
        let staging = super::file_materialize::StagingArea::new(data_dir)?;
        let (tx, rx) = mpsc::channel();
        let (read, write) = UnixStream::pair()?;
        read.set_nonblocking(true)?;
        write.set_nonblocking(true)?;
        let changed = Arc::new(ChangeFlag {
            pending: AtomicBool::new(true),
            signal,
        });
        let thread_changed = Arc::clone(&changed);
        let available = Arc::new(AtomicBool::new(false));
        let thread_available = Arc::clone(&available);
        let failure = Arc::new(AtomicU8::new(0));
        let thread_failure = Arc::clone(&failure);
        let (starting, started) = mpsc::channel();
        let worker = thread::Builder::new()
            .name("copypaste-x11-clipboard".into())
            .spawn(move || {
                worker(
                    rx,
                    read,
                    thread_changed,
                    thread_available,
                    thread_failure,
                    starting,
                )
            })?;
        // The first status must not report a display that is still opening as
        // broken. The worker drops its end once setup succeeded or failed.
        let _ = started.recv_timeout(X11_SETUP_TIMEOUT);
        Ok(Self {
            sender: Arc::new(Sender {
                commands: tx,
                wake: Mutex::new(write),
            }),
            changed,
            available,
            failure,
            worker: Some(worker),
            staging,
            spill: super::spill::Spill::new(data_dir),
            rejected_too_large: Arc::default(),
        })
    }
    fn read(&mut self, settings: &copypaste_ipc::ConfigData) -> Option<Capture> {
        self.start_read(settings)?()
    }
    fn start_read(&mut self, settings: &copypaste_ipc::ConfigData) -> Option<super::PendingRead> {
        if !self.changed.pending.swap(false, Ordering::AcqRel) && !settings.private_mode {
            return None;
        }
        let (tx, rx) = mpsc::channel();
        self.sender
            .send(Command::Read {
                settings: settings.clone(),
                reply: tx,
            })
            .ok()?;
        let (settings, spill) = (settings.clone(), self.spill.clone());
        let rejected_too_large = Arc::clone(&self.rejected_too_large);
        Some(Box::new(move || {
            let copied = rx.recv_timeout(REQUEST_TIMEOUT).ok().flatten()?;
            let mut rejected = 0;
            let capture = copied.settle(&settings, &spill, &mut rejected);
            rejected_too_large.fetch_add(rejected, Ordering::Relaxed);
            capture
        }))
    }
    fn failure(&self) -> Option<X11Failure> {
        x11_failure(self.failure.load(Ordering::Acquire))
    }
    fn write(&self, payload: Selection) -> anyhow::Result<()> {
        let (tx, rx) = mpsc::channel();
        self.sender
            .send(Command::Set { payload, reply: tx })
            .map_err(|_| anyhow::anyhow!("the X11 clipboard worker stopped"))?;
        rx.recv_timeout(REQUEST_TIMEOUT)
            .ok()
            .filter(|ok| *ok)
            .map(|_| ())
            .ok_or_else(|| anyhow::anyhow!("the X11 clipboard rejected the write"))
    }
}

/// Selects a transport only after checking the live display and authenticated
/// bridge protocol. A Wayland session never falls through to XWayland.
pub(super) enum LinuxClipboard {
    X11(X11Clipboard),
    Gnome(gnome::GnomeClipboard),
    Kwin(gnome::GnomeClipboard),
    Wayland(wayland::WaylandClipboard),
    Adaptive(Box<AdaptiveClipboard>),
}

pub(in crate::clipboard) struct AdaptiveClipboard {
    active: LinuxClipboard,
    data_dir: PathBuf,
    last_probe: Instant,
    inactive_since: Option<Instant>,
    // Shared by every adapter generation; the capture loop holds it once.
    signal: Arc<ChangeSignal>,
    source_attribution_required: bool,
    /// Refusals counted by replaced adapters, so the reported total only grows.
    retired_rejections: u64,
    facts: SessionFacts,
    /// The last compositor bridge probe, which explains a GNOME session.
    bridge: Option<BridgeProbe>,
    reported: Option<CaptureBlocker>,
}

impl AdaptiveClipboard {
    fn should_probe(&self, settings: &copypaste_ipc::ConfigData) -> bool {
        self.should_probe_requirement(!settings.excluded_app_bundle_ids.is_empty())
    }

    fn should_probe_requirement(&self, source_attribution_required: bool) -> bool {
        let adapter = match self.active {
            LinuxClipboard::X11(_) => Adapter::X11,
            LinuxClipboard::Gnome(_) => Adapter::Gnome,
            LinuxClipboard::Kwin(_) => Adapter::Kwin,
            LinuxClipboard::Wayland(_) => Adapter::Wayland,
            LinuxClipboard::Adaptive(_) => return false,
        };
        reprobing_required(
            adapter,
            self.active.is_available(),
            source_attribution_required,
        )
    }

    fn probe(&mut self, settings: &copypaste_ipc::ConfigData) {
        if self.last_probe.elapsed() < ADAPTER_REPROBE_INTERVAL {
            return;
        }
        self.last_probe = Instant::now();
        self.report_blocker();
        if !self.should_probe(settings) {
            return;
        }
        if self.active.is_available() {
            self.inactive_since = None;
        } else {
            self.inactive_since.get_or_insert_with(Instant::now);
        }
        let replacement = if matches!(self.active, LinuxClipboard::Wayland(_)) {
            let signal = Arc::clone(&self.signal);
            let gnome = gnome::GnomeClipboard::probe_gnome();
            let kwin = (gnome != BridgeProbe::Ready).then(gnome::GnomeClipboard::probe_kwin);
            self.bridge = Some(kwin.map_or(gnome, |kwin| gnome.or(kwin)));
            if gnome == BridgeProbe::Ready {
                gnome::GnomeClipboard::new(&self.data_dir, signal).map(LinuxClipboard::Gnome)
            } else if kwin == Some(BridgeProbe::Ready) {
                gnome::GnomeClipboard::new_kwin(&self.data_dir, signal).map(LinuxClipboard::Kwin)
            } else {
                return;
            }
        } else if self
            .inactive_since
            .is_some_and(|since| since.elapsed() >= ADAPTER_REPROBE_INTERVAL)
        {
            if !wayland::WaylandClipboard::probe_data_control() {
                // GNOME has no other path, so ask the same bridge again.
                if let LinuxClipboard::Gnome(source) | LinuxClipboard::Kwin(source) = &self.active {
                    source.reconnect();
                }
                return;
            }
            wayland::WaylandClipboard::new(&self.data_dir, Arc::clone(&self.signal))
                .map(LinuxClipboard::Wayland)
        } else {
            return;
        };
        if let Ok(replacement) = replacement {
            // Both bridge Snapshot and data-control connection initialize
            // their cursor without marking the current selection dirty. Poll
            // and writes hold the same outer clipboard lock, so the old
            // adapter cannot deliver a second copy after this swap.
            self.retired_rejections += self.active.rejected_too_large_count();
            self.active = replacement;
            self.inactive_since = None;
        }
    }

    /// Why capture is not running, or `None` while the transport works.
    fn blocker(&self) -> Option<CaptureBlocker> {
        if self.active.is_available() {
            return None;
        }
        Some(match &self.active {
            LinuxClipboard::Wayland(source) => {
                wayland_blocker(self.facts, source.failure(), self.bridge)
            }
            LinuxClipboard::Gnome(source) | LinuxClipboard::Kwin(source) => {
                bridge_blocker(source.bridge_probe())
            }
            LinuxClipboard::X11(source) => x11_blocker(source.failure()),
            LinuxClipboard::Adaptive(_) => CaptureBlocker::Disconnected,
        })
    }

    /// Logs each new cause once, so a silent capture leaves a trace.
    fn report_blocker(&mut self) {
        let blocker = self.blocker();
        if blocker == self.reported {
            return;
        }
        self.reported = blocker;
        match blocker {
            Some(blocker) => {
                tracing::warn!(reason = blocker.code(), "clipboard capture is blocked")
            }
            None => tracing::info!("clipboard capture is available"),
        }
    }
}

impl LinuxClipboard {
    fn names_sources(&self) -> bool {
        match self {
            Self::X11(_) => true,
            Self::Gnome(source) | Self::Kwin(source) => source.identifies_writers(),
            Self::Wayland(_) => false,
            Self::Adaptive(source) => source.active.names_sources(),
        }
    }

    fn pending_change(&mut self, source_attribution_required: bool) -> bool {
        match self {
            Self::X11(source) => source.changed(),
            Self::Gnome(source) => source.changed(),
            Self::Kwin(source) => source.changed(),
            Self::Wayland(source) => source.changed(),
            Self::Adaptive(source) => {
                source.active.changed()
                    || source.should_probe_requirement(source_attribution_required)
                        && source.last_probe.elapsed() >= ADAPTER_REPROBE_INTERVAL
            }
        }
    }

    pub(super) fn new_with_requirements(
        data_dir: &Path,
        source_attribution_required: bool,
    ) -> std::io::Result<Self> {
        let wayland = is_wayland_session();
        let facts = SessionFacts::current(wayland);
        // The data-control worker verifies the protocol and seats off the
        // startup path. If it remains inactive, the adaptive wrapper probes
        // an authenticated bridge on its bounded reconnect cadence. Mutter has
        // no data-control, so a GNOME session starts with its bridge.
        let data_control = wayland && facts.desktop != Desktop::Gnome;
        let needs_bridge = wayland && (source_attribution_required || !data_control);
        let gnome = needs_bridge && gnome::GnomeClipboard::probe_gnome() == BridgeProbe::Ready;
        let kwin =
            needs_bridge && !gnome && gnome::GnomeClipboard::probe_kwin() == BridgeProbe::Ready;
        let selected = select_adapter(
            wayland,
            std::env::var_os("DISPLAY").is_some(),
            data_control,
            gnome,
            kwin,
            source_attribution_required,
        );
        let signal = Arc::new(ChangeSignal::default());
        let adapter_signal = Arc::clone(&signal);
        let active = match selected {
            Adapter::X11 => X11Clipboard::new(data_dir, adapter_signal).map(Self::X11),
            Adapter::Gnome => gnome::GnomeClipboard::new(data_dir, adapter_signal).map(Self::Gnome),
            Adapter::Kwin => {
                gnome::GnomeClipboard::new_kwin(data_dir, adapter_signal).map(Self::Kwin)
            }
            Adapter::Wayland => {
                wayland::WaylandClipboard::new(data_dir, adapter_signal).map(Self::Wayland)
            }
        }?;
        Ok(Self::Adaptive(Box::new(AdaptiveClipboard {
            active,
            data_dir: data_dir.to_path_buf(),
            last_probe: Instant::now(),
            inactive_since: None,
            signal,
            source_attribution_required,
            retired_rejections: 0,
            facts,
            bridge: None,
            reported: None,
        })))
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Adapter {
    X11,
    Gnome,
    Kwin,
    Wayland,
}

fn reprobing_required(adapter: Adapter, available: bool, source_exclusions: bool) -> bool {
    match adapter {
        Adapter::Wayland => !available || source_exclusions,
        Adapter::Gnome | Adapter::Kwin => !available,
        Adapter::X11 => false,
    }
}

fn select_adapter(
    wayland: bool,
    x11: bool,
    data_control: bool,
    gnome: bool,
    kwin: bool,
    source_attribution_required: bool,
) -> Adapter {
    if wayland {
        // A source exclusion requires attribution before Read. Without that
        // requirement, use the standard protocol when it is exposed. The
        // data-control adapter fails closed if a bridge is unavailable.
        if !source_attribution_required && data_control {
            Adapter::Wayland
        } else if gnome {
            Adapter::Gnome
        } else if kwin {
            Adapter::Kwin
        } else {
            Adapter::Wayland
        }
    } else if x11 {
        Adapter::X11
    } else {
        Adapter::Wayland
    }
}

fn is_wayland_session() -> bool {
    wayland_client::Connection::connect_to_env().is_ok()
        || std::env::var_os("WAYLAND_DISPLAY").is_some()
        || std::env::var("XDG_SESSION_TYPE")
            .is_ok_and(|value| value.eq_ignore_ascii_case("wayland"))
}

#[cfg(test)]
mod adapter_selection_tests {
    use super::{clipboard_capabilities, reprobing_required, select_adapter, Adapter};
    use copypaste_ipc::{CapabilityGuarantee, CapabilityState, PlatformCapability};

    #[test]
    fn probes_select_a_bridge_without_desktop_name() {
        assert_eq!(
            select_adapter(true, true, true, true, false, true),
            Adapter::Gnome
        );
        assert_eq!(
            select_adapter(true, true, true, false, true, true),
            Adapter::Kwin
        );
        assert_eq!(
            select_adapter(true, true, true, false, false, true),
            Adapter::Wayland
        );
    }

    #[test]
    fn standard_data_control_wins_when_attribution_is_not_required() {
        assert_eq!(
            select_adapter(true, true, true, true, true, false),
            Adapter::Wayland
        );
        assert_eq!(
            select_adapter(true, true, false, true, false, false),
            Adapter::Gnome
        );
    }

    #[test]
    fn wayland_never_falls_through_to_xwayland() {
        assert_eq!(
            select_adapter(true, true, false, false, false, false),
            Adapter::Wayland
        );
        assert_eq!(
            select_adapter(false, true, false, false, false, false),
            Adapter::X11
        );
    }

    #[test]
    fn data_control_reports_no_source_identity_and_fail_closed_privacy() {
        let capabilities = clipboard_capabilities(true, "linux-wayland-data-control", true);
        let source = &capabilities[&PlatformCapability::SourceAttribution];
        let privacy = &capabilities[&PlatformCapability::PrivacyEnforcement];
        assert_eq!(source.state, CapabilityState::Unsupported);
        assert_eq!(source.guarantee, CapabilityGuarantee::None);
        assert_eq!(privacy.state, CapabilityState::Available);
        assert_eq!(privacy.guarantee, CapabilityGuarantee::Verified);
        let read_write = &capabilities[&PlatformCapability::ClipboardReadWrite];
        assert!(read_write.mime_types.iter().any(|mime| mime == "image/png"));
        assert_eq!(
            read_write.max_bytes,
            Some(copypaste_ipc::MAX_CONTENT_BYTES as u64)
        );
    }

    #[test]
    fn lost_backend_reports_no_clipboard_guarantees() {
        let capabilities = clipboard_capabilities(false, "linux-gnome-wayland-clipboard", false);
        for value in capabilities.values() {
            assert_eq!(value.state, CapabilityState::Error);
            assert_eq!(value.guarantee, CapabilityGuarantee::None);
        }
    }

    #[test]
    fn reconnect_probes_only_when_a_requirement_is_unmet() {
        assert!(!reprobing_required(Adapter::Wayland, true, false));
        assert!(reprobing_required(Adapter::Wayland, true, true));
        assert!(reprobing_required(Adapter::Wayland, false, false));
        assert!(!reprobing_required(Adapter::Gnome, true, true));
        assert!(reprobing_required(Adapter::Gnome, false, false));
        assert!(!reprobing_required(Adapter::X11, false, true));
    }
}
impl Drop for X11Clipboard {
    fn drop(&mut self) {
        let _ = self.sender.send(Command::Stop);
        if let Some(worker) = self.worker.take() {
            let _ = worker.join();
        }
    }
}

impl ClipboardSource for X11Clipboard {
    fn change_signal(&self) -> Option<Arc<ChangeSignal>> {
        Some(Arc::clone(&self.changed.signal))
    }
    fn poll(&mut self) -> Option<Capture> {
        self.read(&copypaste_ipc::ConfigData::default())
    }
    fn poll_with_policy(&mut self, policy: CapturePolicy<'_>) -> Option<Capture> {
        self.read(policy.settings)
    }
    fn start_poll(
        &mut self,
        policy: CapturePolicy<'_>,
    ) -> Result<Option<Capture>, super::PendingRead> {
        match self.start_read(policy.settings) {
            Some(read) if !policy.settings.private_mode => Err(read),
            // Private mode asks the owner for nothing.
            quick => Ok(quick.and_then(|read| read())),
        }
    }
    fn changed(&mut self) -> bool {
        self.changed.pending.load(Ordering::Acquire)
    }
    fn is_available(&self) -> bool {
        self.available.load(Ordering::Acquire)
    }
    fn set_contents(&mut self, text: &str, options: WriteOptions) -> anyhow::Result<()> {
        self.write(Selection {
            forms: vec![formats::text_form(text)],
            concealed: options.secret,
        })
    }
    fn set_binary_contents(
        &mut self,
        _: &str,
        content_type: &str,
        bytes: &[u8],
        metadata: Option<&copypaste_core::FileMetadata>,
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        let form = single_form(&self.staging, content_type, bytes, metadata)?;
        self.write(Selection {
            forms: vec![form],
            concealed: options.secret,
        })
        .map_err(|_| copypaste_core::ClipboardWriteError::Failed)
    }
    fn set_representations(
        &mut self,
        _: &str,
        forms: &[(&str, &[u8])],
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        use copypaste_core::ClipboardWriteError;
        let forms = formats::named_forms(forms).ok_or(ClipboardWriteError::UnsupportedContent)?;
        self.write(Selection {
            forms,
            concealed: options.secret,
        })
        .map_err(|_| ClipboardWriteError::Failed)
    }
    fn backend_name(&self) -> &'static str {
        "linux-x11-system-clipboard"
    }
    fn rejected_too_large_count(&self) -> u64 {
        self.rejected_too_large.load(Ordering::Relaxed)
    }
}

impl ClipboardSource for LinuxClipboard {
    fn change_signal(&self) -> Option<Arc<ChangeSignal>> {
        match self {
            Self::X11(source) => source.change_signal(),
            Self::Gnome(source) | Self::Kwin(source) => source.change_signal(),
            Self::Wayland(source) => source.change_signal(),
            Self::Adaptive(source) => Some(Arc::clone(&source.signal)),
        }
    }
    fn platform_capabilities(&self) -> BTreeMap<PlatformCapability, CapabilityStatus> {
        if let Self::Adaptive(source) = self {
            let mut capabilities = source.active.platform_capabilities();
            if let Some(blocker) = source.blocker() {
                capabilities
                    .values_mut()
                    .for_each(|status| blocker.apply(status));
            }
            return capabilities;
        }
        clipboard_capabilities(
            self.is_available(),
            self.backend_name(),
            !self.names_sources(),
        )
    }
    fn health(&self) -> ClipboardHealth {
        ClipboardHealth {
            available: self.is_available(),
            names_sources: self.names_sources(),
            blocker: match self {
                Self::Adaptive(source) => source.blocker().map(CaptureBlocker::code),
                _ => None,
            },
        }
    }

    fn poll(&mut self) -> Option<Capture> {
        match self {
            Self::X11(source) => source.poll(),
            Self::Gnome(source) => source.poll(),
            Self::Kwin(source) => source.poll(),
            Self::Wayland(source) => source.poll(),
            Self::Adaptive(source) => {
                let settings = copypaste_ipc::ConfigData::default();
                source.probe(&settings);
                source
                    .active
                    .poll_with_policy(CapturePolicy::new(&settings))
            }
        }
    }
    fn poll_with_policy(&mut self, policy: CapturePolicy<'_>) -> Option<Capture> {
        match self {
            Self::X11(source) => source.poll_with_policy(policy),
            Self::Gnome(source) => source.poll_with_policy(policy),
            Self::Kwin(source) => source.poll_with_policy(policy),
            Self::Wayland(source) => source.poll_with_policy(policy),
            Self::Adaptive(source) => {
                source.probe(policy.settings);
                source.active.poll_with_policy(policy)
            }
        }
    }
    fn start_poll(
        &mut self,
        policy: CapturePolicy<'_>,
    ) -> Result<Option<Capture>, super::PendingRead> {
        match self {
            Self::X11(source) => source.start_poll(policy),
            Self::Adaptive(source) => {
                source.probe(policy.settings);
                source.active.start_poll(policy)
            }
            _ => Ok(self.poll_with_policy(policy)),
        }
    }
    fn changed(&mut self) -> bool {
        self.pending_change(false)
    }
    fn changed_with_requirements(&mut self, source_attribution_required: bool) -> bool {
        if let Self::Adaptive(source) = self {
            source.source_attribution_required = source_attribution_required;
        }
        self.pending_change(source_attribution_required)
    }
    /// Unavailable transports and pending reprobes keep the timed wait, so an
    /// event-driven idle wait never strands a reconnect or a missed change.
    fn retry_required(&mut self) -> bool {
        match self {
            Self::Adaptive(source) => {
                let required = source.source_attribution_required;
                source.active.retry_required() || source.should_probe_requirement(required)
            }
            _ => self.changed() || !self.is_available(),
        }
    }
    fn is_available(&self) -> bool {
        match self {
            Self::X11(source) => source.is_available(),
            Self::Gnome(source) => source.is_available(),
            Self::Kwin(source) => source.is_available(),
            Self::Wayland(source) => source.is_available(),
            Self::Adaptive(source) => source.active.is_available(),
        }
    }
    fn set_contents(&mut self, text: &str, options: WriteOptions) -> anyhow::Result<()> {
        match self {
            Self::X11(source) => source.set_contents(text, options),
            Self::Gnome(source) => source.set_contents(text, options),
            Self::Kwin(source) => source.set_contents(text, options),
            Self::Wayland(source) => source.set_contents(text, options),
            Self::Adaptive(source) => source.active.set_contents(text, options),
        }
    }
    fn set_binary_contents(
        &mut self,
        item_id: &str,
        content_type: &str,
        bytes: &[u8],
        metadata: Option<&copypaste_core::FileMetadata>,
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        match self {
            Self::X11(source) => {
                source.set_binary_contents(item_id, content_type, bytes, metadata, options)
            }
            Self::Gnome(source) => {
                source.set_binary_contents(item_id, content_type, bytes, metadata, options)
            }
            Self::Kwin(source) => {
                source.set_binary_contents(item_id, content_type, bytes, metadata, options)
            }
            Self::Wayland(source) => {
                source.set_binary_contents(item_id, content_type, bytes, metadata, options)
            }
            Self::Adaptive(source) => {
                source
                    .active
                    .set_binary_contents(item_id, content_type, bytes, metadata, options)
            }
        }
    }
    fn set_representations(
        &mut self,
        item_id: &str,
        forms: &[(&str, &[u8])],
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        match self {
            Self::X11(source) => source.set_representations(item_id, forms, options),
            Self::Gnome(source) | Self::Kwin(source) => {
                source.set_representations(item_id, forms, options)
            }
            Self::Wayland(source) => source.set_representations(item_id, forms, options),
            Self::Adaptive(source) => source.active.set_representations(item_id, forms, options),
        }
    }
    fn backend_name(&self) -> &'static str {
        match self {
            Self::X11(source) => source.backend_name(),
            Self::Gnome(source) => source.backend_name(),
            Self::Kwin(source) => source.backend_name(),
            Self::Wayland(source) => source.backend_name(),
            Self::Adaptive(source) => source.active.backend_name(),
        }
    }
    fn rejected_too_large_count(&self) -> u64 {
        match self {
            Self::X11(source) => source.rejected_too_large_count(),
            Self::Gnome(source) | Self::Kwin(source) => source.rejected_too_large_count(),
            Self::Wayland(source) => source.rejected_too_large_count(),
            Self::Adaptive(source) => {
                source.retired_rejections + source.active.rejected_too_large_count()
            }
        }
    }
}

fn clipboard_capabilities(
    available: bool,
    backend: &str,
    anonymous_source: bool,
) -> BTreeMap<PlatformCapability, CapabilityStatus> {
    let mut result = BTreeMap::new();
    let readiness = if available {
        capability(
            CapabilityState::Available,
            Some(backend),
            CapabilityGuarantee::Verified,
            None,
        )
    } else {
        capability(
            CapabilityState::Error,
            Some(backend),
            CapabilityGuarantee::None,
            Some("Clipboard transport unavailable or disconnected."),
        )
    };
    result.insert(PlatformCapability::ClipboardCapture, readiness.clone());
    let mut read_write = readiness.clone();
    read_write.mime_types = [
        "text/plain;charset=utf-8",
        "text/html",
        "text/rtf",
        "image/png",
        "image/tiff",
        "image/jpeg",
        "image/gif",
        "image/bmp",
        "image/webp",
        "text/uri-list",
    ]
    .into_iter()
    .map(str::to_owned)
    .collect();
    read_write.max_bytes = Some(copypaste_ipc::MAX_CONTENT_BYTES as u64);
    result.insert(PlatformCapability::ClipboardReadWrite, read_write);
    result.insert(
        PlatformCapability::SourceAttribution,
        if !available {
            readiness.clone()
        } else if anonymous_source {
            capability(
                CapabilityState::Unsupported,
                Some(backend),
                CapabilityGuarantee::None,
                Some("This session cannot authenticate the source application."),
            )
        } else {
            capability(
                CapabilityState::Available,
                Some(backend),
                CapabilityGuarantee::BestEffort,
                Some("Source identity can be unknown for individual selections."),
            )
        },
    );
    result.insert(
        PlatformCapability::PrivacyEnforcement,
        if available {
            capability(
                CapabilityState::Available,
                Some(backend),
                CapabilityGuarantee::Verified,
                Some("Unknown sources are rejected before payload reads when exclusions are set."),
            )
        } else {
            readiness
        },
    );
    result
}

fn capability(
    state: CapabilityState,
    backend: Option<&str>,
    guarantee: CapabilityGuarantee,
    reason: Option<&str>,
) -> CapabilityStatus {
    CapabilityStatus {
        state,
        backend: backend.map(str::to_owned),
        reason: reason.map(str::to_owned),
        permissions: Vec::new(),
        guarantee,
        mime_types: Vec::new(),
        max_bytes: None,
    }
}

fn worker(
    commands: mpsc::Receiver<Command>,
    mut wake: UnixStream,
    changed: Arc<ChangeFlag>,
    available: Arc<AtomicBool>,
    failure: Arc<AtomicU8>,
    starting: mpsc::Sender<()>,
) {
    let availability = WorkerAvailability::new(available, failure, Arc::clone(&changed.signal));
    let Ok((connection, screen)) = x11rb::connect(None) else {
        return;
    };
    let Ok(window) = connection.generate_id() else {
        return;
    };
    let root = connection.setup().roots[screen].root;
    let create = |window| {
        connection
            .create_window(
                0,
                window,
                root,
                0,
                0,
                1,
                1,
                0,
                WindowClass::INPUT_OUTPUT,
                0,
                &CreateWindowAux::new().event_mask(EventMask::PROPERTY_CHANGE),
            )
            .ok()?
            .check()
            .ok()
    };
    let mut privacy = SelectionPrivacy::default();
    for requestor in &mut privacy.requestors {
        let Ok(id) = connection.generate_id() else {
            return;
        };
        *requestor = id;
    }
    if [window]
        .into_iter()
        .chain(privacy.requestors)
        .any(|window| create(window).is_none())
    {
        return;
    }
    let Ok(atoms) = Atoms::intern(&connection) else {
        return;
    };
    availability.fail(X11_XFIXES_MISSING);
    let Ok(version) =
        connection.xfixes_query_version(XFIXES_SELECTION_VERSION.0, XFIXES_SELECTION_VERSION.1)
    else {
        return;
    };
    let Ok(version) = version.reply() else {
        return;
    };
    if (version.major_version, version.minor_version) < XFIXES_SELECTION_VERSION {
        return;
    }
    let Ok(subscription) = connection.xfixes_select_selection_input(
        window,
        atoms.clipboard,
        SelectionEventMask::SET_SELECTION_OWNER
            | SelectionEventMask::SELECTION_WINDOW_DESTROY
            | SelectionEventMask::SELECTION_CLIENT_CLOSE,
    ) else {
        return;
    };
    if subscription.check().is_err() {
        return;
    }
    availability.mark_ready();
    drop(starting);
    let mut owned = None;
    loop {
        while let Ok(request) = commands.try_recv() {
            if !command(
                &connection,
                window,
                &atoms,
                &mut owned,
                &mut privacy,
                request,
                &changed,
                &commands,
                &mut wake,
            ) {
                return;
            }
        }
        loop {
            match connection.poll_for_event() {
                Ok(Some(next_event)) => event(
                    &connection,
                    window,
                    &atoms,
                    &mut owned,
                    &mut privacy,
                    next_event,
                    &changed,
                ),
                Ok(None) => break,
                Err(_) => return,
            }
        }
        let xfd = unsafe { BorrowedFd::borrow_raw(connection.stream().as_raw_fd()) };
        let mut fds = [
            PollFd::from_borrowed_fd(xfd, PollFlags::IN),
            PollFd::new(&wake, PollFlags::IN),
        ];
        match poll(&mut fds, None) {
            Err(rustix::io::Errno::INTR) => continue,
            Err(_) => return,
            Ok(_) => {}
        }
        if fds[0]
            .revents()
            .intersects(PollFlags::ERR | PollFlags::HUP | PollFlags::NVAL)
        {
            return;
        }
        if fds[1].revents().contains(PollFlags::IN) {
            let mut buffer = [0; 256];
            while wake.read(&mut buffer).is_ok() {}
        }
    }
}
#[allow(clippy::too_many_arguments)]
fn command(
    c: &RustConnection,
    window: u32,
    a: &Atoms,
    owned: &mut Option<OwnedSelection>,
    privacy: &mut SelectionPrivacy,
    command: Command,
    changed: &ChangeFlag,
    commands: &mpsc::Receiver<Command>,
    wake: &mut UnixStream,
) -> bool {
    match command {
        Command::Stop => false,
        Command::Set { payload, reply } => {
            let ok = set_selection(c, window, a, owned, payload, changed);
            let _ = reply.send(ok);
            true
        }
        Command::Read { settings, reply } => {
            let requestor = privacy.requestors[privacy.reads % privacy.requestors.len()];
            privacy.reads = privacy.reads.wrapping_add(1);
            let mut transfer = Transfer {
                c,
                window,
                atoms: a,
                commands,
                wake,
                owned,
                privacy,
                changed,
                stopped: false,
                requestor,
                revision: 0,
                timeout: TRANSFER_TIMEOUT,
                silent: None,
                parts: false,
                limit: Instant::now() + TRANSFER_LIMIT,
                undelivered: None,
                held: None,
            };
            let capture = transfer.read_clipboard(&settings);
            if capture.is_none() {
                transfer.read_again();
            }
            let keep_running = !transfer.stopped;
            let _ = reply.send(capture);
            transfer.write_held();
            keep_running
        }
    }
}

fn set_selection(
    c: &RustConnection,
    window: u32,
    a: &Atoms,
    owned: &mut Option<OwnedSelection>,
    payload: Selection,
    changed: &ChangeFlag,
) -> bool {
    let ok = c
        .set_selection_owner(window, a.clipboard, x11rb::CURRENT_TIME)
        .and_then(|_| c.flush())
        .is_ok();
    if ok {
        let forms: Vec<(Vec<Atom>, Vec<u8>)> = payload
            .forms
            .into_iter()
            .map(|(names, bytes)| {
                let targets = names.into_iter().filter_map(|name| a.native(name));
                (targets.collect(), bytes)
            })
            .collect();
        *owned = Some(OwnedSelection {
            forms,
            concealed: payload.concealed,
        });
        changed.store(false);
    }
    ok
}

/// Drop the served forms once another client owns the clipboard. A clear can
/// arrive after a newer write of ours, so the server's owner decides.
fn release_lost(c: &RustConnection, window: u32, a: &Atoms, owned: &mut Option<OwnedSelection>) {
    let current = c
        .get_selection_owner(a.clipboard)
        .ok()
        .and_then(|cookie| cookie.reply().ok())
        .map(|reply| reply.owner);
    if current != Some(window) {
        *owned = None;
    }
}

fn event(
    c: &RustConnection,
    window: u32,
    a: &Atoms,
    owned: &mut Option<OwnedSelection>,
    privacy: &mut SelectionPrivacy,
    event: Event,
    changed: &ChangeFlag,
) {
    match event {
        Event::XfixesSelectionNotify(e) if e.selection == a.clipboard => {
            note_selection(c, window, a, privacy, e, changed);
        }
        Event::SelectionRequest(e) if e.selection == a.clipboard => serve(c, a, owned.as_ref(), e),
        Event::SelectionClear(e) if e.selection == a.clipboard => release_lost(c, window, a, owned),
        Event::PropertyNotify(e) => discard_late_value(c, a, privacy, e),
        _ => {}
    }
}

/// Delete a value of a read that ended early. ICCCM has its owner finish the
/// transfer, and only a deleted property lets it go on.
fn discard_late_value(
    c: &RustConnection,
    a: &Atoms,
    privacy: &SelectionPrivacy,
    event: x11rb::protocol::xproto::PropertyNotifyEvent,
) {
    if event.state == x11rb::protocol::xproto::Property::NEW_VALUE
        && event.atom == a.property
        && privacy.awaited.map(|(_, requestor)| requestor) != Some(event.window)
    {
        let _ = c.delete_property(event.window, event.atom);
        let _ = c.flush();
    }
}

fn note_selection(
    c: &RustConnection,
    window: u32,
    atoms: &Atoms,
    privacy: &mut SelectionPrivacy,
    event: x11rb::protocol::xfixes::SelectionNotifyEvent,
    changed: &ChangeFlag,
) {
    let manager = if (privacy.tainted_cache || privacy.departed_owner.is_some())
        && event.owner != 0
        && event.owner != window
    {
        manager_owns_selection(c, window, atoms, event.owner)
    } else {
        Some(false)
    };
    let readable = privacy.observe(
        event.owner,
        event.subtype != SelectionEvent::SET_SELECTION_OWNER,
        manager,
    );
    changed.store(readable && event.owner != window);
}

fn manager_owns_selection(
    c: &RustConnection,
    window: u32,
    atoms: &Atoms,
    owner: u32,
) -> Option<bool> {
    let manager = c
        .get_selection_owner(atoms.clipboard_manager)
        .ok()?
        .reply()
        .ok()?
        .owner;
    let mut uncertain = false;
    if manager != 0 {
        match super::linux_attribution::same_client(c, owner, manager) {
            Some(true) => return Some(true),
            Some(false) => {}
            None => uncertain = true,
        }
    }
    let root = c.query_tree(window).ok()?.reply().ok()?.root;
    let reply = c
        .get_property(false, root, atoms.wm_check, AtomEnum::WINDOW, 0, 1)
        .ok()?
        .reply()
        .ok()?;
    if reply.type_ == u32::from(AtomEnum::NONE) && reply.value.is_empty() {
        return (!uncertain).then_some(false);
    }
    if reply.bytes_after != 0 || reply.value_len != 1 {
        return None;
    }
    let manager = reply.value32()?.next().filter(|value| *value != 0)?;
    match super::linux_attribution::same_client(c, owner, manager) {
        Some(true) => Some(true),
        Some(false) if !uncertain => Some(false),
        _ => None,
    }
}
fn serve(
    c: &RustConnection,
    a: &Atoms,
    owned: Option<&OwnedSelection>,
    request: x11rb::protocol::xproto::SelectionRequestEvent,
) {
    let property = if request.property == 0 {
        request.target
    } else {
        request.property
    };
    let mut delivered = 0;
    if request.target == a.targets {
        let mut targets = vec![a.targets];
        if let Some(value) = owned {
            targets.extend(value.forms.iter().flat_map(|(atoms, _)| atoms));
            if value.concealed {
                targets.push(a.kde_hint);
            }
        }
        if c.change_property32(
            PropMode::REPLACE,
            request.requestor,
            property,
            AtomEnum::ATOM,
            &targets,
        )
        .is_ok()
        {
            delivered = property;
        }
    } else if request.target == a.kde_hint && owned.is_some_and(|value| value.concealed) {
        if c.change_property8(
            PropMode::REPLACE,
            request.requestor,
            property,
            request.target,
            b"secret",
        )
        .is_ok()
        {
            delivered = property;
        }
    } else if let Some((_, bytes)) = owned.and_then(|value| {
        value
            .forms
            .iter()
            .find(|(atoms, _)| atoms.contains(&request.target))
    }) {
        if c.change_property8(
            PropMode::REPLACE,
            request.requestor,
            property,
            request.target,
            bytes,
        )
        .is_ok()
        {
            delivered = property;
        }
    }
    let response = SelectionNotifyEvent {
        response_type: x11rb::protocol::xproto::SELECTION_NOTIFY_EVENT,
        sequence: 0,
        time: request.time,
        requestor: request.requestor,
        selection: request.selection,
        target: request.target,
        property: delivered,
    };
    let _ = c.send_event(false, request.requestor, EventMask::NO_EVENT, response);
    let _ = c.flush();
}
struct Transfer<'a> {
    c: &'a RustConnection,
    window: u32,
    atoms: &'a Atoms,
    commands: &'a mpsc::Receiver<Command>,
    wake: &'a mut UnixStream,
    owned: &'a mut Option<OwnedSelection>,
    privacy: &'a mut SelectionPrivacy,
    changed: &'a ChangeFlag,
    stopped: bool,
    requestor: u32,
    /// The copy being read. A newer one ends the read.
    revision: u64,
    /// How long the owner may stay silent.
    timeout: Duration,
    /// When the silence is too long, once the owner has answered.
    silent: Option<Instant>,
    limit: Instant,
    /// A value came in parts, so what follows is not a whole one.
    parts: bool,
    /// A requested value never arrived.
    undelivered: Option<Atom>,
    /// A write of our own that waits for this read, and until when.
    held: Option<(Selection, mpsc::Sender<bool>, Instant)>,
}

impl Transfer<'_> {
    fn read_clipboard(&mut self, settings: &copypaste_ipc::ConfigData) -> Option<Copied> {
        let again = self.privacy.reread == Some(self.privacy.revision);
        let timeout = if again {
            SECOND_TRANSFER_TIMEOUT
        } else {
            TRANSFER_TIMEOUT
        };
        self.timeout = timeout;
        let deadline = Instant::now() + timeout;
        // Unknown X11 source identity cannot satisfy an explicit exclusion. This is
        // before TARGETS or any representation request, and private mode likewise
        // reads no clipboard data at all.
        let owner = self
            .c
            .get_selection_owner(self.atoms.clipboard)
            .ok()?
            .reply()
            .ok()?
            .owner;
        // The owner reply is a server barrier. Drain earlier XFixes events
        // before acknowledging a policy drop, even if the idle flag was clear.
        while let Some(next) = self.c.poll_for_event().ok()? {
            event(
                self.c,
                self.window,
                self.atoms,
                self.owned,
                self.privacy,
                next,
                self.changed,
            );
        }
        self.privacy.owner.get_or_insert(owner);
        let revision = self.privacy.revision;
        self.revision = revision;
        if settings.private_mode {
            self.privacy.suppress_current();
            self.changed.store(false);
            return None;
        }
        if owner == self.window || !self.privacy.permits_read(owner) {
            return None;
        }
        let source = (owner != 0)
            .then(|| super::linux_attribution::resolve_owner(self.c, owner))
            .flatten();
        if !Self::can_read_source(settings, source.as_ref()) {
            self.privacy.suppress_snapshot(revision);
            return None;
        }
        let targets = atoms(&self.read_target(self.atoms.targets, MAX_TARGETS * 4, deadline)?)?;
        let secret = if targets.contains(&self.atoms.kde_hint) {
            formats::marks_secret(&self.read_target(self.atoms.kde_hint, 64, deadline)?)
        } else {
            false
        };
        let privacy = copypaste_ipc::ClipboardPrivacy {
            secret,
            transient: false,
        };
        if !privacy.allows(settings) {
            self.privacy.suppress_snapshot(revision);
            return None;
        }
        let offered: Vec<&'static str> = self
            .atoms
            .native
            .iter()
            .filter(|(_, atom)| targets.contains(atom))
            .map(|&(name, _)| name)
            .collect();
        let spill_cap = usize::try_from(super::spill::Spill::limit(settings)).unwrap_or(usize::MAX);
        let forms = formats::read_forms(
            |name| offered.contains(&name),
            settings,
            spill_cap,
            |name, cap| {
                let target = self.atoms.native(name)?;
                let fetched = self.fetch(target, cap, deadline);
                // A stopped worker, a newer copy or a spent deadline fails
                // every later form.
                let missing = matches!(fetched, formats::Fetched::Missing);
                let abandoned = self.stopped
                    || self.replaced()
                    || (missing && Instant::now() >= self.silent.unwrap_or(deadline));
                (!abandoned).then_some(fetched)
            },
        )?;
        self.owner_is_current(owner)?;
        Some(Copied {
            forms,
            privacy,
            source,
        })
    }

    /// Mutter reads every new image too, and an owner such as xclip drops the
    /// requests that arrive while it sends a large value to someone else.
    fn read_again(&mut self) {
        // The copy that replaced this one is read next.
        let replaced = self.replaced() && self.privacy.owner != Some(0);
        let Some(target) = self.undelivered.filter(|_| !self.stopped && !replaced) else {
            return;
        };
        if self.held.is_none() && !self.replaced() && self.privacy.reread != Some(self.revision) {
            self.privacy.reread = Some(self.revision);
            self.privacy.awaited = (!self.parts).then_some((target, self.requestor));
            self.changed.store(true);
        } else {
            tracing::warn!("a clipboard copy could not be read; it was not captured");
        }
    }

    /// Whether a newer copy or private mode ended this read.
    fn replaced(&self) -> bool {
        self.privacy.revision != self.revision || self.privacy.suppressed_owner.is_some()
    }

    fn can_read_source(
        settings: &copypaste_ipc::ConfigData,
        source: Option<&super::linux_attribution::SourceApp>,
    ) -> bool {
        !settings.private_mode
            && (settings.excluded_app_bundle_ids.is_empty()
                || source.is_some_and(|source| {
                    !settings
                        .excluded_app_bundle_ids
                        .iter()
                        .any(|excluded| excluded == &source.id)
                }))
    }
    fn owner_is_current(&self, owner: u32) -> Option<()> {
        (self
            .c
            .get_selection_owner(self.atoms.clipboard)
            .ok()?
            .reply()
            .ok()?
            .owner
            == owner)
            .then_some(())
    }
    fn read_target(&mut self, target: Atom, cap: usize, deadline: Instant) -> Option<Vec<u8>> {
        match self.fetch(target, cap, deadline) {
            formats::Fetched::Bytes(bytes) => Some(bytes),
            formats::Fetched::TooLarge | formats::Fetched::Missing => None,
        }
    }
    fn fetch(&mut self, target: Atom, cap: usize, deadline: Instant) -> formats::Fetched {
        let fetched = self
            .convert(target, cap, deadline)
            .unwrap_or(formats::Fetched::Missing);
        if matches!(fetched, formats::Fetched::Missing) {
            self.undelivered = Some(target);
        }
        fetched
    }
    fn convert(&mut self, target: Atom, cap: usize, deadline: Instant) -> Option<formats::Fetched> {
        // Owners answer in order. This one answered the targets of a second
        // read, so the value of the first is here, or it dropped that request.
        let awaited = self.privacy.awaited.filter(|(late, _)| *late == target);
        if let Some((_, requestor)) = awaited {
            self.privacy.awaited = None;
            let own = std::mem::replace(&mut self.requestor, requestor);
            if self.property_size(false)?.0 != 0 {
                let late = self.receive(cap, deadline, LATE_START_TIMEOUT);
                if late.is_some() || self.stopped || self.replaced() {
                    return late;
                }
                // GTK 3 forgets a large value when it is busy for a second
                // before it sees the transfer start. Ask for it again.
                self.keep_waiting(self.timeout);
            }
            self.requestor = own;
        }
        self.c
            .delete_property(self.requestor, self.atoms.property)
            .ok()?;
        self.c
            .convert_selection(
                self.requestor,
                self.atoms.clipboard,
                target,
                self.atoms.property,
                x11rb::CURRENT_TIME,
            )
            .ok()?;
        self.c.flush().ok()?;
        loop {
            match self.next_event(deadline)? {
                Event::SelectionNotify(e)
                    if e.selection == self.atoms.clipboard
                        && e.target == target
                        && e.requestor == self.requestor =>
                {
                    self.keep_waiting(self.timeout);
                    if e.property == 0 {
                        return Some(formats::Fetched::Missing);
                    }
                    return self.receive(cap, deadline, self.timeout);
                }
                _ => {}
            }
        }
    }
    /// The value its owner has placed on the property.
    fn receive(
        &mut self,
        cap: usize,
        deadline: Instant,
        start: Duration,
    ) -> Option<formats::Fetched> {
        let (type_, size) = self.property_size(false)?;
        if type_ == self.atoms.incr {
            return if size <= 4 {
                self.read_incr(cap, deadline, start)
            } else {
                None
            };
        }
        if size > cap {
            // The size alone settles it: the value stays unread.
            self.c
                .delete_property(self.requestor, self.atoms.property)
                .ok()?;
            return Some(formats::Fetched::TooLarge);
        }
        self.read_property(true, cap, size)
            .map(formats::Fetched::Bytes)
    }
    /// An INCR transfer. Its value is a lower bound of the size; past the
    /// cap the chunks are acknowledged unread, so the owner finishes and no
    /// stale chunk lands in a later read of the same property.
    fn read_incr(
        &mut self,
        cap: usize,
        deadline: Instant,
        start: Duration,
    ) -> Option<formats::Fetched> {
        let announced = self
            .c
            .get_property(
                false,
                self.requestor,
                self.atoms.property,
                AtomEnum::ANY,
                0,
                1,
            )
            .ok()?
            .reply()
            .ok()?
            .value32()
            .and_then(|mut values| values.next())
            .unwrap_or(0);
        let mut output = (usize::try_from(announced).unwrap_or(usize::MAX) <= cap).then(Vec::new);
        self.parts = true;
        self.keep_waiting(start);
        self.c
            .delete_property(self.requestor, self.atoms.property)
            .ok()?;
        self.c.flush().ok()?;
        loop {
            match self.next_event(deadline)? {
                Event::PropertyNotify(e)
                    if e.window == self.requestor
                        && e.atom == self.atoms.property
                        && e.state == x11rb::protocol::xproto::Property::NEW_VALUE =>
                {
                    let (type_, bytes) = self.property_size(false)?;
                    if type_ == 0 {
                        // The event of a value that is already taken.
                        continue;
                    }
                    self.keep_waiting(self.timeout);
                    if bytes == 0 {
                        self.c
                            .delete_property(self.requestor, self.atoms.property)
                            .ok()?;
                        return Some(
                            output.map_or(formats::Fetched::TooLarge, formats::Fetched::Bytes),
                        );
                    }
                    let room = output.as_ref().map_or(0, |buffer| cap - buffer.len());
                    if output.is_some() && bytes <= room {
                        let chunk = self.read_property(true, bytes, bytes)?;
                        if let Some(buffer) = output.as_mut() {
                            buffer.extend_from_slice(&chunk);
                        }
                    } else {
                        output = None;
                        self.c
                            .delete_property(self.requestor, self.atoms.property)
                            .ok()?;
                        self.c.flush().ok()?;
                    }
                }
                _ => {}
            }
        }
    }
    /// The owner answered, so give it time for the next answer.
    fn keep_waiting(&mut self, silence: Duration) {
        self.silent = Some((Instant::now() + silence).min(self.limit));
    }
    fn property_size(&self, delete: bool) -> Option<(Atom, usize)> {
        let reply = self
            .c
            .get_property(
                delete,
                self.requestor,
                self.atoms.property,
                AtomEnum::ANY,
                0,
                0,
            )
            .ok()?
            .reply()
            .ok()?;
        Some((reply.type_, reply.bytes_after as usize))
    }
    fn read_property(&self, delete: bool, cap: usize, announced: usize) -> Option<Vec<u8>> {
        if announced > cap {
            return None;
        }
        let units = u32::try_from(announced.checked_add(3)? / 4).ok()?;
        let reply = self
            .c
            .get_property(
                delete,
                self.requestor,
                self.atoms.property,
                AtomEnum::ANY,
                0,
                units,
            )
            .ok()?
            .reply()
            .ok()?;
        (reply.bytes_after == 0 && reply.value.len() <= cap).then_some(reply.value)
    }
    /// Our own write takes the clipboard, which ends a read still running.
    fn write_held(&mut self) {
        if let Some((payload, reply, _)) = self.held.take() {
            let ok = set_selection(
                self.c,
                self.window,
                self.atoms,
                self.owned,
                payload,
                self.changed,
            );
            let _ = reply.send(ok);
        }
    }
    fn next_event(&mut self, deadline: Instant) -> Option<Event> {
        loop {
            loop {
                match self.c.poll_for_event() {
                    Ok(Some(event)) => match event {
                        Event::SelectionRequest(request)
                            if request.selection == self.atoms.clipboard =>
                        {
                            serve(self.c, self.atoms, self.owned.as_ref(), request);
                        }
                        Event::XfixesSelectionNotify(event)
                            if event.selection == self.atoms.clipboard =>
                        {
                            note_selection(
                                self.c,
                                self.window,
                                self.atoms,
                                self.privacy,
                                event,
                                self.changed,
                            );
                            if self.replaced() {
                                return None;
                            }
                        }
                        Event::PropertyNotify(event) if event.window != self.requestor => {
                            discard_late_value(self.c, self.atoms, self.privacy, event);
                        }
                        Event::SelectionClear(event) if event.selection == self.atoms.clipboard => {
                            release_lost(self.c, self.window, self.atoms, self.owned);
                        }
                        event => return Some(event),
                    },
                    Ok(None) => break,
                    Err(_) => {
                        self.stopped = true;
                        return None;
                    }
                }
            }
            while let Ok(command) = self.commands.try_recv() {
                match command {
                    Command::Stop => {
                        self.stopped = true;
                        return None;
                    }
                    Command::Set { payload, reply } => {
                        self.write_held();
                        self.held = Some((payload, reply, Instant::now() + OWN_WRITE_WAIT));
                    }
                    Command::Read { settings, reply } => {
                        // The in-flight transaction owns the transfer property. A
                        // second poll is acknowledged without starting a nested
                        // selection conversion or retaining stale clipboard data.
                        let _ = reply.send(None);
                        self.changed.store(false);
                        if settings.private_mode {
                            // Capture paused: this read ends too.
                            self.privacy.suppress_current();
                            return None;
                        }
                    }
                }
            }
            let now = Instant::now();
            let mut until = self.silent.unwrap_or(deadline);
            if let Some(held) = self.held.as_ref().map(|held| held.2) {
                if held <= now {
                    tracing::warn!("a write replaced a clipboard copy that was still being read");
                    self.write_held();
                    continue;
                }
                until = until.min(held);
            }
            let remaining = until.checked_duration_since(now)?;
            let timeout = Timespec::try_from(remaining).ok()?;
            let xfd = unsafe { BorrowedFd::borrow_raw(self.c.stream().as_raw_fd()) };
            let mut fds = [
                PollFd::from_borrowed_fd(xfd, PollFlags::IN),
                PollFd::new(&*self.wake, PollFlags::IN),
            ];
            match poll(&mut fds, Some(&timeout)) {
                // Signals do not invalidate the connection. The next iteration
                // recomputes the remaining time from the original deadline.
                Err(rustix::io::Errno::INTR) => continue,
                Err(_) => {
                    self.stopped = true;
                    return None;
                }
                Ok(_) => {}
            }
            if fds[0]
                .revents()
                .intersects(PollFlags::ERR | PollFlags::HUP | PollFlags::NVAL)
            {
                self.stopped = true;
                return None;
            }
            if fds[1].revents().contains(PollFlags::IN) {
                let mut buffer = [0; 256];
                while self.wake.read(&mut buffer).is_ok() {}
            }
        }
    }
}
fn atoms(bytes: &[u8]) -> Option<Vec<Atom>> {
    bytes.len().is_multiple_of(4).then(|| {
        bytes
            .chunks_exact(4)
            .map(|value| u32::from_ne_bytes(value.try_into().expect("fixed atom chunk")))
            .collect()
    })
}
pub(super) fn can_read_unknown_source(settings: &copypaste_ipc::ConfigData) -> bool {
    !settings.private_mode && settings.excluded_app_bundle_ids.is_empty()
}

/// One copy as a transport read it. Keeping an oversized value as a file is
/// left to the polling thread, off the transport worker.
struct Copied {
    forms: formats::Forms,
    privacy: copypaste_ipc::ClipboardPrivacy,
    source: Option<super::linux_attribution::SourceApp>,
}

impl Copied {
    /// The capture of this copy. A copy dropped for its size is counted in
    /// `rejected`; an oversized extra beside a kept primary is not.
    fn settle(
        self,
        settings: &copypaste_ipc::ConfigData,
        spill: &super::spill::Spill,
        rejected: &mut u64,
    ) -> Option<Capture> {
        let mut capture = match self.forms {
            formats::Forms::Files(bytes) => file_capture(bytes, self.privacy)?,
            formats::Forms::Assembled(assembled) => {
                Capture::from_assembled(assembled, self.privacy)
            }
            formats::Forms::Oversized(form) => {
                match spill.store(&form.content_type, &form.bytes, settings) {
                    Some(capture) => capture.with_privacy(self.privacy),
                    None => {
                        *rejected += 1;
                        return None;
                    }
                }
            }
            formats::Forms::TooLarge => {
                *rejected += 1;
                return None;
            }
        };
        if let Some(source) = self.source {
            capture.app_bundle_id = Some(source.id);
            capture.app_name = Some(source.name);
        }
        Some(capture)
    }
}

/// The one form a single-form write offers. A file is copied out of the
/// store and offered as the URI list of its copies.
pub(super) fn single_form(
    staging: &super::file_materialize::StagingArea,
    content_type: &str,
    bytes: &[u8],
    metadata: Option<&copypaste_core::FileMetadata>,
) -> Result<formats::Form, copypaste_core::ClipboardWriteError> {
    use copypaste_core::ClipboardWriteError;
    let names: Vec<&'static str> = formats::native_names(content_type).collect();
    if names.is_empty() {
        return Err(ClipboardWriteError::UnsupportedContent);
    }
    if content_type != copypaste_ipc::content_type::FILE {
        return Ok((names, bytes.to_vec()));
    }
    let paths = staging
        .materialize_all(bytes, metadata.ok_or(ClipboardWriteError::Failed)?)
        .map_err(|_| ClipboardWriteError::Failed)?;
    Ok((
        names,
        formats::uri_list(&paths).ok_or(ClipboardWriteError::Failed)?,
    ))
}

pub(super) fn file_capture(
    bytes: Vec<u8>,
    privacy: copypaste_ipc::ClipboardPrivacy,
) -> Option<Capture> {
    let mut files = formats::local_file_urls(&bytes)?
        .into_iter()
        .map(|url| {
            let path = url.to_file_path().ok()?;
            let filename = path.file_name()?.to_str()?.to_owned();
            copypaste_core::FileMetadata::with_source_reference(
                filename,
                "application/octet-stream",
                path.to_string_lossy(),
            )
            .map(|metadata| (path, metadata))
        })
        .collect::<Option<Vec<_>>>()?;
    let (path, metadata) = files.remove(0);
    Some(Capture {
        extras: Vec::new(),
        privacy,
        content: String::new(),
        binary_content: None,
        file_path: Some(path),
        file_metadata: Some(metadata),
        more_files: files.into_iter().map(|(_, metadata)| metadata).collect(),
        content_type: copypaste_ipc::content_type::FILE.to_owned(),
        app_bundle_id: None,
        app_name: None,
        source_policy: SourcePolicyEvidence::Legacy,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::process::{Command as ProcessCommand, Stdio};
    use std::sync::atomic::{AtomicUsize, Ordering as AtomicOrdering};
    use std::time::Duration;

    #[test]
    fn policy_drop_survives_a_deferred_manager_handoff_and_keeps_the_next_copy() {
        let mut privacy = SelectionPrivacy::default();
        assert!(privacy.observe(1, false, Some(false)));
        privacy.suppress_current();
        assert!(!privacy.permits_read(1));
        assert!(!privacy.observe(0, true, Some(false)));
        privacy.suppress_current();
        assert!(!privacy.observe(2, false, Some(true)));
        assert!(!privacy.permits_read(2));
        assert!(privacy.observe(3, false, Some(false)));
        assert!(privacy.permits_read(3));
    }

    #[test]
    fn resume_fences_an_owner_that_closed_before_the_last_private_poll() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        privacy.observe(0, true, Some(false));
        privacy.suppress_current();
        assert!(!privacy.observe(2, false, Some(true)));
        assert!(!privacy.permits_read(2));
    }

    #[test]
    fn a_new_copy_from_the_same_owner_is_not_the_suppressed_snapshot() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        privacy.suppress_current();
        assert!(privacy.observe(1, false, Some(false)));
        assert!(privacy.permits_read(1));
    }

    #[test]
    fn intervening_copies_do_not_authorize_a_managers_old_private_cache() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        privacy.suppress_current();
        privacy.observe(0, true, Some(false));
        for writer in [2, 3] {
            assert!(privacy.observe(writer, false, Some(false)));
            assert!(privacy.permits_read(writer));
            privacy.observe(0, true, Some(false));
            assert!(!privacy.observe(9, false, Some(true)));
            assert!(!privacy.permits_read(9));
        }
        // A new manager-owned copy, unlike an exit handoff, establishes a
        // fresh origin and remains usable after retained values were rejected.
        assert!(privacy.observe(9, false, Some(true)));
        assert!(privacy.permits_read(9));
        privacy.observe(4, false, Some(false));
        privacy.observe(0, true, Some(false));
        assert!(privacy.observe(9, false, Some(true)));
    }

    #[test]
    fn a_manager_copy_from_a_live_writer_is_a_fresh_origin() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        privacy.suppress_current();
        assert!(privacy.observe(9, false, Some(true)));
        assert!(privacy.permits_read(9));
    }

    #[test]
    fn a_delayed_policy_decision_does_not_suppress_the_next_owner() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        let inspected = privacy.revision;
        privacy.observe(2, false, Some(false));
        privacy.suppress_snapshot(inspected);
        assert!(privacy.permits_read(2));
        privacy.observe(0, true, Some(false));
        assert!(!privacy.observe(9, false, Some(true)));
    }

    #[test]
    fn a_delayed_policy_decision_does_not_suppress_a_new_copy_from_the_same_owner() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        let inspected = privacy.revision;
        privacy.observe(1, false, Some(false));
        privacy.suppress_snapshot(inspected);
        assert!(privacy.permits_read(1));
    }

    #[test]
    fn a_delayed_policy_decision_still_fences_a_manager_replacement() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        let inspected = privacy.revision;
        privacy.observe(0, true, Some(false));
        privacy.observe(9, false, Some(true));
        privacy.suppress_snapshot(inspected);
        assert!(!privacy.permits_read(9));
    }

    #[test]
    fn an_explicit_clear_cancels_the_old_handoff_lineage() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        privacy.suppress_current();
        privacy.observe(0, false, Some(false));
        privacy.suppress_current();
        assert!(privacy.observe(2, false, Some(true)));
    }

    #[test]
    fn an_uncertain_deferred_handoff_fails_closed_without_losing_a_later_copy() {
        let mut privacy = SelectionPrivacy::default();
        privacy.observe(1, false, Some(false));
        privacy.suppress_current();
        privacy.observe(0, true, Some(false));
        assert!(!privacy.observe(2, false, None));
        assert!(!privacy.permits_read(2));
        assert!(privacy.observe(3, false, Some(false)));
    }

    #[test]
    fn x11_worker_availability_tracks_setup_and_unwind() {
        let available = Arc::new(AtomicBool::new(false));
        let failure = Arc::new(AtomicU8::new(0));
        let failed_setup = Arc::clone(&available);
        let setup_failure = Arc::clone(&failure);
        let failed_worker = thread::spawn(move || {
            let _availability =
                WorkerAvailability::new(failed_setup, setup_failure, Default::default());
        });
        failed_worker.join().expect("setup worker exits normally");
        assert!(
            !available.load(Ordering::Acquire),
            "a worker that returns before setup must remain unavailable"
        );
        assert_eq!(
            x11_failure(failure.load(Ordering::Acquire)),
            Some(X11Failure::Unreachable)
        );

        let worker_available = Arc::clone(&available);
        let worker_failure = Arc::clone(&failure);
        let (ready, started) = mpsc::sync_channel(1);
        let (release, continue_worker) = mpsc::sync_channel(1);
        let worker = thread::spawn(move || {
            let availability =
                WorkerAvailability::new(worker_available, worker_failure, Default::default());
            assert!(!availability.available.load(Ordering::Acquire));
            availability.mark_ready();
            ready.send(()).expect("report worker readiness");
            continue_worker.recv().expect("wait for release");
            panic!("fixture worker exit");
        });

        started.recv().expect("worker reached ready state");
        assert!(available.load(Ordering::Acquire));
        release.send(()).expect("release worker");
        assert!(worker.join().is_err());
        assert!(!available.load(Ordering::Acquire));
        assert_eq!(
            x11_failure(failure.load(Ordering::Acquire)),
            Some(X11Failure::Lost)
        );
    }

    #[derive(Clone)]
    enum FixturePayload {
        Text(Vec<u8>),
        Tiff(Vec<u8>),
        File(Vec<u8>),
        Secret,
        IncompleteIncr,
        Oversized,
        Stalled,
        /// Drops every value request of a first read, as a busy xclip does.
        Busy,
        /// Sends one large value in parts, for longer than a silent owner gets.
        SlowIncr,
        /// Answers the first value request this late, and drops the others.
        Late(Duration),
        /// Announces the first value late and never sends it, as GTK 3 can.
        Forgotten,
    }

    struct FixtureOwner {
        owner: u32,
        stop: Arc<AtomicBool>,
        requests: Arc<AtomicUsize>,
        worker: Option<JoinHandle<()>>,
    }

    impl FixtureOwner {
        fn start(payload: FixturePayload) -> Self {
            Self::start_with_manager(payload, false)
        }

        fn start_with_manager(payload: FixturePayload, manager: bool) -> Self {
            let stop = Arc::new(AtomicBool::new(false));
            let requests = Arc::new(AtomicUsize::new(0));
            let worker_stop = Arc::clone(&stop);
            let worker_requests = Arc::clone(&requests);
            let (ready, started) = mpsc::sync_channel(1);
            let worker = thread::spawn(move || {
                let (connection, screen) = x11rb::connect(None).expect("fixture X server");
                let owner = connection.generate_id().expect("fixture owner window id");
                let frame = connection.generate_id().expect("fixture frame window id");
                let metadata = connection
                    .generate_id()
                    .expect("fixture metadata window id");
                let root = connection.setup().roots[screen].root;
                connection
                    .create_window(
                        0,
                        owner,
                        root,
                        0,
                        0,
                        1,
                        1,
                        0,
                        WindowClass::INPUT_OUTPUT,
                        0,
                        &CreateWindowAux::new(),
                    )
                    .expect("create fixture owner window");
                connection
                    .create_window(
                        0,
                        frame,
                        root,
                        0,
                        0,
                        1,
                        1,
                        0,
                        WindowClass::INPUT_OUTPUT,
                        0,
                        &CreateWindowAux::new(),
                    )
                    .expect("create fixture frame window");
                connection
                    .create_window(
                        0,
                        metadata,
                        frame,
                        0,
                        0,
                        1,
                        1,
                        0,
                        WindowClass::INPUT_OUTPUT,
                        0,
                        &CreateWindowAux::new(),
                    )
                    .expect("create reparented fixture metadata window");
                let atoms = Atoms::intern(&connection).expect("fixture atoms");
                let pid = connection
                    .intern_atom(false, b"_NET_WM_PID")
                    .expect("pid atom")
                    .reply()
                    .expect("pid atom reply")
                    .atom;
                connection
                    .change_property32(
                        PropMode::REPLACE,
                        metadata,
                        pid,
                        AtomEnum::CARDINAL,
                        &[std::process::id()],
                    )
                    .expect("fixture pid");
                connection
                    .change_property8(
                        PropMode::REPLACE,
                        metadata,
                        AtomEnum::WM_CLASS,
                        AtomEnum::STRING,
                        b"fixture\0org.example.Fixture\0",
                    )
                    .expect("fixture class");
                if manager {
                    let manager_atom = connection
                        .intern_atom(false, b"CLIPBOARD_MANAGER")
                        .expect("manager atom")
                        .reply()
                        .expect("manager atom reply")
                        .atom;
                    connection
                        .set_selection_owner(owner, manager_atom, x11rb::CURRENT_TIME)
                        .expect("fixture clipboard manager");
                }
                connection
                    .set_selection_owner(owner, atoms.clipboard, x11rb::CURRENT_TIME)
                    .expect("fixture owner");
                connection.flush().expect("flush fixture owner");
                let _ = ready.send(owner);
                let mut first = None;
                while !worker_stop.load(Ordering::Acquire) {
                    loop {
                        match connection.poll_for_event() {
                            Ok(Some(Event::SelectionRequest(request)))
                                if request.selection == atoms.clipboard =>
                            {
                                worker_requests.fetch_add(1, AtomicOrdering::Relaxed);
                                let first = *first.get_or_insert(request.requestor);
                                let first = request.requestor == first;
                                serve_fixture(&connection, &atoms, &payload, request, first);
                            }
                            Ok(Some(_)) => {}
                            Ok(None) => break,
                            Err(_) => return,
                        }
                    }
                    thread::sleep(Duration::from_millis(1));
                }
            });
            let owner = started
                .recv_timeout(Duration::from_secs(2))
                .expect("fixture owner startup");
            Self {
                owner,
                stop,
                requests,
                worker: Some(worker),
            }
        }

        fn request_count(&self) -> usize {
            self.requests.load(AtomicOrdering::Relaxed)
        }

        fn owner(&self) -> u32 {
            self.owner
        }
    }

    impl Drop for FixtureOwner {
        fn drop(&mut self) {
            self.stop.store(true, Ordering::Release);
            if let Some(worker) = self.worker.take() {
                worker.join().expect("fixture owner shutdown");
            }
        }
    }

    fn serve_fixture(
        connection: &RustConnection,
        atoms: &Atoms,
        payload: &FixturePayload,
        request: x11rb::protocol::xproto::SelectionRequestEvent,
        first_read: bool,
    ) {
        let property = if request.property == 0 {
            request.target
        } else {
            request.property
        };
        let native = |name| atoms.native(name).expect("fixture native atom");
        let (utf8, tiff, uri_list) = (
            native("UTF8_STRING"),
            native("image/tiff"),
            native("text/uri-list"),
        );
        let (type_, value) = match request.target {
            target if target == atoms.targets => {
                let mut targets = vec![atoms.targets];
                match payload {
                    FixturePayload::Tiff(_) => targets.push(tiff),
                    FixturePayload::File(_) => targets.push(uri_list),
                    FixturePayload::Secret => targets.extend([utf8, atoms.kde_hint]),
                    FixturePayload::Text(_)
                    | FixturePayload::IncompleteIncr
                    | FixturePayload::Oversized
                    | FixturePayload::Stalled
                    | FixturePayload::Busy
                    | FixturePayload::SlowIncr
                    | FixturePayload::Late(_)
                    | FixturePayload::Forgotten => targets.push(utf8),
                }
                let delivered = connection.change_property32(
                    PropMode::REPLACE,
                    request.requestor,
                    property,
                    AtomEnum::ATOM,
                    &targets,
                );
                notify_fixture(connection, request, delivered.is_ok().then_some(property));
                return;
            }
            _ if matches!(payload, FixturePayload::Stalled) => return,
            _ if matches!(payload, FixturePayload::Busy) && first_read => return,
            _ if matches!(payload, FixturePayload::Late(_)) && !first_read => return,
            target if target == atoms.kde_hint && matches!(payload, FixturePayload::Secret) => {
                (target, b"secret".as_slice())
            }
            target if target == utf8 => match payload {
                FixturePayload::Text(value) => (target, value.as_slice()),
                FixturePayload::Busy => (target, b"second read".as_slice()),
                FixturePayload::Late(delay) => {
                    thread::sleep(*delay);
                    (target, b"late answer".as_slice())
                }
                FixturePayload::Forgotten if first_read => {
                    thread::sleep(TRANSFER_TIMEOUT + Duration::from_millis(500));
                    let window = request.requestor;
                    connection
                        .change_property32(PropMode::REPLACE, window, property, atoms.incr, &[9])
                        .expect("fixture transfer start");
                    notify_fixture(connection, request, Some(property));
                    return;
                }
                FixturePayload::Forgotten => (target, b"asked again".as_slice()),
                FixturePayload::Secret => (target, b"ignored".as_slice()),
                FixturePayload::IncompleteIncr => {
                    let delivered = connection.change_property32(
                        PropMode::REPLACE,
                        request.requestor,
                        property,
                        atoms.incr,
                        &[1],
                    );
                    notify_fixture(connection, request, delivered.is_ok().then_some(property));
                    return;
                }
                FixturePayload::SlowIncr => {
                    let window = request.requestor;
                    connection
                        .change_property32(PropMode::REPLACE, window, property, atoms.incr, &[5])
                        .expect("fixture transfer start");
                    notify_fixture(connection, request, Some(property));
                    for part in [b"1".as_slice(), b"2", b"3", b"4", b"5", b""] {
                        thread::sleep(Duration::from_millis(500));
                        connection
                            .change_property8(PropMode::REPLACE, window, property, target, part)
                            .expect("fixture part");
                        connection.flush().expect("flush fixture part");
                    }
                    return;
                }
                FixturePayload::Oversized => {
                    let bytes = vec![0_u8; copypaste_ipc::MAX_CONTENT_BYTES + 1];
                    let delivered = connection.change_property8(
                        PropMode::REPLACE,
                        request.requestor,
                        property,
                        target,
                        &bytes,
                    );
                    notify_fixture(connection, request, delivered.is_ok().then_some(property));
                    return;
                }
                _ => return notify_fixture(connection, request, None),
            },
            target if target == tiff => match payload {
                FixturePayload::Tiff(value) => (target, value.as_slice()),
                _ => return notify_fixture(connection, request, None),
            },
            target if target == uri_list => match payload {
                FixturePayload::File(value) => (target, value.as_slice()),
                _ => return notify_fixture(connection, request, None),
            },
            _ => return notify_fixture(connection, request, None),
        };
        let delivered = connection.change_property8(
            PropMode::REPLACE,
            request.requestor,
            property,
            type_,
            value,
        );
        notify_fixture(connection, request, delivered.is_ok().then_some(property));
    }

    fn notify_fixture(
        connection: &RustConnection,
        request: x11rb::protocol::xproto::SelectionRequestEvent,
        property: Option<Atom>,
    ) {
        connection
            .send_event(
                false,
                request.requestor,
                EventMask::NO_EVENT,
                SelectionNotifyEvent {
                    response_type: x11rb::protocol::xproto::SELECTION_NOTIFY_EVENT,
                    sequence: 0,
                    time: request.time,
                    requestor: request.requestor,
                    selection: request.selection,
                    target: request.target,
                    property: property.unwrap_or(0),
                },
            )
            .expect("fixture selection notify");
        connection.flush().expect("flush fixture notify");
    }

    fn wait_for_capture(
        clipboard: &mut X11Clipboard,
        settings: &copypaste_ipc::ConfigData,
    ) -> Option<Capture> {
        let deadline = Instant::now() + Duration::from_secs(3);
        while Instant::now() < deadline {
            if clipboard.changed() {
                if let Some(capture) = clipboard.poll_with_policy(CapturePolicy::new(settings)) {
                    return Some(capture);
                }
            }
            thread::sleep(Duration::from_millis(5));
        }
        None
    }

    struct GtkProvider {
        child: std::process::Child,
        _directory: tempfile::TempDir,
    }

    fn gtk_provider_diagnostics(path: &std::path::Path) -> String {
        use std::io::Read;
        let mut diagnostics = String::new();
        let result = std::fs::File::open(path)
            .and_then(|file| file.take(8192).read_to_string(&mut diagnostics));
        match result {
            Ok(_) => diagnostics,
            Err(error) => format!("could not read GTK provider stderr: {error}"),
        }
    }

    impl GtkProvider {
        fn start() -> Self {
            let directory = tempfile::tempdir().expect("provider directory");
            let payload = directory.path().join("payload");
            let ready = directory.path().join("ready");
            let activity = directory.path().join("activity");
            let stderr = directory.path().join("stderr");
            std::fs::write(&payload, b"fixture text").expect("provider payload");
            let helper =
                std::env::var("COPYPASTE_GTK_CLIPBOARD_PROVIDER").expect("GTK provider helper");
            eprintln!(
                "GTK_PROVIDER_SPAWN {}",
                std::time::SystemTime::now()
                    .duration_since(std::time::UNIX_EPOCH)
                    .expect("fixture wall clock")
                    .as_micros()
            );
            let child = ProcessCommand::new(helper)
                .env("COPYPASTE_GTK_PROVIDER_DIAGNOSTICS", "1")
                .args([
                    "--application-id",
                    "org.copypaste.QualificationSource",
                    "--ready-file",
                ])
                .arg(&ready)
                .args(["--activity-log"])
                .arg(&activity)
                .args(["--hold-seconds", "5", "--offer", "text/plain;charset=utf-8"])
                .arg(&payload)
                .stdout(Stdio::null())
                .stderr(Stdio::from(
                    std::fs::File::create(&stderr).expect("provider stderr"),
                ))
                .spawn()
                .expect("start GTK provider");
            let mut provider = Self {
                child,
                _directory: directory,
            };
            let deadline = Instant::now() + Duration::from_secs(2);
            while !ready.is_file() && Instant::now() < deadline {
                if let Some(status) = provider.child.try_wait().expect("provider exit status") {
                    panic!(
                        "GTK provider exited before readiness ({status}): {}",
                        gtk_provider_diagnostics(&stderr)
                    );
                }
                thread::sleep(Duration::from_millis(5));
            }
            assert!(
                ready.is_file(),
                "GTK provider did not become ready; exit status {:?}; stderr: {}",
                provider.child.try_wait().expect("provider exit status"),
                gtk_provider_diagnostics(&stderr)
            );
            provider
        }
    }

    impl Drop for GtkProvider {
        fn drop(&mut self) {
            let _ = self.child.kill();
            let _ = self.child.wait();
            eprintln!(
                "GTK provider startup diagnostics: {}",
                gtk_provider_diagnostics(&self._directory.path().join("stderr"))
            );
        }
    }

    fn wait_for_available(clipboard: &X11Clipboard) {
        assert!(
            clipboard.is_available(),
            "a new X11 adapter already knows that its display works"
        );
    }

    #[test]
    fn live_x11_fixture_captures_gtk_owner_after_initial_empty_poll() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let data_home = std::path::PathBuf::from(
            std::env::var_os("XDG_DATA_HOME").expect("fixture XDG_DATA_HOME"),
        );
        std::fs::create_dir_all(data_home.join("applications")).expect("fixture desktop dir");
        std::fs::write(
            data_home.join("applications/org.copypaste.QualificationSource.desktop"),
            "[Desktop Entry]\nType=Application\nName=CopyPaste Qualification Source\nStartupWMClass=Org.copypaste.QualificationSource\nExec=true\n",
        )
        .expect("fixture desktop entry");

        let directory = tempfile::tempdir().expect("fixture data dir");
        let settings = copypaste_ipc::ConfigData::default();
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        wait_for_available(&clipboard);
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&settings))
            .is_none());
        assert!(!clipboard.changed(), "initial empty poll was not drained");

        let _provider = GtkProvider::start();
        let capture = wait_for_capture(&mut clipboard, &settings).expect("capture later GTK owner");
        assert_eq!(capture.content, "fixture text");
        assert_eq!(
            capture.app_bundle_id.as_deref(),
            Some("org.copypaste.QualificationSource")
        );
        assert_eq!(
            capture.app_name.as_deref(),
            Some("CopyPaste Qualification Source")
        );
    }

    #[test]
    fn x11_worker_clears_availability_after_x_server_disconnect() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let owner = FixtureOwner::start(FixturePayload::Stalled);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        wait_for_available(&clipboard);
        let availability = Arc::clone(&clipboard.available);
        let transfer = thread::spawn(move || {
            let result = clipboard.read(&copypaste_ipc::ConfigData::default());
            (result, clipboard)
        });
        let request_deadline = Instant::now() + Duration::from_secs(2);
        while owner.request_count() == 0 && Instant::now() < request_deadline {
            thread::sleep(Duration::from_millis(1));
        }
        assert!(
            owner.request_count() > 0,
            "stalled transfer did not request the selection owner"
        );
        let server =
            std::env::var("COPYPASTE_X11_FIXTURE_XVFB_PID").expect("fixture Xvfb process id");
        let start = Instant::now();
        assert!(
            ProcessCommand::new("kill")
                .args(["-TERM", server.as_str()])
                .status()
                .expect("signal fixture Xvfb")
                .success(),
            "fixture Xvfb did not accept SIGTERM"
        );
        let (result, clipboard) = transfer.join().expect("transfer must not panic");
        assert!(result.is_none());
        drop(clipboard);
        assert!(
            !availability.load(Ordering::Acquire),
            "X11 adapter remained available after server disconnect during a transfer"
        );
        drop(owner);
        assert!(
            start.elapsed() < Duration::from_secs(1),
            "server disconnect waited for the selection transfer deadline"
        );
    }

    fn read_owned_target(target: Atom) -> Vec<u8> {
        let (connection, screen) = x11rb::connect(None).expect("fixture requestor X server");
        let window = connection
            .generate_id()
            .expect("fixture requestor window id");
        let root = connection.setup().roots[screen].root;
        connection
            .create_window(
                0,
                window,
                root,
                0,
                0,
                1,
                1,
                0,
                WindowClass::INPUT_OUTPUT,
                0,
                &CreateWindowAux::new(),
            )
            .expect("create fixture requestor window");
        let atoms = Atoms::intern(&connection).expect("fixture requestor atoms");
        connection
            .convert_selection(
                window,
                atoms.clipboard,
                target,
                atoms.property,
                x11rb::CURRENT_TIME,
            )
            .expect("request owned target");
        connection.flush().expect("flush owned request");
        let deadline = Instant::now() + Duration::from_secs(2);
        while Instant::now() < deadline {
            if let Some(Event::SelectionNotify(event)) =
                connection.poll_for_event().expect("fixture owned event")
            {
                assert_ne!(event.property, 0, "owned target was refused");
                return connection
                    .get_property(false, window, atoms.property, AtomEnum::ANY, 0, 4096)
                    .expect("read owned target")
                    .reply()
                    .expect("owned target reply")
                    .value;
            }
            thread::sleep(Duration::from_millis(1));
        }
        panic!("owned target did not respond before its deadline");
    }

    #[test]
    fn live_x11_fixture_stale_client_list_preserves_capture_and_privacy() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let data_home = std::path::PathBuf::from(
            std::env::var_os("XDG_DATA_HOME").expect("fixture XDG_DATA_HOME"),
        );
        std::fs::create_dir_all(data_home.join("applications")).expect("fixture desktop dir");
        std::fs::write(
            data_home.join("applications/org.example.Fixture.desktop"),
            "[Desktop Entry]\nName=Fixture Writer\nStartupWMClass=org.example.Fixture\n",
        )
        .expect("fixture desktop entry");
        let directory = tempfile::tempdir().expect("fixture data dir");
        let file = directory.path().join("fixture.bin");
        std::fs::write(&file, b"fixture file").expect("fixture file");
        let settings = copypaste_ipc::ConfigData::default();

        let (connection, screen) = x11rb::connect(None).expect("fixture attribution verifier");
        let root = connection.setup().roots[screen].root;
        let client_list = connection
            .intern_atom(false, b"_NET_CLIENT_LIST")
            .expect("fixture client list atom")
            .reply()
            .expect("fixture client list atom reply")
            .atom;
        let previous = connection
            .get_property(false, root, client_list, AtomEnum::WINDOW, 0, 256)
            .expect("read prior fixture client list")
            .reply()
            .expect("prior fixture client list reply")
            .value32()
            .map(|values| values.collect::<Vec<_>>());
        let unrelated = connection
            .generate_id()
            .expect("unrelated fixture window id");
        connection
            .create_window(
                0,
                unrelated,
                root,
                0,
                0,
                1,
                1,
                0,
                WindowClass::INPUT_OUTPUT,
                0,
                &CreateWindowAux::new(),
            )
            .expect("create unrelated fixture window");
        connection
            .change_property32(
                PropMode::REPLACE,
                root,
                client_list,
                AtomEnum::WINDOW,
                &[unrelated],
            )
            .expect("publish stale fixture client list");
        connection.flush().expect("flush stale fixture client list");
        struct RestoreClientList<'a> {
            connection: &'a RustConnection,
            root: u32,
            atom: u32,
            previous: Option<Vec<u32>>,
            unrelated: u32,
        }
        impl Drop for RestoreClientList<'_> {
            fn drop(&mut self) {
                if let Some(previous) = &self.previous {
                    let _ = self.connection.change_property32(
                        PropMode::REPLACE,
                        self.root,
                        self.atom,
                        AtomEnum::WINDOW,
                        previous,
                    );
                } else {
                    let _ = self.connection.delete_property(self.root, self.atom);
                }
                let _ = self.connection.destroy_window(self.unrelated);
                let _ = self.connection.flush();
            }
        }
        let _restore = RestoreClientList {
            connection: &connection,
            root,
            atom: client_list,
            previous,
            unrelated,
        };
        // The compositor list names another client throughout all capture and
        // privacy cases; only the bounded same-writer tree can supply identity.
        let text = FixtureOwner::start(FixturePayload::Text(b"fixture text".to_vec()));
        let pid = connection
            .intern_atom(false, b"_NET_WM_PID")
            .expect("fixture pid atom")
            .reply()
            .expect("fixture pid atom reply")
            .atom;
        assert!(
            connection
                .get_property(false, text.owner(), pid, AtomEnum::CARDINAL, 0, 1)
                .expect("read hidden owner pid")
                .reply()
                .expect("read hidden owner pid reply")
                .value32()
                .is_none_or(|mut values| values.next().is_none()),
            "fixture selection owner unexpectedly has direct metadata"
        );
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let capture = wait_for_capture(&mut clipboard, &settings).expect("capture fixture text");
        assert_eq!(capture.content, "fixture text");
        assert_eq!(
            capture.app_bundle_id.as_deref(),
            Some("org.example.Fixture")
        );
        assert_eq!(capture.app_name.as_deref(), Some("Fixture Writer"));
        drop(clipboard);
        drop(text);

        let tiff_bytes = b"fixture tiff".to_vec();
        let tiff = FixtureOwner::start(FixturePayload::Tiff(tiff_bytes.clone()));
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let capture = wait_for_capture(&mut clipboard, &settings).unwrap_or_else(|| {
            panic!(
                "capture fixture TIFF; owner handled {} selection requests",
                tiff.request_count()
            )
        });
        assert_eq!(
            capture.content_type,
            copypaste_ipc::content_type::IMAGE_TIFF
        );
        assert_eq!(
            capture.binary_content.as_deref(),
            Some(tiff_bytes.as_slice())
        );
        drop(clipboard);
        drop(tiff);

        let file_uri = url::Url::from_file_path(&file)
            .expect("fixture file URI")
            .to_string()
            .into_bytes();
        let file_owner = FixtureOwner::start(FixturePayload::File(file_uri));
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let capture = wait_for_capture(&mut clipboard, &settings).expect("capture fixture file");
        assert_eq!(capture.file_path.as_deref(), Some(file.as_path()));
        assert_eq!(
            capture.app_bundle_id.as_deref(),
            Some("org.example.Fixture")
        );
        drop(clipboard);
        drop(file_owner);

        let secret = FixtureOwner::start(FixturePayload::Secret);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&settings))
            .is_none());
        assert!(
            secret.request_count() >= 2,
            "TARGETS and secret hint were requested"
        );
        drop(clipboard);
        drop(secret);

        let excluded = FixtureOwner::start(FixturePayload::Text(b"excluded".to_vec()));
        let excluded_settings = copypaste_ipc::ConfigData {
            excluded_app_bundle_ids: vec!["org.example.Fixture".into()],
            ..Default::default()
        };
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&excluded_settings))
            .is_none());
        assert_eq!(
            excluded.request_count(),
            0,
            "excluded source was queried for payload before its policy gate"
        );

        clipboard
            .set_binary_contents(
                "fixture",
                copypaste_ipc::content_type::IMAGE_TIFF,
                b"written tiff",
                None,
                WriteOptions::default(),
            )
            .expect("write TIFF to X11");
        let (connection, _) = x11rb::connect(None).expect("fixture verification X server");
        let atoms = Atoms::intern(&connection).expect("fixture verification atoms");
        assert_eq!(
            read_owned_target(atoms.native("image/tiff").expect("TIFF atom")),
            b"written tiff"
        );
        drop(clipboard);
        drop(excluded);
    }

    #[test]
    fn live_x11_fixture_reads_a_copy_again_when_its_owner_was_busy() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let _owner = FixtureOwner::start(FixturePayload::Busy);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let capture = wait_for_capture(&mut clipboard, &copypaste_ipc::ConfigData::default());
        assert_eq!(
            capture.map(|capture| capture.content),
            Some("second read".into())
        );
    }

    #[test]
    fn live_x11_fixture_takes_the_late_answer_of_a_slow_owner() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let late = TRANSFER_TIMEOUT + Duration::from_millis(500);
        let _owner = FixtureOwner::start(FixturePayload::Late(late));
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let capture = wait_for_capture(&mut clipboard, &copypaste_ipc::ConfigData::default());
        assert_eq!(
            capture.map(|capture| capture.content),
            Some("late answer".into())
        );
    }

    #[test]
    fn live_x11_fixture_asks_again_for_a_value_its_owner_forgot() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let _owner = FixtureOwner::start(FixturePayload::Forgotten);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let capture = wait_for_capture(&mut clipboard, &copypaste_ipc::ConfigData::default());
        assert_eq!(
            capture.map(|capture| capture.content),
            Some("asked again".into())
        );
    }

    #[test]
    fn live_x11_fixture_reads_a_large_value_while_it_keeps_arriving() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let _owner = FixtureOwner::start(FixturePayload::SlowIncr);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        assert_eq!(
            clipboard.poll().map(|capture| capture.content),
            Some("12345".into())
        );
    }

    #[test]
    fn live_x11_fixture_leaves_a_stalled_copy_when_a_newer_one_replaces_it() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let _stalled = FixtureOwner::start(FixturePayload::Stalled);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let newer = thread::spawn(|| {
            thread::sleep(Duration::from_millis(300));
            FixtureOwner::start(FixturePayload::Text(b"newer".to_vec()))
        });
        let start = Instant::now();
        let capture = wait_for_capture(&mut clipboard, &copypaste_ipc::ConfigData::default());
        assert_eq!(capture.map(|capture| capture.content), Some("newer".into()));
        assert!(
            start.elapsed() < Duration::from_secs(1),
            "the replaced copy was still waited for"
        );
        drop(newer.join().expect("newer owner"));
    }

    #[test]
    fn live_x11_fixture_ends_a_stalled_read_for_a_write_or_private_mode() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let settings = copypaste_ipc::ConfigData::default();
        let private = copypaste_ipc::ConfigData {
            private_mode: true,
            ..Default::default()
        };
        let answering = FixturePayload::Late(Duration::from_millis(500));
        for (payload, pause, read_copy) in [
            (FixturePayload::Stalled, false, None),
            (FixturePayload::Stalled, true, None),
            (answering, false, Some("late answer")),
        ] {
            let owner = FixtureOwner::start(payload);
            let mut clipboard =
                X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
            let Err(read) = clipboard.start_poll(CapturePolicy::new(&settings)) else {
                panic!("the owner was not asked");
            };
            let read = thread::spawn(read);
            while owner.request_count() < 2 {
                thread::sleep(Duration::from_millis(1));
            }
            let start = Instant::now();
            if pause {
                assert!(clipboard
                    .poll_with_policy(CapturePolicy::new(&private))
                    .is_none());
            } else {
                clipboard
                    .set_contents("ours", WriteOptions::default())
                    .expect("write during the read");
            }
            let copied = read.join().expect("read").map(|capture| capture.content);
            assert_eq!(copied.as_deref(), read_copy);
            let limit = if pause {
                Duration::ZERO
            } else {
                OWN_WRITE_WAIT
            };
            assert!(
                start.elapsed() < limit + Duration::from_secs(1),
                "the stalled copy was still waited for"
            );
            assert!(!clipboard.changed(), "the ended copy is asked for again");
        }
    }

    #[test]
    fn live_x11_fixture_bounds_stalled_incr_and_oversized_transfers() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let settings = copypaste_ipc::ConfigData::default();
        // An oversized copy is kept as a file within the file limit, and
        // counted as refused below it.
        let small_files = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MIN_FILE_SIZE_BYTES,
            ..Default::default()
        };
        for (payload, settings, kept) in [
            (FixturePayload::Stalled, &settings, false),
            (FixturePayload::IncompleteIncr, &settings, false),
            (FixturePayload::Oversized, &settings, true),
            (FixturePayload::Oversized, &small_files, false),
        ] {
            let refused = matches!(payload, FixturePayload::Oversized) && !kept;
            let owner = FixtureOwner::start(payload);
            let mut clipboard =
                X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
            let start = Instant::now();
            let capture = clipboard.poll_with_policy(CapturePolicy::new(settings));
            assert_eq!(
                capture.map(|capture| capture.content_type),
                kept.then(|| copypaste_ipc::content_type::FILE.to_owned())
            );
            assert_eq!(clipboard.rejected_too_large_count(), u64::from(refused));
            assert!(
                start.elapsed() < Duration::from_secs(3),
                "bounded X11 transfer exceeded its absolute deadline"
            );
            assert!(
                owner.request_count() >= 1,
                "fixture owner saw no selection request"
            );
            drop(clipboard);
            drop(owner);
        }
    }

    #[test]
    fn live_x11_fixture_rejects_metadata_from_a_different_x_client() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        use x11rb::protocol::res::{ClientIdMask, ClientIdSpec, ConnectionExt as _};

        let data_home = std::path::PathBuf::from(
            std::env::var_os("XDG_DATA_HOME").expect("fixture XDG_DATA_HOME"),
        );
        std::fs::create_dir_all(data_home.join("applications")).expect("fixture desktop dir");
        std::fs::write(
            data_home.join("applications/org.example.Fixture.desktop"),
            "[Desktop Entry]\nName=Fixture Writer\nStartupWMClass=org.example.Fixture\n",
        )
        .expect("fixture desktop entry");

        let (owner_connection, screen) = x11rb::connect(None).expect("fixture owner X server");
        let owner = owner_connection
            .generate_id()
            .expect("fixture owner window id");
        let root = owner_connection.setup().roots[screen].root;
        owner_connection
            .create_window(
                0,
                owner,
                root,
                0,
                0,
                1,
                1,
                0,
                WindowClass::INPUT_OUTPUT,
                0,
                &CreateWindowAux::new(),
            )
            .expect("create fixture owner window");
        owner_connection.flush().expect("flush fixture owner");

        let (spoof_connection, spoof_screen) =
            x11rb::connect(None).expect("fixture spoof X server");
        let spoof = spoof_connection
            .generate_id()
            .expect("fixture spoof window id");
        let spoof_root = spoof_connection.setup().roots[spoof_screen].root;
        assert_eq!(root, spoof_root, "fixture clients use different roots");
        spoof_connection
            .create_window(
                0,
                spoof,
                spoof_root,
                0,
                0,
                1,
                1,
                0,
                WindowClass::INPUT_OUTPUT,
                0,
                &CreateWindowAux::new(),
            )
            .expect("create fixture spoof window");
        let pid = spoof_connection
            .intern_atom(false, b"_NET_WM_PID")
            .expect("fixture pid atom")
            .reply()
            .expect("fixture pid atom reply")
            .atom;
        spoof_connection
            .change_property32(
                PropMode::REPLACE,
                spoof,
                pid,
                AtomEnum::CARDINAL,
                &[std::process::id()],
            )
            .expect("fixture spoof pid");
        spoof_connection
            .change_property8(
                PropMode::REPLACE,
                spoof,
                AtomEnum::WM_CLASS,
                AtomEnum::STRING,
                b"spoof\0org.example.Fixture\0",
            )
            .expect("fixture spoof class");
        spoof_connection.flush().expect("flush fixture spoof");

        let (resolver, _) = x11rb::connect(None).expect("fixture resolver X server");
        let xres_client = |window| {
            resolver
                .res_query_client_ids(&[ClientIdSpec {
                    client: window,
                    mask: ClientIdMask::CLIENT_XID,
                }])
                .expect("XRes client request")
                .reply()
                .expect("XRes client reply")
                .ids
                .into_iter()
                .find(|identity| identity.spec.mask == ClientIdMask::CLIENT_XID)
                .map(|identity| identity.spec.client)
                .expect("XRes client XID")
        };
        assert_ne!(
            xres_client(owner),
            xres_client(spoof),
            "fixture windows unexpectedly share an X client"
        );
        assert_eq!(
            super::super::linux_attribution::resolve_owner(&resolver, owner),
            None,
            "same-PID metadata from another X client must not be attributed"
        );
    }

    #[test]
    fn live_x11_fixture_policy_dropped_manager_handoff_is_not_replayed() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        for (policy, payload, expected_requests, retained) in [
            (
                copypaste_ipc::ConfigData {
                    private_mode: true,
                    ..Default::default()
                },
                FixturePayload::Text(b"private fixture".to_vec()),
                0,
                b"private fixture".as_slice(),
            ),
            (
                copypaste_ipc::ConfigData {
                    skip_secret: true,
                    ..Default::default()
                },
                FixturePayload::Secret,
                2,
                b"ignored".as_slice(),
            ),
        ] {
            let directory = tempfile::tempdir().expect("fixture data directory");
            let mut clipboard =
                X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
            wait_for_available(&clipboard);
            let sender = Arc::clone(&clipboard.sender);
            let read_worker = |settings| {
                let (reply, result) = mpsc::channel();
                sender
                    .send(Command::Read { settings, reply })
                    .expect("worker read barrier");
                result
                    .recv_timeout(REQUEST_TIMEOUT)
                    .expect("worker read reply")
            };
            let (observer, _) = x11rb::connect(None).expect("fixture observer");
            let atoms = Atoms::intern(&observer).expect("fixture atoms");
            let wait_for_owner = |expected| {
                let deadline = Instant::now() + Duration::from_secs(2);
                while observer
                    .get_selection_owner(atoms.clipboard)
                    .unwrap()
                    .reply()
                    .unwrap()
                    .owner
                    != expected
                {
                    assert!(
                        Instant::now() < deadline,
                        "fixture ownership did not settle"
                    );
                    thread::sleep(Duration::from_millis(1));
                }
            };
            let owner = FixtureOwner::start(payload);
            wait_for_owner(owner.owner());
            assert!(read_worker(policy.clone()).is_none());
            assert_eq!(owner.request_count(), expected_requests);
            drop(owner);
            wait_for_owner(0);
            if policy.private_mode {
                // Resume must acknowledge ownership even when the earlier
                // private poll already consumed the idle change flag.
                assert!(clipboard.read(&policy).is_none());
            }
            // Cache IO can lag behind a short-lived public writer that the
            // daemon already captured. Its value must not authorize old cache.
            let intermediate =
                FixtureOwner::start(FixturePayload::Text(b"intermediate public copy".to_vec()));
            wait_for_owner(intermediate.owner());
            let Some(Copied {
                forms: formats::Forms::Assembled(copied),
                ..
            }) = read_worker(Default::default())
            else {
                panic!("the intermediate public copy was not read");
            };
            assert_eq!(copied.primary.text(), Some("intermediate public copy"));
            drop(intermediate);
            wait_for_owner(0);
            let manager =
                FixtureOwner::start_with_manager(FixturePayload::Text(retained.to_vec()), true);
            wait_for_owner(manager.owner());
            // This processes the actual X11 event rather than passing on an
            // idle flag before the manager's replacement has been observed.
            assert!(
                read_worker(Default::default()).is_none(),
                "a clipboard manager replayed a policy-dropped selection"
            );
            assert_eq!(
                manager.request_count(),
                0,
                "protected payload must not be requested"
            );
            let next = FixtureOwner::start(FixturePayload::Text(b"first public copy".to_vec()));
            let deadline = Instant::now() + Duration::from_secs(2);
            let captured = loop {
                if let Some(capture) = clipboard.poll() {
                    break capture;
                }
                assert!(Instant::now() < deadline, "first post-policy copy was lost");
                thread::sleep(Duration::from_millis(1));
            };
            assert_eq!(captured.content, "first public copy");
            assert!(next.request_count() >= 2);
        }
    }

    #[test]
    fn live_x11_fixture_stop_wakes_a_stalled_transfer_and_shutdown() {
        if std::env::var_os("COPYPASTE_X11_FIXTURE") != Some("1".into()) {
            return;
        }
        let directory = tempfile::tempdir().expect("fixture data dir");
        let owner = FixtureOwner::start(FixturePayload::Stalled);
        let mut clipboard =
            X11Clipboard::new(directory.path(), Default::default()).expect("X11 clipboard");
        let sender = Arc::clone(&clipboard.sender);
        let worker = thread::spawn(move || {
            let result = clipboard.read(&copypaste_ipc::ConfigData::default());
            (result, clipboard)
        });
        let deadline = Instant::now() + Duration::from_secs(2);
        while owner.request_count() < 2 && Instant::now() < deadline {
            thread::sleep(Duration::from_millis(1));
        }
        assert!(owner.request_count() >= 2, "stalled transfer did not start");
        let start = Instant::now();
        sender.send(Command::Stop).expect("stop clipboard worker");
        let (result, clipboard) = worker.join().expect("stalled caller shutdown");
        assert!(result.is_none());
        drop(clipboard);
        assert!(
            start.elapsed() < Duration::from_secs(1),
            "Stop did not wake the X11 transfer reactor"
        );
    }
    #[test]
    fn target_atoms_are_native_endian_and_complete() {
        assert_eq!(atoms(&1_u32.to_ne_bytes()), Some(vec![1]));
        assert_eq!(atoms(&[1, 2, 3]), None);
    }
    #[test]
    fn local_file_uri_becomes_deferred_file_capture() {
        let capture =
            file_capture(b"file:///tmp/report.pdf\n".to_vec(), Default::default()).unwrap();
        assert_eq!(capture.file_metadata.unwrap().filename, "report.pdf");
        assert!(file_capture(b"https://example.test/a".to_vec(), Default::default()).is_none());
    }
    #[test]
    fn confidential_kde_target_is_not_payload_type() {
        assert_eq!(KDE_PASSWORD_MANAGER_HINT, "x-kde-passwordManagerHint");
    }
    #[test]
    fn private_mode_and_unknown_source_exclusions_fail_before_payload_reads() {
        let mut settings = copypaste_ipc::ConfigData::default();
        assert!(Transfer::can_read_source(&settings, None));
        settings.private_mode = true;
        assert!(!Transfer::can_read_source(&settings, None));
        settings.private_mode = false;
        settings.excluded_app_bundle_ids = vec!["org.example.Writer".into()];
        assert!(!Transfer::can_read_source(&settings, None));
        assert!(!Transfer::can_read_source(
            &settings,
            Some(&super::super::linux_attribution::SourceApp {
                id: "org.example.Writer".into(),
                name: "Writer".into(),
            }),
        ));
    }
}
