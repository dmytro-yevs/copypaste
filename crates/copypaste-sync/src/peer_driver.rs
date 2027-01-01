//! One outgoing peer scheduler for daemon and in-process platform hosts.
use crate::cadence::{
    AdaptiveCadence, MAX_POLL_INTERVAL, MAX_POLL_INTERVAL_WITHOUT_PUSH, MIN_POLL_INTERVAL,
};
use copypaste_core::sync::{RoundGate, RoundGuard};
use copypaste_p2p::{node::SyncCycle, Peer};
use std::{
    collections::HashSet,
    future::Future,
    sync::{
        atomic::{AtomicBool, Ordering},
        Arc,
    },
    time::Duration,
};
use tokio::{
    sync::{watch, Notify},
    time::Instant,
};

pub const NO_PEERS_INTERVAL: Duration = Duration::from_secs(60);

/// The least time between two rounds started by wakes. Back-to-back wakes
/// double it up to [`MIN_POLL_INTERVAL`], so no source of wakes can keep the
/// network busy; a wake after a quiet spell starts its round at once.
const WAKE_GAP: Duration = Duration::from_millis(500);

/// How long a wake leaves the running round to finish before restarting it.
const WAKE_GRACE: Duration = Duration::from_millis(400);

/// What one outgoing session means for the next wait.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq)]
pub struct PeerRound {
    pub moved: u64,
    /// The peer answers but has never connected here itself, so its changes
    /// arrive only when this device asks.
    pub must_poll: bool,
}

pub trait PeerSyncHost: Send + Sync + 'static {
    fn enabled(&self) -> bool;
    fn peers(&self) -> Vec<Peer>;
    fn can_dial(&self, peer: &Peer) -> bool;
    fn reconcile_discovery(&self);
    /// Resolves with the pairing ids of peers that became reachable again.
    fn returned(&self) -> impl Future<Output = HashSet<String>> + Send {
        std::future::pending()
    }
    /// Publishes host-specific effects of one session.
    fn sync_peer(&self, peer: Peer, cycle: SyncCycle) -> impl Future<Output = PeerRound> + Send;
}

/// What ends the wait for the next round.
enum Start {
    Poll,
    Wake,
    /// Only these peers are due; the wait of the others goes on.
    Returned(HashSet<String>),
}

pub struct PeerSyncDriver {
    pub rounds: RoundGate,
    pub cycle: SyncCycle,
    pub cadence: AdaptiveCadence,
    wake: Notify,
    resting: AtomicBool,
}
impl PeerSyncDriver {
    pub fn new() -> Arc<Self> {
        Arc::new(Self {
            rounds: RoundGate::new(),
            cycle: SyncCycle::new(),
            cadence: AdaptiveCadence::new(MIN_POLL_INTERVAL, MAX_POLL_INTERVAL),
            wake: Notify::new(),
            resting: AtomicBool::new(false),
        })
    }
    pub fn wake(&self) {
        self.cadence.reset();
        self.wake.notify_one();
    }
    /// Nobody can see this device's screen. Local changes still leave at once
    /// and peers still connect; only polling slows down until it ends.
    pub fn set_resting(&self, resting: bool) {
        if self.resting.swap(resting, Ordering::Relaxed) && !resting {
            self.wake();
        }
    }
    pub async fn wake_signal(&self) {
        self.wake.notified().await;
    }
    pub fn set_enabled(&self, enabled: bool) {
        self.cycle.set_enabled(enabled);
        if enabled {
            self.wake();
        }
    }
    pub async fn run<H: PeerSyncHost>(
        self: Arc<Self>,
        host: Arc<H>,
        mut shutdown: watch::Receiver<bool>,
    ) {
        let mut last_woken: Option<Instant> = None;
        let mut gap = WAKE_GAP;
        let mut waiting_since = None;
        loop {
            if *shutdown.borrow() {
                return;
            }
            // A disabled host waits for the wake that re-enabling sends.
            let wait = if !host.enabled() {
                None
            } else if host.peers().is_empty() {
                Some(NO_PEERS_INTERVAL)
            } else {
                Some(self.cadence.interval())
            };
            let since = waiting_since.take().unwrap_or_else(Instant::now);
            let start = tokio::select! {
                biased;
                _ = shutdown.changed() => return,
                _ = self.wake.notified() => Start::Wake,
                peers = host.returned(), if wait.is_some() => Start::Returned(peers),
                _ = tokio::time::sleep_until(since + wait.unwrap_or_default()),
                    if wait.is_some() => Start::Poll,
            };
            let woke = !matches!(start, Start::Poll);
            if !host.enabled() {
                continue;
            }
            if let (true, Some(last)) = (woke, last_woken) {
                gap = if last.elapsed() >= MIN_POLL_INTERVAL {
                    WAKE_GAP
                } else {
                    gap
                };
                let due = last + gap;
                gap = gap.saturating_mul(2).min(MIN_POLL_INTERVAL);
                tokio::select! {
                    biased;
                    _ = shutdown.changed() => return,
                    () = tokio::time::sleep_until(due) => {}
                }
            }
            let round = if woke {
                tokio::select! {
                    biased;
                    _ = shutdown.changed() => return,
                    round = self.rounds.enter() => round,
                }
            } else {
                let Some(round) = self.rounds.try_enter() else {
                    continue;
                };
                round
            };
            if woke {
                last_woken = Some(Instant::now());
            }
            if let Start::Returned(peers) = start {
                waiting_since = Some(since);
                self.run_round(Arc::clone(&host), shutdown.clone(), round, Some(&peers))
                    .await;
                continue;
            }
            // The round about to start answers every wake so far.
            tokio::select! {
                biased;
                () = self.wake.notified() => {}
                () = std::future::ready(()) => {}
            }
            host.reconcile_discovery();
            self.run_round(Arc::clone(&host), shutdown.clone(), round, None)
                .await;
        }
    }
    /// Own the round permit until every cancelled session has released its resources.
    /// A round for `only` some peers leaves the backoff of the others alone.
    pub async fn run_round<H: PeerSyncHost>(
        &self,
        host: Arc<H>,
        mut shutdown: watch::Receiver<bool>,
        _round: RoundGuard,
        only: Option<&HashSet<String>>,
    ) {
        if !host.enabled() || *shutdown.borrow() {
            return;
        }
        let peers = host
            .peers()
            .into_iter()
            .filter(|peer| only.is_none_or(|only| only.contains(&peer.pairing_id)))
            .filter(|peer| host.can_dial(peer))
            .collect::<Vec<_>>();
        if peers.is_empty() {
            return;
        }
        let cancel = self.cycle.cancel_token();
        let mut sessions = tokio::task::JoinSet::new();
        for peer in peers {
            let host = Arc::clone(&host);
            let cycle = self.cycle.clone();
            sessions.spawn(async move { host.sync_peer(peer, cycle).await });
        }
        let mut moved = 0u64;
        let mut must_poll = false;
        let mut restart_at: Option<Instant> = None;
        while !sessions.is_empty() {
            let result = tokio::select! {
                biased;
                _ = shutdown.changed() => break,
                _ = cancel.cancelled() => break,
                _ = self.wake.notified(), if restart_at.is_none() => {
                    restart_at = Some(Instant::now() + WAKE_GRACE);
                    continue;
                },
                () = tokio::time::sleep_until(restart_at.unwrap_or_else(Instant::now)),
                    if restart_at.is_some() => break,
                result = sessions.join_next() => result,
            };
            if let Some(Ok(peer)) = result {
                moved = moved.saturating_add(peer.moved);
                must_poll |= peer.must_poll;
            }
        }
        // Aborting unfinished sessions releases their session permits on drop.
        sessions.abort_all();
        while sessions.join_next().await.is_some() {}
        let ceiling = if must_poll && !self.resting.load(Ordering::Relaxed) {
            MAX_POLL_INTERVAL_WITHOUT_PUSH
        } else {
            MAX_POLL_INTERVAL
        };
        if only.is_none() || moved > 0 {
            self.cadence.note_activity_with_ceiling(moved > 0, ceiling);
        }
        if restart_at.is_some() {
            self.wake();
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::sync::atomic::AtomicUsize;

    struct EmptyHost {
        enabled: AtomicBool,
        reconciled: AtomicUsize,
        checks: AtomicUsize,
    }
    impl PeerSyncHost for EmptyHost {
        fn enabled(&self) -> bool {
            self.checks.fetch_add(1, Ordering::SeqCst);
            self.enabled.load(Ordering::SeqCst)
        }
        fn peers(&self) -> Vec<Peer> {
            Vec::new()
        }
        fn can_dial(&self, _: &Peer) -> bool {
            false
        }
        fn reconcile_discovery(&self) {
            self.reconciled.fetch_add(1, Ordering::SeqCst);
        }
        async fn sync_peer(&self, _: Peer, _: SyncCycle) -> PeerRound {
            unreachable!()
        }
    }
    #[tokio::test(start_paused = true)]
    async fn no_peer_cadence_and_capture_wake_are_shared_by_both_hosts() {
        let driver = PeerSyncDriver::new();
        let host = Arc::new(EmptyHost {
            enabled: AtomicBool::new(true),
            reconciled: AtomicUsize::new(0),
            checks: AtomicUsize::new(0),
        });
        let (stop, receiver) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&driver).run(Arc::clone(&host), receiver));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_secs(59)).await;
        tokio::task::yield_now().await;
        assert_eq!(host.reconciled.load(Ordering::SeqCst), 0);
        tokio::time::advance(Duration::from_secs(1)).await;
        tokio::task::yield_now().await;
        assert_eq!(host.reconciled.load(Ordering::SeqCst), 1);
        driver.wake();
        tokio::task::yield_now().await;
        assert_eq!(host.reconciled.load(Ordering::SeqCst), 2);
        assert_eq!(driver.cadence.interval(), MIN_POLL_INTERVAL);
        stop.send(true).unwrap();
        task.await.unwrap();
        assert!(!driver.rounds.is_running());
    }

    #[tokio::test(start_paused = true)]
    async fn a_disabled_host_waits_for_a_wake_instead_of_ticking() {
        let driver = PeerSyncDriver::new();
        let host = Arc::new(EmptyHost {
            enabled: AtomicBool::new(false),
            reconciled: AtomicUsize::new(0),
            checks: AtomicUsize::new(0),
        });
        let (stop, receiver) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&driver).run(Arc::clone(&host), receiver));
        tokio::task::yield_now().await;
        let checks = host.checks.load(Ordering::SeqCst);
        tokio::time::advance(Duration::from_secs(600)).await;
        tokio::task::yield_now().await;
        assert_eq!(host.checks.load(Ordering::SeqCst), checks);
        host.enabled.store(true, Ordering::SeqCst);
        driver.set_enabled(true);
        tokio::task::yield_now().await;
        assert_eq!(host.reconciled.load(Ordering::SeqCst), 1);
        stop.send(true).unwrap();
        task.await.unwrap();
    }

    struct AnsweringHost {
        rounds: AtomicUsize,
        must_poll: bool,
    }
    impl PeerSyncHost for AnsweringHost {
        fn enabled(&self) -> bool {
            true
        }
        fn peers(&self) -> Vec<Peer> {
            vec![Peer {
                pairing_id: "0".repeat(32),
                device_id: None,
                name: "peer".into(),
                psk: [0; 32],
                last_addr: None,
                last_seen_ms: 0,
                profile: None,
                profile_observed_at_ms: 0,
            }]
        }
        fn can_dial(&self, _: &Peer) -> bool {
            true
        }
        fn reconcile_discovery(&self) {}
        async fn sync_peer(&self, _: Peer, _: SyncCycle) -> PeerRound {
            tokio::time::sleep(Duration::from_millis(60)).await;
            self.rounds.fetch_add(1, Ordering::SeqCst);
            PeerRound {
                moved: 0,
                must_poll: self.must_poll,
            }
        }
    }

    struct FlappingHost {
        away: Notify,
        dialled: std::sync::Mutex<Vec<String>>,
    }
    impl PeerSyncHost for FlappingHost {
        fn enabled(&self) -> bool {
            true
        }
        fn peers(&self) -> Vec<Peer> {
            ["away", "near"]
                .map(|id| Peer {
                    pairing_id: id.into(),
                    device_id: None,
                    name: id.into(),
                    psk: [0; 32],
                    last_addr: None,
                    last_seen_ms: 0,
                    profile: None,
                    profile_observed_at_ms: 0,
                })
                .into()
        }
        fn can_dial(&self, _: &Peer) -> bool {
            true
        }
        async fn returned(&self) -> HashSet<String> {
            self.away.notified().await;
            HashSet::from(["away".into()])
        }
        fn reconcile_discovery(&self) {}
        async fn sync_peer(&self, peer: Peer, _: SyncCycle) -> PeerRound {
            self.dialled.lock().unwrap().push(peer.pairing_id.clone());
            PeerRound::default()
        }
    }

    #[tokio::test(start_paused = true)]
    async fn a_returning_peer_is_synced_at_once_and_the_backoff_of_the_others_goes_on() {
        let driver = PeerSyncDriver::new();
        let host = Arc::new(FlappingHost {
            away: Notify::new(),
            dialled: std::sync::Mutex::default(),
        });
        let (stop, receiver) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&driver).run(Arc::clone(&host), receiver));
        // Rounds at 5, 15, 35, 75, 155 and 315 s, then every 300 s.
        tokio::time::sleep(Duration::from_secs(400)).await;
        host.dialled.lock().unwrap().clear();
        host.away.notify_one();
        tokio::time::sleep(Duration::from_millis(1)).await;
        assert_eq!(*host.dialled.lock().unwrap(), ["away"]);
        assert_eq!(driver.cadence.interval(), MAX_POLL_INTERVAL);

        // Flapping every 30 s, it neither delays nor adds a full round.
        for _ in 0..10 {
            tokio::time::sleep(Duration::from_secs(30)).await;
            host.away.notify_one();
        }
        tokio::time::sleep(Duration::from_secs(1)).await;
        let dialled = host.dialled.lock().unwrap().clone();
        let count = |id: &str| dialled.iter().filter(|peer| *peer == id).count();
        assert_eq!((count("near"), count("away")), (1, 12));
        stop.send(true).unwrap();
        task.await.unwrap();
    }

    async fn idle_rounds_in_an_hour(must_poll: bool, resting: bool) -> usize {
        let driver = PeerSyncDriver::new();
        driver.set_resting(resting);
        let host = Arc::new(AnsweringHost {
            rounds: AtomicUsize::new(0),
            must_poll,
        });
        let (stop, receiver) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&driver).run(Arc::clone(&host), receiver));
        tokio::time::sleep(Duration::from_secs(3600)).await;
        stop.send(true).unwrap();
        task.await.unwrap();
        host.rounds.load(Ordering::SeqCst)
    }

    #[tokio::test(start_paused = true)]
    async fn idle_polling_is_frequent_only_for_a_peer_that_never_connects_itself() {
        assert!(idle_rounds_in_an_hour(false, false).await <= 20);
        assert!(idle_rounds_in_an_hour(true, false).await >= 300);
        assert!(idle_rounds_in_an_hour(true, true).await <= 20);
    }

    /// Fourteen wakes a second once kept two devices in sessions for as long
    /// as the wakes lasted, most of them cut off before they finished.
    #[tokio::test(start_paused = true)]
    async fn a_stream_of_wakes_is_paced_and_its_rounds_still_finish() {
        let driver = PeerSyncDriver::new();
        let host = Arc::new(AnsweringHost {
            rounds: AtomicUsize::new(0),
            must_poll: false,
        });
        let (stop, receiver) = watch::channel(false);
        let task = tokio::spawn(Arc::clone(&driver).run(Arc::clone(&host), receiver));
        for _ in 0..840 {
            driver.wake();
            tokio::time::sleep(Duration::from_millis(70)).await;
        }
        let rounds = host.rounds.load(Ordering::SeqCst);
        assert!((10..=20).contains(&rounds), "{rounds} rounds in a minute");
        stop.send(true).unwrap();
        task.await.unwrap();
    }
}
