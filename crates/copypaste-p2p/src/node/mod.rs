//! The peer node: everything that has to be running for pairing and sync to
//! work, with no daemon around it.
//!
//! The rest of this crate provides the parts — a Noise channel, a last-write-
//! wins session, an mDNS browser — and deliberately knows nothing about a
//! database. This module owns the parts: the paired-device list, the
//! advertisement, the inbound listener and its concurrency limit, and the
//! pairing, unpairing and sync operations a user drives.
//!
//! It is generic over [`SyncSource`](crate::sync::SyncSource), which is the
//! whole of what it needs from a history. The desktop daemon supplies one over
//! its store; the Android app supplies one over the same core store in its own
//! process. Neither is a `Node` of its own — that is what put pairing out of
//! reach of everything except the daemon binary.
//!
//! # Discovery is a convenience, never a dependency
//!
//! `Discovery::start` returns `Ok` on a host with no multicast — a container,
//! or a corporate network with mDNS filtered. The peer list stays empty,
//! `online` reads false for everyone, and an explicit address still pairs and
//! still syncs. Nothing here treats a discovery failure as an error.

mod activity;
mod channel;
mod dial;
mod error;
mod files;
pub use copypaste_sync_model::files::FileRange;
mod group;
mod journal;
mod listen;
mod pairing;
mod pairing_ceremony;
mod probe;
#[cfg(test)]
mod relay_tests;
mod send;

use std::collections::{HashMap, HashSet, VecDeque};
use std::net::SocketAddr;
use std::sync::atomic::{AtomicBool, AtomicI64, AtomicU64, Ordering};
use std::sync::{Arc, Condvar, Mutex, RwLock};
use std::time::{Duration, Instant};

use tokio::sync::broadcast::error::RecvError;
#[cfg(test)]
use tokio::sync::oneshot;
use tokio::sync::Semaphore;
use tokio_util::sync::CancellationToken;
use tracing::{debug, warn};

use crate::discovery::{DiscoveredPeer, Discovery};
use crate::peers::{CursorSession, CursorStore, Peer, PeerStore, DEFAULT_CURSOR_FILE_NAME};
use crate::protocol::{ItemSummary, SyncItem};
use crate::sync::{SyncError, SyncSource};
use crate::{AuthenticatedDeviceProfile, DeviceProfile};

pub use channel::{NoiseChannel, READ_TIMEOUT, SESSION_TIMEOUT};
pub use error::NodeError;
pub use listen::{bind, listen};
pub use pairing::{
    PairingInvite, PairingPeer, PairingPhase, PairingRole, PairingStatus, PAIRING_CONFIRM_TIMEOUT,
    PAIRING_INVITE_TTL,
};
pub use probe::{AuthenticatedReachability, ProbeState, PROBE_FAILURE_FRESH_MS, PROBE_FRESH_MS};
pub use send::SendOutcome;

#[derive(Clone)]
pub struct SyncCycle {
    cancel: Arc<Mutex<CancellationToken>>,
    #[cfg(test)]
    pause: Arc<Mutex<Option<CommitPause>>>,
}

#[cfg(test)]
#[derive(Clone)]
pub(crate) struct CommitPause {
    entered_tx: Arc<Mutex<Option<oneshot::Sender<()>>>>,
    entered_rx: Arc<Mutex<Option<oneshot::Receiver<()>>>>,
    release_tx: Arc<Mutex<Option<oneshot::Sender<()>>>>,
    release_rx: Arc<Mutex<Option<oneshot::Receiver<()>>>>,
}

#[cfg(test)]
impl CommitPause {
    pub(crate) async fn wait_entered(&self) {
        let entered_rx = self
            .entered_rx
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .take()
            .expect("commit pause was already observed");
        entered_rx.await.expect("commit pause was dropped");
    }

    pub(crate) fn release(&self) {
        self.release_tx
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .take()
            .expect("commit pause was already released")
            .send(())
            .expect("commit pause was dropped");
    }
}

impl SyncCycle {
    #[must_use]
    pub fn new() -> Self {
        Self {
            cancel: Arc::new(Mutex::new(CancellationToken::new())),
            #[cfg(test)]
            pause: Arc::new(Mutex::new(None)),
        }
    }

    pub fn set_enabled(&self, enabled: bool) {
        let mut cancel = self
            .cancel
            .lock()
            .unwrap_or_else(|error| error.into_inner());
        if enabled {
            if cancel.is_cancelled() {
                *cancel = CancellationToken::new();
            }
        } else {
            cancel.cancel();
        }
    }

    #[must_use]
    pub fn cancel_token(&self) -> CancellationToken {
        self.cancel
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .clone()
    }

    pub(crate) fn commit<T>(
        &self,
        cancel: &CancellationToken,
        action: impl FnOnce() -> T,
    ) -> Option<T> {
        let _cycle = self
            .cancel
            .lock()
            .unwrap_or_else(|error| error.into_inner());
        (!cancel.is_cancelled() && !_cycle.is_cancelled()).then(action)
    }

    #[cfg(test)]
    pub(crate) fn pause_before_commit(&self) -> CommitPause {
        let pause = CommitPause {
            entered_tx: Arc::new(Mutex::new(None)),
            entered_rx: Arc::new(Mutex::new(None)),
            release_tx: Arc::new(Mutex::new(None)),
            release_rx: Arc::new(Mutex::new(None)),
        };
        let (entered_tx, entered_rx) = oneshot::channel();
        let (release_tx, release_rx) = oneshot::channel();
        *pause
            .entered_tx
            .lock()
            .unwrap_or_else(|error| error.into_inner()) = Some(entered_tx);
        *pause
            .entered_rx
            .lock()
            .unwrap_or_else(|error| error.into_inner()) = Some(entered_rx);
        *pause
            .release_tx
            .lock()
            .unwrap_or_else(|error| error.into_inner()) = Some(release_tx);
        *pause
            .release_rx
            .lock()
            .unwrap_or_else(|error| error.into_inner()) = Some(release_rx);
        *self.pause.lock().unwrap_or_else(|error| error.into_inner()) = Some(pause.clone());
        pause
    }

    #[cfg(test)]
    pub(crate) async fn wait_before_commit(&self) {
        let pause = self
            .pause
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .take();
        if let Some(pause) = pause {
            pause
                .entered_tx
                .lock()
                .unwrap_or_else(|error| error.into_inner())
                .take()
                .expect("commit pause was already entered")
                .send(())
                .expect("commit pause observer was dropped");
            let release_rx = pause
                .release_rx
                .lock()
                .unwrap_or_else(|error| error.into_inner())
                .take()
                .expect("commit pause was already released");
            release_rx.await.expect("commit pause releaser was dropped");
        }
    }
}

impl Default for SyncCycle {
    fn default() -> Self {
        Self::new()
    }
}

/// How many peers may be mid-session at once, inbound.
///
/// A session holds a database connection's worth of work and a decrypted batch
/// in memory, and a device has a handful of peers, not hundreds. Connections
/// past the limit are dropped without a handshake: refusing early tells an
/// unauthenticated dialler nothing it did not already know from the open port.
pub(super) const MAX_CONCURRENT_PEER_SESSIONS: usize = 4;

const DISCOVERY_INTEREST_MS: i64 = 60_000;
const AUTHENTICATED_PROFILE_TTL_MS: i64 = 5 * 60_000;
const AUTHENTICATED_PROFILE_PERSIST_INTERVAL_MS: i64 = AUTHENTICATED_PROFILE_TTL_MS / 2;
const DISCOVERY_CANDIDATE_COOLDOWN: Duration = Duration::from_secs(60);
const MAX_DISCOVERY_ATTEMPTS_PER_PAIRING: usize = 1;
const MAX_UNVERIFIED_DISCOVERY_ATTEMPTS: usize = 4;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum DialCandidateSource {
    Discovery,
    Persisted,
    Relay,
}

#[derive(Clone, Debug)]
pub(crate) struct DialCandidate {
    pub endpoint: crate::transport::Endpoint,
    pub source: DialCandidateSource,
}

impl DialCandidate {
    fn tcp(addr: SocketAddr, source: DialCandidateSource) -> Self {
        Self {
            endpoint: crate::transport::Endpoint::Tcp(addr),
            source,
        }
    }

    /// The direct address, or `None` for a relayed candidate.
    pub(crate) fn addr(&self) -> Option<SocketAddr> {
        match &self.endpoint {
            crate::transport::Endpoint::Tcp(addr) => Some(*addr),
            crate::transport::Endpoint::Relay(_) => None,
        }
    }
}

/// An authenticated listener endpoint, never an inbound connection's source port.
#[derive(Clone, Copy)]
struct ListenerEndpoint(SocketAddr);

impl ListenerEndpoint {
    fn dialled(addr: SocketAddr) -> Self {
        Self(addr)
    }

    fn advertised(addr: SocketAddr) -> Option<Self> {
        crate::netif::is_dialable(&addr).then_some(Self(addr))
    }
}

#[derive(Clone, Debug, PartialEq, Eq, Hash)]
struct DiscoveryCandidateKey {
    pairing_id: String,
    addr: SocketAddr,
}

#[derive(Default)]
struct DiscoveryCandidateCooldowns {
    endpoint_failures: HashMap<DiscoveryCandidateKey, Instant>,
    pairing_attempts: HashMap<String, VecDeque<Instant>>,
    global_attempts: VecDeque<Instant>,
}

/// A lease on one established sync attempt.
///
/// The pairing store remains the authority for future handshakes. This lease
/// is narrower: it lets an unpair or revocation stop a session which already
/// authenticated with a key that has just been removed. Dropping it removes
/// only this attempt, never another simultaneous direction of the same
/// pairing.
struct ActiveSync<'a> {
    node: &'a Node,
    pairing_id: String,
    id: u64,
    state: Arc<ActiveSyncState>,
}

impl ActiveSync<'_> {
    fn cancelled(&self) -> CancellationToken {
        self.state.cancel.clone()
    }
}

/// Cancellation plus a bounded in-flight source-operation count.
///
/// A session cancellation can interrupt awaits immediately, but a store batch
/// is synchronous once it starts. Removal therefore cancels first, then waits
/// for only that already-running source call to return before acknowledging the
/// action. The registry lock is never held during that wait.
struct ActiveSyncState {
    cancel: CancellationToken,
    operations: Mutex<usize>,
    drained: Condvar,
}

impl ActiveSyncState {
    fn new() -> Self {
        Self {
            cancel: CancellationToken::new(),
            operations: Mutex::new(0),
            drained: Condvar::new(),
        }
    }

    fn enter_operation(self: &Arc<Self>) -> Option<ActiveSourceOperation> {
        let mut operations = self
            .operations
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if self.cancel.is_cancelled() {
            return None;
        }
        *operations += 1;
        Some(ActiveSourceOperation {
            state: Arc::clone(self),
        })
    }

    fn cancel(&self) {
        self.cancel.cancel();
    }

    fn drain(&self) {
        let mut operations = self
            .operations
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        while *operations != 0 {
            operations = self
                .drained
                .wait(operations)
                .unwrap_or_else(|poisoned| poisoned.into_inner());
        }
    }
}

struct ActiveSourceOperation {
    state: Arc<ActiveSyncState>,
}

impl Drop for ActiveSourceOperation {
    fn drop(&mut self) {
        let mut operations = self
            .state
            .operations
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        *operations = operations.saturating_sub(1);
        if *operations == 0 {
            self.state.drained.notify_all();
        }
    }
}

/// A narrow adapter that fences each synchronous source call against removal.
/// It deliberately does not hold a guard across any network await.
struct ActiveSyncSource<'a, S> {
    source: &'a S,
    active: &'a ActiveSync<'a>,
    /// `None` for a manual send, which moves no cursor.
    cursor: Option<&'a CursorSession<'a>>,
    relay: Option<String>,
}

impl<S: SyncSource> ActiveSyncSource<'_, S> {
    fn operation(&self) -> Result<ActiveSourceOperation, SyncError> {
        self.active
            .state
            .enter_operation()
            .ok_or(SyncError::Cancelled)
    }
}

struct ActiveDeferredFileSource {
    source: Box<dyn crate::sync::DeferredFileSource>,
    state: Arc<ActiveSyncState>,
}
impl crate::sync::DeferredFileSource for ActiveDeferredFileSource {
    fn read_chunk(&mut self) -> Result<Vec<u8>, SyncError> {
        let _operation = self.state.enter_operation().ok_or(SyncError::Cancelled)?;
        self.source.read_chunk()
    }
    fn verify(&mut self) -> Result<(), SyncError> {
        let _operation = self.state.enter_operation().ok_or(SyncError::Cancelled)?;
        self.source.verify()
    }
}

// A method left to its default would hide the source's own from every session.
#[deny(clippy::missing_trait_methods)]
impl<S: SyncSource> SyncSource for ActiveSyncSource<'_, S> {
    fn relay_offer(&self) -> Option<String> {
        self.relay.clone()
    }
    fn deferred_file(
        &self,
        id: &str,
    ) -> Result<Option<Box<dyn crate::sync::DeferredFileSource>>, SyncError> {
        let _operation = self.operation()?;
        Ok(self.source.deferred_file(id)?.map(|source| {
            Box::new(ActiveDeferredFileSource {
                source,
                state: Arc::clone(&self.active.state),
            }) as Box<dyn crate::sync::DeferredFileSource>
        }))
    }
    fn observe_file_transfer(
        &self,
        id: &str,
        peer: &str,
    ) -> Option<Box<dyn crate::sync::FileTransferObserver>> {
        self.source.observe_file_transfer(id, peer)
    }
    fn summary_workspace(&self) -> Result<Box<dyn crate::sync::SummaryWorkspace>, SyncError> {
        let _operation = self.operation()?;
        self.source.summary_workspace()
    }
    fn file_chunk(&self, id: &str, sha256: &str, index: u64) -> Result<Vec<u8>, SyncError> {
        let _operation = self.operation()?;
        self.source.file_chunk(id, sha256, index)
    }
    fn file_size(&self, id: &str, sha256: &str) -> Result<u64, SyncError> {
        let _operation = self.operation()?;
        self.source.file_size(id, sha256)
    }
    fn stored_sizes(
        &self,
        ids: &[String],
    ) -> Result<std::collections::HashMap<String, u64>, SyncError> {
        let _operation = self.operation()?;
        self.source.stored_sizes(ids)
    }
    fn observe_member_transfer(
        &self,
        id: &str,
        file: u32,
        peer: &str,
    ) -> Option<Box<dyn crate::sync::FileTransferObserver>> {
        self.source.observe_member_transfer(id, file, peer)
    }
    fn deferred_member(
        &self,
        id: &str,
        file: u32,
    ) -> Result<Option<Box<dyn crate::sync::DeferredFileSource>>, SyncError> {
        let _operation = self.operation()?;
        Ok(self.source.deferred_member(id, file)?.map(|source| {
            Box::new(ActiveDeferredFileSource {
                source,
                state: Arc::clone(&self.active.state),
            }) as Box<dyn crate::sync::DeferredFileSource>
        }))
    }
    fn member_chunk(
        &self,
        id: &str,
        file: u32,
        sha256: &str,
        index: u64,
    ) -> Result<Vec<u8>, SyncError> {
        let _operation = self.operation()?;
        self.source.member_chunk(id, file, sha256, index)
    }
    fn member_size(&self, id: &str, file: u32, sha256: &str) -> Result<u64, SyncError> {
        let _operation = self.operation()?;
        self.source.member_size(id, file, sha256)
    }
    fn device_id(&self) -> String {
        self.source.device_id()
    }

    fn device_name(&self) -> String {
        self.source.device_name()
    }

    fn withheld_from(
        &self,
        peer_device_id: &str,
        ids: &[String],
    ) -> Result<std::collections::HashSet<String>, SyncError> {
        let _operation = self.operation()?;
        self.source.withheld_from(peer_device_id, ids)
    }

    fn accepts_from(&self, peer_device_id: &str, item: &mut SyncItem) -> bool {
        self.source.accepts_from(peer_device_id, item)
    }

    fn outside_retention(
        &self,
        peer_device_id: &str,
        clips: &[ItemSummary],
    ) -> Result<HashSet<String>, SyncError> {
        let _operation = self.operation()?;
        self.source.outside_retention(peer_device_id, clips)
    }

    fn expecting(&self, from_ms: i64) {
        self.source.expecting(from_ms);
        if let Some(cursor) = self.cursor {
            cursor.expecting(from_ms);
        }
    }

    fn hide_partial_forms(&self, peer_device_id: &str, items: &mut [ItemSummary]) {
        self.source.hide_partial_forms(peer_device_id, items);
    }

    fn auto_sync_paused(&self, peer_device_id: Option<&str>) -> bool {
        self.source.auto_sync_paused(peer_device_id)
    }

    fn device_profile(&self) -> DeviceProfile {
        self.source.device_profile()
    }

    fn summaries(&self, since_ms: i64) -> Result<Vec<ItemSummary>, SyncError> {
        let _operation = self.operation()?;
        self.source.summaries(since_ms)
    }

    fn local_summaries(&self, ids: &[String]) -> Result<Vec<ItemSummary>, SyncError> {
        let _operation = self.operation()?;
        self.source.local_summaries(ids)
    }

    fn fetch(&self, ids: &[String]) -> Result<Vec<SyncItem>, SyncError> {
        let _operation = self.operation()?;
        self.source.fetch(ids)
    }

    fn attach_forms(&self, peer_device_id: &str, item: &mut SyncItem) -> Result<(), SyncError> {
        let _operation = self.operation()?;
        self.source.attach_forms(peer_device_id, item)
    }

    fn apply(&self, item: SyncItem) -> Result<bool, SyncError> {
        Ok(self.apply_batch(vec![item])?.pop().unwrap_or(false))
    }

    /// The other peers are owed what a batch stored, whatever becomes of the
    /// session that brought it.
    fn apply_batch(&self, items: Vec<SyncItem>) -> Result<Vec<bool>, SyncError> {
        let _operation = self.operation()?;
        let stamps: Vec<i64> = items.iter().map(SyncItem::listed_from).collect();
        // The app can die before the note below. A session told the cursors
        // what it expects; for a manual send nothing else knows.
        let unknown = stamps.iter().copied().min();
        if let Some(floor) = unknown.filter(|_| self.cursor.is_none()) {
            let ActiveSync {
                node, pairing_id, ..
            } = self.active;
            node.cursors.note_applied(pairing_id, floor);
        }
        let stored = self.source.apply_batch(items)?;
        let applied = stamps
            .into_iter()
            .zip(&stored)
            .filter(|(_, stored)| **stored);
        if let Some(floor) = applied.map(|(stamp, _)| stamp).min() {
            let ActiveSync {
                node, pairing_id, ..
            } = self.active;
            node.sync_activity.local_changed(Some(pairing_id));
            node.cursors.note_applied(pairing_id, floor);
        }
        Ok(stored)
    }

    fn summary_page(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: usize,
        organization_kinds: u32,
    ) -> Result<Vec<ItemSummary>, SyncError> {
        let _operation = self.operation()?;
        self.source
            .summary_page(since_ms, after_id, limit, organization_kinds)
    }
}

impl Drop for ActiveSync<'_> {
    fn drop(&mut self) {
        let mut active = self
            .node
            .active_syncs
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if let Some(sessions) = active.get_mut(&self.pairing_id) {
            sessions.remove(&self.id);
            if sessions.is_empty() {
                active.remove(&self.pairing_id);
            }
        }
    }
}

/// Everything the peer half of a device shares.
///
/// Constructed once and never rebuilt; no field is optional except
/// `discovery`, where `None` is a decision (the user turned LAN visibility
/// off) rather than a degraded state.
pub struct Node {
    group_profile: std::sync::OnceLock<DeviceProfile>,
    sync_activity: Arc<activity::SyncActivity>,
    peers: PeerStore,
    cursors: CursorStore,
    discovery: Option<Discovery>,
    /// The port [`listen`] binds, which is what a pairing tells a peer to dial.
    port: u16,
    /// The address of the listener that is actually running.  A configured
    /// port is not an endpoint: tests, Android and a failed bind can all have
    /// a different answer.
    listen_addr: RwLock<Option<SocketAddr>>,
    bound_addr: RwLock<Option<SocketAddr>>,
    /// Whether a session has run over `listen_addr`. Until then it is a guess
    /// between this device's interfaces.
    listen_addr_used: AtomicBool,
    own_addrs: crate::netif::LocalAddrs,
    sessions: Arc<Semaphore>,
    file_transfers: Semaphore,
    /// Established or dialling history sessions, indexed by the non-secret
    /// pairing id. A removal cancels every direction that already holds its
    /// authenticated transport; new handshakes are still controlled by
    /// [`PeerStore`].
    active_syncs: Mutex<HashMap<String, HashMap<u64, Arc<ActiveSyncState>>>>,
    next_active_sync: AtomicU64,
    browse_until_ms: AtomicI64,
    lan_visible: AtomicBool,
    pairing: pairing::PairingManager,
    profiles: RwLock<HashMap<String, AuthenticatedDeviceProfile>>,
    reachability: RwLock<HashMap<String, AuthenticatedReachability>>,
    reachability_recorded: tokio::sync::Notify,
    /// Peers that became reachable again and still need a session.
    returned: Mutex<HashSet<String>>,
    returned_recorded: tokio::sync::Notify,
    probe_flights: Mutex<HashSet<String>>,
    callers: Mutex<HashSet<String>>,
    /// Earliest renewal for a peer whose last probe authenticated but was not
    /// acknowledged. Its presence stays unmeasured, which is otherwise due at
    /// once, so this bounds the renewal of a peer failing above transport.
    probe_retry_at: Mutex<HashMap<String, i64>>,
    probes: Arc<Semaphore>,
    discovery_candidate_cooldowns: Mutex<DiscoveryCandidateCooldowns>,
    relay: crate::relay::RelayClient,
}

impl std::fmt::Debug for Node {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("Node")
            .field("port", &self.port)
            .field("peers", &self.peers.len())
            .finish_non_exhaustive()
    }
}

impl Node {
    #[must_use]
    pub fn new(
        peers: PeerStore,
        discovery: Option<Discovery>,
        port: u16,
        lan_visible: bool,
    ) -> Self {
        let cursors = CursorStore::open(
            &peers
                .path()
                .parent()
                .unwrap_or_else(|| std::path::Path::new("."))
                .join(DEFAULT_CURSOR_FILE_NAME),
        );
        cursors.retain(
            &peers
                .list()
                .iter()
                .map(|peer| peer.pairing_id.clone())
                .collect::<Vec<_>>(),
        );
        let node = Self {
            group_profile: std::sync::OnceLock::new(),
            sync_activity: activity::SyncActivity::open(Some(
                peers.path().with_file_name("sync-log.json"),
            )),
            peers,
            cursors,
            discovery,
            port,
            listen_addr: RwLock::new(None),
            bound_addr: RwLock::new(None),
            listen_addr_used: AtomicBool::new(false),
            own_addrs: crate::netif::LocalAddrs::default(),
            sessions: Arc::new(Semaphore::new(MAX_CONCURRENT_PEER_SESSIONS)),
            file_transfers: Semaphore::new(1),
            active_syncs: Mutex::new(HashMap::new()),
            next_active_sync: AtomicU64::new(1),
            browse_until_ms: AtomicI64::new(0),
            lan_visible: AtomicBool::new(lan_visible),
            pairing: pairing::PairingManager::new(),
            profiles: RwLock::new(HashMap::new()),
            reachability: RwLock::new(HashMap::new()),
            reachability_recorded: tokio::sync::Notify::new(),
            returned: Mutex::new(HashSet::new()),
            returned_recorded: tokio::sync::Notify::new(),
            probe_flights: Mutex::new(HashSet::new()),
            callers: Mutex::new(HashSet::new()),
            probe_retry_at: Mutex::new(HashMap::new()),
            probes: Arc::new(Semaphore::new(MAX_CONCURRENT_PEER_SESSIONS)),
            discovery_candidate_cooldowns: Mutex::new(DiscoveryCandidateCooldowns::default()),
            relay: crate::relay::RelayClient::new(),
        };
        if let Some(discovery) = &node.discovery {
            discovery.set_listener_port(0);
        }
        node.republish();
        node
    }

    #[must_use]
    pub fn peers(&self) -> &PeerStore {
        &self.peers
    }

    #[must_use]
    pub fn relay(&self) -> &crate::relay::RelayClient {
        &self.relay
    }

    /// Whether any route to `peer` exists now: a LAN address or the relay.
    #[must_use]
    pub fn reachable(&self, peer: &Peer) -> bool {
        !self.dial_candidates(peer).is_empty() || self.relay.route(&peer.psk).is_some()
    }

    pub(crate) fn relay_registrations(&self) -> crate::relay::Registrations {
        let invitation = self
            .pairing
            .invitation_candidate()
            .and_then(|candidate| self.relay.invitation_id(&candidate.code));
        crate::relay::Registrations {
            psks: self
                .peers
                .psks()
                .iter()
                .map(|candidate| zeroize::Zeroizing::new(candidate.psk))
                .collect(),
            invitation,
        }
    }

    pub fn sync_status(&self, enabled: bool) -> copypaste_ipc::SyncStatus {
        let mut status = self.sync_activity.snapshot(&self.peers.list(), enabled);
        status.relay = self.relay.status().into();
        status.relay_offer = self.relay.offer();
        for peer in &mut status.peers {
            let known = self.peers.get(&peer.pairing_id);
            let relayed = known
                .as_ref()
                .is_some_and(|known| self.relay.route(&known.psk).is_some());
            peer.address_known = relayed
                || known
                    .as_ref()
                    .is_some_and(|known| !self.dial_candidates(known).is_empty());
            peer.checking |= self
                .probe_flights
                .lock()
                .unwrap_or_else(|error| error.into_inner())
                .contains(&peer.pairing_id);
            peer.connection = self
                .authenticated_reachability(&peer.pairing_id)
                .map(|observation| match observation.state_at(crate::now_ms()) {
                    ProbeState::Online => copypaste_ipc::DevicePresence::Online,
                    ProbeState::Offline => copypaste_ipc::DevicePresence::Offline,
                    ProbeState::Unknown => copypaste_ipc::DevicePresence::Unknown,
                })
                .unwrap_or_default();
            // Relay presence is authenticated by the pairing key and kept
            // current by the relay, so it stands in for a LAN probe.
            if relayed {
                peer.connection = copypaste_ipc::DevicePresence::Online;
            }
        }
        status
    }

    fn note_authenticated(&self, pairing_id: &str) -> bool {
        self.sync_activity.authenticated(pairing_id);
        self.record_reachability(
            pairing_id,
            AuthenticatedReachability::online(None, crate::now_ms()),
        )
    }

    pub fn subscribe_sync_changes(&self) -> tokio::sync::watch::Receiver<()> {
        self.sync_activity.subscribe()
    }

    #[must_use]
    pub fn cursors(&self) -> &CursorStore {
        &self.cursors
    }

    /// Re-exchange full history with every peer, so versions a sync policy
    /// passed over are offered again.
    pub fn rewind_sync(&self) {
        for peer in self.peers().list() {
            self.cursors.rewind(&peer.pairing_id);
        }
        self.sync_activity.local_changed(None);
    }

    /// Makes a locally written version visible below every peer's cursor.
    pub fn note_local_version(&self, floor_ms: i64) {
        self.sync_activity.local_changed(None);
        self.cursors.note_local(floor_ms);
    }

    /// Register a history session only while this pairing is still present.
    ///
    /// The active-session lock also serialises this check with [`unpair`](Self::unpair)
    /// and [`revoke`](Self::revoke). Once either operation returns success, an
    /// already registered session has a cancelled token and no late caller can
    /// register against the removed pairing.
    fn begin_active_sync(&self, pairing_id: &str) -> Option<ActiveSync<'_>> {
        let mut active = self
            .active_syncs
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        if self.pairing.is_pending_pairing(pairing_id)
            || !self.peers.is_current_credential(pairing_id)
        {
            return None;
        }
        self.peers.get(pairing_id)?;
        let id = self.next_active_sync.fetch_add(1, Ordering::Relaxed);
        let state = Arc::new(ActiveSyncState::new());
        active
            .entry(pairing_id.to_string())
            .or_default()
            .insert(id, Arc::clone(&state));
        Some(ActiveSync {
            node: self,
            pairing_id: pairing_id.to_string(),
            id,
            state,
        })
    }

    /// Run a terminal bookkeeping write only while this session still belongs
    /// to a live pairing. Holding the same lock as removal means an acknowledged
    /// unpair or revocation cannot be followed by cursor/profile/presence writes
    /// from a session that finished at the same instant.
    fn commit_active_sync<T>(
        &self,
        active_sync: &ActiveSync<'_>,
        write: impl FnOnce() -> T,
    ) -> Option<T> {
        let active = self
            .active_syncs
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        (!active_sync.state.cancel.is_cancelled()
            // Removal becomes durable before cancellation is delivered outside
            // this lock. Do not commit through that narrow delivery interval.
            && self.peers.get(&active_sync.pairing_id).is_some()
            && active
                .get(&active_sync.pairing_id)
                .is_some_and(|sessions| sessions.contains_key(&active_sync.id)))
        .then(write)
    }

    fn cancel_active_syncs_locked(
        active: &HashMap<String, HashMap<u64, Arc<ActiveSyncState>>>,
        pairing_id: &str,
    ) -> Vec<Arc<ActiveSyncState>> {
        if let Some(sessions) = active.get(pairing_id) {
            return sessions.values().cloned().collect();
        }
        Vec::new()
    }

    #[must_use]
    pub fn discovery(&self) -> Option<&Discovery> {
        self.discovery.as_ref()
    }

    #[must_use]
    pub fn port(&self) -> u16 {
        self.port
    }

    /// Bind and publish the actual listener before any client can request it.
    pub fn bind_listener(&self) -> std::io::Result<std::net::TcpListener> {
        let listener = bind(self.port)?;
        self.set_listen_addr(listener.local_addr()?);
        Ok(listener)
    }

    /// Everything currently visible on the LAN. Empty when discovery is off or
    /// degraded, which is never an error: an explicit address always works.
    #[must_use]
    pub fn seen(&self) -> Vec<DiscoveredPeer> {
        self.note_discovery_interest();
        self.discovery
            .as_ref()
            .map(Discovery::peers)
            .unwrap_or_default()
    }

    pub fn note_discovery_interest(&self) {
        let now = crate::now_ms();
        let until = now.saturating_add(DISCOVERY_INTEREST_MS);
        if self.browse_until_ms.fetch_max(until, Ordering::Relaxed) <= now {
            self.reachability_recorded.notify_one();
        }
        self.reconcile_discovery();
    }

    pub fn set_lan_visibility(&self, visible: bool) {
        if self.lan_visible.swap(visible, Ordering::Relaxed) != visible {
            self.reconcile_discovery();
        }
    }

    pub fn reconcile_discovery(&self) {
        let Some(discovery) = self.discovery.as_ref() else {
            return;
        };
        if self.wants_discovery() != discovery.is_running() {
            self.republish();
        }
    }

    fn wants_discovery(&self) -> bool {
        self.lan_visible.load(Ordering::Relaxed)
            && (!self.peers.is_empty() || self.pairing.is_active() || self.devices_watched())
    }

    /// Whether someone looked at the device list within the last minute.
    fn devices_watched(&self) -> bool {
        !self.devices_watched_for(crate::now_ms()).is_zero()
    }

    fn devices_watched_for(&self, now_ms: i64) -> Duration {
        let until_ms = self.browse_until_ms.load(Ordering::Relaxed);
        Duration::from_millis(u64::try_from(until_ms.saturating_sub(now_ms)).unwrap_or(0))
    }

    /// Whether this peer has opened a sync session to this device since the
    /// node started. Such a peer brings its own changes.
    #[must_use]
    pub fn peer_calls(&self, pairing_id: &str) -> bool {
        self.callers
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .contains(pairing_id)
    }

    fn note_caller(&self, pairing_id: &str) {
        self.callers
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .insert(pairing_id.to_owned());
    }

    /// Whether a given pairing is visible right now.
    #[must_use]
    pub fn find(&self, pairing_id: &str) -> Option<DiscoveredPeer> {
        let discovery = self.discovery.as_ref()?;
        discovery.find(pairing_id).or_else(|| {
            let peer = self.peers.get(pairing_id)?;
            let identity = self.peers.identity_tag(Some(peer.device_id.as_deref()?))?;
            discovery
                .peers()
                .into_iter()
                .filter(|found| found.group_identity.as_deref() == Some(&identity))
                .max_by_key(|found| found.last_seen_ms)
        })
    }
    pub fn is_paired_discovery(&self, found: &DiscoveredPeer) -> bool {
        found
            .pairing_ids
            .iter()
            .any(|id| self.peers.get(id).is_some())
            || found.group_identity.as_deref().is_some_and(|identity| {
                self.peers.list().iter().any(|peer| {
                    peer.device_id
                        .as_deref()
                        .and_then(|id| self.peers.identity_tag(Some(id)))
                        .as_deref()
                        == Some(identity)
                })
            })
    }

    /// Candidate endpoints for one trusted pairing, in freshness order.
    ///
    /// mDNS is only an address hint: every candidate still has to complete the
    /// pairing's Noise handshake before it can affect peer state. The previous
    /// authenticated address goes first while the current record still lists
    /// it, so an unreachable virtual interface in the record cannot stall the
    /// dial. Otherwise the record leads, which handles DHCP changes.
    #[must_use]
    pub fn dial_candidates(&self, peer: &Peer) -> Vec<SocketAddr> {
        self.dial_candidates_with_sources(peer, false)
            .iter()
            .filter_map(DialCandidate::addr)
            .collect()
    }

    pub(crate) fn dial_candidates_with_sources(
        &self,
        peer: &Peer,
        reserve_discovery: bool,
    ) -> Vec<DialCandidate> {
        let mut candidates = Vec::with_capacity(3);
        if let Some(found) = self.find(&peer.pairing_id) {
            let advertised_last = peer.last_addr.filter(|last_addr| {
                *last_addr == found.addr
                    || self
                        .discovery
                        .as_ref()
                        .is_some_and(|discovery| discovery.advertises(&found, *last_addr))
            });
            if let Some(last_addr) = advertised_last {
                candidates.push(DialCandidate::tcp(
                    last_addr,
                    DialCandidateSource::Persisted,
                ));
            }
            if advertised_last != Some(found.addr)
                && self.discovery_candidate_allowed(&peer.pairing_id, found.addr)
                && (!reserve_discovery
                    || self.reserve_unverified_discovery_candidate(&peer.pairing_id, found.addr))
            {
                candidates.push(DialCandidate::tcp(
                    found.addr,
                    DialCandidateSource::Discovery,
                ));
            }
        }
        // A peer the relay sees but the LAN does not is most likely away: try
        // the relay before a remembered address that may now only time out.
        if let Some(route) = self.relay.route(&peer.psk) {
            candidates.push(DialCandidate {
                endpoint: crate::transport::Endpoint::Relay(route),
                source: DialCandidateSource::Relay,
            });
        }
        if let Some(last_addr) = peer.last_addr {
            if !candidates
                .iter()
                .any(|candidate| candidate.addr() == Some(last_addr))
            {
                candidates.push(DialCandidate::tcp(
                    last_addr,
                    DialCandidateSource::Persisted,
                ));
            }
        }
        candidates
    }

    /// Lets an explicit user rescan retry a current mDNS address once. It does
    /// not touch trusted persisted endpoints, pairing credentials, or any other
    /// liveness observation.
    pub fn clear_discovery_candidate_cooldowns(&self) {
        let mut cooldowns = self
            .discovery_candidate_cooldowns
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        cooldowns.endpoint_failures.clear();
        cooldowns.pairing_attempts.clear();
        cooldowns.global_attempts.clear();
    }

    pub(crate) fn record_discovery_candidate_failure(&self, pairing_id: &str, addr: SocketAddr) {
        let now = Instant::now();
        let mut cooldowns = self
            .discovery_candidate_cooldowns
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        Self::prune_discovery_candidate_cooldowns(&mut cooldowns, now);
        cooldowns.endpoint_failures.insert(
            DiscoveryCandidateKey {
                pairing_id: pairing_id.to_string(),
                addr,
            },
            now,
        );
    }

    fn discovery_candidate_allowed(&self, pairing_id: &str, addr: SocketAddr) -> bool {
        let now = Instant::now();
        let mut cooldowns = self
            .discovery_candidate_cooldowns
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        Self::prune_discovery_candidate_cooldowns(&mut cooldowns, now);
        let key = DiscoveryCandidateKey {
            pairing_id: pairing_id.to_string(),
            addr,
        };
        !cooldowns.endpoint_failures.contains_key(&key)
            && cooldowns
                .pairing_attempts
                .get(pairing_id)
                .is_none_or(|attempts| attempts.len() < MAX_DISCOVERY_ATTEMPTS_PER_PAIRING)
            && cooldowns.global_attempts.len() < MAX_UNVERIFIED_DISCOVERY_ATTEMPTS
    }

    fn reserve_unverified_discovery_candidate(&self, pairing_id: &str, addr: SocketAddr) -> bool {
        let now = Instant::now();
        let mut cooldowns = self
            .discovery_candidate_cooldowns
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        Self::prune_discovery_candidate_cooldowns(&mut cooldowns, now);
        let key = DiscoveryCandidateKey {
            pairing_id: pairing_id.to_string(),
            addr,
        };
        if cooldowns.endpoint_failures.contains_key(&key)
            || cooldowns
                .pairing_attempts
                .get(pairing_id)
                .is_some_and(|attempts| attempts.len() >= MAX_DISCOVERY_ATTEMPTS_PER_PAIRING)
            || cooldowns.global_attempts.len() >= MAX_UNVERIFIED_DISCOVERY_ATTEMPTS
        {
            return false;
        }
        cooldowns
            .pairing_attempts
            .entry(pairing_id.to_string())
            .or_default()
            .push_back(now);
        cooldowns.global_attempts.push_back(now);
        true
    }

    fn prune_discovery_candidate_cooldowns(
        cooldowns: &mut DiscoveryCandidateCooldowns,
        now: Instant,
    ) {
        cooldowns.endpoint_failures.retain(|_, failed_at| {
            now.saturating_duration_since(*failed_at) < DISCOVERY_CANDIDATE_COOLDOWN
        });
        cooldowns.pairing_attempts.retain(|_, attempts| {
            while attempts.front().is_some_and(|attempted_at| {
                now.saturating_duration_since(*attempted_at) >= DISCOVERY_CANDIDATE_COOLDOWN
            }) {
                attempts.pop_front();
            }
            !attempts.is_empty()
        });
        while cooldowns
            .global_attempts
            .front()
            .is_some_and(|attempted_at| {
                now.saturating_duration_since(*attempted_at) >= DISCOVERY_CANDIDATE_COOLDOWN
            })
        {
            cooldowns.global_attempts.pop_front();
        }
    }

    #[must_use]
    pub fn authenticated_profile(&self, pairing_id: &str) -> Option<AuthenticatedDeviceProfile> {
        let now = crate::now_ms();
        let mut profiles = self
            .profiles
            .write()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        profiles.retain(|_, observed| now < observed.fresh_until_ms);
        if let Some(observed) = profiles.get(pairing_id).cloned() {
            return Some(observed);
        }
        self.peers.get(pairing_id).and_then(|peer| {
            peer.profile
                .clone()
                .map(|profile| AuthenticatedDeviceProfile {
                    profile,
                    observed_at_ms: peer.profile_observed_at_ms,
                    fresh_until_ms: peer
                        .profile_observed_at_ms
                        .saturating_add(AUTHENTICATED_PROFILE_TTL_MS),
                })
        })
    }

    pub(crate) fn record_authenticated_profile(
        &self,
        pairing_id: &str,
        profile: Option<&DeviceProfile>,
    ) {
        let Some(profile) = profile else {
            return;
        };
        let observed_at_ms = crate::now_ms();
        self.profiles
            .write()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .insert(
                pairing_id.to_string(),
                AuthenticatedDeviceProfile {
                    profile: profile.clone(),
                    observed_at_ms,
                    fresh_until_ms: observed_at_ms.saturating_add(AUTHENTICATED_PROFILE_TTL_MS),
                },
            );
        let Some(peer) = self.peers.get(pairing_id) else {
            return;
        };
        // Every session and probe re-observes the profile. The in-memory map
        // above holds the exact time; disk only needs the restart fallback to
        // stay within its freshness window, so skip the encrypted rewrite.
        if peer.profile.as_ref() == Some(profile)
            && observed_at_ms.saturating_sub(peer.profile_observed_at_ms)
                < AUTHENTICATED_PROFILE_PERSIST_INTERVAL_MS
        {
            return;
        }
        let updated = Peer {
            pairing_id: peer.pairing_id.clone(),
            device_id: peer.device_id.clone(),
            name: peer.name.clone(),
            psk: peer.psk,
            last_addr: peer.last_addr,
            last_seen_ms: peer.last_seen_ms,
            profile: Some(profile.clone()),
            profile_observed_at_ms: observed_at_ms,
        };
        match self.peers.touch(updated) {
            Ok(true) => {}
            Ok(false) => debug!(pairing_id, "profile observation outlived its pairing"),
            Err(error) => warn!(%error, "could not persist an authenticated device profile"),
        }
    }

    /// The most recent authenticated probe observation for a pairing.
    ///
    /// Callers use [`AuthenticatedReachability::state_at`] to retain Offline
    /// during renewal while expired Online observations fail closed to Unknown.
    #[must_use]
    pub fn authenticated_reachability(
        &self,
        pairing_id: &str,
    ) -> Option<AuthenticatedReachability> {
        self.reachability
            .read()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .get(pairing_id)
            .cloned()
    }

    pub(crate) fn record_reachability(
        &self,
        pairing_id: &str,
        observation: AuthenticatedReachability,
    ) -> bool {
        let mut reachability = self
            .reachability
            .write()
            .unwrap_or_else(|poisoned| poisoned.into_inner());
        // An inbound probe proves presence but cannot measure our round trip.
        // Keep a current local measurement without extending its lifetime.
        if observation.state == ProbeState::Online
            && observation.latency_ms.is_none()
            && reachability.get(pairing_id).is_some_and(|previous| {
                previous.latency_ms.is_some() && previous.is_current_at(observation.observed_at_ms)
            })
        {
            return false;
        }
        // Compared as shown: an expired Online reads as Unknown until now.
        let changed = reachability
            .get(pairing_id)
            .is_none_or(|old| old.state_at(observation.observed_at_ms) != observation.state);
        reachability.insert(pairing_id.to_string(), observation);
        drop(reachability);
        self.reachability_recorded.notify_one();
        if changed {
            self.sync_activity.connection_changed();
        }
        changed
    }

    /// Whether the last attempt to reach this peer failed and nothing has
    /// proved it present since.
    fn unreachable(&self, pairing_id: &str) -> bool {
        match self
            .authenticated_reachability(pairing_id)
            .map(|observation| observation.state_at(crate::now_ms()))
        {
            Some(ProbeState::Online) => false,
            Some(ProbeState::Offline) => true,
            Some(ProbeState::Unknown) | None => self.sync_activity.waiting(pairing_id),
        }
    }

    fn note_returned(&self, pairing_id: &str) {
        self.returned
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .insert(pairing_id.to_owned());
        self.returned_recorded.notify_one();
    }

    /// Resolves with the peers that became reachable since the last call.
    pub async fn returned_peers(&self) -> HashSet<String> {
        loop {
            self.returned_recorded.notified().await;
            let returned = std::mem::take(
                &mut *self
                    .returned
                    .lock()
                    .unwrap_or_else(|poisoned| poisoned.into_inner()),
            );
            if !returned.is_empty() {
                return returned;
            }
        }
    }

    /// Notices an unreachable peer whose mDNS record comes back while nobody
    /// watches the devices, so no probe runs. `on_change` tells whoever does
    /// watch them about any record that came or left. Never resolves.
    async fn follow_appearances(&self, on_change: impl Fn(bool)) {
        let Some(discovery) = self.discovery.as_ref() else {
            return std::future::pending().await;
        };
        let mut changed = discovery.subscribe_changed();
        loop {
            let id = match changed.recv().await {
                Ok(id) => id,
                Err(RecvError::Lagged(_)) => continue,
                Err(RecvError::Closed) => return std::future::pending().await,
            };
            if self.devices_watched() {
                on_change(true);
            }
            for peer in self.peers.list() {
                if self.unreachable(&peer.pairing_id)
                    && self
                        .find(&peer.pairing_id)
                        .is_some_and(|found| found.discovery_id == id)
                {
                    self.note_returned(&peer.pairing_id);
                }
            }
        }
    }

    /// Re-advertise after the set of pairings changed.
    ///
    /// Best-effort by construction: a new pairing must not fail because mDNS is
    /// unavailable, and the address the user was given still works.
    pub fn republish(&self) {
        self.relay.registrations_changed();
        let ids: Vec<String> = self
            .peers
            .list()
            .into_iter()
            // Cloned rather than moved out: `Peer` has a `Drop` that wipes its
            // key, so its fields cannot be destructured.
            .map(|peer| peer.pairing_id.clone())
            .collect();
        let Some(discovery) = self.discovery.as_ref() else {
            return;
        };
        discovery.set_group_identity(self.peers.identity_tag(None));
        if !self.wants_discovery() {
            discovery.stop();
            return;
        }
        if let Err(e) = discovery.publish(&ids) {
            debug!(error = %e, "could not republish the discovery record");
        }
    }

    pub fn set_device_name(&self, device_name: &str) {
        let Some(discovery) = self.discovery.as_ref() else {
            return;
        };
        if let Err(e) = discovery.set_device_name(device_name) {
            warn!(error = %e, "could not update the discovery device name");
            return;
        }
        self.republish();
    }

    /// Where a peer should dial this device, when that can be determined.
    #[must_use]
    pub fn listen_addr(&self) -> Option<String> {
        self.listen_addr
            .read()
            .unwrap_or_else(|error| error.into_inner())
            .as_ref()
            .map(ToString::to_string)
    }

    fn session_listen_addr(&self, local_addr: Option<SocketAddr>) -> Option<String> {
        let bound = (*self
            .bound_addr
            .read()
            .unwrap_or_else(|error| error.into_inner()))?;
        let advertised = if bound.ip().is_unspecified() {
            local_addr
                .filter(|addr| addr.is_ipv4() == bound.is_ipv4())
                .map(|addr| SocketAddr::new(addr.ip(), bound.port()))
        } else {
            Some(bound)
        }
        .filter(crate::netif::is_dialable);
        if let Some(advertised) = advertised {
            self.adopt_listen_addr(advertised);
            Some(advertised.to_string())
        } else {
            self.listen_addr()
        }
    }

    /// Keep one address for the membership while it is still this device's own.
    /// A device on several networks runs sessions over all of them, and every
    /// change of this address is a membership change that wakes each peer.
    fn adopt_listen_addr(&self, addr: SocketAddr) {
        let mut held = self
            .listen_addr
            .write()
            .unwrap_or_else(|error| error.into_inner());
        let settled = self.listen_addr_used.swap(true, Ordering::Relaxed)
            && held.is_some_and(|held| {
                held.port() == addr.port() && self.own_addrs.is_local(held.ip(), crate::now_ms())
            });
        if !settled {
            *held = Some(addr);
        }
    }

    pub(crate) fn set_listen_addr(&self, addr: SocketAddr) {
        self.listen_addr_used.store(false, Ordering::Relaxed);
        *self
            .bound_addr
            .write()
            .unwrap_or_else(|error| error.into_inner()) = Some(addr);
        let advertised = if addr.ip().is_unspecified() {
            crate::netif::routable_ip()
                .filter(|ip| ip.is_ipv4() == addr.is_ipv4())
                .map(|ip| SocketAddr::new(ip, addr.port()))
        } else {
            Some(addr)
        };
        *self
            .listen_addr
            .write()
            .unwrap_or_else(|error| error.into_inner()) = advertised;
        if let Some(discovery) = &self.discovery {
            discovery.set_listener_port(addr.port());
        }
        self.republish();
    }

    /// The peer port is closed: discovery must not start again with it, or the
    /// next port would look like another device with the same name.
    pub fn note_listener_closed(&self) {
        if let Some(discovery) = &self.discovery {
            discovery.set_listener_port(0);
        }
    }

    /// Forget a peer. `Ok(false)` when there was no such pairing.
    ///
    /// Local and unilateral: the other device keeps its half until it also
    /// unpairs, which is why this cannot fail on an unreachable peer. What it
    /// does do is remove the pre-shared key from the listener's candidate list,
    /// so that pairing can no longer authenticate here.
    pub fn unpair(&self, pairing_id: &str) -> Result<bool, NodeError> {
        let (removed, active_sessions) = {
            // Keep removal and session cancellation in one critical section:
            // a dialler that read its Peer before the click cannot register a
            // new live session after this returns success.
            let active = self
                .active_syncs
                .lock()
                .unwrap_or_else(|poisoned| poisoned.into_inner());
            let removed = self.peers.remove(pairing_id).map_err(|e| {
                warn!(error = %e, "could not remove a pairing");
                NodeError::PeerStore
            })?;
            let active_sessions = if removed {
                Self::cancel_active_syncs_locked(&active, pairing_id)
            } else {
                Vec::new()
            };
            (removed, active_sessions)
        };
        for session in &active_sessions {
            session.cancel();
        }
        for session in &active_sessions {
            session.drain();
        }
        if removed {
            self.forget_peer_state(pairing_id);
            self.republish();
        }
        Ok(removed)
    }

    /// Permanently cut off a pairing and remove all cached non-secret state.
    pub fn revoke(&self, pairing_id: &str, now_ms: i64) -> Result<bool, NodeError> {
        let (removed, active_sessions) = {
            // `revoke` can succeed for an id not currently stored. It must
            // still cancel a session that authenticated just before the bar
            // was made durable.
            let active = self
                .active_syncs
                .lock()
                .unwrap_or_else(|poisoned| poisoned.into_inner());
            let removed = self.peers.revoke(pairing_id, now_ms).map_err(|error| {
                warn!(%error, "could not revoke a pairing");
                NodeError::PeerStore
            })?;
            let active_sessions = Self::cancel_active_syncs_locked(&active, pairing_id);
            (removed, active_sessions)
        };
        for session in &active_sessions {
            session.cancel();
        }
        for session in &active_sessions {
            session.drain();
        }
        self.forget_peer_state(pairing_id);
        self.republish();
        Ok(removed)
    }

    /// Shared cleanup for local actions and imported group removals.
    fn forget_peer_state(&self, pairing_id: &str) {
        self.sync_activity.forget(pairing_id);
        self.cursors.forget(pairing_id);
        self.profiles
            .write()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .remove(pairing_id);
        self.reachability
            .write()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .remove(pairing_id);
        self.probe_flights
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .remove(pairing_id);
        self.probe_retry_at
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .remove(pairing_id);
        self.callers
            .lock()
            .unwrap_or_else(|poisoned| poisoned.into_inner())
            .remove(pairing_id);
        let mut cooldowns = self
            .discovery_candidate_cooldowns
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        cooldowns
            .endpoint_failures
            .retain(|key, _| key.pairing_id != pairing_id);
        cooldowns.pairing_attempts.remove(pairing_id);
    }

    /// Record that a session with this peer succeeded.
    ///
    /// The name comes off the wire and is cosmetic — never an identity — so it
    /// is only taken when the peer offered one.
    fn touch_peer(
        &self,
        peer: &Peer,
        device_id: Option<&str>,
        addr: Option<ListenerEndpoint>,
        name: Option<&str>,
    ) {
        // A sync or probe may have refreshed authenticated metadata after its
        // caller captured `peer`. Re-read the stored record so that a stale
        // snapshot cannot erase a newer profile observation.
        let current = self
            .peers
            .get(&peer.pairing_id)
            .unwrap_or_else(|| peer.clone());
        let updated = Peer {
            pairing_id: current.pairing_id.clone(),
            device_id: device_id
                .map(str::to_string)
                .or_else(|| current.device_id.clone()),
            name: match name {
                Some(name) if !name.trim().is_empty() => name.to_string(),
                _ => current.name.clone(),
            },
            // `[u8; 32]` is `Copy`, so this reads the field rather than moving
            // out of a type that has a `Drop` (see `peers::Peer`).
            psk: current.psk,
            last_addr: addr.map(|addr| addr.0).or(current.last_addr),
            last_seen_ms: crate::now_ms(),
            profile: current.profile.clone(),
            profile_observed_at_ms: current.profile_observed_at_ms,
        };
        match self.peers.touch(updated) {
            Ok(true) => {}
            Ok(false) => debug!(
                pairing_id = %peer.pairing_id,
                "a session outlived its pairing; not recording it"
            ),
            Err(e) => warn!(error = %e, "could not record a successful peer session"),
        }
    }
}

/// A peer always has *some* name: the list is unreadable otherwise, and the
/// real one arrives with the first hello.
#[must_use]
pub fn placeholder_name(name: &str) -> String {
    let trimmed = name.trim();
    if trimmed.is_empty() {
        "unnamed device".to_string()
    } else {
        trimmed.chars().take(64).collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::atomic::{AtomicUsize, Ordering as AtomicOrdering};
    use std::sync::mpsc;
    use std::thread;

    fn node() -> (Node, tempfile::TempDir) {
        let dir = tempfile::tempdir().unwrap();
        let peers =
            PeerStore::open(&dir.path().join("peers.json"), &crate::peers::testutil::KEY).unwrap();
        (Node::new(peers, None, 0, true), dir)
    }

    fn node_with_discovery() -> (Node, tempfile::TempDir, std::net::TcpListener) {
        let dir = tempfile::tempdir().unwrap();
        let peers =
            PeerStore::open(&dir.path().join("peers.json"), &crate::peers::testutil::KEY).unwrap();
        let discovery = Discovery::dormant("test device", 0).expect("a valid device name");
        {
            let node = Node::new(peers, Some(discovery), 0, true);
            let listener = node.bind_listener().unwrap();
            (node, dir, listener)
        }
    }

    #[test]
    fn session_advertisement_uses_the_real_bound_port_and_route() {
        let (node, _dir) = node();
        let listener = node.bind_listener().unwrap();
        let port = listener.local_addr().unwrap().port();
        *node.listen_addr.write().unwrap() = None;
        let local: SocketAddr = "192.168.1.2:60000".parse().unwrap();
        assert_eq!(
            node.session_listen_addr(Some(local)),
            Some(format!("192.168.1.2:{port}"))
        );
        assert_eq!(node.listen_addr(), Some(format!("192.168.1.2:{port}")));
        assert_ne!(port, 0);
    }

    /// The group roster carries this address. If it followed every session, a
    /// device on two networks would announce a membership change per session,
    /// and each announcement wakes every peer into another session.
    #[test]
    fn sessions_over_two_interfaces_do_not_change_the_membership_again() {
        let (mut node, _dir) = node();
        node.own_addrs = crate::netif::LocalAddrs::holding(
            vec![
                "192.168.1.2".parse().unwrap(),
                "100.64.0.2".parse().unwrap(),
            ],
            crate::now_ms(),
        );
        let port = node.bind_listener().unwrap().local_addr().unwrap().port();
        let source = crate::sync::testutil::TestSource::new("local", Vec::new());
        let lan = "192.168.1.2:60000".parse().unwrap();
        let vpn = "100.64.0.2:60000".parse().unwrap();
        node.session_listen_addr(Some(lan));
        node.prepare_group(&source).unwrap();
        let settled = node.peers().group_revision();
        for _ in 0..3 {
            assert_eq!(
                node.session_listen_addr(Some(vpn)),
                Some(format!("100.64.0.2:{port}")),
                "each peer is still told the address it reached"
            );
            node.prepare_group(&source).unwrap();
            node.session_listen_addr(Some(lan));
            node.prepare_group(&source).unwrap();
        }
        assert_eq!(node.peers().group_revision(), settled);

        node.own_addrs =
            crate::netif::LocalAddrs::holding(vec!["100.64.0.2".parse().unwrap()], crate::now_ms());
        node.session_listen_addr(Some(vpn));
        assert_eq!(node.listen_addr(), Some(format!("100.64.0.2:{port}")));
    }

    #[test]
    fn an_explicit_bind_is_not_replaced_by_another_network_interface() {
        let (node, _dir) = node();
        node.set_listen_addr("127.0.0.1:47654".parse().unwrap());
        assert_eq!(
            node.session_listen_addr(Some("192.168.1.2:60000".parse().unwrap())),
            Some("127.0.0.1:47654".into())
        );
    }

    fn browsing(node: &Node) -> bool {
        node.discovery().expect("a discovery handle").is_running()
    }

    #[test]
    fn a_device_with_nothing_to_discover_does_not_run_mdns() {
        let (node, _dir, _listener) = node_with_discovery();
        assert!(!browsing(&node));
    }

    #[test]
    fn an_active_invite_keeps_this_device_discoverable() {
        let (node, _dir, _listener) = node_with_discovery();
        assert!(node.peers().list().is_empty());
        node.pair_create_invite().expect("mint a pairing");
        assert!(browsing(&node));
    }

    #[test]
    fn cancelling_the_last_invite_stops_mdns() {
        let (node, _dir, _listener) = node_with_discovery();
        node.pair_create_invite().expect("mint a pairing");
        assert!(browsing(&node));

        assert_eq!(node.pair_cancel().phase, PairingPhase::Cancelled);
        assert!(!browsing(&node));
    }

    #[test]
    fn looking_at_the_lan_starts_mdns_on_a_device_with_no_peers() {
        let (node, _dir, _listener) = node_with_discovery();
        assert!(node.seen().is_empty());
        assert!(browsing(&node));
    }

    #[test]
    fn mdns_stops_again_once_nobody_is_looking() {
        let (node, _dir, _listener) = node_with_discovery();
        assert!(node.seen().is_empty());
        assert!(browsing(&node));

        node.browse_until_ms.store(0, Ordering::Relaxed);
        node.reconcile_discovery();
        assert!(!browsing(&node));
    }

    /// No probe runs while nobody watches the devices, so the record that a
    /// returning device announces is what names it.
    #[tokio::test]
    async fn only_an_unreachable_peer_returns_with_its_mdns_record() {
        let (node, _dir, _listener) = node_with_discovery();
        let peer = |name: &str| Peer {
            pairing_id: crate::PairingToken::generate().pairing_id(),
            device_id: None,
            name: name.into(),
            psk: [name.len() as u8; crate::transport::TOKEN_LEN],
            last_addr: None,
            last_seen_ms: 0,
            profile: None,
            profile_observed_at_ms: 0,
        };
        let (away, near) = (peer("away"), peer("nearby"));
        for peer in [&away, &near] {
            node.peers().upsert(peer.clone()).unwrap();
        }
        // The last session failed, long enough ago for its presence to expire.
        node.sync_activity
            .begin(&away.pairing_id)
            .finish(None, None);
        node.sync_activity
            .begin(&near.pairing_id)
            .finish(Some(&crate::sync::SyncStats::default()), None);
        let resolved = |peer: &Peer| DiscoveredPeer {
            group_identity: None,
            discovery_id: peer.name.clone(),
            pairing_ids: vec![peer.pairing_id.clone()],
            name: peer.name.clone(),
            profile: None,
            addr: "192.0.2.7:47654".parse().unwrap(),
            last_seen_ms: crate::now_ms(),
        };
        let returned = async {
            tokio::select! {
                () = node.follow_appearances(|_| panic!("nobody watches")) => unreachable!(),
                returned = node.returned_peers() => returned,
            }
        };
        let announce = async {
            tokio::task::yield_now().await;
            for peer in [&near, &away] {
                node.discovery().unwrap().observe_for_test(resolved(peer));
            }
        };
        let (returned, ()) = tokio::join!(returned, announce);
        assert_eq!(returned, HashSet::from([away.pairing_id.clone()]));
    }

    /// With no paired device nothing is probed, so only these two events keep
    /// the nearby list current.
    #[tokio::test]
    async fn a_shown_device_list_follows_devices_that_come_and_leave_and_keeps_its_watch() {
        let (node, _dir, _listener) = node_with_discovery();
        let node = Arc::new(node);
        let (shown, mut events) = tokio::sync::mpsc::unbounded_channel();
        let (_stop, shutdown) = tokio::sync::watch::channel(false);
        let monitor = Arc::clone(&node).monitor_reachability(
            {
                let shown = shown.clone();
                move |_| shown.send("still shown?").unwrap()
            },
            shutdown,
        );
        let appearances = node.follow_appearances(move |_| shown.send("changed").unwrap());
        let read = async {
            assert!(node.seen().is_empty());
            tokio::task::yield_now().await;
            node.discovery().unwrap().observe_for_test(DiscoveredPeer {
                group_identity: None,
                discovery_id: "nearby".into(),
                pairing_ids: Vec::new(),
                name: "nearby".into(),
                profile: None,
                addr: "192.0.2.7:47654".parse().unwrap(),
                last_seen_ms: crate::now_ms(),
            });
            assert_eq!(events.recv().await, Some("changed"));
            node.discovery().unwrap().remove_for_test("nearby");
            assert_eq!(events.recv().await, Some("changed"));
            let seen = node.seen();
            assert!(seen.iter().all(|peer| peer.discovery_id != "nearby"));

            node.browse_until_ms
                .store(crate::now_ms() + 50, Ordering::Relaxed);
            node.reachability_recorded.notify_one();
            // A real device on this network can come or leave meanwhile.
            while events.recv().await != Some("still shown?") {}
            assert!(!node.devices_watched());
            // Hidden now: nobody reads the list again, and nobody is asked.
            let asked = tokio::time::timeout(Duration::from_millis(1_500), events.recv());
            assert!(asked.await.is_err());
        };
        tokio::select! {
            () = monitor => unreachable!(),
            () = appearances => unreachable!(),
            () = read => {}
        }
    }

    #[test]
    fn a_new_pairing_is_memory_only_before_both_devices_confirm() {
        let (node, _dir) = node();
        let pairing = node.pair_create_invite().unwrap();

        assert!(!pairing.code.is_empty());
        assert_ne!(pairing.code, pairing.pairing_id);

        let code = crate::transport::PairingCode::parse(&pairing.code).expect("a valid short code");
        assert_eq!(code.to_code().len(), 8);
        let candidate = node.pairing_candidate().expect("active invitation");
        assert_eq!(candidate.token.pairing_id, pairing.pairing_id);
        assert!(node.peers().get(&pairing.pairing_id).is_none());
        assert!(node.peers().psks().is_empty());
        assert_eq!(node.pair_progress().phase, PairingPhase::WaitingForPeer);
    }

    /// The code is a secret; nothing may render it but `to_code`.
    #[test]
    fn the_pairing_code_is_redacted_in_debug_output() {
        let (node, _dir) = node();
        let pairing = node.pair_create_invite().unwrap();
        let rendered = format!("{pairing:?}");
        assert!(!rendered.contains(&pairing.code), "{rendered}");
        assert!(rendered.contains(&pairing.pairing_id));
    }

    #[test]
    fn unpairing_removes_the_key_from_the_listeners_candidates() {
        let (node, _dir) = node();
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "laptop".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .unwrap();
        assert_eq!(node.peers().psks().len(), 1);

        assert!(node.unpair(&pairing_id).unwrap());
        assert!(node.peers().psks().is_empty());
        assert!(!node.unpair(&pairing_id).unwrap());
    }

    #[test]
    fn unpair_waits_for_an_inflight_source_batch_and_refuses_the_next_one() {
        struct BlockingSource {
            entered: mpsc::Sender<()>,
            release: Mutex<mpsc::Receiver<()>>,
            writes: AtomicUsize,
        }

        impl SyncSource for BlockingSource {
            fn device_id(&self) -> String {
                "local".into()
            }

            fn device_name(&self) -> String {
                "Local".into()
            }

            fn summaries(&self, _: i64) -> Result<Vec<ItemSummary>, SyncError> {
                Ok(Vec::new())
            }

            fn local_summaries(&self, _: &[String]) -> Result<Vec<ItemSummary>, SyncError> {
                Ok(Vec::new())
            }

            fn fetch(&self, _: &[String]) -> Result<Vec<SyncItem>, SyncError> {
                Ok(Vec::new())
            }

            fn apply(&self, _: SyncItem) -> Result<bool, SyncError> {
                unreachable!("the batch path is the storage boundary under test")
            }

            fn apply_batch(&self, items: Vec<SyncItem>) -> Result<Vec<bool>, SyncError> {
                self.entered.send(()).expect("test observes source entry");
                self.release
                    .lock()
                    .expect("release lock")
                    .recv()
                    .expect("test releases source");
                self.writes.fetch_add(1, AtomicOrdering::SeqCst);
                Ok(vec![true; items.len()])
            }
        }

        let (node, _dir) = node();
        let node = Arc::new(node);
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .expect("peer");
        let active = node.begin_active_sync(&pairing_id).expect("active session");
        let (entered_tx, entered_rx) = mpsc::channel();
        let (release_tx, release_rx) = mpsc::channel();
        let source = Arc::new(BlockingSource {
            entered: entered_tx,
            release: Mutex::new(release_rx),
            writes: AtomicUsize::new(0),
        });
        let applying_source = Arc::clone(&source);
        let applying_node = Arc::clone(&node);
        let applying_id = pairing_id.clone();
        let applying = thread::spawn(move || {
            let active = applying_node
                .begin_active_sync(&applying_id)
                .expect("active session");
            ActiveSyncSource {
                source: applying_source.as_ref(),
                active: &active,
                cursor: None,
                relay: None,
            }
            .apply_batch(vec![crate::sync::testutil::item(
                "inflight", 1, "content", "remote",
            )])
        });
        entered_rx
            .recv_timeout(Duration::from_secs(1))
            .expect("the source batch started");

        let node_for_unpair = Arc::clone(&node);
        let id_for_unpair = pairing_id.clone();
        let (done_tx, done_rx) = mpsc::channel();
        let unpair = thread::spawn(move || {
            let result = node_for_unpair.unpair(&id_for_unpair);
            done_tx.send(result).expect("test observes unpair result");
        });
        assert!(
            done_rx.recv_timeout(Duration::from_millis(50)).is_err(),
            "unpair acknowledged while the source batch could still commit"
        );

        release_tx.send(()).expect("release source batch");
        assert_eq!(applying.join().expect("source thread"), Ok(vec![true]));
        assert_eq!(done_rx.recv().expect("unpair result"), Ok(true));
        unpair.join().expect("unpair thread");
        assert_eq!(source.writes.load(AtomicOrdering::SeqCst), 1);

        let refused = ActiveSyncSource {
            source: source.as_ref(),
            active: &active,
            cursor: None,
            relay: None,
        }
        .apply_batch(vec![crate::sync::testutil::item(
            "after", 2, "content", "remote",
        )]);
        assert!(
            refused.is_err(),
            "a later source batch started after unpair"
        );
        assert_eq!(source.writes.load(AtomicOrdering::SeqCst), 1);
    }

    #[test]
    fn active_source_forwards_workspace_and_comparison_lookups() {
        struct ForwardingSource(crate::sync::testutil::TestSource);

        impl SyncSource for ForwardingSource {
            fn device_id(&self) -> String {
                self.0.device_id()
            }
            fn device_name(&self) -> String {
                self.0.device_name()
            }
            fn summaries(&self, since_ms: i64) -> Result<Vec<ItemSummary>, SyncError> {
                self.0.summaries(since_ms)
            }
            fn local_summaries(&self, _: &[String]) -> Result<Vec<ItemSummary>, SyncError> {
                Err(SyncError::Source("comparison lookup forwarded".into()))
            }
            fn summary_workspace(
                &self,
            ) -> Result<Box<dyn crate::sync::SummaryWorkspace>, SyncError> {
                Err(SyncError::Source("workspace factory forwarded".into()))
            }
            fn file_size(&self, _: &str, _: &str) -> Result<u64, SyncError> {
                Err(SyncError::Source("file size lookup forwarded".into()))
            }
            fn fetch(&self, ids: &[String]) -> Result<Vec<SyncItem>, SyncError> {
                self.0.fetch(ids)
            }
            fn apply(&self, item: SyncItem) -> Result<bool, SyncError> {
                self.0.apply(item)
            }
        }

        let source = ForwardingSource(crate::sync::testutil::TestSource::new("local", vec![]));
        let (node, _dir) = node();
        let active = ActiveSync {
            node: &node,
            pairing_id: String::new(),
            id: 0,
            state: Arc::new(ActiveSyncState::new()),
        };
        let guarded = ActiveSyncSource {
            source: &source,
            active: &active,
            cursor: None,
            relay: None,
        };
        assert!(guarded.summary_workspace().is_err());
        assert!(guarded.local_summaries(&[]).is_err());
        assert!(guarded.file_size("file", "hash").is_err());
    }

    /// The tombstone is stored without the later pin stamp it travels with.
    #[test]
    fn a_delete_of_a_pinned_clip_is_owed_to_other_peers_from_its_own_stamp() {
        let (node, _dir) = node();
        let cursors = node.cursors();
        let read = crate::sync::SyncCursor {
            since_ms: 9_000,
            ..Default::default()
        };
        cursors.record_session(&cursors.begin_session("laptop"), read);
        let active = ActiveSync {
            node: &node,
            pairing_id: "phone".into(),
            id: 0,
            state: Arc::new(ActiveSyncState::new()),
        };
        let mut deleted = crate::sync::testutil::tombstone("clip", 5_000, "hash", "phone");
        deleted.pin_updated_at = 8_000;

        ActiveSyncSource {
            source: &crate::sync::testutil::TestSource::new("local", vec![]),
            active: &active,
            cursor: None,
            relay: None,
        }
        .apply_batch(vec![deleted])
        .unwrap();

        assert_eq!(cursors.get("laptop").relay_floor_ms, Some(5_000));
    }

    #[test]
    fn a_removed_pairing_rejects_bookkeeping_before_cancellation_is_delivered() {
        let (node, _dir) = node();
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .unwrap();
        let session = node.begin_active_sync(&pairing_id).unwrap();
        // Model the point where the store removal is durable but the caller
        // has not yet delivered cancellation to the registered session.
        assert!(node.peers.remove(&pairing_id).unwrap());
        assert!(!session.cancelled().is_cancelled());
        let mut wrote = false;
        assert!(node.commit_active_sync(&session, || wrote = true).is_none());
        assert!(!wrote, "removed pairing accepted a late bookkeeping write");
    }

    #[test]
    fn removing_a_pairing_cancels_its_registered_session_before_late_bookkeeping() {
        let (node, _dir) = node();
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .expect("peer");

        let session = node.begin_active_sync(&pairing_id).expect("active session");
        let cancel = session.cancelled();
        assert!(node.unpair(&pairing_id).expect("unpair"));
        assert!(cancel.is_cancelled());
        assert!(
            node.commit_active_sync(&session, || ()).is_none(),
            "a removed pairing accepted late cursor or profile bookkeeping"
        );
    }

    #[test]
    fn revoking_a_pairing_cancels_its_registered_session_before_late_bookkeeping() {
        let (node, _dir) = node();
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .expect("peer");

        let session = node.begin_active_sync(&pairing_id).expect("active session");
        let cancel = session.cancelled();
        assert!(node.revoke(&pairing_id, crate::now_ms()).expect("revoke"));
        assert!(cancel.is_cancelled());
        assert!(
            node.commit_active_sync(&session, || ()).is_none(),
            "a revoked pairing accepted late cursor or profile bookkeeping"
        );
    }

    #[test]
    fn a_stale_session_touch_preserves_a_new_authenticated_profile() {
        let (node, _dir) = node();
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .expect("peer");
        let stale = node.peers().get(&pairing_id).expect("peer");
        let profile = DeviceProfile {
            model: Some("Pixel 9".to_string()),
            ..DeviceProfile::default()
        };

        node.record_authenticated_profile(&pairing_id, Some(&profile));
        node.touch_peer(&stale, None, None, Some("renamed phone"));

        let stored = node.peers().get(&pairing_id).expect("peer after touch");
        assert_eq!(stored.name, "renamed phone");
        assert_eq!(stored.profile.as_ref(), Some(&profile));
        assert!(stored.profile_observed_at_ms > 0);
    }

    #[test]
    fn an_unchanged_fresh_profile_observation_does_not_rewrite_the_peer_file() {
        let (node, dir) = node();
        let path = dir.path().join("peers.json");
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        let profile = DeviceProfile {
            model: Some("Pixel 9".to_string()),
            ..DeviceProfile::default()
        };
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: Some(profile.clone()),
                profile_observed_at_ms: crate::now_ms(),
            })
            .unwrap();
        let before = std::fs::read(&path).unwrap();

        node.record_authenticated_profile(&pairing_id, Some(&profile));

        assert_eq!(std::fs::read(&path).unwrap(), before);
        assert!(node.authenticated_profile(&pairing_id).is_some());
    }

    #[test]
    fn revoking_a_peer_removes_its_durable_and_cached_metadata() {
        let (node, _dir) = node();
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        let profile = DeviceProfile {
            model: Some("Pixel 9".to_string()),
            ..DeviceProfile::default()
        };
        node.peers()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: Some(profile.clone()),
                profile_observed_at_ms: 1,
            })
            .expect("peer");
        node.record_authenticated_profile(&pairing_id, Some(&profile));
        node.record_reachability(
            &pairing_id,
            AuthenticatedReachability::online(Some(5), crate::now_ms()),
        );

        assert!(node.revoke(&pairing_id, crate::now_ms()).expect("revoke"));
        assert!(node.peers().get(&pairing_id).is_none());
        assert!(node.authenticated_profile(&pairing_id).is_none());
        assert!(node.authenticated_reachability(&pairing_id).is_none());
    }

    #[test]
    fn durable_profile_is_available_after_a_node_restart_but_is_not_reachability() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("peers.json");
        let token = crate::transport::PairingToken::generate();
        let pairing_id = token.pairing_id();
        PeerStore::open(&path, &crate::peers::testutil::KEY)
            .unwrap()
            .upsert(Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "phone".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 1,
                profile: Some(DeviceProfile {
                    model: Some("Pixel 9".to_string()),
                    ..DeviceProfile::default()
                }),
                profile_observed_at_ms: 1,
            })
            .unwrap();
        let restarted = Node::new(
            PeerStore::open(&path, &crate::peers::testutil::KEY).unwrap(),
            None,
            0,
            true,
        );

        let profile = restarted
            .authenticated_profile(&pairing_id)
            .expect("durable profile");
        assert_eq!(profile.profile.model.as_deref(), Some("Pixel 9"));
        assert_eq!(profile.observed_at_ms, 1);
        assert!(profile.fresh_until_ms < crate::now_ms());
        assert!(restarted.authenticated_reachability(&pairing_id).is_none());
    }

    #[test]
    fn only_one_pairing_ceremony_runs_at_a_time() {
        let (node, _dir) = node();
        let first = node.pair_create_invite().unwrap();
        assert_eq!(
            node.pair_create_invite().unwrap_err(),
            NodeError::PairingBusy
        );
        node.pair_cancel();
        let second = node.pair_create_invite().unwrap();
        assert_ne!(first.pairing_id, second.pairing_id);
        assert_eq!(node.peers().len(), 0);
    }

    /// Security review F-13. At the cap the user gets a refusal naming the
    /// remedy, not an internal error and not a silently evicted device.
    #[test]
    fn minting_past_the_pairing_cap_is_refused_with_a_reason() {
        let (node, _dir) = node();
        for i in 0..crate::peers::MAX_PAIRINGS {
            let token = crate::transport::PairingToken::generate();
            node.peers()
                .upsert(Peer {
                    pairing_id: token.pairing_id(),
                    device_id: None,
                    name: format!("device-{i}"),
                    psk: token.psk(),
                    last_addr: None,
                    last_seen_ms: 1,
                    profile: None,
                    profile_observed_at_ms: 0,
                })
                .expect("up to the cap");
        }

        let err = node
            .pair_create_invite()
            .expect_err("past the cap must be refused");
        assert_eq!(err, NodeError::TooManyPairings);
        assert!(
            err.is_client_error(),
            "a refusal with a remedy must not read as an internal fault"
        );
        assert!(err.to_string().contains("unpair"), "{err}");

        // Nothing was taken to make room, and unpairing is what unblocks it.
        assert_eq!(node.peers().len(), crate::peers::MAX_PAIRINGS);
        let existing = node.peers().psks()[0].pairing_id.clone();
        assert!(node.unpair(&existing).unwrap());
        node.pair_create_invite()
            .expect("a freed slot must be usable");
    }

    #[test]
    fn a_missing_name_still_reads_as_something() {
        assert_eq!(placeholder_name("   "), "unnamed device");
        assert_eq!(placeholder_name(" laptop "), "laptop");
    }

    #[test]
    fn a_listen_address_is_never_loopback() {
        let (node, _dir) = node();
        if let Some(addr) = node.listen_addr() {
            let parsed: SocketAddr = addr.parse().expect("a socket address");
            assert!(!parsed.ip().is_loopback(), "{addr}");
        }
    }

    /// Nothing is visible without discovery, and that is a normal answer.
    #[test]
    fn a_node_without_discovery_sees_nobody() {
        let (node, _dir) = node();
        assert!(node.seen().is_empty());
        assert!(node.find("whoever").is_none());
        // Republishing must not panic or fail when there is nothing to publish.
        node.republish();
    }
}
