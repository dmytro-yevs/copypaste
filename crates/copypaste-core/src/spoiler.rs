//! Temporary local presentation state shared by all clients of one runtime:
//! which secret clips are revealed, whether secret clips are unlocked, and
//! whether the app itself is open under the app lock.

use std::collections::BTreeSet;
use std::sync::Mutex;
use std::time::Instant;

use copypaste_ipc::{AppLock, SecretUnlock};

#[derive(Default)]
pub struct Spoilers(Mutex<State>);

#[derive(Default)]
struct State {
    revision: u64,
    revealed: BTreeSet<String>,
    access: Access,
    /// When the open app was last used; `None` while the app lock holds.
    app_used: Option<Instant>,
}

#[derive(Clone, Copy, Default, PartialEq, Eq)]
enum Access {
    #[default]
    Locked,
    Session,
    Until(Instant),
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SpoilerSnapshot {
    pub revision: u64,
    pub revealed_ids: Vec<String>,
    /// Revealing or using a secret clip that is not revealed asks first.
    pub locked: bool,
}

impl State {
    fn locked(&self, unlock: SecretUnlock, now: Instant) -> bool {
        match unlock {
            SecretUnlock::Never => false,
            SecretUnlock::Always => true,
            SecretUnlock::Session => self.access != Access::Session,
            _ => !matches!(self.access, Access::Until(until) if now < until),
        }
    }

    fn snapshot(&self, unlock: SecretUnlock, now: Instant) -> SpoilerSnapshot {
        SpoilerSnapshot {
            revision: self.revision,
            revealed_ids: self.revealed.iter().cloned().collect(),
            locked: self.locked(unlock, now),
        }
    }

    fn close(&mut self) -> bool {
        let changed = self.access != Access::Locked || !self.revealed.is_empty();
        self.access = Access::Locked;
        self.revealed.clear();
        if changed {
            self.revision += 1;
        }
        changed
    }
}

impl Spoilers {
    fn state(&self) -> std::sync::MutexGuard<'_, State> {
        self.0.lock().unwrap_or_else(|error| error.into_inner())
    }

    pub fn snapshot(&self, unlock: SecretUnlock, now: Instant) -> SpoilerSnapshot {
        self.state().snapshot(unlock, now)
    }

    /// `None` conceals every clip. No content or state is persisted or synced.
    /// Returns whether a presentation change needs to wake other clients.
    pub fn set(
        &self,
        id: Option<&str>,
        revealed: bool,
        unlock: SecretUnlock,
        now: Instant,
    ) -> (SpoilerSnapshot, bool) {
        let mut state = self.state();
        let changed = match id {
            Some(id) if revealed => state.revealed.insert(id.to_owned()),
            Some(id) => state.revealed.remove(id),
            None => {
                let changed = !state.revealed.is_empty();
                state.revealed.clear();
                changed
            }
        };
        if changed {
            state.revision += 1;
        }
        (state.snapshot(unlock, now), changed)
    }

    /// The device owner verified. Returns when a timed unlock runs out.
    pub fn unlock(
        &self,
        unlock: SecretUnlock,
        now: Instant,
    ) -> (SpoilerSnapshot, bool, Option<Instant>) {
        let mut state = self.state();
        let (access, expires) = match (unlock, unlock.duration()) {
            (SecretUnlock::Session, _) => (Access::Session, None),
            (_, Some(window)) => {
                let until = now + window;
                (Access::Until(until), Some(until))
            }
            // Nothing to hold: every use asks, or none does.
            _ => return (state.snapshot(unlock, now), false, None),
        };
        let changed = state.access != access;
        state.access = access;
        if changed {
            state.revision += 1;
        }
        (state.snapshot(unlock, now), changed, expires)
    }

    /// Ends the unlock, conceals every clip and locks the app: the device
    /// slept, locked its screen or switched sessions.
    pub fn lock(&self, unlock: SecretUnlock, now: Instant) -> (SpoilerSnapshot, bool) {
        let mut state = self.state();
        let app = state.app_used.take().is_some();
        let changed = state.close();
        if app && !changed {
            state.revision += 1;
        }
        (state.snapshot(unlock, now), changed || app)
    }

    /// Whether opening the app asks the device owner first.
    pub fn app_locked(&self, lock: AppLock, now: Instant) -> bool {
        if lock == AppLock::Off {
            return false;
        }
        self.state().app_used.is_none_or(|used| {
            lock.idle()
                .is_some_and(|idle| now.saturating_duration_since(used) > idle)
        })
    }

    /// The device owner verified to open the app. Answers whether that
    /// changed what clients show.
    pub fn unlock_app(&self, now: Instant) -> bool {
        let mut state = self.state();
        let changed = state.app_used.is_none();
        state.app_used = Some(now);
        if changed {
            state.revision += 1;
        }
        changed
    }

    /// The open app was used, which restarts its idle time. A lock that
    /// already ran out stays locked.
    pub fn use_app(&self, lock: AppLock, now: Instant) {
        if self.app_locked(lock, now) {
            return;
        }
        self.state().app_used = Some(now);
    }

    /// Locks the app now. Answers whether it was open.
    pub fn lock_app(&self) -> bool {
        let mut state = self.state();
        let changed = state.app_used.take().is_some();
        if changed {
            state.revision += 1;
        }
        changed
    }

    /// Locks after the unlock choice changed. Always advances, because the
    /// same state now reads differently.
    pub fn reset(&self) {
        let mut state = self.state();
        if !state.close() {
            state.revision += 1;
        }
    }

    /// Locks a timed unlock that ran out by `now`.
    pub fn expire(&self, now: Instant) -> bool {
        let mut state = self.state();
        match state.access {
            Access::Until(until) if until <= now => state.close(),
            _ => false,
        }
    }
}

#[cfg(test)]
mod tests {
    use std::time::{Duration, Instant};

    use copypaste_ipc::SecretUnlock;

    use super::Spoilers;

    const SESSION: SecretUnlock = SecretUnlock::Session;

    #[test]
    fn snapshots_order_reveal_and_conceal_without_persisting() {
        let now = Instant::now();
        let state = Spoilers::default();
        assert_eq!(state.snapshot(SESSION, now).revision, 0);
        let (revealed, changed) = state.set(Some("clip"), true, SESSION, now);
        assert!(changed);
        assert_eq!(
            (revealed.revision, revealed.revealed_ids),
            (1, vec!["clip".into()])
        );
        assert!(!state.set(Some("clip"), true, SESSION, now).1);
        let (concealed, _) = state.set(None, false, SESSION, now);
        assert_eq!((concealed.revision, concealed.revealed_ids), (2, vec![]));
        assert!(!state.set(None, false, SESSION, now).1);
    }

    #[test]
    fn each_choice_decides_what_an_unlock_holds() {
        let now = Instant::now();
        let state = Spoilers::default();
        assert!(!state.snapshot(SecretUnlock::Never, now).locked);
        assert!(state.unlock(SecretUnlock::Always, now).0.locked);
        assert!(state.snapshot(SESSION, now).locked);
        assert!(!state.unlock(SESSION, now).0.locked);
        assert!(
            !state
                .snapshot(SESSION, now + Duration::from_secs(86_400))
                .locked
        );

        let (timed, _, expires) = state.unlock(SecretUnlock::FiveMinutes, now);
        assert!(!timed.locked);
        assert_eq!(expires, Some(now + Duration::from_secs(300)));
        let later = now + Duration::from_secs(300);
        assert!(state.snapshot(SecretUnlock::FiveMinutes, later).locked);
        assert!(state.expire(later));
        assert!(!state.expire(later));
    }

    /// The app lock opens on verification, runs out after the idle time
    /// without use, and closes with the device whatever the time.
    #[test]
    fn the_app_lock_holds_for_its_idle_time_and_closes_with_the_device() {
        let now = Instant::now();
        let five = copypaste_ipc::AppLock::FiveMinutes;
        let state = Spoilers::default();
        assert!(!state.app_locked(copypaste_ipc::AppLock::Off, now));
        assert!(state.app_locked(five, now));

        assert!(state.unlock_app(now));
        assert!(!state.app_locked(five, now + Duration::from_secs(240)));
        state.use_app(five, now + Duration::from_secs(240));
        assert!(!state.app_locked(five, now + Duration::from_secs(480)));
        assert!(state.app_locked(five, now + Duration::from_secs(600)));

        let hiding = copypaste_ipc::AppLock::Immediately;
        state.unlock_app(now);
        assert!(!state.app_locked(hiding, now + Duration::from_secs(86_400)));
        assert!(state.lock(SESSION, now).1, "a device lock wakes clients");
        assert!(state.app_locked(five, now));
        assert!(state.app_locked(hiding, now));
    }

    #[test]
    fn locking_conceals_and_wakes_clients_only_on_change() {
        let now = Instant::now();
        let state = Spoilers::default();
        state.unlock(SESSION, now);
        state.set(Some("clip"), true, SESSION, now);
        let (locked, changed) = state.lock(SESSION, now);
        assert!(changed && locked.locked && locked.revealed_ids.is_empty());
        assert!(!state.lock(SESSION, now).1);
        let before = state.snapshot(SESSION, now).revision;
        state.reset();
        assert_eq!(state.snapshot(SESSION, now).revision, before + 1);
    }
}
