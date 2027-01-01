//! Native Wayland data-control clipboard transport.
//!
//! The worker owns a single event queue for its lifetime.  It prefers the
//! standardized `ext-data-control-v1` protocol and uses the older wlr protocol
//! only when an otherwise compatible compositor has not exposed the extension.

use std::collections::{HashMap, VecDeque};
use std::io::{Read, Write};
use std::os::fd::{AsFd, OwnedFd};
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc;
use std::sync::{Arc, Mutex};
use std::thread::{self, JoinHandle};
use std::time::{Duration, Instant};

use rustix::event::{poll, PollFd, PollFlags};
use rustix::fs::{fcntl_setfl, OFlags};
use rustix::io::{write, Errno};
use wayland_client::globals::{registry_queue_init, GlobalListContents};
use wayland_client::protocol::wl_registry::WlRegistry;
use wayland_client::protocol::wl_seat::WlSeat;
use wayland_client::{event_created_child, Connection, Dispatch, EventQueue, Proxy, QueueHandle};
use wayland_protocols::ext::data_control::v1::client::{
    ext_data_control_device_v1, ext_data_control_device_v1::ExtDataControlDeviceV1,
    ext_data_control_manager_v1::ExtDataControlManagerV1, ext_data_control_offer_v1,
    ext_data_control_offer_v1::ExtDataControlOfferV1, ext_data_control_source_v1,
    ext_data_control_source_v1::ExtDataControlSourceV1,
};
use wayland_protocols_wlr::data_control::v1::client::{
    zwlr_data_control_device_v1, zwlr_data_control_device_v1::ZwlrDataControlDeviceV1,
    zwlr_data_control_manager_v1::ZwlrDataControlManagerV1, zwlr_data_control_offer_v1,
    zwlr_data_control_offer_v1::ZwlrDataControlOfferV1, zwlr_data_control_source_v1,
    zwlr_data_control_source_v1::ZwlrDataControlSourceV1,
};

use super::super::linux_capture_status::WaylandFailure;
use super::super::spill::Spill;
use super::super::{Capture, CapturePolicy, ChangeSignal, ClipboardSource, WriteOptions};
use super::formats::{self, Fetched};
use super::incr::{SEND_LIMIT, STALL_TIMEOUT};

const MAX_MIMES: usize = 64;
const MAX_MIME_BYTES: usize = 255;
/// A primary and its extras, each within its own bound.
const MAX_SERVED_BYTES: usize =
    copypaste_ipc::MAX_CONTENT_BYTES + copypaste_ipc::MAX_REPRESENTATION_BYTES;
const SECRET_HINT: &str = "x-kde-passwordManagerHint";
const OWNER_MARKER: &str = "application/x-copypaste-owner-";
const READ_TIMEOUT: Duration = Duration::from_secs(2);
const COMMAND_CAPACITY: usize = 128;
const COMMAND_BUDGET: usize = 32;
const MAX_WRITERS: usize = 8;
const WRITER_POLL_QUANTUM: Duration = Duration::from_millis(50);

type Payloads = Arc<Served>;

/// What our selection serves: each form once, under every MIME type of it,
/// in offer order. The sources hold it, so it goes when they are cancelled.
struct Served {
    forms: Vec<Vec<u8>>,
    mimes: Vec<(String, usize)>,
}

impl Served {
    fn new(forms: Vec<formats::Form>, concealed: bool) -> Self {
        let mut served = Self {
            forms: Vec::with_capacity(forms.len() + 2),
            mimes: Vec::new(),
        };
        for (names, bytes) in forms {
            served.add(names.into_iter().map(str::to_owned), bytes);
        }
        // The KDE password-manager hint is what capture reads as a secret.
        if concealed {
            served.add([SECRET_HINT.to_owned()], b"secret".to_vec());
        }
        served
    }

    fn add(&mut self, mimes: impl IntoIterator<Item = String>, bytes: Vec<u8>) {
        let form = self.forms.len();
        self.forms.push(bytes);
        self.mimes
            .extend(mimes.into_iter().map(|mime| (mime, form)));
    }

    fn get(&self, mime: &str) -> Option<&[u8]> {
        let &(_, form) = self
            .mimes
            .iter()
            .find(|(offered, _)| offered.as_str() == mime)?;
        self.forms.get(form).map(Vec::as_slice)
    }

    fn marker(&self) -> Option<&str> {
        self.mimes
            .iter()
            .map(|(mime, _)| mime.as_str())
            .find(|mime| mime.starts_with(OWNER_MARKER))
    }

    fn valid(&self) -> bool {
        !self.mimes.is_empty()
            && self.mimes.len() <= MAX_MIMES
            && self
                .mimes
                .iter()
                .all(|(mime, _)| !mime.is_empty() && mime.len() <= MAX_MIME_BYTES)
            && self
                .mimes
                .iter()
                .all(|(mime, form)| self.forms[*form].len() <= max_form_bytes(mime))
            && self
                .forms
                .iter()
                .map(|form| form.len().min(copypaste_ipc::MAX_CONTENT_BYTES))
                .sum::<usize>()
                <= MAX_SERVED_BYTES
    }
}

/// An image can come back from history whole, whatever inline storage holds.
fn max_form_bytes(mime: &str) -> usize {
    if mime.starts_with("image/") {
        copypaste_core::file_transfer::MAX_CLIPBOARD_VALUE_BYTES as usize
    } else {
        copypaste_ipc::MAX_CONTENT_BYTES
    }
}

#[derive(Default)]
struct PublicState {
    active: bool,
    dirty: bool,
    sequence: u64,
    /// Why the last connection attempt failed; `None` after a success.
    failure: Option<WaylandFailure>,
    signal: Arc<ChangeSignal>,
}

impl PublicState {
    fn deactivate(&mut self) {
        let was_active = self.active;
        self.active = false;
        self.dirty = false;
        self.sequence = 0;
        // Wake only on loss, so the capture loop resumes timed reconnects
        // without a wakeup per failed reconnect attempt.
        if was_active {
            self.signal.notify.notify_one();
        }
    }
}

enum Command {
    Read {
        sequence: u64,
        settings: copypaste_ipc::ConfigData,
        reply: mpsc::Sender<Option<super::Copied>>,
    },
    Write {
        served: Served,
        reply: mpsc::Sender<bool>,
    },
}

struct Sender {
    commands: Mutex<VecDeque<Command>>,
    wake: Mutex<Option<UnixStream>>,
    shutdown: AtomicBool,
}

impl Sender {
    fn send(&self, command: Command) -> Result<(), ()> {
        if self.shutdown.load(Ordering::Acquire) {
            return Err(());
        }
        let mut commands = self.commands.lock().map_err(|_| ())?;
        if self.shutdown.load(Ordering::Acquire) {
            return Err(());
        }
        if commands.len() == COMMAND_CAPACITY {
            return Err(());
        }
        commands.push_back(command);
        let mut wake = self.wake.lock().map_err(|_| ())?;
        let Some(wake) = wake.as_mut() else {
            commands.pop_back();
            return Err(());
        };
        match wake.write(&[1]) {
            Ok(_) => Ok(()),
            Err(error) if error.kind() == std::io::ErrorKind::WouldBlock => Ok(()),
            Err(_) => {
                // The worker cannot consume this command before it obtains
                // `commands`, so removing it keeps a failed send exact.
                commands.pop_back();
                Err(())
            }
        }
    }

    fn has_commands(&self) -> bool {
        match self.commands.try_lock() {
            Ok(commands) => !commands.is_empty(),
            Err(std::sync::TryLockError::WouldBlock) => true,
            Err(std::sync::TryLockError::Poisoned(_)) => false,
        }
    }

    fn shutdown(&self) {
        self.shutdown.store(true, Ordering::Release);
        // Closing the writer wakes a `poll` blocked on the compositor even
        // when the bounded command deque is full or its wake byte was lost.
        if let Ok(mut wake) = self.wake.lock() {
            wake.take();
        }
    }

    fn is_shutdown(&self) -> bool {
        self.shutdown.load(Ordering::Acquire)
    }
}

struct Writer {
    cancel: Arc<AtomicBool>,
    worker: JoinHandle<()>,
}

/// A real data-control source when the compositor has granted the protocol;
/// otherwise an inactive native adapter that retries when the connection is
/// restored. It never changes display-server transports behind the caller.
pub(in crate::clipboard) struct WaylandClipboard {
    sender: Arc<Sender>,
    state: Arc<Mutex<PublicState>>,
    worker: Option<JoinHandle<()>>,
    staging: super::super::file_materialize::StagingArea,
    spill: Spill,
    rejected_too_large: u64,
}

impl WaylandClipboard {
    pub(super) fn failure(&self) -> Option<WaylandFailure> {
        self.state.lock().ok().and_then(|state| state.failure)
    }

    /// Probe protocol and seat availability without observing a selection or
    /// requesting clipboard data. Worker connection remains the final check.
    pub(super) fn probe_data_control() -> bool {
        let Ok(connection) = Connection::connect_to_env() else {
            return false;
        };
        let Ok((globals, queue)) = registry_queue_init::<Worker>(&connection) else {
            return false;
        };
        let qh = queue.handle();
        let manager = globals
            .bind::<ExtDataControlManagerV1, _, _>(&qh, 1..=1, ())
            .is_ok()
            || globals
                .bind::<ZwlrDataControlManagerV1, _, _>(&qh, 1..=2, ())
                .is_ok();
        manager
            && globals.contents().with_list(|contents| {
                contents
                    .iter()
                    .any(|global| global.interface == WlSeat::interface().name)
            })
    }

    pub(super) fn new(data_dir: &Path, signal: Arc<ChangeSignal>) -> std::io::Result<Self> {
        let staging = super::super::file_materialize::StagingArea::new(data_dir)?;
        let (read, write) = UnixStream::pair()?;
        read.set_nonblocking(true)?;
        write.set_nonblocking(true)?;
        let state = Arc::new(Mutex::new(PublicState {
            signal,
            ..PublicState::default()
        }));
        let worker_state = Arc::clone(&state);
        let sender = Arc::new(Sender {
            commands: Mutex::new(VecDeque::new()),
            wake: Mutex::new(Some(write)),
            shutdown: AtomicBool::new(false),
        });
        let worker_sender = Arc::clone(&sender);
        let worker = thread::Builder::new()
            .name("copypaste-wayland-clipboard".into())
            .spawn(move || worker(worker_sender, read, worker_state))?;
        Ok(Self {
            sender,
            state,
            worker: Some(worker),
            staging,
            spill: Spill::new(data_dir),
            rejected_too_large: 0,
        })
    }

    fn read(&mut self, settings: &copypaste_ipc::ConfigData) -> Option<Capture> {
        let sequence = {
            let mut state = self.state.lock().ok()?;
            if !state.active || !state.dirty {
                return None;
            }
            // Advance before every policy gate. A value copied while private
            // mode is active cannot reappear when the setting is disabled.
            state.dirty = false;
            state.sequence
        };
        let (reply, received) = mpsc::channel();
        if self
            .sender
            .send(Command::Read {
                sequence,
                settings: settings.clone(),
                reply,
            })
            .is_err()
        {
            // A rejected command performed no native read. Restore the dirty
            // cursor so queue backpressure cannot discard a foreign change.
            if !self.sender.is_shutdown() {
                if let Ok(mut state) = self.state.lock() {
                    if state.active && state.sequence == sequence {
                        state.dirty = true;
                    }
                }
            }
            return None;
        }
        received
            .recv()
            .ok()
            .flatten()?
            .settle(settings, &self.spill, &mut self.rejected_too_large)
    }

    fn write(&self, mut served: Served) -> anyhow::Result<()> {
        if !served.valid() {
            anyhow::bail!("invalid Wayland clipboard payload");
        }
        // MIME presence is an unambiguous, compositor-provided acknowledgement
        // of our selection change. It prevents a self-write sentinel from
        // swallowing a foreign owner transition that races the write.
        served.add(
            [format!("{OWNER_MARKER}{}", uuid::Uuid::new_v4())],
            Vec::new(),
        );
        let (reply, received) = mpsc::channel();
        self.sender
            .send(Command::Write { served, reply })
            .map_err(|_| anyhow::anyhow!("Wayland clipboard worker stopped"))?;
        received
            .recv()
            .ok()
            .filter(|ok| *ok)
            .map(|_| ())
            .ok_or_else(|| anyhow::anyhow!("Wayland data-control is unavailable"))
    }

    fn active(&self) -> bool {
        self.state.lock().is_ok_and(|state| state.active)
    }
}

impl Drop for WaylandClipboard {
    fn drop(&mut self) {
        self.sender.shutdown();
        if let Some(worker) = self.worker.take() {
            let _ = worker.join();
        }
    }
}

impl ClipboardSource for WaylandClipboard {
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
            .is_ok_and(|state| state.active && state.dirty)
    }
    fn is_available(&self) -> bool {
        self.active()
    }

    fn set_contents(&mut self, text: &str, options: WriteOptions) -> anyhow::Result<()> {
        self.write(Served::new(vec![formats::text_form(text)], options.secret))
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
        self.write(Served::new(vec![form], options.secret))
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
        self.write(Served::new(forms, options.secret))
            .map_err(|_| ClipboardWriteError::Failed)
    }

    fn backend_name(&self) -> &'static str {
        if self.active() {
            "linux-wayland-data-control"
        } else {
            "linux-wayland-data-control-inactive"
        }
    }

    fn rejected_too_large_count(&self) -> u64 {
        self.rejected_too_large
    }
}

#[derive(Clone)]
enum Manager {
    Ext(ExtDataControlManagerV1),
    Wlr(ZwlrDataControlManagerV1),
}

#[derive(Clone)]
enum Device {
    Ext(ext_data_control_device_v1::ExtDataControlDeviceV1),
    Wlr(zwlr_data_control_device_v1::ZwlrDataControlDeviceV1),
}

#[derive(Clone, PartialEq, Eq, Hash)]
enum Offer {
    Ext(ExtDataControlOfferV1),
    Wlr(ZwlrDataControlOfferV1),
}

impl Offer {
    fn receive(&self, mime: String, fd: std::os::fd::BorrowedFd<'_>) {
        match self {
            Self::Ext(offer) => offer.receive(mime, fd),
            Self::Wlr(offer) => offer.receive(mime, fd),
        }
    }

    fn destroy(&self) {
        match self {
            Self::Ext(offer) => offer.destroy(),
            Self::Wlr(offer) => offer.destroy(),
        }
    }
}

struct Worker {
    public: Arc<Mutex<PublicState>>,
    devices: Vec<Device>,
    offers: HashMap<Offer, Vec<String>>,
    selection: Option<Offer>,
    initialized: bool,
    pending_marker: Option<String>,
    sequence: u64,
    lost: bool,
    manager: Option<Manager>,
    writers: Vec<Writer>,
}

impl Worker {
    fn new(public: Arc<Mutex<PublicState>>) -> Self {
        Self {
            public,
            devices: Vec::new(),
            offers: HashMap::new(),
            selection: None,
            initialized: false,
            pending_marker: None,
            sequence: 0,
            lost: false,
            manager: None,
            writers: Vec::new(),
        }
    }

    fn selection(&mut self, offer: Option<Offer>) {
        if let Some(previous) = self.selection.take() {
            previous.destroy();
            self.offers.remove(&previous);
        }
        self.selection = offer.clone();
        let mimes = offer
            .as_ref()
            .and_then(|offer| self.offers.get(offer))
            .cloned()
            .unwrap_or_default();
        self.sequence = self.sequence.wrapping_add(1);
        let own = self
            .pending_marker
            .as_ref()
            .is_some_and(|marker| mimes.iter().any(|mime| mime == marker));
        if own {
            self.pending_marker = None;
        }
        let dirty = self.initialized && !own;
        self.initialized = true;
        if let Ok(mut public) = self.public.lock() {
            public.active = true;
            public.sequence = self.sequence;
            public.dirty = dirty;
            if dirty {
                public.signal.notify.notify_one();
            }
        }
    }

    fn deactivate(&self) {
        if let Ok(mut public) = self.public.lock() {
            public.deactivate();
        }
    }

    fn start_writer(&mut self, values: &Payloads, mime_type: String, fd: OwnedFd) {
        self.reap_writers();
        if self.writers.len() == MAX_WRITERS {
            return;
        }
        let values = Arc::clone(values);
        let cancel = Arc::new(AtomicBool::new(false));
        let worker_cancel = Arc::clone(&cancel);
        let worker = thread::spawn(move || {
            let Some(bytes) = values.get(&mime_type) else {
                return;
            };
            let _ = write_bounded(fd, bytes, STALL_TIMEOUT, &worker_cancel);
        });
        self.writers.push(Writer { cancel, worker });
    }

    fn reap_writers(&mut self) {
        let mut active = Vec::with_capacity(self.writers.len());
        for writer in self.writers.drain(..) {
            if writer.worker.is_finished() {
                let _ = writer.worker.join();
            } else {
                active.push(writer);
            }
        }
        self.writers = active;
    }

    fn cancel_writers(&mut self) {
        for writer in &self.writers {
            writer.cancel.store(true, Ordering::Release);
        }
        for writer in self.writers.drain(..) {
            let _ = writer.worker.join();
        }
    }

    fn capture(
        &mut self,
        queue: &mut EventQueue<Self>,
        sequence: u64,
        settings: &copypaste_ipc::ConfigData,
    ) -> Option<super::Copied> {
        if self.lost || self.sequence != sequence || !super::can_read_unknown_source(settings) {
            return None;
        }
        let offer = self.selection.clone()?;
        let mimes = self.offers.get(&offer)?.clone();
        let secret = if mimes.iter().any(|mime| mime == SECRET_HINT) {
            let Fetched::Bytes(hint) = receive(queue, &offer, SECRET_HINT, 64) else {
                return None;
            };
            formats::marks_secret(&hint)
        } else {
            false
        };
        let privacy = copypaste_ipc::ClipboardPrivacy {
            secret,
            transient: false,
        };
        if !privacy.allows(settings) || self.lost || self.sequence != sequence {
            return None;
        }
        let spill_cap = usize::try_from(Spill::limit(settings)).unwrap_or(usize::MAX);
        let forms = formats::read_forms(
            |name| mimes.iter().any(|mime| mime.as_str() == name),
            settings,
            spill_cap,
            |name, cap| Some(receive(queue, &offer, name, cap)),
        )?;
        if self.lost || self.sequence != sequence {
            return None;
        }
        Some(super::Copied {
            forms,
            privacy,
            source: None,
        })
    }

    fn write(&mut self, queue: &mut EventQueue<Self>, served: Served) -> bool {
        if self.lost || self.devices.is_empty() || !served.valid() {
            return false;
        }
        let Some(marker) = served.marker().map(str::to_owned) else {
            return false;
        };
        let served = Arc::new(served);
        let qh = queue.handle();
        for device in &self.devices {
            match (self.manager.as_ref(), device) {
                (Some(Manager::Ext(manager)), Device::Ext(device)) => {
                    let source = manager.create_data_source(&qh, Arc::clone(&served));
                    for (mime, _) in &served.mimes {
                        source.offer(mime.clone());
                    }
                    device.set_selection(Some(&source));
                }
                (Some(Manager::Wlr(manager)), Device::Wlr(device)) => {
                    let source = manager.create_data_source(&qh, Arc::clone(&served));
                    for (mime, _) in &served.mimes {
                        source.offer(mime.clone());
                    }
                    device.set_selection(Some(&source));
                }
                _ => return false,
            }
        }
        self.pending_marker = Some(marker);
        queue.flush().is_ok()
    }
}

impl Drop for Worker {
    fn drop(&mut self) {
        self.cancel_writers();
    }
}

struct Session {
    queue: EventQueue<Worker>,
    state: Worker,
}

impl Session {
    fn connect(public: Arc<Mutex<PublicState>>) -> Option<Self> {
        let fail = |failure: WaylandFailure| {
            if let Ok(mut state) = public.lock() {
                state.failure = Some(failure);
            }
        };
        let Some((_connection, globals, mut queue)) =
            Connection::connect_to_env().ok().and_then(|connection| {
                let (globals, queue) = registry_queue_init::<Worker>(&connection).ok()?;
                Some((connection, globals, queue))
            })
        else {
            fail(WaylandFailure::Unreachable);
            return None;
        };
        let qh = queue.handle();
        let manager = globals
            .bind::<ExtDataControlManagerV1, _, _>(&qh, 1..=1, ())
            .ok()
            .map(Manager::Ext)
            .or_else(|| {
                globals
                    .bind::<ZwlrDataControlManagerV1, _, _>(&qh, 1..=2, ())
                    .ok()
                    .map(Manager::Wlr)
            });
        let Some(manager) = manager else {
            fail(WaylandFailure::NoDataControl);
            return None;
        };
        let registry = globals.registry();
        let seats: Vec<_> = globals.contents().with_list(|contents| {
            contents
                .iter()
                .filter(|global| global.interface == WlSeat::interface().name)
                .map(|global| registry.bind(global.name, global.version.min(1), &qh, ()))
                .collect()
        });
        if seats.is_empty() {
            fail(WaylandFailure::NoSeat);
            return None;
        }
        let mut state = Worker::new(public);
        state.manager = Some(manager.clone());
        state.devices = seats
            .into_iter()
            .map(|seat| match &manager {
                Manager::Ext(manager) => Device::Ext(manager.get_data_device(&seat, &qh, 0)),
                Manager::Wlr(manager) => Device::Wlr(manager.get_data_device(&seat, &qh, 0)),
            })
            .collect();
        queue.roundtrip(&mut state).ok()?;
        if let Ok(mut public) = state.public.lock() {
            public.active = !state.lost;
            public.dirty = false;
            public.sequence = state.sequence;
            public.failure = None;
        }
        Some(Self { queue, state })
    }

    fn command(&mut self, command: Command) -> bool {
        match command {
            Command::Read {
                sequence,
                settings,
                reply,
            } => {
                let _ = reply.send(self.state.capture(&mut self.queue, sequence, &settings));
                true
            }
            Command::Write { served, reply } => {
                let _ = reply.send(self.state.write(&mut self.queue, served));
                true
            }
        }
    }
}

fn worker(sender: Arc<Sender>, mut wake: UnixStream, public: Arc<Mutex<PublicState>>) {
    let mut session: Option<Session> = None;
    loop {
        if sender.is_shutdown() {
            return;
        }
        if session.is_none() {
            session = Session::connect(Arc::clone(&public));
            if session.is_none() {
                deactivate(&public);
                if !wait_for_wake(&mut wake, Some(Duration::from_secs(1))) {
                    continue;
                }
                if sender.is_shutdown() {
                    return;
                }
                if !drain_commands(&sender, None) {
                    return;
                }
                if sender.has_commands() {
                    continue;
                }
                continue;
            }
        }
        let current = session.as_mut().expect("connected session");
        if sender.is_shutdown() {
            return;
        }
        if !drain_commands(&sender, Some(current)) {
            return;
        }
        if current.queue.dispatch_pending(&mut current.state).is_err() || current.state.lost {
            current.state.deactivate();
            session = None;
            continue;
        }
        if current.queue.flush().is_err() {
            current.state.deactivate();
            session = None;
            continue;
        }
        if sender.has_commands() {
            continue;
        }
        let Some(guard) = current.queue.prepare_read() else {
            continue;
        };
        let poll_result = {
            let mut fds = [
                PollFd::from_borrowed_fd(guard.connection_fd(), PollFlags::IN),
                PollFd::new(&wake, PollFlags::IN),
            ];
            if poll(&mut fds, None).is_err() {
                None
            } else {
                Some((
                    fds[0].revents().contains(PollFlags::IN),
                    fds[1].revents().contains(PollFlags::IN),
                ))
            }
        };
        let Some((wayland_ready, wake_ready)) = poll_result else {
            current.state.deactivate();
            session = None;
            continue;
        };
        if sender.is_shutdown() {
            return;
        }
        if wayland_ready && guard.read().is_err() {
            current.state.deactivate();
            session = None;
            continue;
        }
        if wake_ready {
            drain_wake(&mut wake);
        }
    }
}

fn drain_commands(sender: &Sender, session: Option<&mut Session>) -> bool {
    let mut session = session;
    let commands: Vec<_> = {
        let mut commands = match sender.commands.try_lock() {
            Ok(commands) => commands,
            Err(std::sync::TryLockError::WouldBlock) => return true,
            Err(std::sync::TryLockError::Poisoned(_)) => return false,
        };
        (0..COMMAND_BUDGET)
            .filter_map(|_| commands.pop_front())
            .collect()
    };
    for command in commands {
        if let Some(session) = session.as_deref_mut() {
            if !session.command(command) {
                return false;
            }
        } else {
            match command {
                Command::Read { reply, .. } => {
                    let _ = reply.send(None);
                }
                Command::Write { reply, .. } => {
                    let _ = reply.send(false);
                }
            }
        }
    }
    true
}

fn wait_for_wake(wake: &mut UnixStream, timeout: Option<Duration>) -> bool {
    let mut fds = [PollFd::new(wake, PollFlags::IN)];
    let timeout = timeout.and_then(|duration| rustix::time::Timespec::try_from(duration).ok());
    poll(&mut fds, timeout.as_ref()).is_ok() && fds[0].revents().contains(PollFlags::IN)
}

fn drain_wake(wake: &mut UnixStream) {
    let mut buffer = [0; 256];
    while wake.read(&mut buffer).is_ok() {}
}

fn deactivate(state: &Arc<Mutex<PublicState>>) {
    if let Ok(mut state) = state.lock() {
        state.deactivate();
    }
}

fn receive(queue: &mut EventQueue<Worker>, offer: &Offer, mime: &str, limit: usize) -> Fetched {
    match receive_bounded(queue, offer, mime, limit) {
        Some(bytes) if bytes.len() <= limit => Fetched::Bytes(bytes),
        Some(_) => Fetched::TooLarge,
        None => Fetched::Missing,
    }
}

/// At most `limit + 1` bytes of one MIME type: enough to tell an oversized
/// value without reading it whole.
fn receive_bounded(
    queue: &mut EventQueue<Worker>,
    offer: &Offer,
    mime: &str,
    limit: usize,
) -> Option<Vec<u8>> {
    let (mut read, write) = UnixStream::pair().ok()?;
    read.set_read_timeout(Some(READ_TIMEOUT)).ok()?;
    offer.receive(mime.to_owned(), write.as_fd());
    drop(write);
    queue.flush().ok()?;
    let mut bytes = Vec::new();
    Read::by_ref(&mut read)
        .take(limit.saturating_add(1) as u64)
        .read_to_end(&mut bytes)
        .ok()?;
    Some(bytes)
}

impl Dispatch<WlRegistry, GlobalListContents> for Worker {
    fn event(
        _: &mut Self,
        _: &WlRegistry,
        _: <WlRegistry as Proxy>::Event,
        _: &GlobalListContents,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
    }
}

impl Dispatch<WlSeat, ()> for Worker {
    fn event(
        _: &mut Self,
        _: &WlSeat,
        _: <WlSeat as Proxy>::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
    }
}

impl Dispatch<ExtDataControlManagerV1, ()> for Worker {
    fn event(
        _: &mut Self,
        _: &ExtDataControlManagerV1,
        _: <ExtDataControlManagerV1 as Proxy>::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
    }
}
impl Dispatch<ZwlrDataControlManagerV1, ()> for Worker {
    fn event(
        _: &mut Self,
        _: &ZwlrDataControlManagerV1,
        _: <ZwlrDataControlManagerV1 as Proxy>::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
    }
}

impl Dispatch<ExtDataControlDeviceV1, usize> for Worker {
    fn event(
        state: &mut Self,
        _: &ExtDataControlDeviceV1,
        event: <ExtDataControlDeviceV1 as Proxy>::Event,
        _: &usize,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            ext_data_control_device_v1::Event::DataOffer { id } => {
                state.offers.insert(Offer::Ext(id), Vec::new());
            }
            ext_data_control_device_v1::Event::Selection { id } => {
                state.selection(id.map(Offer::Ext))
            }
            ext_data_control_device_v1::Event::Finished => state.lost = true,
            _ => {}
        }
    }
    event_created_child!(Worker, ExtDataControlDeviceV1, [ext_data_control_device_v1::EVT_DATA_OFFER_OPCODE => (ExtDataControlOfferV1, ())]);
}

impl Dispatch<ZwlrDataControlDeviceV1, usize> for Worker {
    fn event(
        state: &mut Self,
        _: &ZwlrDataControlDeviceV1,
        event: <ZwlrDataControlDeviceV1 as Proxy>::Event,
        _: &usize,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            zwlr_data_control_device_v1::Event::DataOffer { id } => {
                state.offers.insert(Offer::Wlr(id), Vec::new());
            }
            zwlr_data_control_device_v1::Event::Selection { id } => {
                state.selection(id.map(Offer::Wlr))
            }
            zwlr_data_control_device_v1::Event::Finished => state.lost = true,
            _ => {}
        }
    }
    event_created_child!(Worker, ZwlrDataControlDeviceV1, [zwlr_data_control_device_v1::EVT_DATA_OFFER_OPCODE => (ZwlrDataControlOfferV1, ())]);
}

impl Dispatch<ExtDataControlOfferV1, ()> for Worker {
    fn event(
        state: &mut Self,
        proxy: &ExtDataControlOfferV1,
        event: <ExtDataControlOfferV1 as Proxy>::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let ext_data_control_offer_v1::Event::Offer { mime_type } = event {
            state
                .offers
                .entry(Offer::Ext(proxy.clone()))
                .or_default()
                .push(mime_type);
        }
    }
}
impl Dispatch<ZwlrDataControlOfferV1, ()> for Worker {
    fn event(
        state: &mut Self,
        proxy: &ZwlrDataControlOfferV1,
        event: <ZwlrDataControlOfferV1 as Proxy>::Event,
        _: &(),
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        if let zwlr_data_control_offer_v1::Event::Offer { mime_type } = event {
            state
                .offers
                .entry(Offer::Wlr(proxy.clone()))
                .or_default()
                .push(mime_type);
        }
    }
}

impl Dispatch<ExtDataControlSourceV1, Payloads> for Worker {
    fn event(
        state: &mut Self,
        proxy: &ExtDataControlSourceV1,
        event: <ExtDataControlSourceV1 as Proxy>::Event,
        values: &Payloads,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            ext_data_control_source_v1::Event::Send { mime_type, fd } => {
                state.start_writer(values, mime_type, fd)
            }
            ext_data_control_source_v1::Event::Cancelled => proxy.destroy(),
            _ => {}
        }
    }
}
impl Dispatch<ZwlrDataControlSourceV1, Payloads> for Worker {
    fn event(
        state: &mut Self,
        proxy: &ZwlrDataControlSourceV1,
        event: <ZwlrDataControlSourceV1 as Proxy>::Event,
        values: &Payloads,
        _: &Connection,
        _: &QueueHandle<Self>,
    ) {
        match event {
            zwlr_data_control_source_v1::Event::Send { mime_type, fd } => {
                state.start_writer(values, mime_type, fd)
            }
            zwlr_data_control_source_v1::Event::Cancelled => proxy.destroy(),
            _ => {}
        }
    }
}

/// Write all of `bytes` to a reader that never pauses longer than `stall`.
fn write_bounded(fd: OwnedFd, bytes: &[u8], stall: Duration, cancel: &AtomicBool) -> bool {
    if fcntl_setfl(&fd, OFlags::NONBLOCK).is_err() {
        return false;
    }
    let end = Instant::now() + SEND_LIMIT;
    let mut deadline = Instant::now() + stall;
    let mut written = 0;
    while written < bytes.len() {
        if cancel.load(Ordering::Acquire) {
            return false;
        }
        match write(&fd, &bytes[written..]) {
            Ok(0) => return false,
            Ok(count) => {
                written += count;
                deadline = (Instant::now() + stall).min(end);
            }
            Err(Errno::AGAIN) => {
                let Some(remaining) = deadline.checked_duration_since(Instant::now()) else {
                    return false;
                };
                let timeout = remaining.min(WRITER_POLL_QUANTUM);
                let Ok(timeout) = rustix::time::Timespec::try_from(timeout) else {
                    return false;
                };
                let mut fds = [PollFd::new(&fd, PollFlags::OUT)];
                if poll(&mut fds, Some(&timeout)).is_err()
                    || !fds[0].revents().contains(PollFlags::OUT)
                {
                    continue;
                }
            }
            Err(_) => return false,
        }
    }
    true
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::process::{Command as ProcessCommand, Stdio};
    use wl_clipboard_rs::copy::{MimeSource, MimeType, Options, Source};

    #[test]
    fn only_an_image_may_exceed_the_inline_limit() {
        let oversized = vec![0; copypaste_ipc::MAX_CONTENT_BYTES + 1];
        let served = |name| Served::new(vec![(vec![name], oversized.clone())], false);
        assert!(!served("text/plain;charset=utf-8").valid());
        assert!(served("image/png").valid());
    }

    #[test]
    fn one_source_answers_every_name_of_a_form_with_its_single_copy() {
        let served = Served::new(
            vec![
                formats::text_form("text"),
                (vec!["text/html"], b"<b>text</b>".to_vec()),
            ],
            true,
        );
        assert_eq!(served.forms.len(), 3, "text, HTML and the secret hint");
        assert_eq!(served.get("UTF8_STRING"), Some(b"text".as_slice()));
        assert_eq!(served.get("text/html"), Some(b"<b>text</b>".as_slice()));
        assert_eq!(served.get(SECRET_HINT), Some(b"secret".as_slice()));
        assert_eq!(served.get("image/png"), None);
    }

    #[test]
    fn stalled_recipient_cancels_a_nonblocking_source_writer() {
        let (_reader, writer) = UnixStream::pair().expect("socket pair");
        let cancel = AtomicBool::new(false);
        let started = Instant::now();
        assert!(!write_bounded(
            writer.into(),
            &vec![0; 1024 * 1024],
            Duration::from_millis(10),
            &cancel,
        ));
        assert!(started.elapsed() < Duration::from_secs(1));
    }

    #[test]
    fn saturated_wake_coalesces_without_rejecting_the_queued_command() {
        let (_read, mut write) = UnixStream::pair().expect("socket pair");
        write.set_nonblocking(true).expect("nonblocking wake");
        let fill = [0_u8; 8192];
        while write.write(&fill).is_ok() {}
        let sender = Sender {
            commands: Mutex::new(VecDeque::new()),
            wake: Mutex::new(Some(write)),
            shutdown: AtomicBool::new(false),
        };
        let (reply, _received) = mpsc::channel();
        sender
            .send(Command::Read {
                sequence: 1,
                settings: Default::default(),
                reply,
            })
            .expect("a full wake pipe is already a pending wake");
        assert_eq!(sender.commands.lock().unwrap().len(), 1);
    }

    #[test]
    fn command_drain_yields_after_a_fixed_budget() {
        let (_read, write) = UnixStream::pair().expect("socket pair");
        let sender = Sender {
            commands: Mutex::new(VecDeque::new()),
            wake: Mutex::new(Some(write)),
            shutdown: AtomicBool::new(false),
        };
        for _ in 0..=COMMAND_BUDGET {
            let (reply, _received) = mpsc::channel();
            sender
                .send(Command::Read {
                    sequence: 1,
                    settings: Default::default(),
                    reply,
                })
                .expect("queued command");
        }
        assert!(drain_commands(&sender, None));
        assert_eq!(sender.commands.lock().unwrap().len(), 1);
    }

    #[test]
    fn dropping_with_a_full_command_queue_unblocks_the_worker() {
        let dir = tempfile::tempdir().expect("staging directory");
        let clipboard =
            WaylandClipboard::new(dir.path(), Default::default()).expect("Wayland adapter");
        let sender = Arc::clone(&clipboard.sender);
        let mut pending = sender.commands.lock().expect("command queue");
        for _ in 0..COMMAND_CAPACITY {
            let (reply, _received) = mpsc::channel();
            pending.push_back(Command::Read {
                sequence: 1,
                settings: Default::default(),
                reply,
            });
        }
        assert_eq!(pending.len(), COMMAND_CAPACITY);
        // Keep the queue mutex while Drop joins. The worker must yield its
        // bounded drain and observe shutdown instead of waiting on this lock.
        let started = Instant::now();
        let dropper = thread::spawn(move || drop(clipboard));
        let deadline = Instant::now() + Duration::from_secs(1);
        while !sender.is_shutdown() && Instant::now() < deadline {
            thread::yield_now();
        }
        assert!(
            sender.is_shutdown(),
            "drop must signal shutdown before joining"
        );
        let (reply, _received) = mpsc::channel();
        assert!(
            sender
                .send(Command::Read {
                    sequence: 2,
                    settings: Default::default(),
                    reply,
                })
                .is_err(),
            "shutdown rejects a flooded command queue"
        );
        dropper.join().expect("clipboard drop");
        assert!(
            started.elapsed() < Duration::from_secs(1),
            "shutdown must not wait for command queue capacity"
        );
    }

    #[test]
    #[ignore = "requires a running native Wayland data-control compositor and wl-clipboard"]
    fn data_control_interoperates_with_independent_wl_clipboard_clients() {
        let dir = tempfile::tempdir().expect("staging directory");
        let mut clipboard =
            WaylandClipboard::new(dir.path(), Default::default()).expect("Wayland adapter");
        let settings = copypaste_ipc::ConfigData::default();
        wait_until_active(&clipboard);

        for (mime, body, content_type, binary) in [
            (
                "text/plain;charset=utf-8",
                b"native text".as_slice(),
                copypaste_ipc::content_type::TEXT,
                false,
            ),
            (
                "text/html",
                b"<b>native html</b>".as_slice(),
                copypaste_ipc::content_type::TEXT,
                false,
            ),
            (
                "text/rtf",
                br"{\rtf1 native rich text}".as_slice(),
                copypaste_ipc::content_type::TEXT,
                false,
            ),
            (
                "image/png",
                b"not-decoded-png-fixture".as_slice(),
                copypaste_ipc::content_type::IMAGE_PNG,
                true,
            ),
            (
                "image/tiff",
                b"not-decoded-tiff-fixture".as_slice(),
                copypaste_ipc::content_type::IMAGE_TIFF,
                true,
            ),
            (
                "text/uri-list",
                b"file:///tmp/copypaste-wayland-fixture.txt\n".as_slice(),
                copypaste_ipc::content_type::FILE,
                true,
            ),
        ] {
            wl_copy(mime, body);
            if matches!(mime, "text/html" | "text/rtf") {
                // wl-copy adds plain-text aliases to rich-text offers. The
                // shared capture contract prefers those aliases over rich text.
                let offered = ProcessCommand::new("wl-paste")
                    .arg("--list-types")
                    .output()
                    .expect("wl-paste is installed");
                assert!(offered.status.success());
                let offered = String::from_utf8(offered.stdout).expect("offered MIME types");
                assert!(offered.lines().any(|value| value == mime));
                assert!(offered
                    .lines()
                    .any(|value| value == "text/plain;charset=utf-8"));
            }
            let capture = wait_capture(&mut clipboard, &settings).expect("external capture");
            assert_eq!(capture.content_type, content_type);
            if content_type == copypaste_ipc::content_type::FILE {
                assert!(capture.file_path.is_some());
                assert!(capture.file_metadata.is_some());
            } else if binary {
                assert_eq!(capture.binary_content.as_deref(), Some(body));
            } else {
                assert_eq!(capture.content.as_bytes(), body);
            }
        }

        clipboard
            .set_contents("owned text", WriteOptions::default())
            .expect("text write");
        assert_eq!(wl_paste("text/plain;charset=utf-8"), b"owned text");
        assert!(!clipboard.changed(), "our marker suppresses the self-write");

        clipboard
            .set_binary_contents(
                "fixture",
                copypaste_ipc::content_type::IMAGE_TIFF,
                b"outbound tiff",
                None,
                WriteOptions::default(),
            )
            .expect("TIFF write");
        assert_eq!(wl_paste("image/tiff"), b"outbound tiff");

        wl_copy("text/plain;charset=utf-8", b"private cursor");
        let private = copypaste_ipc::ConfigData {
            private_mode: true,
            ..Default::default()
        };
        assert!(wait_capture(&mut clipboard, &private).is_none());
        assert!(clipboard
            .poll_with_policy(CapturePolicy::new(&settings))
            .is_none());

        wl_copy_secret_hint();
        assert!(wait_capture(&mut clipboard, &settings).is_none());

        let capped = copypaste_ipc::ConfigData {
            max_text_size_bytes: 4,
            ..Default::default()
        };
        wl_copy("text/plain;charset=utf-8", b"oversized");
        let kept = wait_capture(&mut clipboard, &capped).expect("oversized text kept as a file");
        assert_eq!(kept.content_type, copypaste_ipc::content_type::FILE);
        assert_eq!(clipboard.rejected_too_large_count(), 0);
        wl_copy("text/plain;charset=utf-8", b"next");
        assert_eq!(
            wait_capture(&mut clipboard, &settings)
                .expect("next capture")
                .content,
            "next"
        );
    }

    fn wl_copy(mime: &str, body: &[u8]) {
        let mut child = ProcessCommand::new("wl-copy")
            .args(["--type", mime])
            .stdin(Stdio::piped())
            .spawn()
            .expect("wl-copy is installed");
        child
            .stdin
            .take()
            .expect("wl-copy stdin")
            .write_all(body)
            .expect("wl-copy input");
        assert!(child.wait().expect("wl-copy status").success());
    }

    fn wl_paste(mime: &str) -> Vec<u8> {
        let output = ProcessCommand::new("wl-paste")
            .args(["--no-newline", "--type", mime])
            .output()
            .expect("wl-paste is installed");
        assert!(output.status.success(), "wl-paste failed: {output:?}");
        output.stdout
    }

    fn wl_copy_secret_hint() {
        Options::new()
            .copy_multi(vec![
                MimeSource {
                    source: Source::Bytes(b"private producer".to_vec().into_boxed_slice()),
                    mime_type: MimeType::Specific("text/plain;charset=utf-8".into()),
                },
                MimeSource {
                    source: Source::Bytes(b"secret".to_vec().into_boxed_slice()),
                    mime_type: MimeType::Specific(SECRET_HINT.into()),
                },
            ])
            .expect("multi-MIME secret source");
    }

    fn wait_capture(
        clipboard: &mut WaylandClipboard,
        settings: &copypaste_ipc::ConfigData,
    ) -> Option<Capture> {
        let deadline = Instant::now() + Duration::from_secs(2);
        loop {
            if clipboard.changed() {
                return clipboard.poll_with_policy(CapturePolicy::new(settings));
            }
            if Instant::now() >= deadline {
                return None;
            }
            thread::sleep(Duration::from_millis(10));
        }
    }

    fn wait_until_active(clipboard: &WaylandClipboard) {
        let deadline = Instant::now() + Duration::from_secs(2);
        while !clipboard.active() && Instant::now() < deadline {
            thread::sleep(Duration::from_millis(10));
        }
        assert!(clipboard.active(), "data-control adapter did not activate");
    }
}
