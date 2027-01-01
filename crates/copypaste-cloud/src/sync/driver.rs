use std::sync::atomic::AtomicBool;
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::Duration;

use super::cadence::AdaptiveCadence;
use super::outcome::{SyncError, SyncStats};
use super::pull::Listed;
use super::source::CloudSource;
use super::transport::{AuthApi, RestApi};
use crate::auth::Session;
use crate::crypto::SyncKey;
use crate::CloudConfig;
use zeroize::Zeroizing;

type SessionPersistence = Arc<dyn Fn(&Session) -> Result<(), SyncError> + Send + Sync>;

pub struct CloudSync<R: RestApi, A: AuthApi> {
    pub(super) group_downloaded: Mutex<std::collections::BTreeMap<String, String>>,
    pub(super) group_uploaded: Mutex<std::collections::BTreeMap<String, super::group::GroupUpload>>,
    pub(super) rest: R,
    pub(super) auth: A,
    /// The passphrase key: epoch 0 and the recovery envelope key. `None` on a
    /// space member that signed in without the passphrase.
    pub(super) key: Option<SyncKey>,
    pub(super) space: Mutex<super::space::SpaceRound>,
    pub(super) handled: Mutex<super::pull::Handled>,
    config: CloudConfig,
    // A 401 rotates this for every later request; never hold it across an await.
    session: Mutex<SessionState>,
    session_events: tokio::sync::watch::Sender<u64>,
    pub(super) refresh_lock: tokio::sync::Mutex<()>,
    pub(super) cadence: AdaptiveCadence,
    pub(super) push_channel: AtomicBool,
    // Tests set this to zero; retry duration math is exercised separately.
    delay_scale: f64,
    session_persistence: Option<SessionPersistence>,
}

struct SessionState {
    session: Session,
    revision: u64,
    fenced: bool,
}

pub(super) enum SessionRevision {
    Current,
    Superseded,
    Fenced,
}

impl<R: RestApi, A: AuthApi> std::fmt::Debug for CloudSync<R, A> {
    /// Redacted in full: this type holds a session and a key.
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("CloudSync").finish_non_exhaustive()
    }
}

impl<R: RestApi, A: AuthApi> CloudSync<R, A> {
    pub fn new(rest: R, auth: A, key: SyncKey, config: CloudConfig, session: Session) -> Self {
        Self::with_passphrase_key(rest, auth, Some(key), config, session)
    }

    /// A space member without the passphrase reads and writes with the key
    /// its space sealed to it, once one arrives.
    pub fn with_passphrase_key(
        rest: R,
        auth: A,
        key: Option<SyncKey>,
        config: CloudConfig,
        session: Session,
    ) -> Self {
        let space = super::space::SpaceRound::new(key.as_ref());
        Self {
            group_downloaded: Mutex::new(std::collections::BTreeMap::new()),
            group_uploaded: Mutex::new(std::collections::BTreeMap::new()),
            rest,
            auth,
            key,
            space: Mutex::new(space),
            handled: Mutex::default(),
            config,
            session: Mutex::new(SessionState {
                session,
                revision: 0,
                fenced: false,
            }),
            session_events: tokio::sync::watch::channel(0).0,
            refresh_lock: tokio::sync::Mutex::new(()),
            cadence: AdaptiveCadence::default(),
            push_channel: AtomicBool::new(false),
            delay_scale: 1.0,
            session_persistence: None,
        }
    }

    /// Save a rotated refresh token before any later data request can be cancelled.
    pub fn with_session_persistence(
        mut self,
        persist: impl Fn(&Session) -> Result<(), SyncError> + Send + Sync + 'static,
    ) -> Self {
        self.session_persistence = Some(Arc::new(persist));
        self
    }
    pub(super) fn persist_current_session(&self) -> Result<(), SyncError> {
        if let Some(persist) = &self.session_persistence {
            self.inspect_session(|session| persist(session))
        } else {
            Ok(())
        }
    }

    #[cfg(test)]
    pub(super) fn without_retry_delays(mut self) -> Self {
        self.delay_scale = 0.0;
        self
    }

    pub fn config(&self) -> &CloudConfig {
        &self.config
    }

    /// Borrows the rotated session so callers do not retain another bearer
    /// copy.
    pub fn inspect_session<T>(&self, f: impl FnOnce(&Session) -> T) -> T {
        f(&self.lock_session().session)
    }

    /// Identifies the session generation an auth outcome belongs to.
    pub fn session_revision(&self) -> u64 {
        self.lock_session().revision
    }

    /// Signals token rotation and session fencing without retaining credentials.
    pub fn subscribe_session(&self) -> tokio::sync::watch::Receiver<u64> {
        self.session_events.subscribe()
    }

    pub fn session_is_fenced(&self) -> bool {
        self.lock_session().fenced
    }

    pub(super) fn refresh_snapshot(&self) -> Option<(u64, Zeroizing<String>)> {
        let state = self.lock_session();
        (!state.fenced).then(|| {
            (
                state.revision,
                Zeroizing::new(state.session.refresh_token.clone()),
            )
        })
    }

    /// Stops refresh results from being installed, optionally only while the
    /// named generation is current. Sign-out uses an unconditional fence.
    pub fn fence_session(&self, expected_revision: Option<u64>) -> bool {
        let mut state = self.lock_session();
        if expected_revision.is_some_and(|expected| state.revision != expected) {
            return false;
        }
        let changed = !state.fenced;
        state.fenced = true;
        drop(state);
        if changed {
            self.session_events
                .send_modify(|event| *event = event.wrapping_add(1));
        }
        true
    }

    pub(super) fn revision_state(&self, expected: u64) -> SessionRevision {
        let state = self.lock_session();
        if state.fenced {
            SessionRevision::Fenced
        } else if state.revision == expected {
            SessionRevision::Current
        } else {
            SessionRevision::Superseded
        }
    }

    pub(super) fn install_refreshed_session(
        &self,
        expected_revision: u64,
        session: Session,
    ) -> SessionRevision {
        let mut state = self.lock_session();
        if state.fenced {
            return SessionRevision::Fenced;
        }
        if state.revision != expected_revision {
            return SessionRevision::Superseded;
        }
        state.session = session;
        state.revision = state.revision.wrapping_add(1);
        drop(state);
        self.session_events
            .send_modify(|event| *event = event.wrapping_add(1));
        SessionRevision::Current
    }

    /// Pushes first so a new tombstone cannot be briefly shadowed by a stale
    /// live row (INV-N2). Retained local LWW winners are then republished
    /// because backend upserts resolve same-item writes by arrival. For the
    /// same reason nothing goes up over a row that is still unread here.
    pub async fn sync(&self, source: &dyn CloudSource) -> Result<SyncStats, SyncError> {
        let round = self.round(source).await;
        // A failed round saw no change, so it lengthens the interval like a
        // quiet one; a persistent failure must not poll at the floor forever.
        self.note_activity(round.as_ref().is_ok_and(SyncStats::changed));
        round
    }

    async fn round(&self, source: &dyn CloudSource) -> Result<SyncStats, SyncError> {
        self.load_space(source).await?;
        self.sync_group(source).await?;
        if self.space_check_pending() {
            // A changed roster row may come with a new key: learn it in this
            // round so history is not written under the old one.
            self.load_space(source).await?;
            self.sync_group(source).await?;
        }
        if self.publish_space(source).await? {
            // A rotation re-encrypts this device's roster under the new key.
            self.sync_group(source).await?;
        }
        if !self.space_active() {
            source.space_departed()?;
            return Err(SyncError::Source("this device left its space"));
        }
        if !source.group_sync_allowed() {
            return Err(SyncError::Source("this device was removed from the group"));
        }
        if self.row_key().is_none() {
            return Err(SyncError::Source(
                "waiting for another device to share the space key",
            ));
        }
        let (cursor, upgraded) = self.load_cursor(source)?;
        // Behind the space, rows still come down but none go up under the
        // older key; see `key_outdated`.
        if self.key_outdated() {
            return Ok(self.pull_from(source, cursor, None).await?.0);
        }
        if upgraded {
            self.note_held(source)?;
        }
        let (pushed, listed) = self.push_listed(source, &cursor).await?;
        let sent = Listed::known(listed.as_ref());
        let (pulled, republish) = self.pull_from(source, cursor.clone(), listed).await?;
        sent?;
        Ok(if republish {
            let (repaired, listed) = self.push_listed(source, &cursor).await?;
            Listed::known(listed.as_ref())?;
            pushed.merge(pulled).merge(repaired)
        } else {
            pushed.merge(pulled)
        })
    }

    pub(super) async fn wait(&self, delay: Duration) {
        let scaled = delay.mul_f64(self.delay_scale);
        if !scaled.is_zero() {
            tokio::time::sleep(scaled).await;
        }
    }

    // Panics cannot tear these values; poison must not disable sync permanently.
    fn lock_session(&self) -> MutexGuard<'_, SessionState> {
        self.session.lock().unwrap_or_else(|e| e.into_inner())
    }
}

#[cfg(test)]
mod tests {
    use std::sync::atomic::Ordering;

    use super::super::fakes::{cloud_row, driver, item, session, FakeAuth, FakeRest, FakeSource};
    use super::super::source::{CloudSource, PullCursor};
    use super::SessionRevision;

    #[tokio::test]
    async fn session_events_report_rotation_and_fence_without_idle_wakeups() {
        let sync = driver(FakeRest::default(), FakeAuth::default());
        let mut events = sync.subscribe_session();
        assert!(!events.has_changed().unwrap());
        assert!(matches!(
            sync.install_refreshed_session(0, session("rotated")),
            SessionRevision::Current
        ));
        events.changed().await.unwrap();
        assert_eq!(sync.inspect_session(|s| s.access_token.clone()), "rotated");
        assert!(!events.has_changed().unwrap());
        assert!(!sync.fence_session(Some(0)));
        assert!(!events.has_changed().unwrap());
        assert!(sync.fence_session(None));
        events.changed().await.unwrap();
        assert!(sync.session_is_fenced());
        assert!(sync.fence_session(None));
        assert!(!events.has_changed().unwrap());
    }

    #[test]
    fn the_driver_redacts_its_debug_output() {
        let sync = driver(FakeRest::default(), FakeAuth::default());
        assert_eq!(format!("{sync:?}"), "CloudSync { .. }");
    }

    #[tokio::test]
    async fn a_local_lww_winner_is_republished_after_pull() {
        let local = item("shared", 5, "local winner");
        let source = FakeSource::with_local(local);
        source.set_upload_floor(6);
        let sync = driver(
            FakeRest::seeded(vec![cloud_row("shared", 4, "stale remote")]),
            FakeAuth::default(),
        );

        let stats = sync.sync(&source).await.unwrap();

        assert_eq!(stats.uploaded, 1);
        assert_eq!(sync.rest.row("shared").created_at, 5);
    }

    /// The unread version is behind more rows than one listing page.
    #[tokio::test]
    async fn an_unread_version_behind_a_long_backlog_is_not_written_over() {
        let mut backlog: Vec<_> = (0..450)
            .map(|n| item(&format!("other-{n}"), 6, "backlog"))
            .collect();
        backlog.push(item("shared", 9, "newer"));
        let other = driver(FakeRest::default(), FakeAuth::default());
        let backlog = FakeSource::with_outgoing(backlog);
        other.push(&backlog).await.unwrap();
        let source = FakeSource::with_local(item("shared", 5, "local"));
        let sync = driver(other.rest, FakeAuth::default());

        sync.sync(&source).await.unwrap();

        assert_eq!(sync.rest.row("shared").created_at, 9);
        assert_eq!(source.get("shared").unwrap().created_at, 9);
        assert!(source.get("other-449").is_some());
    }

    /// A cursor of an earlier build reads the account again once, and
    /// downloads only the version it had passed.
    #[tokio::test]
    async fn an_upgrade_reads_the_account_again_without_downloading_what_is_here() {
        let now = copypaste_clock::now_ms();
        let rest = FakeRest::default();
        rest.clock.store(now * 1_000, Ordering::SeqCst);
        let other = driver(rest, FakeAuth::default());
        let account = vec![item("held", now, "same"), item("passed", now, "never read")];
        other
            .push(&FakeSource::with_outgoing(account))
            .await
            .unwrap();
        let source = FakeSource::with_local(item("held", now, "same"));
        source.set_upload_floor(now + 1);
        let past_every_row = |account| PullCursor {
            position: i64::MAX,
            account,
            ..PullCursor::default()
        };
        source.plant_cursor(past_every_row("user-1".into()));
        let sync = driver(other.rest, FakeAuth::default());

        let upgraded = sync.sync(&source).await.unwrap();
        assert!(source.get("passed").is_some());
        assert_eq!((upgraded.downloaded, upgraded.uploaded), (1, 0));

        source.plant_cursor(past_every_row(source.pull_cursor().unwrap().account));
        let restarted = driver(sync.rest, FakeAuth::default());
        assert_eq!(restarted.sync(&source).await.unwrap().downloaded, 0);
    }

    #[tokio::test]
    async fn an_ordinary_round_does_not_push_its_rows_twice() {
        let source = FakeSource::with_outgoing(vec![item("a", 1, "ordinary")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        let stats = sync.sync(&source).await.unwrap();

        assert_eq!(stats.uploaded, 1);
        assert_eq!(
            sync.rest.upserts.load(std::sync::atomic::Ordering::SeqCst),
            1
        );
    }
}
