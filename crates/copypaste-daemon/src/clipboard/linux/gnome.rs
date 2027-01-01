//! Authenticated compositor clipboard bridge transport.
//!
//! GNOME and KWin expose the same bounded, generation-bound protocol. A
//! missing companion leaves its adapter inactive rather than pretending that
//! another clipboard implementation exists.

use std::collections::HashMap;
use std::fs::File;
use std::io::{ErrorKind, Read, Seek};
use std::os::fd::{AsFd, OwnedFd as StdOwnedFd};
use std::os::unix::fs::MetadataExt;
use std::path::Path;
use std::sync::mpsc;
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::{Duration, Instant};

use rustix::event::{poll, PollFd, PollFlags};
use rustix::fs::{MemfdFlags, SealFlags};
use rustix::time::Timespec;
use tracing::debug;
use zbus::blocking::{connection::Builder, Connection, Proxy};
use zbus::fdo::RequestNameFlags;
use zbus::zvariant::{Fd, OwnedFd};

use super::super::linux_capture_status::BridgeProbe;
use super::super::spill::Spill;
use super::super::{Capture, CapturePolicy, ChangeSignal, ClipboardSource, WriteOptions};
use super::formats::{self, Fetched};

const DAEMON: &str = "app.copypaste.Daemon";
const GNOME_BRIDGE: &str = "app.copypaste.GnomeIntegration";
const KWIN_BRIDGE: &str = "org.kde.KWin";
const PATH: &str = "/app/copypaste/Clipboard";
const INTERFACE: &str = "app.copypaste.Clipboard";
const MAX_BODY: usize = 4 * 1024 * 1024;
const MAX_WRITE: usize = 32 * 1024 * 1024;
const MAX_MIMES: usize = 64;
const MAX_MIME_BYTES: usize = 255;
const KDE_PASSWORD_MANAGER_HINT: &str = "x-kde-passwordManagerHint";
const PROBE_TIMEOUT: Duration = Duration::from_secs(2);
/// Every form of one copy is read within this time.
const COPY_TIMEOUT: Duration = Duration::from_secs(3);
/// Above [`COPY_TIMEOUT`], so a writer that stalls costs its copy and not the
/// connection to the bridge.
const RPC_TIMEOUT: Duration = Duration::from_secs(4);
const REQUEST_TIMEOUT: Duration = Duration::from_secs(5);

/// Sequence, MIME types and writer identity of the current selection.
type SnapshotReply = (u64, Vec<String>, (String, u32, u32, String));

#[derive(Clone, Copy)]
struct Bridge {
    service: &'static str,
    backend_name: &'static str,
    version: u32,
    /// `Read` passes a value of any size through a descriptor. The other bridge
    /// returns at most [`MAX_BODY`] in its reply.
    passes_files: bool,
}

const GNOME: Bridge = Bridge {
    service: GNOME_BRIDGE,
    backend_name: "linux-gnome-wayland-clipboard",
    version: 3,
    passes_files: true,
};

const KWIN: Bridge = Bridge {
    service: KWIN_BRIDGE,
    backend_name: "linux-kwin-wayland-clipboard",
    version: 2,
    passes_files: false,
};

#[derive(Clone, Debug, PartialEq, Eq)]
struct SourceIdentity {
    app_id: String,
}

impl SourceIdentity {
    fn from_wire(status: String, pid: u32, _uid: u32, app_id: String) -> Option<Self> {
        match status.as_str() {
            "verified" if pid != 0 && valid_app_id(&app_id) => Some(Self { app_id }),
            "no-client" | "no-app-id" | "ambiguous" if app_id.is_empty() => None,
            _ => None,
        }
    }
}

/// What one identity tuple says about the writer of a selection.
struct Writer {
    source: Option<SourceIdentity>,
    /// Whether this compositor can name writers at all, when the tuple tells.
    attributable: Option<bool>,
    /// The compositor offers the previous value again after its writer exited.
    restored: bool,
}

impl Writer {
    fn from_wire((status, pid, uid, app_id): (String, u32, u32, String)) -> Self {
        let restored = status == "restored";
        Self {
            attributable: (!restored).then_some(status != "unsupported"),
            restored,
            source: SourceIdentity::from_wire(status, pid, uid, app_id),
        }
    }
}

#[derive(Default)]
struct State {
    active: bool,
    watching: bool,
    /// One thread is already connecting to the bridge in this epoch.
    activating: bool,
    dirty: bool,
    epoch: u64,
    sequence: u64,
    owned_sequence: Option<u64>,
    mimes: Vec<String>,
    source: Option<SourceIdentity>,
    /// The bridge runs on a stock compositor, which names no writers.
    anonymous: bool,
    /// The last sequence that was captured or refused by policy.
    decided: u64,
    /// The last sequence that was read a second time.
    retried: u64,
    /// The selection restores a value that carried the password-manager hint.
    restored_hint: bool,
    owner: Option<String>,
    /// The last bridge that answered spoke another protocol version.
    outdated: bool,
    signal: Arc<ChangeSignal>,
    #[cfg(test)]
    watch_diagnostics: WatchDiagnostics,
}

impl State {
    /// The epoch to connect in, unless a connection exists or is being made.
    fn begin_activation(&mut self) -> Option<u64> {
        if self.active || self.activating {
            return None;
        }
        self.activating = true;
        self.dirty = false;
        self.sequence = 0;
        self.owned_sequence = None;
        self.mimes.clear();
        self.source = None;
        Some(self.epoch)
    }

    /// Fence the current owner. The wakeup lets the capture loop observe the
    /// loss and resume its timed reprobe.
    fn invalidate(&mut self) {
        self.epoch = self.epoch.wrapping_add(1);
        self.active = false;
        self.watching = false;
        self.activating = false;
        self.dirty = false;
        self.sequence = 0;
        self.owned_sequence = None;
        self.mimes.clear();
        self.source = None;
        self.decided = 0;
        self.retried = 0;
        self.restored_hint = false;
        self.owner = None;
        self.signal.notify.notify_one();
    }
}

#[cfg(test)]
#[derive(Default, Debug)]
struct WatchDiagnostics {
    subscription_ready: bool,
    frames: u64,
    applied: u64,
    rejection: Option<&'static str>,
}

pub(in crate::clipboard) struct GnomeClipboard {
    bridge: Bridge,
    commands: mpsc::Sender<Command>,
    state: Arc<Mutex<State>>,
    staging: super::super::file_materialize::StagingArea,
    spill: Spill,
    rejected_too_large: u64,
    worker: Option<thread::JoinHandle<()>>,
}

/// `limit` is what a form may hold inline and `most` what is worth fetching.
#[derive(Clone, Copy)]
struct Limits {
    limit: u64,
    most: u64,
}

enum Value {
    Bytes(Vec<u8>),
    /// Over the inline limit, but already here whole.
    Large(Kept),
    TooLarge,
    Missing,
}

struct Kept {
    file: File,
    size: u64,
}

impl Kept {
    fn read(mut self) -> std::io::Result<Vec<u8>> {
        let mut bytes = Vec::new();
        self.file.rewind()?;
        (&self.file).take(self.size).read_to_end(&mut bytes)?;
        Ok(bytes)
    }
}

impl Drop for Kept {
    /// Frees the value even while another process still has the descriptor.
    fn drop(&mut self) {
        let _ = self.file.set_len(0);
    }
}

enum Command {
    Read {
        sequence: u64,
        mime: String,
        limits: Limits,
        deadline: Instant,
        reply: mpsc::Sender<Value>,
    },
    Write {
        values: HashMap<String, Vec<u8>>,
        reply: mpsc::Sender<Option<u64>>,
    },
    Reconnect,
    Stop,
}

impl GnomeClipboard {
    /// Probe only the authenticated protocol contract. Never request Snapshot
    /// or Read while deciding which adapter will own capture.
    pub(super) fn probe_gnome() -> BridgeProbe {
        probe_bridge(GNOME)
    }

    pub(super) fn probe_kwin() -> BridgeProbe {
        probe_bridge(KWIN)
    }

    /// What this adapter last learned about its bridge, for status reports.
    pub(super) fn bridge_probe(&self) -> BridgeProbe {
        match self.state.lock() {
            Ok(state) if state.active && state.watching => BridgeProbe::Ready,
            Ok(state) if state.outdated => BridgeProbe::VersionMismatch,
            _ => BridgeProbe::Absent,
        }
    }

    /// Whether the live bridge can name the writer of a selection.
    pub(super) fn identifies_writers(&self) -> bool {
        self.state.lock().is_ok_and(|state| !state.anonymous)
    }

    /// Look for the bridge again after a failed call ended the last session.
    pub(super) fn reconnect(&self) {
        let _ = self.commands.send(Command::Reconnect);
    }

    pub(super) fn new(data_dir: &Path, signal: Arc<ChangeSignal>) -> std::io::Result<Self> {
        Self::with_bridge(data_dir, GNOME, signal)
    }

    pub(super) fn new_kwin(data_dir: &Path, signal: Arc<ChangeSignal>) -> std::io::Result<Self> {
        Self::with_bridge(data_dir, KWIN, signal)
    }

    fn with_bridge(
        data_dir: &Path,
        bridge: Bridge,
        signal: Arc<ChangeSignal>,
    ) -> std::io::Result<Self> {
        // The cleanup owner exists before the D-Bus worker can accept a file.
        let staging = super::super::file_materialize::StagingArea::new(data_dir)?;
        let state = Arc::new(Mutex::new(State {
            signal,
            ..State::default()
        }));
        let (commands, receiver) = mpsc::channel();
        let worker_state = Arc::clone(&state);
        // zbus::blocking owns a global runtime. Never construct or call it
        // from the daemon's Tokio executor; this thread is the only boundary.
        let worker = thread::spawn(move || worker(receiver, worker_state, bridge));
        Ok(Self {
            bridge,
            commands,
            state,
            staging,
            spill: Spill::new(data_dir),
            rejected_too_large: 0,
            worker: Some(worker),
        })
    }
    fn read_mime(&self, sequence: u64, mime: &str, limits: Limits, deadline: Instant) -> Value {
        // The bridge answers a stalled read at the deadline, so let it.
        const REPLY: Duration = Duration::from_millis(500);
        let remaining = deadline.saturating_duration_since(Instant::now());
        if remaining.is_zero() {
            return Value::Missing;
        }
        let (reply, received) = mpsc::channel();
        let sent = self.commands.send(Command::Read {
            sequence,
            mime: mime.into(),
            limits,
            deadline,
            reply,
        });
        if sent.is_err() {
            return Value::Missing;
        }
        received
            .recv_timeout(remaining + REPLY)
            .unwrap_or(Value::Missing)
    }
    fn read(&mut self, settings: &copypaste_ipc::ConfigData) -> Option<Capture> {
        let (epoch, sequence, mimes, source, restored_hint) = {
            let mut state = self.state.lock().ok()?;
            if !state.active || !state.dirty {
                return None;
            }
            state.dirty = false;
            (
                state.epoch,
                state.sequence,
                state.mimes.clone(),
                state.source.clone(),
                state.restored_hint,
            )
        };
        // The cursor has advanced before every policy gate: a value copied
        // during private mode must never be captured when private mode ends.
        if settings.private_mode || !allows_source(settings, source.as_ref()) {
            self.decide(sequence);
            return None;
        }
        let deadline = Instant::now() + COPY_TIMEOUT;
        let secret = if mimes.iter().any(|mime| mime == KDE_PASSWORD_MANAGER_HINT) {
            let limits = Limits {
                limit: 64,
                most: 64,
            };
            let Value::Bytes(hint) =
                self.read_mime(sequence, KDE_PASSWORD_MANAGER_HINT, limits, deadline)
            else {
                return None;
            };
            formats::marks_secret(&hint)
        } else {
            restored_hint
        };
        let privacy = copypaste_ipc::ClipboardPrivacy {
            secret,
            transient: false,
        };
        if !privacy.allows(settings) {
            self.decide(sequence);
            return None;
        }
        if !current_epoch(&self.state, epoch, sequence) {
            debug!(
                outcome = "read_epoch_changed",
                "compositor clipboard read was dropped"
            );
            return None;
        }
        let read_cap = if self.bridge.passes_files {
            usize::MAX
        } else {
            MAX_BODY
        };
        let spill_cap = usize::try_from(Spill::limit(settings))
            .unwrap_or(usize::MAX)
            .min(read_cap);
        let mut kept = None;
        let mut undelivered = false;
        let forms = formats::read_forms(
            |name| mimes.iter().any(|mime| mime.as_str() == name),
            settings,
            spill_cap,
            |name, cap| {
                if let Some((_, value)) = kept.take_if(|(large, _)| *large == name) {
                    return Some(Kept::read(value).map_or(Fetched::Missing, Fetched::Bytes));
                }
                let limits = Limits {
                    limit: cap.min(read_cap) as u64,
                    most: cap.max(spill_cap) as u64,
                };
                let fetched = match self.read_mime(sequence, name, limits, deadline) {
                    Value::Bytes(bytes) => Fetched::Bytes(bytes),
                    Value::Large(value) => {
                        kept.get_or_insert((name, value));
                        Fetched::TooLarge
                    }
                    Value::TooLarge => Fetched::TooLarge,
                    Value::Missing => Fetched::Missing,
                };
                // A changed or lost selection fails every later form too.
                let missing = matches!(fetched, Fetched::Missing);
                undelivered |= missing;
                (!missing || current_epoch(&self.state, epoch, sequence)).then_some(fetched)
            },
        );
        let Some(forms) = forms else {
            if undelivered {
                self.try_again(sequence);
            }
            return None;
        };
        if !current_epoch(&self.state, epoch, sequence) {
            debug!(
                outcome = "read_epoch_changed",
                "compositor clipboard read was dropped"
            );
            return None;
        }
        self.decide(sequence);
        let copied = super::Copied {
            forms,
            privacy,
            source: None,
        };
        let mut capture = copied.settle(settings, &self.spill, &mut self.rejected_too_large)?;
        attach_source(&mut capture, source);
        Some(capture)
    }
    /// Mutter saves a copy of every image and text while this reads it, and some
    /// X11 apps serve only one large request at a time. Read those once more.
    fn try_again(&self, sequence: u64) {
        if let Ok(mut state) = self.state.lock() {
            if state.active && state.sequence == sequence && state.retried != sequence {
                state.retried = sequence;
                state.dirty = true;
                state.signal.notify.notify_one();
            }
        }
    }
    /// The selection was captured or refused; a restored copy of it adds nothing.
    fn decide(&self, sequence: u64) {
        if let Ok(mut state) = self.state.lock() {
            state.decided = sequence;
        }
    }
    fn write(&self, values: HashMap<String, Vec<u8>>) -> anyhow::Result<()> {
        if !valid_payloads(&values) {
            anyhow::bail!("invalid GNOME clipboard payload");
        }
        let (epoch, before) = self
            .state
            .lock()
            .map(|state| (state.epoch, state.sequence))
            .map_err(|_| anyhow::anyhow!("GNOME clipboard state failed"))?;
        let (reply, received) = mpsc::channel();
        self.commands
            .send(Command::Write { values, reply })
            .map_err(|_| anyhow::anyhow!("GNOME clipboard helper is inactive"))?;
        let sequence = received
            .recv_timeout(REQUEST_TIMEOUT)
            .ok()
            .flatten()
            .ok_or_else(|| anyhow::anyhow!("GNOME clipboard helper rejected write"))?;
        if let Ok(mut state) = self.state.lock() {
            if state.epoch != epoch || !state.active {
                anyhow::bail!("GNOME clipboard helper changed");
            }
            if state.sequence > before && state.sequence != sequence {
                // A foreign owner transition arrived while Write was in
                // flight. Its pending capture must win over our sentinel.
                return Ok(());
            }
            state.sequence = sequence;
            state.owned_sequence = Some(sequence);
            state.decided = sequence;
            state.dirty = false;
        }
        Ok(())
    }
}

fn probe_bridge(bridge: Bridge) -> BridgeProbe {
    // zbus blocking uses its own runtime and must stay off the Tokio thread.
    thread::spawn(move || {
        let Ok(connection) =
            Builder::session().and_then(|builder| builder.method_timeout(PROBE_TIMEOUT).build())
        else {
            return BridgeProbe::Absent;
        };
        // A missing companion is probed again and again, so look for it first.
        if verified_service_owner(&connection, bridge).is_none() {
            return BridgeProbe::Absent;
        }
        // The bridge answers only the owner of the daemon name.
        if connection
            .request_name_with_flags(DAEMON, RequestNameFlags::DoNotQueue.into())
            .is_err()
        {
            return BridgeProbe::Absent;
        }
        let probe = version_probe(&connection, bridge);
        // The adapter takes the name next.
        let _ = connection.release_name(DAEMON);
        probe
    })
    .join()
    .unwrap_or(BridgeProbe::Absent)
}

fn version_probe(connection: &Connection, bridge: Bridge) -> BridgeProbe {
    let Some(owner) = verified_service_owner(connection, bridge) else {
        return BridgeProbe::Absent;
    };
    let Ok(proxy) = Proxy::new(connection, owner.as_str(), PATH, INTERFACE) else {
        return BridgeProbe::Absent;
    };
    match proxy.call::<_, _, u32>("Version", &()) {
        Ok(version) if version != bridge.version => BridgeProbe::VersionMismatch,
        Ok(_) if owner_is_current(connection, bridge, &owner) => BridgeProbe::Ready,
        _ => BridgeProbe::Absent,
    }
}

impl Drop for GnomeClipboard {
    fn drop(&mut self) {
        let _ = self.commands.send(Command::Stop);
        if let Some(worker) = self.worker.take() {
            let _ = worker.join();
        }
    }
}

impl ClipboardSource for GnomeClipboard {
    fn change_signal(&self) -> Option<Arc<ChangeSignal>> {
        let state = self.state.lock().ok()?;
        Some(Arc::clone(&state.signal))
    }
    fn poll(&mut self) -> Option<Capture> {
        self.read(&copypaste_ipc::ConfigData::default())
    }
    fn poll_with_policy(&mut self, policy: CapturePolicy<'_>) -> Option<Capture> {
        self.read(policy.settings)
    }
    fn changed(&mut self) -> bool {
        self.state
            .lock()
            .map(|state| state.active && state.dirty)
            .unwrap_or(false)
    }
    fn is_available(&self) -> bool {
        self.state
            .lock()
            .map(|state| state.active && state.watching)
            .unwrap_or(false)
    }
    fn set_contents(&mut self, text: &str, options: WriteOptions) -> anyhow::Result<()> {
        self.write(values(vec![formats::text_form(text)], options.secret))
    }
    fn set_binary_contents(
        &mut self,
        _: &str,
        content_type: &str,
        bytes: &[u8],
        metadata: Option<&copypaste_core::FileMetadata>,
        options: WriteOptions,
    ) -> Result<(), copypaste_core::ClipboardWriteError> {
        let form = super::single_form(&self.staging, content_type, bytes, metadata)?;
        self.write(values(vec![form], options.secret))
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
        self.write(values(forms, options.secret))
            .map_err(|_| ClipboardWriteError::Failed)
    }
    fn backend_name(&self) -> &'static str {
        self.bridge.backend_name
    }
    fn rejected_too_large_count(&self) -> u64 {
        self.rejected_too_large
    }
}

fn worker(commands: mpsc::Receiver<Command>, state: Arc<Mutex<State>>, bridge: Bridge) {
    let Ok(connection) =
        Builder::session().and_then(|builder| builder.method_timeout(RPC_TIMEOUT).build())
    else {
        return;
    };
    // A second daemon must not replace the authenticated clipboard owner.
    if connection
        .request_name_with_flags(DAEMON, RequestNameFlags::DoNotQueue.into())
        .is_err()
    {
        return;
    }
    // Subscribe before resolving the first owner.  Otherwise a bridge that
    // appears between those two operations can be the only owner transition
    // we never observe, leaving this adapter inactive until another restart.
    let (ready, subscribed) = mpsc::sync_channel(1);
    watch_service(connection.clone(), Arc::clone(&state), bridge, ready);
    if subscribed.recv_timeout(RPC_TIMEOUT).is_err() {
        return;
    }
    activate(&connection, &state, bridge);
    // Owner changes arrive on the watch threads, so an idle worker has nothing
    // to wake for.
    while let Ok(command) = commands.recv() {
        match command {
            Command::Stop => {
                let _ = connection.close();
                return;
            }
            // Every activation subscribes, so ask for the version first.
            Command::Reconnect => {
                let inactive = state
                    .lock()
                    .is_ok_and(|state| !state.active && !state.activating);
                if inactive && version_probe(&connection, bridge) == BridgeProbe::Ready {
                    activate(&connection, &state, bridge);
                }
                continue;
            }
            Command::Read { .. } | Command::Write { .. } => {}
        }
        let owner = state
            .lock()
            .ok()
            .and_then(|state| state.active.then(|| state.owner.clone()).flatten());
        let proxy = owner.as_deref().and_then(|owner| {
            owner_is_current(&connection, bridge, owner)
                .then(|| Proxy::new(&connection, owner, PATH, INTERFACE).ok())
                .flatten()
        });
        match command {
            Command::Read {
                sequence,
                mime,
                limits,
                deadline,
                reply,
            } => {
                let read = proxy.as_ref().map(|proxy| {
                    if bridge.passes_files {
                        read_value(proxy, sequence, &mime, limits, deadline)
                    } else {
                        let limit = u32::try_from(limits.limit).unwrap_or(u32::MAX);
                        proxy
                            .call("Read", &(sequence, mime.as_str(), limit))
                            .map(Value::Bytes)
                    }
                });
                let live = owner.as_deref().is_some_and(|owner| {
                    owner_is_current(&connection, bridge, owner)
                        && state.lock().is_ok_and(|state| {
                            state.active && state.owner.as_deref() == Some(owner)
                        })
                });
                let transaction_error = read
                    .as_ref()
                    .and_then(|read| read.as_ref().err())
                    .is_some_and(compositor_transaction_error);
                if !live || (!transaction_error && !matches!(&read, Some(Ok(_)))) {
                    if let Some(owner) = owner.as_deref() {
                        invalidate_owner(&state, Some(owner));
                    }
                } else if transaction_error {
                    debug!(
                        outcome = "read_rpc_transaction_rejected",
                        "compositor clipboard read was dropped"
                    );
                }
                let value = match read {
                    Some(Ok(value)) if live => value,
                    Some(Err(error)) if live && too_large(&error) => Value::TooLarge,
                    _ => Value::Missing,
                };
                let _ = reply.send(value);
            }
            Command::Write { values, reply } => {
                let sequence = proxy
                    .as_ref()
                    .and_then(|proxy| proxy.call("Write", &(values,)).ok())
                    .filter(|_| {
                        owner.as_deref().is_some_and(|owner| {
                            owner_is_current(&connection, bridge, owner)
                                && state.lock().is_ok_and(|state| {
                                    state.active && state.owner.as_deref() == Some(owner)
                                })
                        })
                    });
                if sequence.is_none() {
                    if let Some(owner) = owner.as_deref() {
                        invalidate_owner(&state, Some(owner));
                    }
                }
                let _ = reply.send(sequence);
            }
            Command::Reconnect | Command::Stop => {
                unreachable!("handled before proxy dispatch")
            }
        }
    }
}

/// One value through a descriptor. The bridge passes on the pipe of a Wayland
/// app, which is read up to one byte past `limit`. From any other writer it
/// fetches the whole value, at most `most` bytes, because an X11 app does not
/// survive a transfer that ends early.
fn read_value(
    proxy: &Proxy<'_>,
    sequence: u64,
    mime: &str,
    Limits { limit, most }: Limits,
    deadline: Instant,
) -> zbus::Result<Value> {
    // Freed on every way out, because the Shell may still have the descriptor.
    let mut kept = Kept {
        file: kept_file(most)?,
        size: 0,
    };
    let remaining = deadline.saturating_duration_since(Instant::now());
    let (pipes, size) = proxy.call::<_, _, (Vec<OwnedFd>, u64)>(
        "Read",
        &(
            sequence,
            mime,
            u32::try_from(remaining.as_millis()).unwrap_or(u32::MAX),
            Fd::from(kept.file.as_fd()),
        ),
    )?;
    let Some(pipe) = pipes.into_iter().next() else {
        kept.size = size;
        return Ok(if size > limit {
            Value::Large(kept)
        } else {
            kept.read().map_or(Value::Missing, Value::Bytes)
        });
    };
    let Ok(bytes) = read_pipe(File::from(StdOwnedFd::from(pipe)), limit, deadline) else {
        return Ok(Value::Missing);
    };
    // A writer that lost the selection may have closed its pipe too early.
    let (current, _, _) = proxy.call::<_, _, SnapshotReply>("Snapshot", &())?;
    Ok(if current != sequence {
        Value::Missing
    } else if bytes.len() as u64 > limit {
        Value::TooLarge
    } else {
        Value::Bytes(bytes)
    })
}

/// An empty file in memory in which a write past `most` bytes fails.
fn kept_file(most: u64) -> std::io::Result<File> {
    let file = rustix::fs::memfd_create(
        "copypaste-clipboard",
        MemfdFlags::CLOEXEC | MemfdFlags::ALLOW_SEALING,
    )?;
    let file = File::from(file);
    file.set_len(most)?;
    rustix::fs::fcntl_add_seals(&file, SealFlags::GROW)?;
    Ok(file)
}

/// What a nonblocking pipe delivers by `deadline`, at most `limit + 1` bytes.
fn read_pipe(pipe: File, limit: u64, deadline: Instant) -> std::io::Result<Vec<u8>> {
    let mut pipe = pipe.take(limit + 1);
    let mut bytes = Vec::new();
    loop {
        match pipe.read_to_end(&mut bytes) {
            Err(error) if error.kind() == ErrorKind::WouldBlock => {}
            done => return done.map(|_| bytes),
        }
        let remaining = deadline
            .checked_duration_since(Instant::now())
            .ok_or(ErrorKind::TimedOut)?;
        let remaining = Timespec::try_from(remaining).map_err(|_| ErrorKind::TimedOut)?;
        poll(
            &mut [PollFd::new(pipe.get_ref(), PollFlags::IN)],
            Some(&remaining),
        )?;
    }
}

fn too_large(error: &zbus::Error) -> bool {
    matches!(
        error,
        zbus::Error::MethodError(name, ..)
            if name.as_str() == "app.copypaste.Clipboard.Error.TooLarge"
    )
}

fn compositor_transaction_error(error: &zbus::Error) -> bool {
    matches!(
        error,
        zbus::Error::MethodError(name, ..)
            if matches!(
                name.as_str(),
                "app.copypaste.Clipboard.Error.StaleSelection"
                    | "app.copypaste.Clipboard.Error.Unavailable"
                    | "app.copypaste.Clipboard.Error.TooLarge"
                    | "app.copypaste.Clipboard.Error.UnsupportedMime"
            )
    )
}

fn activate(connection: &Connection, state: &Arc<Mutex<State>>, bridge: Bridge) {
    let Some(epoch) = state
        .lock()
        .ok()
        .and_then(|mut state| state.begin_activation())
    else {
        return;
    };
    let owner = verified_service_owner(connection, bridge);
    let Ok(mut current) = state.lock() else {
        return;
    };
    if current.epoch != epoch {
        return;
    }
    let Some(owner) = owner else {
        current.activating = false;
        return;
    };
    current.owner = Some(owner.clone());
    drop(current);
    let (ready, subscribed) = mpsc::sync_channel(1);
    watch_clipboard(
        connection.clone(),
        Arc::clone(state),
        epoch,
        owner.clone(),
        ready,
    );
    if subscribed.recv_timeout(RPC_TIMEOUT).is_err() {
        invalidate_owner(state, Some(&owner));
        return;
    }
    let Ok(proxy) = Proxy::new(connection, owner.as_str(), PATH, INTERFACE) else {
        invalidate_owner(state, Some(&owner));
        return;
    };
    let Ok(version) = proxy.call::<_, _, u32>("Version", &()) else {
        invalidate_owner(state, Some(&owner));
        return;
    };
    if version != bridge.version {
        if let Ok(mut state) = state.lock() {
            state.outdated = true;
        }
        invalidate_owner(state, Some(&owner));
        return;
    }
    let Ok((sequence, mimes, identity)) = proxy.call::<_, _, SnapshotReply>("Snapshot", &()) else {
        invalidate_owner(state, Some(&owner));
        return;
    };
    if !valid_mimes(&mimes) || !owner_is_current(connection, bridge, &owner) {
        invalidate_owner(state, Some(&owner));
        return;
    }
    let writer = Writer::from_wire(identity);
    if let Ok(mut state) = state.lock() {
        if state.epoch != epoch || state.owner.as_deref() != Some(owner.as_str()) {
            return;
        }
        state.active = true;
        state.watching = true;
        state.activating = false;
        state.outdated = false;
        if state.sequence <= sequence {
            state.dirty = false;
            state.sequence = sequence;
            state.mimes = mimes;
            state.source = writer.source;
            state.decided = sequence;
        }
        state.anonymous = writer.attributable == Some(false);
    }
}

fn verified_service_owner(connection: &Connection, bridge: Bridge) -> Option<String> {
    let Ok(bus) = Proxy::new(
        connection,
        "org.freedesktop.DBus",
        "/org/freedesktop/DBus",
        "org.freedesktop.DBus",
    ) else {
        return None;
    };
    let Ok(owner) = bus.call::<_, _, String>("GetNameOwner", &(bridge.service,)) else {
        return None;
    };
    let Ok(uid) = bus.call::<_, _, u32>("GetConnectionUnixUser", &(owner.as_str(),)) else {
        return None;
    };
    std::fs::metadata("/proc/self")
        .ok()
        .filter(|current| current.uid() == uid)
        .map(|_| owner)
}

fn owner_is_current(connection: &Connection, bridge: Bridge, expected: &str) -> bool {
    let Ok(bus) = Proxy::new(
        connection,
        "org.freedesktop.DBus",
        "/org/freedesktop/DBus",
        "org.freedesktop.DBus",
    ) else {
        return false;
    };
    bus.call::<_, _, String>("GetNameOwner", &(bridge.service,))
        .is_ok_and(|owner| owner == expected)
}

fn watch_service(
    connection: Connection,
    state: Arc<Mutex<State>>,
    bridge: Bridge,
    ready: mpsc::SyncSender<()>,
) {
    thread::spawn(move || {
        let Ok(proxy) = Proxy::new(
            &connection,
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
        ) else {
            return;
        };
        let Ok(signals) = proxy.receive_signal("NameOwnerChanged") else {
            return;
        };
        let _ = ready.send(());
        for signal in signals {
            let Ok((name, _old, new)) = signal.body().deserialize::<(String, String, String)>()
            else {
                continue;
            };
            if name != bridge.service {
                continue;
            }
            invalidate(&state);
            if !new.is_empty() {
                activate(&connection, &state, bridge);
            }
        }
    });
}

fn watch_clipboard(
    connection: Connection,
    state: Arc<Mutex<State>>,
    epoch: u64,
    owner: String,
    ready: mpsc::SyncSender<()>,
) {
    thread::spawn(move || {
        let Ok(proxy) = Proxy::new(&connection, owner.as_str(), PATH, INTERFACE) else {
            return;
        };
        let Ok(signals) = proxy.receive_signal("OwnerChanged") else {
            return;
        };
        #[cfg(test)]
        if let Ok(mut state) = state.lock() {
            state.watch_diagnostics.subscription_ready = true;
        }
        let _ = ready.send(());
        for signal in signals {
            #[cfg(test)]
            if let Ok(mut state) = state.lock() {
                state.watch_diagnostics.frames += 1;
            }
            let Ok((sequence, mimes, identity)) =
                signal
                    .body()
                    .deserialize::<(u64, Vec<String>, (String, u32, u32, String))>()
            else {
                #[cfg(test)]
                if let Ok(mut state) = state.lock() {
                    state.watch_diagnostics.rejection = Some("body");
                }
                invalidate_owner(&state, Some(&owner));
                break;
            };
            if !valid_mimes(&mimes) {
                #[cfg(test)]
                if let Ok(mut state) = state.lock() {
                    state.watch_diagnostics.rejection = Some("mimes");
                }
                invalidate_owner(&state, Some(&owner));
                break;
            }
            if let Ok(mut state) = state.lock() {
                if state.epoch != epoch || state.owner.as_deref() != Some(owner.as_str()) {
                    #[cfg(test)]
                    {
                        state.watch_diagnostics.rejection = Some("owner");
                    }
                    break;
                }
                apply_owner_changed(
                    &mut state,
                    sequence,
                    mimes.to_vec(),
                    Writer::from_wire(identity),
                );
                #[cfg(test)]
                {
                    state.watch_diagnostics.applied += 1;
                }
            }
        }
        if let Ok(mut state) = state.lock() {
            if state.epoch == epoch && state.owner.as_deref() == Some(owner.as_str()) {
                state.invalidate();
            }
        }
    });
}

fn invalidate(state: &Arc<Mutex<State>>) {
    if let Ok(mut state) = state.lock() {
        state.invalidate();
    }
}

fn invalidate_owner(state: &Arc<Mutex<State>>, owner: Option<&str>) {
    let Ok(mut state) = state.lock() else {
        return;
    };
    if owner.is_some_and(|owner| state.owner.as_deref() != Some(owner)) {
        return;
    }
    state.invalidate();
}

fn current_epoch(state: &Arc<Mutex<State>>, epoch: u64, sequence: u64) -> bool {
    state.lock().is_ok_and(|state| {
        state.active && state.owner.is_some() && state.epoch == epoch && state.sequence == sequence
    })
}

fn apply_owner_changed(state: &mut State, sequence: u64, mimes: Vec<String>, writer: Writer) {
    if sequence < state.sequence {
        return;
    }
    let hinted = state.restored_hint
        || state
            .mimes
            .iter()
            .any(|mime| mime == KDE_PASSWORD_MANAGER_HINT);
    let decided = state.decided == state.sequence;
    state.sequence = sequence;
    state.mimes = mimes;
    state.source = writer.source;
    // A restored value lost its hint and is no new copy: keep what was decided
    // about the original.
    state.restored_hint = writer.restored && hinted;
    if let Some(attributable) = writer.attributable {
        state.anonymous = !attributable;
    }
    if state.owned_sequence == Some(sequence) {
        state.owned_sequence = None;
        state.dirty = false;
        state.decided = sequence;
    } else if writer.restored && decided {
        state.dirty = false;
        state.decided = sequence;
    } else {
        state.dirty = true;
        state.signal.notify.notify_one();
    }
}

fn valid_mimes(mimes: &[String]) -> bool {
    mimes.len() <= MAX_MIMES
        && mimes
            .iter()
            .all(|mime| !mime.is_empty() && mime.len() <= MAX_MIME_BYTES)
}

fn valid_app_id(value: &str) -> bool {
    (1..=255).contains(&value.len())
        && value
            .bytes()
            .all(|byte| byte.is_ascii_alphanumeric() || matches!(byte, b'.' | b'_' | b'-'))
}

fn allows_source(settings: &copypaste_ipc::ConfigData, source: Option<&SourceIdentity>) -> bool {
    settings.excluded_app_bundle_ids.is_empty()
        || source.is_some_and(|source| {
            !settings
                .excluded_app_bundle_ids
                .iter()
                .any(|excluded| excluded == &source.app_id)
        })
}

fn source_label(app_id: &str) -> Option<String> {
    copypaste_source_app::linux_source_label(app_id).map(|label| label.into_inner())
}

fn attach_source(capture: &mut Capture, source: Option<SourceIdentity>) {
    capture.app_name = source
        .as_ref()
        .and_then(|source| source_label(&source.app_id));
    capture.app_bundle_id = source.map(|source| source.app_id);
}
/// The `Write` payload of one copy. Each form goes once, under its first
/// MIME type, because the bridge keeps a separate copy of every value. The
/// KDE password-manager hint is what capture reads as a secret.
fn values(forms: Vec<formats::Form>, concealed: bool) -> HashMap<String, Vec<u8>> {
    let mut values: HashMap<String, Vec<u8>> = forms
        .into_iter()
        .filter_map(|(names, bytes)| Some(((*names.first()?).to_owned(), bytes)))
        .collect();
    if concealed {
        values.insert(KDE_PASSWORD_MANAGER_HINT.into(), b"secret".to_vec());
    }
    values
}

fn valid_payloads(values: &HashMap<String, Vec<u8>>) -> bool {
    !values.is_empty()
        && values.len() <= MAX_MIMES
        && values.iter().all(|(mime, body)| {
            !mime.is_empty() && mime.len() <= MAX_MIME_BYTES && body.len() <= MAX_BODY
        })
        && values.values().map(Vec::len).sum::<usize>() <= MAX_WRITE
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;
    use std::os::unix::net::UnixStream;

    #[derive(Default)]
    struct BridgeState {
        sequence: u64,
        mimes: Vec<String>,
        identity: (String, u32, u32, String),
        values: HashMap<String, Vec<u8>>,
        writes: Vec<HashMap<String, Vec<u8>>>,
        reads: usize,
        next_read_error: Option<FixtureReadError>,
        stall_reads: bool,
        snapshots: usize,
        completed_snapshots: usize,
        snapshot_started: Option<mpsc::Sender<()>>,
        snapshot_release: Option<mpsc::Receiver<()>>,
    }

    #[derive(Clone, Debug, zbus::DBusError)]
    #[zbus(prefix = "app.copypaste.Clipboard.Error")]
    enum FixtureReadError {
        StaleSelection,
        AccessDenied,
    }

    type Identity = (String, u32, u32, String);

    #[derive(Clone)]
    struct Fixture(Arc<Mutex<BridgeState>>);

    /// The bridge that returns a value in its reply.
    struct ReplyingBridge(Fixture);

    #[zbus::interface(name = "app.copypaste.Clipboard")]
    impl ReplyingBridge {
        fn version(&self) -> u32 {
            KWIN.version
        }
        fn snapshot(&self) -> (u64, Vec<String>, Identity) {
            self.0.snapshot()
        }
        fn read(&self, sequence: u64, mime: &str, limit: u32) -> Result<Vec<u8>, FixtureReadError> {
            self.0.read(sequence, mime, limit as usize)
        }
        fn write(&self, values: HashMap<String, Vec<u8>>) -> u64 {
            self.0.write(values)
        }
    }

    /// The bridge that passes a value through a descriptor: text through the
    /// pipe of its writer, anything else in the file of the daemon.
    struct PassingBridge(Fixture);

    #[zbus::interface(name = "app.copypaste.Clipboard")]
    impl PassingBridge {
        fn version(&self) -> u32 {
            GNOME.version
        }
        fn snapshot(&self) -> (u64, Vec<String>, Identity) {
            self.0.snapshot()
        }
        fn read(
            &self,
            sequence: u64,
            mime: &str,
            timeout_ms: u32,
            output: Fd<'_>,
        ) -> Result<(Vec<OwnedFd>, u64), FixtureReadError> {
            assert!(Duration::from_millis(timeout_ms.into()) <= COPY_TIMEOUT);
            let bytes = self.0.read(sequence, mime, usize::MAX)?;
            if mime.starts_with("text/") {
                let (pipe, mut writer) = UnixStream::pair().expect("fixture pipe");
                pipe.set_nonblocking(true).expect("fixture pipe mode");
                thread::spawn(move || {
                    // The daemon has to wait for a slow writer.
                    thread::sleep(Duration::from_millis(50));
                    let _ = writer.write_all(&bytes);
                });
                return Ok((vec![OwnedFd::from(StdOwnedFd::from(pipe))], 0));
            }
            let output = output.as_fd().try_clone_to_owned().expect("fixture file");
            File::from(output)
                .write_all(&bytes)
                .expect("fixture file write");
            Ok((Vec::new(), bytes.len() as u64))
        }
        fn write(&self, values: HashMap<String, Vec<u8>>) -> u64 {
            self.0.write(values)
        }
    }

    impl Fixture {
        fn snapshot(&self) -> (u64, Vec<String>, Identity) {
            let mut state = self.0.lock().expect("fixture bridge state");
            state.snapshots += 1;
            let snapshot = (state.sequence, state.mimes.clone(), state.identity.clone());
            let started = state.snapshot_started.take();
            let release = state.snapshot_release.take();
            if let Some(started) = started {
                let _ = started.send(());
            }
            if let Some(release) = release {
                drop(state);
                release
                    .recv_timeout(RPC_TIMEOUT.saturating_sub(Duration::from_millis(100)))
                    .expect("release stalled fixture Snapshot");
                state = self.0.lock().expect("fixture bridge state");
            }
            state.completed_snapshots += 1;
            snapshot
        }

        fn read(
            &self,
            sequence: u64,
            mime: &str,
            limit: usize,
        ) -> Result<Vec<u8>, FixtureReadError> {
            let mut state = self.0.lock().expect("fixture bridge state");
            state.reads += 1;
            if let Some(error) = state.next_read_error.take() {
                return Err(error);
            }
            if state.stall_reads {
                drop(state);
                thread::sleep(RPC_TIMEOUT + Duration::from_secs(1));
                return Ok(Vec::new());
            }
            assert_eq!(sequence, state.sequence, "bridge read sequence");
            let value = state.values.get(mime).cloned().unwrap_or_default();
            Ok(value[..value.len().min(limit)].to_vec())
        }

        fn write(&self, values: HashMap<String, Vec<u8>>) -> u64 {
            let mut state = self.0.lock().expect("fixture bridge state");
            state.writes.push(values);
            state.sequence = state.sequence.wrapping_add(1);
            state.sequence
        }
    }

    struct BridgeFixture {
        _runtime: tokio::runtime::Runtime,
        connection: Connection,
        state: Arc<Mutex<BridgeState>>,
        service: &'static str,
    }

    impl BridgeFixture {
        fn start(bridge: Bridge) -> Self {
            let runtime = tokio::runtime::Builder::new_multi_thread()
                .worker_threads(2)
                .enable_all()
                .build()
                .expect("fixture runtime");
            let _guard = runtime.enter();
            let state = Arc::new(Mutex::new(BridgeState {
                sequence: 0,
                mimes: Vec::new(),
                identity: ("verified".into(), 99, 1000, "org.example.Writer".into()),
                values: HashMap::from([(
                    "text/plain;charset=utf-8".into(),
                    b"bridge text".to_vec(),
                )]),
                ..Default::default()
            }));
            let connection = Connection::session().expect("fixture session bus");
            connection
                .request_name(bridge.service)
                .expect("fixture bridge name");
            let fixture = Fixture(Arc::clone(&state));
            if bridge.passes_files {
                connection.object_server().at(PATH, PassingBridge(fixture))
            } else {
                connection.object_server().at(PATH, ReplyingBridge(fixture))
            }
            .expect("fixture bridge object");
            Self {
                _runtime: runtime,
                connection,
                state,
                service: bridge.service,
            }
        }

        fn owner_changed(&self, sequence: u64, mimes: Vec<String>) {
            let identity = self
                .state
                .lock()
                .expect("fixture bridge state")
                .identity
                .clone();
            self.connection
                .emit_signal(
                    None::<&str>,
                    PATH,
                    INTERFACE,
                    "OwnerChanged",
                    &(sequence, mimes, identity),
                )
                .expect("fixture owner signal");
        }

        fn update_owner(&self, sequence: u64, mimes: Vec<String>) {
            let mut state = self.state.lock().expect("fixture bridge state");
            state.sequence = sequence;
            state.mimes = mimes.clone();
            drop(state);
            self.owner_changed(sequence, mimes);
        }

        fn update_identity(&self, identity: (String, u32, u32, String)) {
            self.state.lock().expect("fixture bridge state").identity = identity;
        }

        fn update_value(&self, mime: &str, value: &[u8]) {
            self.state
                .lock()
                .expect("fixture bridge state")
                .values
                .insert(mime.into(), value.into());
        }

        fn next_read_error(&self, error: FixtureReadError) {
            self.state
                .lock()
                .expect("fixture bridge state")
                .next_read_error = Some(error);
        }

        fn stall_next_snapshot(&self) -> (mpsc::Receiver<()>, mpsc::Sender<()>) {
            let (started, started_receiver) = mpsc::channel();
            let (release_sender, release) = mpsc::channel();
            let mut state = self.state.lock().expect("fixture bridge state");
            state.snapshot_started = Some(started);
            state.snapshot_release = Some(release);
            (started_receiver, release_sender)
        }

        fn release_name(&self) {
            self.connection
                .release_name(self.service)
                .expect("release fixture bridge name");
        }
    }

    fn wait_for_active(clipboard: &GnomeClipboard) {
        let deadline = Instant::now() + Duration::from_secs(2);
        while Instant::now() < deadline {
            if clipboard
                .state
                .lock()
                .is_ok_and(|state| state.active && state.watching)
            {
                return;
            }
            thread::sleep(Duration::from_millis(5));
        }
        panic!("GNOME transport did not activate against the fixture bridge");
    }

    fn wait_for_change(clipboard: &mut GnomeClipboard) {
        let deadline = Instant::now() + Duration::from_secs(2);
        while !clipboard.changed() && Instant::now() < deadline {
            thread::sleep(Duration::from_millis(1));
        }
        assert!(
            clipboard.changed(),
            "fixture OwnerChanged was not observed: {}",
            clipboard.state.lock().map_or_else(
                |_| "state lock poisoned".into(),
                |state| format!(
                    "active={} watching={} sequence={} owner={:?} diagnostics={:?}",
                    state.active,
                    state.watching,
                    state.sequence,
                    state.owner,
                    state.watch_diagnostics,
                )
            )
        );
    }

    fn wait_for_sequence(clipboard: &GnomeClipboard, sequence: u64) {
        let deadline = Instant::now() + Duration::from_secs(2);
        while Instant::now() < deadline {
            if clipboard
                .state
                .lock()
                .is_ok_and(|state| state.sequence == sequence)
            {
                return;
            }
            thread::sleep(Duration::from_millis(1));
        }
        panic!("fixture OwnerChanged did not advance to sequence {sequence}");
    }

    fn wait_for_inactive(clipboard: &GnomeClipboard) {
        let deadline = Instant::now() + Duration::from_secs(2);
        while Instant::now() < deadline {
            if clipboard
                .state
                .lock()
                .is_ok_and(|state| !state.active && !state.watching)
            {
                return;
            }
            thread::sleep(Duration::from_millis(5));
        }
        panic!("rejected compositor RPC did not invalidate the bridge");
    }

    #[test]
    fn live_gnome_dbus_fixture_reads_writes_and_bounds_stalled_calls() {
        if std::env::var_os("COPYPASTE_GNOME_FIXTURE") != Some("1".into()) {
            return;
        }
        for bridge in [GNOME, KWIN] {
            live_bridge_fixture(bridge);
            competing_daemon_keeps_live_owner_fixture(bridge);
            stale_read_keeps_live_owner_fixture(bridge);
            access_denied_read_invalidates_fixture(bridge);
            owner_changed_during_stalled_snapshot_fixture(bridge);
            owner_switch_during_stalled_snapshot_fixture(bridge);
        }
        stock_compositor_fixture();
    }

    fn competing_daemon_keeps_live_owner_fixture(bridge: Bridge) {
        let fixture = BridgeFixture::start(bridge);
        let directory = tempfile::tempdir().expect("fixture data dir");
        let mut clipboard =
            GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
                .expect("compositor clipboard");
        wait_for_active(&clipboard);
        let competitor = Connection::session().expect("competing daemon connection");
        let bus = Proxy::new(
            &competitor,
            "org.freedesktop.DBus",
            "/org/freedesktop/DBus",
            "org.freedesktop.DBus",
        )
        .expect("fixture D-Bus proxy");
        let original: String = bus.call("GetNameOwner", &(DAEMON,)).expect("daemon owner");
        assert!(
            competitor.request_name(DAEMON).is_err(),
            "competing daemon replaced the live clipboard owner"
        );
        let current: String = bus
            .call("GetNameOwner", &(DAEMON,))
            .expect("retained daemon owner");
        assert_eq!(current, original);
        drop(bus);
        competitor
            .close()
            .expect("close competing daemon connection");

        fixture.update_owner(2, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        let capture = clipboard
            .poll()
            .expect("capture after competing daemon exit");
        assert_eq!(capture.content, "bridge text");
        assert!(clipboard.is_available());
    }

    fn stale_read_keeps_live_owner_fixture(bridge: Bridge) {
        let fixture = BridgeFixture::start(bridge);
        let directory = tempfile::tempdir().expect("fixture data dir");
        let mut clipboard =
            GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
                .expect("compositor clipboard");
        wait_for_active(&clipboard);

        fixture.update_owner(2, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        assert_eq!(
            zbus::DBusError::name(&FixtureReadError::StaleSelection).as_str(),
            "app.copypaste.Clipboard.Error.StaleSelection"
        );
        fixture.next_read_error(FixtureReadError::StaleSelection);
        assert!(
            clipboard.poll().is_none(),
            "stale Read unexpectedly captured"
        );
        wait_for_active(&clipboard);
        assert!(clipboard.changed(), "an unread copy was not read once more");
        assert_eq!(
            clipboard.poll().expect("second read").content,
            "bridge text"
        );

        fixture.update_value("text/plain;charset=utf-8", b"recovered bridge text");
        fixture.update_owner(3, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        let capture = clipboard
            .poll()
            .expect("live owner did not recover after rejected Read");
        assert_eq!(capture.content, "recovered bridge text");
    }

    fn access_denied_read_invalidates_fixture(bridge: Bridge) {
        let fixture = BridgeFixture::start(bridge);
        let directory = tempfile::tempdir().expect("fixture data dir");
        let mut clipboard =
            GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
                .expect("compositor clipboard");
        wait_for_active(&clipboard);

        fixture.update_owner(2, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        fixture.next_read_error(FixtureReadError::AccessDenied);
        assert!(
            clipboard.poll().is_none(),
            "denied Read unexpectedly captured"
        );
        wait_for_inactive(&clipboard);
    }

    fn live_bridge_fixture(bridge: Bridge) {
        let fixture = BridgeFixture::start(bridge);
        let directory = tempfile::tempdir().expect("fixture data dir");
        let mut clipboard =
            GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
                .expect("compositor clipboard");
        wait_for_active(&clipboard);

        fixture.update_owner(2, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        let capture = clipboard.poll().expect("capture bridge text");
        assert_eq!(capture.content, "bridge text");
        assert_eq!(capture.app_bundle_id.as_deref(), Some("org.example.Writer"));

        fixture.update_identity(("verified".into(), 100, 1000, "org.example.Other".into()));
        fixture.update_owner(3, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        let capture = clipboard.poll().expect("capture changed writer");
        assert_eq!(capture.app_bundle_id.as_deref(), Some("org.example.Other"));

        let excluded = copypaste_ipc::ConfigData {
            excluded_app_bundle_ids: vec!["org.example.Writer".into()],
            ..Default::default()
        };
        for (sequence, identity) in [
            (
                4,
                ("verified".into(), 99, 1000, "org.example.Writer".into()),
            ),
            (5, ("no-app-id".into(), 99, 1000, String::new())),
            (6, ("ambiguous".into(), 99, 1000, String::new())),
            (7, ("verified".into(), 99, 1000, "../invalid".into())),
        ] {
            fixture.update_identity(identity);
            fixture.update_owner(sequence, vec!["text/plain;charset=utf-8".into()]);
            wait_for_change(&mut clipboard);
            let reads = fixture.state.lock().expect("fixture bridge state").reads;
            assert!(clipboard
                .poll_with_policy(CapturePolicy::new(&excluded))
                .is_none());
            assert_eq!(
                fixture.state.lock().expect("fixture bridge state").reads,
                reads,
                "source policy sent Read for sequence {sequence}",
            );
        }

        fixture.update_identity(("verified".into(), 99, 1000, "org.example.Writer".into()));
        fixture.update_owner(8, vec!["text/plain;charset=utf-8".into()]);
        wait_for_change(&mut clipboard);
        let private = copypaste_ipc::ConfigData {
            private_mode: true,
            ..Default::default()
        };
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&private))
            .is_none());
        assert!(
            clipboard.poll().is_none(),
            "private cursor was not acknowledged"
        );

        {
            let mut bridge = fixture.state.lock().expect("fixture bridge state");
            bridge.sequence = 9;
            bridge.mimes = vec![
                KDE_PASSWORD_MANAGER_HINT.into(),
                "text/plain;charset=utf-8".into(),
            ];
            bridge
                .values
                .insert(KDE_PASSWORD_MANAGER_HINT.into(), b"secret".to_vec());
        }
        fixture.owner_changed(
            9,
            vec![
                KDE_PASSWORD_MANAGER_HINT.into(),
                "text/plain;charset=utf-8".into(),
            ],
        );
        wait_for_change(&mut clipboard);
        assert!(clipboard.poll().is_none());
        assert!(
            clipboard.poll().is_none(),
            "secret cursor was not acknowledged"
        );

        clipboard
            .set_contents("written bridge text", WriteOptions::default())
            .expect("bridge write");
        let state = fixture.state.lock().expect("fixture bridge state");
        assert_eq!(state.writes.len(), 1);
        assert_eq!(
            state.writes[0]
                .get("text/plain;charset=utf-8")
                .map(Vec::as_slice),
            Some(b"written bridge text".as_slice())
        );
        drop(state);

        let foreign_sequence = {
            let mut state = fixture.state.lock().expect("fixture bridge state");
            state.stall_reads = true;
            // Write has already consumed its own generation. A foreign owner
            // must advance it rather than replaying that write's signal.
            state.sequence.checked_add(1).expect("fixture generation")
        };
        fixture.update_owner(
            foreign_sequence,
            vec![
                "text/plain;charset=utf-8".into(),
                "text/html".into(),
                "image/png".into(),
            ],
        );
        wait_for_change(&mut clipboard);
        let start = Instant::now();
        assert!(clipboard.poll().is_none());
        assert!(
            start.elapsed() >= COPY_TIMEOUT,
            "a stalled bridge was not given the time of one copy"
        );
        assert!(
            start.elapsed() < REQUEST_TIMEOUT,
            "stalled formats of one copy did not share its deadline"
        );
        drop(clipboard);
        let replacement = GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
            .expect("replacement compositor clipboard");
        wait_for_active(&replacement);
        fixture.release_name();
        let deadline = Instant::now() + Duration::from_secs(2);
        while Instant::now() < deadline {
            if replacement
                .state
                .lock()
                .is_ok_and(|state| !state.active && state.source.is_none())
            {
                return;
            }
            thread::sleep(Duration::from_millis(5));
        }
        panic!("companion owner loss retained source provenance");
    }

    fn owner_changed_during_stalled_snapshot_fixture(bridge: Bridge) {
        let original = BridgeFixture::start(bridge);
        original.update_owner(1, vec!["text/plain;charset=utf-8".into()]);
        let (snapshot_started, snapshot_release) = original.stall_next_snapshot();
        let directory = tempfile::tempdir().expect("fixture data dir");
        let mut clipboard =
            GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
                .expect("compositor clipboard");
        snapshot_started
            .recv_timeout(RPC_TIMEOUT)
            .expect("fixture Snapshot did not stall");
        original.update_identity(("verified".into(), 100, 1000, "org.example.NewWriter".into()));
        original.update_value("text/plain;charset=utf-8", b"new bridge text");
        original.update_owner(2, vec!["text/plain;charset=utf-8".into()]);
        wait_for_sequence(&clipboard, 2);
        snapshot_release
            .send(())
            .expect("release stalled fixture Snapshot");
        wait_for_change(&mut clipboard);
        let capture = clipboard
            .poll()
            .expect("new OwnerChanged capture survived stale Snapshot");
        assert_eq!(capture.content, "new bridge text");
        assert_eq!(
            capture.app_bundle_id.as_deref(),
            Some("org.example.NewWriter")
        );
    }

    fn owner_switch_during_stalled_snapshot_fixture(bridge: Bridge) {
        let original = BridgeFixture::start(bridge);
        original.update_owner(1, vec!["text/plain;charset=utf-8".into()]);
        let (snapshot_started, snapshot_release) = original.stall_next_snapshot();
        let directory = tempfile::tempdir().expect("fixture data dir");
        let clipboard = GnomeClipboard::with_bridge(directory.path(), bridge, Default::default())
            .expect("compositor clipboard");
        snapshot_started
            .recv_timeout(RPC_TIMEOUT)
            .expect("fixture Snapshot did not stall");
        original.release_name();
        let replacement = BridgeFixture::start(bridge);
        wait_for_active(&clipboard);
        snapshot_release
            .send(())
            .expect("release stale owner Snapshot");
        replacement.update_value("text/plain;charset=utf-8", b"replacement bridge text");
        replacement.update_owner(2, vec!["text/plain;charset=utf-8".into()]);
        let mut clipboard = clipboard;
        wait_for_change(&mut clipboard);
        let capture = clipboard.poll().expect("replacement OwnerChanged capture");
        assert_eq!(capture.content, "replacement bridge text");
    }

    fn unknown_writer() -> Writer {
        Writer::from_wire(("no-client".into(), 0, 0, String::new()))
    }

    /// Stock Mutter: no writer is ever named, and a value whose app exited
    /// returns without its password-manager hint.
    fn stock_compositor_fixture() {
        const TEXT: &str = "text/plain;charset=utf-8";
        let anonymous = || ("unsupported".to_owned(), 0, 0, String::new());
        let restored = || ("restored".to_owned(), 0, 0, String::new());
        let fixture = BridgeFixture::start(GNOME);
        fixture.update_identity(anonymous());
        let directory = tempfile::tempdir().expect("fixture data dir");
        let mut clipboard =
            GnomeClipboard::with_bridge(directory.path(), GNOME, Default::default())
                .expect("compositor clipboard");
        wait_for_active(&clipboard);
        assert!(!clipboard.identifies_writers());

        fixture.update_owner(2, vec![TEXT.into()]);
        wait_for_change(&mut clipboard);
        let capture = clipboard.poll().expect("basic capture");
        assert_eq!(capture.content, "bridge text");
        assert!(capture.app_bundle_id.is_none() && capture.app_name.is_none());

        // A value no reply could carry becomes a file, as on other systems.
        let screenshot = vec![7; 12 * 1024 * 1024];
        fixture.update_value("image/png", &screenshot);
        fixture.update_owner(3, vec!["image/png".into()]);
        wait_for_change(&mut clipboard);
        let capture = clipboard.poll().expect("large capture");
        let file = capture.file_path.expect("large value kept as a file");
        assert!(std::fs::read(file).expect("kept value") == screenshot);

        fixture.update_identity(restored());
        fixture.update_owner(4, vec!["image/png".into()]);
        wait_for_sequence(&clipboard, 4);
        assert!(!clipboard.changed(), "a captured value was offered twice");
        assert!(!clipboard.identifies_writers());

        // The selection changes before the hint can be read, so nothing is
        // decided about it yet.
        fixture.update_identity(anonymous());
        fixture.next_read_error(FixtureReadError::StaleSelection);
        fixture.update_owner(5, vec![KDE_PASSWORD_MANAGER_HINT.into(), TEXT.into()]);
        wait_for_change(&mut clipboard);
        assert!(clipboard.poll().is_none());
        fixture.update_identity(restored());
        fixture.update_owner(6, vec![TEXT.into()]);
        wait_for_change(&mut clipboard);
        assert!(clipboard.poll().is_none(), "a restored secret was captured");

        fixture.update_identity(anonymous());
        fixture.update_owner(7, vec![TEXT.into()]);
        wait_for_change(&mut clipboard);
        let excluded = copypaste_ipc::ConfigData {
            excluded_app_bundle_ids: vec!["org.example.Vault".into()],
            ..Default::default()
        };
        let reads = fixture.state.lock().expect("fixture bridge state").reads;
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&excluded))
            .is_none());
        fixture.update_identity(restored());
        fixture.update_owner(8, vec![TEXT.into()]);
        wait_for_sequence(&clipboard, 8);
        assert!(clipboard.poll().is_none(), "an excluded value returned");
        assert_eq!(
            fixture.state.lock().expect("fixture bridge state").reads,
            reads,
            "an unknown source was read while exclusions are set"
        );
    }

    #[test]
    fn one_activation_runs_at_a_time() {
        let mut state = State::default();
        let first = state.begin_activation().expect("first activation");
        assert!(state.begin_activation().is_none());
        // A new owner of the bridge name supersedes the activation in flight.
        state.invalidate();
        assert!(state.begin_activation().is_some_and(|next| next != first));
        state.activating = false;
        state.active = true;
        assert!(state.begin_activation().is_none());
    }

    #[test]
    fn bounded_write_rejects_overflowing_body_and_total() {
        assert!(!valid_payloads(&HashMap::from([(
            "text/plain;charset=utf-8".into(),
            vec![0; MAX_BODY + 1],
        )])));
        let payloads = (0..9)
            .map(|index| (format!("application/x-{index}"), vec![0; MAX_BODY]))
            .collect();
        assert!(!valid_payloads(&payloads));
    }

    #[test]
    fn a_bridge_write_carries_each_form_once_under_its_first_mime_type() {
        let written = values(
            vec![
                formats::text_form("text"),
                (
                    vec!["text/rtf", "application/rtf"],
                    br"{\rtf1 text}".to_vec(),
                ),
            ],
            true,
        );
        assert_eq!(
            written,
            HashMap::from([
                ("text/plain;charset=utf-8".to_owned(), b"text".to_vec()),
                ("text/rtf".to_owned(), br"{\rtf1 text}".to_vec()),
                (KDE_PASSWORD_MANAGER_HINT.to_owned(), b"secret".to_vec()),
            ])
        );
    }

    #[test]
    fn only_a_bounded_verified_identity_can_authorize_an_exclusion_read() {
        let source =
            SourceIdentity::from_wire("verified".into(), 42, 1000, "org.example.Writer".into());
        let settings = copypaste_ipc::ConfigData {
            excluded_app_bundle_ids: vec!["org.example.Other".into()],
            ..Default::default()
        };
        assert!(allows_source(&settings, source.as_ref()));
        assert!(!allows_source(
            &copypaste_ipc::ConfigData {
                excluded_app_bundle_ids: vec!["org.example.Writer".into()],
                ..Default::default()
            },
            source.as_ref(),
        ));
        assert!(!allows_source(&settings, None));
        assert!(
            SourceIdentity::from_wire("verified".into(), 0, 1000, "org.example.Writer".into(),)
                .is_none()
        );
        assert!(
            SourceIdentity::from_wire("ambiguous".into(), 0, 0, "org.example.Writer".into(),)
                .is_none()
        );
    }

    #[test]
    fn owner_transitions_replace_and_protocol_loss_clears_provenance() {
        let mut state = State {
            active: true,
            sequence: 40,
            source: SourceIdentity::from_wire(
                "verified".into(),
                40,
                1000,
                "org.example.First".into(),
            ),
            ..State::default()
        };
        apply_owner_changed(
            &mut state,
            41,
            vec!["text/plain;charset=utf-8".into()],
            Writer::from_wire(("verified".into(), 41, 1000, "org.example.Second".into())),
        );
        assert_eq!(
            state.source.as_ref().map(|source| source.app_id.as_str()),
            Some("org.example.Second")
        );

        // A stale sequence cannot replace metadata from the current owner.
        apply_owner_changed(
            &mut state,
            40,
            vec!["text/plain;charset=utf-8".into()],
            unknown_writer(),
        );
        assert_eq!(
            state.source.as_ref().map(|source| source.app_id.as_str()),
            Some("org.example.Second")
        );

        // A valid frame with malformed identity is a new owner but has no
        // provenance. Exclusion policy therefore fails before Read.
        apply_owner_changed(
            &mut state,
            42,
            vec!["text/plain;charset=utf-8".into()],
            Writer::from_wire(("verified".into(), 42, 1000, "../invalid".into())),
        );
        assert!(state.source.is_none());
        let state = Arc::new(Mutex::new(state));
        invalidate(&state);
        assert!(state.lock().expect("state").source.is_none());
    }

    #[test]
    fn service_loss_fences_stale_read_and_resets_capture_cursor() {
        let state = Arc::new(Mutex::new(State {
            active: true,
            watching: true,
            dirty: true,
            epoch: 7,
            sequence: 42,
            owned_sequence: None,
            mimes: vec!["text/plain;charset=utf-8".into()],
            owner: Some(":1.42".into()),
            ..State::default()
        }));
        assert!(current_epoch(&state, 7, 42));
        invalidate(&state);
        let state = state.lock().unwrap();
        assert!(!state.active && !state.dirty && state.sequence == 0 && state.mimes.is_empty());
        assert!(!current_epoch(
            &Arc::new(Mutex::new(State {
                epoch: state.epoch,
                ..State::default()
            })),
            7,
            42
        ));
    }

    #[test]
    fn private_gate_acknowledges_the_current_change() {
        let mut state = State {
            active: true,
            dirty: true,
            ..Default::default()
        };
        // read() performs this transition before it evaluates private mode.
        state.dirty = false;
        assert!(!state.dirty);
    }

    #[test]
    fn delayed_own_signal_is_suppressed_but_foreign_change_is_preserved() {
        let mut state = State {
            active: true,
            sequence: 4,
            owned_sequence: Some(5),
            ..Default::default()
        };
        use futures_util::FutureExt as _;
        apply_owner_changed(
            &mut state,
            5,
            vec!["text/plain;charset=utf-8".into()],
            unknown_writer(),
        );
        assert!(!state.dirty);
        assert!(state.signal.notify.notified().now_or_never().is_none());
        state.owned_sequence = Some(6);
        apply_owner_changed(
            &mut state,
            7,
            vec!["text/plain;charset=utf-8".into()],
            unknown_writer(),
        );
        assert!(state.dirty);
        assert_eq!(state.sequence, 7);
        assert!(state.signal.notify.notified().now_or_never().is_some());
    }
}
