//! Runtime effects for the shared outgoing peer scheduler, and the peer
//! listener and scheduler that run only while sync is on.
use crate::{Runtime, RuntimeError};
use copypaste_p2p::{node::SyncCycle, Peer};
use copypaste_sync::peer_driver::{PeerRound, PeerSyncHost};
use std::collections::HashSet;
use std::future::Future;
use std::sync::{atomic::Ordering, Arc, Mutex};
use std::time::{Duration, Instant};
use tokio::sync::watch;

const BIND_RETRY_MIN: Duration = Duration::from_secs(5);
const BIND_RETRY_MAX: Duration = Duration::from_secs(300);

/// Spaces out the bind attempts request paths make while the peer port is
/// busy: the next attempt's time and the wait that led to it.
#[derive(Default)]
pub(crate) struct BindRetry(Mutex<Option<(Instant, Duration)>>);

impl BindRetry {
    fn due(&self) -> bool {
        crate::locked(&self.0).is_none_or(|(at, _)| Instant::now() >= at)
    }

    /// Doubles the wait up to its ceiling and returns it.
    fn defer(&self) -> Duration {
        let mut next = crate::locked(&self.0);
        let wait = next.map_or(BIND_RETRY_MIN, |(_, wait)| {
            wait.saturating_mul(2).min(BIND_RETRY_MAX)
        });
        *next = Some((Instant::now() + wait, wait));
        wait
    }

    fn clear(&self) {
        *crate::locked(&self.0) = None;
    }
}

/// The outgoing scheduler and, once the port is bound, its accept loop.
/// A session stays in its slot until it is stopped.
pub(crate) struct PeerSession {
    stop: watch::Sender<bool>,
    scheduler: tokio::task::JoinHandle<()>,
    listener: Option<tokio::task::JoinHandle<()>>,
}

impl PeerSession {
    fn handles(&mut self) -> impl Iterator<Item = &mut tokio::task::JoinHandle<()>> {
        std::iter::once(&mut self.scheduler).chain(self.listener.as_mut())
    }
}

/// A host that abandons the wait for a stop still closes the port.
impl Drop for PeerSession {
    fn drop(&mut self) {
        self.handles().for_each(|task| task.abort());
    }
}

/// Clears the listening flag however the accept loop ends, panics included.
struct Listening(Arc<Runtime>);

impl Drop for Listening {
    fn drop(&mut self) {
        self.0.listener_started.store(false, Ordering::Release);
    }
}

impl Runtime {
    /// Forward node changes and follow the sync switch until shutdown, when
    /// the peer session is closed. Returns the task the first time only.
    pub fn start_peer_network(self: &Arc<Self>) -> Option<tokio::task::JoinHandle<()>> {
        if self.peer_supervisor_started.swap(true, Ordering::AcqRel) {
            return None;
        }
        // The caller starts the session for the current state; the follower
        // reacts only to later switches.
        self.p2p
            .driver
            .set_enabled(self.settings.get().sync_enabled);
        let changes = self.forward_changes(self.shutdown.subscribe());
        let follow = Arc::clone(self).follow_sync_switch(self.shutdown.subscribe());
        Some(tokio::spawn(async move {
            tokio::join!(changes, follow);
        }))
    }

    /// While sync is on, serve the peer port and schedule outgoing peer sync.
    /// The scheduler keeps dialling out when the port cannot be bound.
    pub async fn start_peer_session(self: &Arc<Self>) -> Result<(), RuntimeError> {
        let mut slot = self.peer_session.lock().await;
        self.start_peer_session_in(&mut slot)
    }

    /// [`Runtime::start_peer_session`] for request paths: a switch already
    /// in progress is left to finish, so a request never waits on a teardown,
    /// and a busy port is tried again only after a growing wait, so a request
    /// never fails on it.
    pub(crate) fn try_start_peer_session(self: &Arc<Self>) {
        let Ok(mut slot) = self.peer_session.try_lock() else {
            return;
        };
        if self.bind_retry.due() && self.start_peer_session_in(&mut slot).is_err() {
            let wait = self.bind_retry.defer();
            tracing::warn!(
                retry_in_secs = wait.as_secs(),
                "could not bind the peer port; not accepting peers"
            );
        }
    }

    fn start_peer_session_in(
        self: &Arc<Self>,
        slot: &mut Option<PeerSession>,
    ) -> Result<(), RuntimeError> {
        if !self.settings.get().sync_enabled || *self.shutdown.borrow() {
            return Ok(());
        }
        let bound = (!self.listener_started.load(Ordering::Acquire)).then(|| {
            self.p2p
                .node()
                .bind_listener()
                .and_then(tokio::net::TcpListener::from_std)
        });
        let (listener, result) = match bound {
            Some(Ok(listener)) => (Some(listener), Ok(())),
            Some(Err(_)) => (None, Err(RuntimeError::Listener)),
            None => (None, Ok(())),
        };
        match slot {
            Some(session) => {
                if let Some(listener) = listener {
                    session.listener = Some(self.serve(listener, &session.stop));
                }
                if session.scheduler.is_finished() {
                    let stopped = session.stop.subscribe();
                    session.scheduler = tokio::spawn(Arc::clone(self).run_peer_sync(stopped));
                }
            }
            None => {
                let (stop, stopped) = watch::channel(false);
                let listener = listener.map(|listener| self.serve(listener, &stop));
                let scheduler = tokio::spawn(Arc::clone(self).run_peer_sync(stopped));
                *slot = Some(PeerSession {
                    stop,
                    scheduler,
                    listener,
                });
            }
        }
        result
    }

    fn serve(
        self: &Arc<Self>,
        listener: tokio::net::TcpListener,
        stop: &watch::Sender<bool>,
    ) -> tokio::task::JoinHandle<()> {
        self.listener_started.store(true, Ordering::Release);
        self.bind_retry.clear();
        let listening = Listening(Arc::clone(self));
        let stopped = stop.subscribe();
        tokio::spawn(async move {
            Arc::clone(&listening.0).listen(listener, stopped).await;
            drop(listening);
        })
    }

    /// Close the peer port and stop scheduling, waiting until both are down.
    async fn stop_peer_session(&self) {
        let mut slot = self.peer_session.lock().await;
        if let Some(mut session) = slot.take() {
            let _ = session.stop.send(true);
            for task in session.handles() {
                let _ = task.await;
            }
            self.p2p.node().note_listener_closed();
        }
    }

    /// Start or stop the peer session as the sync switch changes.
    async fn follow_sync_switch(self: Arc<Self>, mut shutdown: watch::Receiver<bool>) {
        while !*shutdown.borrow() {
            tokio::select! {
                biased;
                _ = shutdown.changed() => break,
                () = self.p2p.sync_switch_changed() => {}
            }
            if !self.settings.get().sync_enabled {
                self.stop_peer_session().await;
            } else if self.start_peer_session().await.is_err() {
                tracing::warn!("could not bind the peer port; not accepting peers");
            }
        }
        self.stop_peer_session().await;
    }

    /// Accept peer connections until shutdown, serving them from this history.
    pub async fn listen(
        self: Arc<Self>,
        listener: tokio::net::TcpListener,
        shutdown: watch::Receiver<bool>,
    ) {
        let node = Arc::clone(self.p2p.node());
        let source = Arc::clone(&self.source);
        let session = Arc::clone(&self);
        let relay = Arc::clone(&self);
        let probe = self;
        let relay_watch = async move {
            let mut online = relay.p2p.node().relay().subscribe_online();
            let mut status = relay.p2p.node().relay().subscribe_status();
            let mut offer = relay.p2p.node().relay().subscribe_offer();
            loop {
                tokio::select! {
                    changed = online.changed() => {
                        if changed.is_err() {
                            break;
                        }
                        // A paired device just came online on the relay.
                        relay.p2p.wake();
                    }
                    changed = status.changed() => {
                        if changed.is_err() {
                            break;
                        }
                    }
                    changed = offer.changed() => {
                        if changed.is_err() {
                            break;
                        }
                    }
                }
                relay.note_sync_status_changed();
            }
        };
        let listen = copypaste_p2p::node::listen(
            node,
            listener,
            source,
            move |_, outcome| {
                session.remember_device(outcome);
                if outcome.stats.received > 0 {
                    session.note_received_change();
                }
            },
            move |_| probe.note_presence_observed(),
            shutdown,
        );
        tokio::select! {
            () = listen => {}
            () = relay_watch => {}
        }
    }

    /// Forward pairing, sync-status and group transitions that originate in
    /// the node, including an inbound handshake no request started. The
    /// receivers are subscribed before this returns, so no transition between
    /// spawning and the first poll is lost.
    pub fn forward_changes(
        self: &Arc<Self>,
        mut shutdown: watch::Receiver<bool>,
    ) -> impl Future<Output = ()> + Send + 'static {
        let mut pairing = self.p2p.node().subscribe_pairing_changes();
        let mut sync = self.p2p.node().subscribe_sync_changes();
        let mut group = self.p2p.peers().subscribe_group_changes();
        let mut space = self.p2p.peers().subscribe_space_changes();
        let runtime = Arc::clone(self);
        async move {
            loop {
                tokio::select! {
                    _ = shutdown.changed() => return,
                    changed = group.changed() => {
                        if changed.is_err() { return; }
                        runtime.modules.wake_sync();
                        runtime.p2p.wake();
                        runtime.note_peers_changed();
                    },
                    changed = space.changed() => {
                        if changed.is_err() { return; }
                        runtime.note_peers_changed();
                    },
                    changed = sync.changed() => {
                        if changed.is_err() { return; }
                        runtime.note_sync_status_changed();
                    },
                    changed = pairing.changed() => {
                        if changed.is_err() { return; }
                        runtime.note_peers_changed();
                    },
                }
            }
        }
    }

    /// The host's screen went dark or came back; see
    /// [`copypaste_sync::peer_driver::PeerSyncDriver::set_resting`].
    pub fn set_resting(&self, resting: bool) {
        self.p2p.driver.set_resting(resting);
    }

    /// Outgoing peer sync on the shared cadence until shutdown.
    pub async fn run_peer_sync(self: Arc<Self>, shutdown: watch::Receiver<bool>) {
        let driver = Arc::clone(&self.p2p.driver);
        driver.run(Arc::new(RuntimePeerHost(self)), shutdown).await;
    }

    /// One scheduled pass under an already held round permit.
    #[cfg(test)]
    async fn run_peer_round(
        self: &Arc<Self>,
        permit: copypaste_core::sync::RoundGuard,
        shutdown: watch::Receiver<bool>,
    ) {
        self.p2p
            .driver
            .run_round(
                Arc::new(RuntimePeerHost(Arc::clone(self))),
                shutdown,
                permit,
                None,
            )
            .await;
    }
}

pub(crate) struct RuntimePeerHost(pub(crate) Arc<Runtime>);

impl PeerSyncHost for RuntimePeerHost {
    fn enabled(&self) -> bool {
        let settings = self.0.settings.get();
        settings.sync_enabled && !settings.device_sync.paused
    }
    /// Peers paused in the device sync policy wait for a manual action.
    fn peers(&self) -> Vec<Peer> {
        let settings = self.0.settings.get();
        let mut peers = self.0.p2p.peers().list();
        peers.retain(|peer| {
            !settings
                .device_sync
                .auto_sync_paused(peer.device_id.as_deref())
        });
        peers
    }
    fn can_dial(&self, peer: &Peer) -> bool {
        let node = self.0.p2p.node();
        !node.sync_deferred(&peer.pairing_id) && node.reachable(peer)
    }
    async fn returned(&self) -> HashSet<String> {
        self.0.p2p.node().returned_peers().await
    }
    fn reconcile_discovery(&self) {
        self.0.p2p.node().reconcile_discovery();
    }
    async fn sync_peer(&self, peer: Peer, cycle: SyncCycle) -> PeerRound {
        let result = self.0.sync_one(&peer, &cycle).await;
        if result.received > 0 {
            self.0.note_received_change();
        }
        PeerRound {
            moved: u64::from(result.sent) + u64::from(result.received),
            must_poll: result.error.is_none() && !self.0.p2p.node().peer_calls(&peer.pairing_id),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::capture_admission::CaptureKind;
    use crate::tests::{fixture, seed_text};
    use crate::CaptureSourceApp;
    use base64::{engine::general_purpose::STANDARD, Engine as _};
    use copypaste_ipc::EventKind;
    use copypaste_sync::cadence::MIN_POLL_INTERVAL;
    use std::time::Duration;
    use tokio::sync::watch;

    fn peer_at(runtime: &Runtime, name: &str, addr: &str) {
        let token = copypaste_p2p::PairingToken::generate();
        runtime
            .p2p
            .peers()
            .upsert(Peer {
                pairing_id: token.pairing_id(),
                device_id: None,
                name: name.to_string(),
                psk: token.psk(),
                last_addr: Some(addr.parse().expect("a peer address")),
                last_seen_ms: copypaste_core::now_ms(),
                profile: None,
                profile_observed_at_ms: 0,
            })
            .expect("store a peer");
    }

    /// One pass, with a permit of its own and nothing asking for shutdown.
    async fn one_round(state: &Arc<Runtime>) {
        let permit = state.p2p.try_begin_round().expect("no pass in flight");
        let (_tx, rx) = watch::channel(false);
        state.run_peer_round(permit, rx).await;
    }

    #[tokio::test]
    async fn the_loop_stops_on_shutdown() {
        let (state, _dir) = fixture();
        let (tx, rx) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&state).run_peer_sync(rx));
        tx.send(true).unwrap();
        tokio::time::timeout(Duration::from_secs(5), task)
            .await
            .expect("the loop must observe shutdown")
            .expect("no panic");
    }

    #[tokio::test]
    async fn a_capture_wake_survives_an_already_running_manual_round() {
        let (state, _dir) = fixture();
        let peer = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        peer_at(&state, "receiver", &peer.local_addr().unwrap().to_string());
        let held = state.p2p.begin_round().await;
        let (tx, rx) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&state).run_peer_sync(rx));
        state.note_local_change();
        tokio::time::sleep(Duration::from_millis(50)).await;
        drop(held);
        let (stream, _) = tokio::time::timeout(Duration::from_secs(1), peer.accept())
            .await
            .expect("the capture wake must queue rather than wait for a timer")
            .unwrap();
        tx.send(true).unwrap();
        task.await.unwrap();
        drop(stream);
    }

    #[tokio::test]
    async fn a_silent_peer_cannot_delay_other_peers_or_the_next_copy() {
        let (state, _dir) = fixture();
        let first = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let second = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        peer_at(&state, "a-silent", &first.local_addr().unwrap().to_string());
        peer_at(
            &state,
            "b-receiver",
            &second.local_addr().unwrap().to_string(),
        );
        let (tx, rx) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&state).run_peer_sync(rx));
        state.note_local_change();
        let (first_stream, _) = tokio::time::timeout(Duration::from_secs(1), first.accept())
            .await
            .unwrap()
            .unwrap();
        let (second_stream, _) = tokio::time::timeout(Duration::from_secs(1), second.accept())
            .await
            .expect("another peer must be dialled without waiting for the silent peer")
            .unwrap();
        state.note_local_change();
        let (next_stream, _) = tokio::time::timeout(Duration::from_secs(1), second.accept())
            .await
            .expect("the next copy must not wait for an old silent session")
            .unwrap();
        tx.send(true).unwrap();
        task.await.unwrap();
        drop((first_stream, second_stream, next_stream));
    }

    /// The app reads all device state again only for an event without a status,
    /// so a probe must always carry one, and the presence it renewed with it.
    #[tokio::test]
    async fn every_probe_publishes_the_sync_status_and_a_policy_change_does_not() {
        let (state, _dir) = fixture();
        let mut events = state.subscribe_events();
        for _ in 0..2 {
            state.note_presence_observed();
            let event = events.try_recv().unwrap();
            assert_eq!(event.event, EventKind::Peers);
            assert!(event.sync_status.is_some());
        }
        state.note_sync_status_changed();
        assert!(events.try_recv().is_err(), "the revision was published");

        let pause = copypaste_ipc::ConfigPatch {
            device_sync: Some(copypaste_ipc::device_sync::DeviceSyncSettings {
                paused: true,
                ..Default::default()
            }),
            ..Default::default()
        };
        let switch_off = copypaste_ipc::ConfigPatch {
            sync_enabled: Some(false),
            ..Default::default()
        };
        for patch in [pause, switch_off] {
            assert!(
                state
                    .request(1, copypaste_ipc::Method::SetConfig { patch })
                    .await
                    .ok
            );
            let mut reload = false;
            while let Ok(event) = events.try_recv() {
                reload |= event.event == EventKind::Peers && event.sync_status.is_none();
            }
            assert!(reload, "watchers were not told to read devices again");
        }
    }

    /// A round with no peers must not touch the cadence: doubling on "there was
    /// nobody to talk to" would leave a freshly paired device waiting out an
    /// interval it drifted to while it had no peers.
    #[tokio::test]
    async fn a_round_with_no_peers_leaves_the_cadence_alone() {
        let (state, _dir) = fixture();
        one_round(&state).await;
        assert_eq!(state.p2p.idle().interval(), MIN_POLL_INTERVAL);
    }

    /// The wake path a local capture uses: the interval snaps back to the floor
    /// and the loop is rung, rather than the capture waiting out a drifted wait.
    #[tokio::test]
    async fn a_local_change_resets_the_cadence_and_rings_the_loop() {
        let (state, _dir) = fixture();
        for _ in 0..8 {
            state.p2p.idle().note_activity(false);
        }
        assert!(state.p2p.idle().interval() > MIN_POLL_INTERVAL);

        state.note_local_change();
        assert_eq!(state.p2p.idle().interval(), MIN_POLL_INTERVAL);
        tokio::time::timeout(Duration::from_secs(1), state.p2p.wake_signal())
            .await
            .expect("the wake must be waiting for the loop");
    }

    /// Changes made while this device slept are fetched when it wakes, not at
    /// the end of a wait that stood still with the clock.
    #[tokio::test]
    async fn a_system_resume_rings_the_loop() {
        let (state, _dir) = fixture();
        state.resume_waker().resumed();
        tokio::time::timeout(Duration::from_secs(1), state.p2p.wake_signal())
            .await
            .expect("the resume must be waiting for the loop");
    }

    /// A peer that completes the TCP connect and then says nothing. There is no
    /// timeout inside the session, so before the select below this round waited
    /// on it for as long as it stayed quiet — past the app's fifteen-second
    /// quit budget, which then killed the daemon and took the peer flush and
    /// the socket removal with it.
    #[tokio::test]
    async fn a_silent_peer_does_not_hold_shutdown() {
        let (state, _dir) = fixture();
        let silent = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = silent.local_addr().unwrap();
        // Accepted and then never answered, which is what makes it silent
        // rather than merely closed.
        let _accepting = tokio::spawn(async move {
            let mut held = Vec::new();
            while let Ok((stream, _)) = silent.accept().await {
                held.push(stream);
            }
        });
        peer_at(&state, "asleep", &addr.to_string());

        let (tx, rx) = watch::channel(false);
        let permit = state.p2p.try_begin_round().expect("no pass in flight");
        let pass = tokio::spawn({
            let state = Arc::clone(&state);
            async move { state.run_peer_round(permit, rx).await }
        });
        // Long enough for the session to be inside its handshake read.
        tokio::time::sleep(Duration::from_millis(150)).await;
        tx.send(true).unwrap();

        tokio::time::timeout(Duration::from_secs(5), pass)
            .await
            .expect("the round must abandon a silent peer on shutdown")
            .expect("no panic");
    }

    /// The other half of the same rule: cancellation must not become the
    /// ordinary path. A reachable-but-refusing peer still completes the round,
    /// so an unpaired-at-the-far-end device does not look like a shutdown.
    #[tokio::test]
    async fn a_round_nobody_cancels_still_finishes_its_peer_list() {
        let (state, _dir) = fixture();
        // Bound and immediately dropped, so connect is refused rather than left
        // hanging: the round has to come back on its own.
        let closed = tokio::net::TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = closed.local_addr().unwrap();
        drop(closed);
        peer_at(&state, "refusing", &addr.to_string());

        let permit = state.p2p.try_begin_round().expect("no pass in flight");
        let (_tx, rx) = watch::channel(false);
        tokio::time::timeout(Duration::from_secs(20), state.run_peer_round(permit, rx))
            .await
            .expect("a refused peer must not wedge the round");
    }

    async fn set_sync(state: &Arc<Runtime>, enabled: bool) {
        let patch = copypaste_ipc::ConfigPatch {
            sync_enabled: Some(enabled),
            ..Default::default()
        };
        assert!(
            state
                .request(0, copypaste_ipc::Method::SetConfig { patch })
                .await
                .ok
        );
    }

    async fn listening_becomes(state: &Runtime, expected: bool) {
        tokio::time::timeout(Duration::from_secs(5), async {
            while state.listener_started.load(Ordering::Acquire) != expected {
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .expect("the peer port must follow the sync switch");
    }

    /// With sync off nothing binds the peer port or schedules peer rounds;
    /// the switch starts and stops them without a restart.
    #[tokio::test]
    async fn the_peer_session_follows_the_sync_switch() {
        let (state, _dir) = fixture();
        set_sync(&state, false).await;
        state.start_listener().await.unwrap();
        tokio::time::sleep(Duration::from_millis(50)).await;
        assert!(!state.listener_started.load(Ordering::Acquire));
        assert!(state.p2p.listen_addr().is_none());

        set_sync(&state, true).await;
        listening_becomes(&state, true).await;
        assert!(state.p2p.listen_addr().is_some());
        assert!(state
            .peer_session
            .lock()
            .await
            .as_ref()
            .is_some_and(|session| !session.scheduler.is_finished()));

        set_sync(&state, false).await;
        listening_becomes(&state, false).await;
        // The stop holds the slot until both tasks have ended.
        assert!(state.peer_session.lock().await.is_none());
        assert!(state.p2p.listen_addr().is_none());
        state.shutdown();
    }

    /// A busy peer port costs only incoming connections: requests are served
    /// and outgoing sync is scheduled, and request paths leave the port alone
    /// until the wait has passed.
    #[tokio::test]
    async fn a_busy_peer_port_fails_no_request_and_is_retried_after_a_wait() {
        // Below the ephemeral range, so no bind to port 0 or outgoing
        // connection elsewhere is handed the port once it is freed.
        let occupied = (20_000..32_000)
            .find_map(|port| std::net::TcpListener::bind(("0.0.0.0", port)).ok())
            .expect("a free port below the ephemeral range");
        let dir = tempfile::tempdir().unwrap();
        let state = Arc::new(
            Runtime::open_with_keyring(
                dir.path(),
                "fixture phone",
                occupied.local_addr().unwrap().port(),
                Arc::new(crate::host::InProcessHost(Arc::new(
                    crate::host::UnavailableClipboard,
                ))),
                Arc::new(copypaste_core::Keyring::from_secret(&[7; 32])),
            )
            .unwrap(),
        );

        state
            .start_listener()
            .await
            .expect("a busy port is no error");
        assert!(state.request(0, copypaste_ipc::Method::Status).await.ok);
        assert!(!state.listener_started.load(Ordering::Acquire));
        assert!(state
            .peer_session
            .lock()
            .await
            .as_ref()
            .is_some_and(|session| !session.scheduler.is_finished()));

        // Free again, so only the wait keeps the next call from binding it.
        drop(occupied);
        state.start_listener().await.unwrap();
        assert!(!state.listener_started.load(Ordering::Acquire));

        *crate::locked(&state.bind_retry.0) = Some((Instant::now(), BIND_RETRY_MIN));
        state.start_listener().await.unwrap();
        assert!(state.listener_started.load(Ordering::Acquire));
        state.shutdown();
    }

    /// Pairing needs sync on at both ends. Once this device turns it off, its
    /// port refuses connections, so no ceremony can start on it.
    #[tokio::test]
    async fn a_device_with_sync_off_cannot_be_paired_from_outside() {
        let (receiver, _receiver_dir) = fixture();
        let (initiator, _initiator_dir) = fixture();
        receiver.start_listener().await.unwrap();
        initiator.start_listener().await.unwrap();
        let addr: std::net::SocketAddr = receiver.p2p.listen_addr().unwrap().parse().unwrap();
        set_sync(&receiver, false).await;
        listening_becomes(&receiver, false).await;

        let addr = format!("127.0.0.1:{}", addr.port());
        assert!(tokio::net::TcpStream::connect(&addr).await.is_err());
        let _ = initiator
            .request(0, copypaste_ipc::Method::PairNearby { addr })
            .await;
        assert_eq!(
            receiver.p2p.node().pair_progress().phase,
            copypaste_p2p::PairingPhase::Idle
        );
        assert!(receiver.p2p.peers().is_empty());
        receiver.shutdown();
        initiator.shutdown();
    }

    /// The master switch is read at the top of each round, which is what makes
    /// it live rather than start-up-only.
    #[tokio::test]
    async fn sync_disabled_skips_the_round() {
        let (state, _dir) = fixture();
        state
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                sync_enabled: Some(false),
                ..Default::default()
            })
            .unwrap();
        // No peers either way; what is asserted is that it returns without
        // consulting the peer list or the cadence.
        one_round(&state).await;
        assert_eq!(state.p2p.idle().interval(), MIN_POLL_INTERVAL);
    }

    #[tokio::test]
    async fn local_text_and_image_capture_sync_without_a_manual_request() {
        let (receiver, _receiver_dir) = fixture();
        let (sender, _sender_dir) = fixture();
        // Each peer is given the other's address. With LAN discovery on, the
        // host's mDNS answer is dialled first whenever it lands in time, and an
        // interface the host cannot reach from itself, such as a VM bridge,
        // holds that dial for the whole handshake timeout.
        for runtime in [&receiver, &sender] {
            let patch = copypaste_ipc::ConfigPatch {
                lan_visibility: Some(false),
                ..Default::default()
            };
            assert!(
                runtime
                    .request(0, copypaste_ipc::Method::SetConfig { patch })
                    .await
                    .ok
            );
        }
        receiver.start_listener().await.unwrap();
        sender.start_listener().await.unwrap();
        let receiver_address: std::net::SocketAddr =
            receiver.p2p.node().listen_addr().unwrap().parse().unwrap();
        let sender_address: std::net::SocketAddr =
            sender.p2p.node().listen_addr().unwrap().parse().unwrap();
        let token = copypaste_p2p::PairingToken::generate();
        for (runtime, address) in [(&receiver, sender_address), (&sender, receiver_address)] {
            runtime
                .p2p
                .node()
                .peers()
                .upsert(copypaste_p2p::Peer {
                    pairing_id: token.pairing_id(),
                    device_id: None,
                    name: "automatic peer".into(),
                    psk: token.psk(),
                    last_addr: Some(address),
                    last_seen_ms: 0,
                    profile: None,
                    profile_observed_at_ms: 0,
                })
                .unwrap();
        }
        let running_manual_round = sender.p2p.driver.rounds.enter().await;
        sender.capture_text("automatic clipboard text").unwrap();
        let png = STANDARD.decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=").unwrap();
        let source = CaptureSourceApp {
            bundle_id: "com.example.editor".into(),
            name: Some("Editor".into()),
            icon: copypaste_core::SourceAppIconMetadata::new(&png, 1, 1),
        };
        let host = sender
            .capture_admission()
            .open_host(CaptureKind::Implicit)
            .unwrap();
        let capture = sender
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        sender
            .capture_binary_operation(capture, &png, "image/png", None, None, Some(&source))
            .unwrap();
        tokio::time::sleep(Duration::from_millis(50)).await;
        drop(running_manual_round);
        tokio::time::timeout(Duration::from_secs(2), async {
            while receiver.store.count().unwrap() != 2 {
                tokio::task::yield_now().await;
            }
        })
        .await
        .unwrap();
        let row = receiver
            .store
            .list(2, 0)
            .unwrap()
            .into_iter()
            .find(|row| row.content_type == "image/png")
            .unwrap();
        assert_eq!(&*receiver.source.open_bytes(&row).unwrap(), &png);
        assert_eq!(row.app_bundle_id.as_deref(), Some("com.example.editor"));
        assert_eq!(row.app_name.as_deref(), Some("Editor"));
        assert_eq!(
            receiver
                .store
                .source_app_icon_by_id(row.source_icon_id.as_deref().unwrap())
                .unwrap()
                .unwrap()
                .png()
                .unwrap(),
            png
        );
        assert_eq!(
            receiver.store.count().unwrap(),
            sender.store.count().unwrap()
        );
        receiver.shutdown();
        sender.shutdown();
    }

    #[tokio::test]
    async fn inbound_loopback_merge_emits_items_and_peers() {
        let (receiver, _receiver_dir) = fixture();
        let (sender, _sender_dir) = fixture();
        seed_text(&sender, "remote-item", "from peer");
        receiver.start_listener().await.unwrap();
        receiver.p2p.driver.cycle.set_enabled(false);
        sender.start_listener().await.unwrap();
        sender.p2p.driver.cycle.set_enabled(false);
        let remote_addr = tokio::time::timeout(Duration::from_secs(1), async {
            loop {
                if let Some(address) = receiver.p2p.node().listen_addr() {
                    break address;
                }
                tokio::task::yield_now().await;
            }
        })
        .await
        .unwrap();
        let token = copypaste_p2p::PairingToken::generate();
        let pairing_id = token.pairing_id();
        for (runtime, address) in [(&receiver, None), (&sender, remote_addr.parse().ok())] {
            runtime
                .p2p
                .node()
                .peers()
                .upsert(copypaste_p2p::Peer {
                    pairing_id: pairing_id.clone(),
                    device_id: None,
                    name: "loopback".into(),
                    psk: token.psk(),
                    last_addr: address,
                    last_seen_ms: 0,
                    profile: None,
                    profile_observed_at_ms: 0,
                })
                .unwrap();
        }
        let mut events = receiver.subscribe_events();
        let peer = sender.p2p.node().peers().get(&pairing_id).unwrap();
        sender
            .p2p
            .node()
            .sync_one(&peer, sender.source.as_ref())
            .await
            .unwrap();
        tokio::time::timeout(Duration::from_secs(1), async {
            let mut items = false;
            let mut peers = false;
            while !items || !peers {
                let event = events.recv().await.unwrap();
                if event.sync_status.is_some() {
                    assert_eq!(event.event, EventKind::Peers);
                } else {
                    items |= event.event == EventKind::Items;
                    peers |= event.event == EventKind::Peers;
                }
            }
        })
        .await
        .unwrap();
        assert!(receiver.store.get("remote-item").unwrap().is_some());
        receiver.shutdown();
        sender.shutdown();
    }

    #[tokio::test]
    async fn inbound_probe_emits_one_peers_event() {
        let (receiver, _receiver_dir) = fixture();
        let (sender, _sender_dir) = fixture();
        receiver.start_listener().await.unwrap();
        receiver.p2p.driver.cycle.set_enabled(false);
        let remote_addr = tokio::time::timeout(Duration::from_secs(1), async {
            loop {
                if let Some(address) = receiver.p2p.node().listen_addr() {
                    break address;
                }
                tokio::task::yield_now().await;
            }
        })
        .await
        .unwrap();
        let token = copypaste_p2p::PairingToken::generate();
        let pairing_id = token.pairing_id();
        receiver
            .p2p
            .node()
            .peers()
            .upsert(copypaste_p2p::Peer {
                pairing_id: pairing_id.clone(),
                device_id: None,
                name: "sender".into(),
                psk: token.psk(),
                last_addr: None,
                last_seen_ms: 0,
                profile: None,
                profile_observed_at_ms: 0,
            })
            .unwrap();
        let peer = copypaste_p2p::Peer {
            pairing_id: pairing_id.clone(),
            device_id: None,
            name: "receiver".into(),
            psk: token.psk(),
            last_addr: remote_addr.parse().ok(),
            last_seen_ms: 0,
            profile: None,
            profile_observed_at_ms: 0,
        };
        let mut events = receiver.subscribe_events();
        sender.p2p.node().probe_one(&peer).await.unwrap();
        assert_eq!(
            tokio::time::timeout(Duration::from_secs(1), events.recv())
                .await
                .unwrap()
                .unwrap()
                .event,
            EventKind::Peers
        );
        let observed = receiver.p2p.node().peers().get(&pairing_id).unwrap();
        assert!(observed.profile.is_some());
        assert!(observed.profile_observed_at_ms > 0);
        assert!(observed.last_seen_ms > 0);
        assert!(
            tokio::time::timeout(Duration::from_millis(25), events.recv())
                .await
                .is_err()
        );
        receiver.shutdown();
    }

    #[tokio::test]
    async fn listener_starts_and_shutdown_quiesces_it() {
        let (runtime, _dir) = fixture();
        runtime.start_listener().await.unwrap();
        tokio::time::timeout(Duration::from_secs(1), async {
            while runtime.p2p.listen_addr().is_none() {
                tokio::task::yield_now().await;
            }
        })
        .await
        .unwrap();
        runtime.shutdown();
        tokio::time::timeout(Duration::from_secs(1), async {
            while runtime.listener_started.load(Ordering::Acquire) {
                tokio::task::yield_now().await;
            }
        })
        .await
        .unwrap();
    }
}
