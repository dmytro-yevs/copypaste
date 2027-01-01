//! When the retention bound runs, as distinct from what it deletes.
//!
//! The limits live in `storage::retention`. This module owns the schedule:
//! [`RetentionGate`] debounces bursts, [`RetentionBatch`] defers to one
//! end-of-batch sweep. Sweeping later deletes *less, later* (safe direction),
//! so a batch that ends any other way still sweeps.

use std::collections::HashSet;
use std::sync::atomic::AtomicBool;
use std::sync::{Mutex, PoisonError};
use std::time::{Duration, Instant};

use copypaste_sync_model::protocol::ItemSummary;
use scopeguard::{guard_on_success, OnSuccess, ScopeGuard};
use tracing::warn;

use crate::storage::organization::is_record_id;
use crate::storage::{Store, StoreError};

/// How long applied versions may coalesce onto one retention sweep.
pub(crate) const RETENTION_DEBOUNCE: Duration = Duration::from_millis(250);

pub fn policy_tightened(
    before: &copypaste_ipc::ConfigData,
    after: &copypaste_ipc::ConfigData,
) -> bool {
    let unlimited = copypaste_ipc::NO_HISTORY_LIMIT;
    after.storage_quota_bytes < before.storage_quota_bytes
        || (after.history_limit != unlimited
            && (before.history_limit == unlimited || after.history_limit < before.history_limit))
        || (after.retention_days > 0
            && (before.retention_days == 0 || after.retention_days < before.retention_days))
}

pub fn enforce_retention_report(store: &Store, settings: &copypaste_ipc::ConfigData) -> u64 {
    enforce_retention_with(store, || settings.clone())
}

/// Read the retention policy only after this store's destructive-work barrier
/// has been acquired.
pub fn enforce_retention_with(
    store: &Store,
    settings: impl FnOnce() -> copypaste_ipc::ConfigData,
) -> u64 {
    #[cfg(test)]
    store.run_before_retention_hook();
    store.with_retention(|| {
        let settings = settings();
        enforce_retention_report_unlocked(store, &settings)
    })
}

/// Join settings publication to the destructive-work barrier. Every settings
/// acknowledgement takes this path, even when the new policy is less strict.
pub fn reconcile_policy(
    store: &Store,
    settings: impl FnOnce() -> copypaste_ipc::ConfigData,
    enforce: bool,
) -> u64 {
    #[cfg(test)]
    store.run_before_retention_hook();
    store.with_retention(|| {
        let settings = settings();
        if enforce {
            enforce_retention_report_unlocked(store, &settings)
        } else {
            0
        }
    })
}

fn age_cutoff(settings: &copypaste_ipc::ConfigData) -> Option<i64> {
    let days = i64::from(settings.retention_days);
    (days > 0).then(|| crate::now_ms() - days * 86_400_000)
}

fn enforce_retention_report_unlocked(store: &Store, settings: &copypaste_ipc::ConfigData) -> u64 {
    #[cfg(test)]
    sweeps::record();

    let mut removed = 0;
    if settings.history_limit != copypaste_ipc::NO_HISTORY_LIMIT {
        match store.evict_over_cap(u64::from(settings.history_limit)) {
            Ok(count) => removed += count,
            Err(e) => warn!(error = ?e, "history cap eviction failed"),
        }
    }
    match store.evict_over_byte_cap(settings.storage_quota_bytes) {
        Ok(count) => removed += count,
        Err(e) => warn!(error = ?e, "storage quota eviction failed"),
    }
    // Measured from the wall clock: `created_at` is caller-supplied, and one
    // row stamped a year ahead wiped the whole history.
    if let Some(cutoff) = age_cutoff(settings) {
        match store.evict_older_than(cutoff) {
            Ok(count) => removed += count,
            Err(e) => warn!(error = ?e, "age-based retention failed"),
        }
    }
    removed
}

/// Those of `clips`, live ones not held here, that the next sweep would delete
/// if they were stored now. With `all_wanted`, the newest of them also leave no
/// room for the oldest; otherwise this device may refuse some of them, and only
/// what is stored already counts.
pub(crate) fn outside_retention(
    store: &Store,
    settings: &copypaste_ipc::ConfigData,
    clips: &[ItemSummary],
    all_wanted: bool,
) -> Result<HashSet<String>, StoreError> {
    let mut keys: Vec<(i64, String)> = clips
        .iter()
        .filter(|clip| !clip.pinned && !is_record_id(&clip.item_id))
        .map(|clip| (clip.created_at, clip.item_id.clone()))
        .collect();
    let limit = settings.history_limit;
    let max_items = (limit != copypaste_ipc::NO_HISTORY_LIMIT).then_some(u64::from(limit));
    let arriving = if all_wanted && max_items.is_some() {
        keys.clone()
    } else {
        Vec::new()
    };
    let oldest = store.oldest_kept(max_items, settings.storage_quota_bytes, arriving)?;
    let cutoff = age_cutoff(settings);
    keys.retain(|key| {
        cutoff.is_some_and(|cutoff| key.0 < cutoff)
            || oldest.as_ref().is_some_and(|oldest| key < oldest)
    });
    if keys.is_empty() {
        return Ok(HashSet::new());
    }
    let pinned = store.pinned_by_record()?;
    keys.retain(|(_, id)| !pinned.contains(id));
    Ok(keys.into_iter().map(|(_, id)| id).collect())
}

pub fn enforce_retention(store: &Store, settings: &copypaste_ipc::ConfigData) {
    let _ = enforce_retention_report(store, settings);
}

/// Coalesces the sweeps of a burst of independent writes onto one run.
/// Used by the sync source, where items arrive one merge at a time.
#[derive(Default)]
pub struct RetentionGate {
    last_run: Mutex<Option<Instant>>,
    pub(crate) trailing_scheduled: AtomicBool,
}

impl RetentionGate {
    /// True when this caller owns the sweep for the current window.
    pub(crate) fn claim(&self) -> bool {
        let mut last = self.last_run.lock().unwrap_or_else(PoisonError::into_inner);
        if last.is_none_or(|at| at.elapsed() >= RETENTION_DEBOUNCE) {
            *last = Some(Instant::now());
            true
        } else {
            false
        }
    }

    pub(crate) fn stamp(&self) {
        *self.last_run.lock().unwrap_or_else(PoisonError::into_inner) = Some(Instant::now());
    }
}

/// The store and settings one batch will sweep.
///
/// Reached only through the batch that owns it, so a caller cannot sweep a
/// store it did not write to (ADR-0023).
pub struct BatchScope<'a> {
    store: &'a Store,
    settings: copypaste_ipc::ConfigData,
    current_settings: BatchPolicy<'a>,
}

enum BatchPolicy<'a> {
    Static(copypaste_ipc::ConfigData),
    Dynamic(&'a dyn Fn() -> copypaste_ipc::ConfigData),
}

impl BatchPolicy<'_> {
    fn read(&self) -> copypaste_ipc::ConfigData {
        match self {
            Self::Static(settings) => settings.clone(),
            Self::Dynamic(settings) => settings(),
        }
    }
}

impl<'a> BatchScope<'a> {
    pub fn store(&self) -> &'a Store {
        self.store
    }

    pub fn settings(&self) -> &copypaste_ipc::ConfigData {
        &self.settings
    }
}

/// One sweep for a whole batch of writes, run when the batch ends.
///
/// `OnSuccess`, not `Always`: a sweep reached by unwinding would run database
/// work in a destructor, which can double-panic into an abort, and the caller's
/// pin restoration has not run either (DMY-156).
pub type RetentionBatch<'a> = ScopeGuard<BatchScope<'a>, fn(BatchScope<'a>), OnSuccess>;

/// Opens a batch. The sweep runs when it drops, unless [`finish`] or
/// [`disarm`] resolves it first.
#[must_use]
pub fn batch<'a>(store: &'a Store, settings: &'a copypaste_ipc::ConfigData) -> RetentionBatch<'a> {
    guard_on_success(
        BatchScope {
            store,
            settings: settings.clone(),
            current_settings: BatchPolicy::Static(settings.clone()),
        },
        sweep as fn(BatchScope<'a>),
    )
}

/// Opens a batch whose terminal sweep reads the retention policy after it has
/// acquired the store barrier. `settings` remains the ingress snapshot used by
/// every item in this batch for limits and classification.
#[must_use]
pub fn batch_with_current_policy<'a>(
    store: &'a Store,
    settings: copypaste_ipc::ConfigData,
    current_settings: &'a dyn Fn() -> copypaste_ipc::ConfigData,
) -> RetentionBatch<'a> {
    guard_on_success(
        BatchScope {
            store,
            settings,
            current_settings: BatchPolicy::Dynamic(current_settings),
        },
        sweep as fn(BatchScope<'a>),
    )
}

fn sweep(scope: BatchScope<'_>) {
    enforce_retention_with(scope.store, || scope.current_settings.read());
}

/// Sweep now rather than on drop, for a caller that wants the limits enforced
/// before it reports success.
pub fn finish(batch: RetentionBatch<'_>) {
    sweep(ScopeGuard::into_inner(batch));
}

/// Retire a batch without sweeping, for a caller that has established no sweep
/// is owed. Getting this wrong deletes history the user still has
/// (DMY-156), so the predicate belongs at the call site, not here.
pub fn disarm(batch: RetentionBatch<'_>) {
    let _ = ScopeGuard::into_inner(batch);
}

/// Counts the sweeps run on this thread, so a test can prove a batch sweeps
/// once rather than once per item.
///
/// Thread-local rather than global: `cargo test` runs test functions in
/// parallel and a shared counter would make the assertion depend on whatever
/// else was running.
#[cfg(test)]
pub(crate) mod sweeps {
    use std::cell::Cell;

    thread_local! {
        static COUNT: Cell<u32> = const { Cell::new(0) };
    }

    pub(crate) fn record() {
        COUNT.with(|n| n.set(n.get() + 1));
    }

    /// Sweeps since the last call, resetting the count.
    pub(crate) fn take() -> u32 {
        COUNT.with(|n| n.replace(0))
    }
}

#[cfg(test)]
mod tests {
    use std::sync::{mpsc, Arc, Mutex};

    use super::*;
    use crate::storage::test_support::{item, store};

    const T0: i64 = 1_700_000_000_000;

    fn settings() -> copypaste_ipc::ConfigData {
        copypaste_ipc::ConfigData::default()
    }

    #[test]
    fn a_tighter_policy_is_the_only_settings_change_that_needs_a_sweep() {
        let before = copypaste_ipc::ConfigData {
            retention_days: 3,
            history_limit: 100,
            ..settings()
        };

        let mut after = before.clone();
        after.poll_interval_ms = 250;
        assert!(!policy_tightened(&before, &after));

        after = before.clone();
        after.history_limit -= 1;
        assert!(policy_tightened(&before, &after));

        after = before.clone();
        after.history_limit = copypaste_ipc::NO_HISTORY_LIMIT;
        assert!(!policy_tightened(&before, &after));
        assert!(policy_tightened(&after, &before));

        after = before.clone();
        after.storage_quota_bytes -= 1;
        assert!(policy_tightened(&before, &after));

        after = before.clone();
        after.retention_days = before.retention_days - 1;
        assert!(policy_tightened(&before, &after));

        after = before.clone();
        after.retention_days = 0;
        assert!(!policy_tightened(&before, &after));

        let disabled = copypaste_ipc::ConfigData {
            retention_days: 0,
            ..before.clone()
        };
        assert!(policy_tightened(&disabled, &before));
    }

    #[test]
    fn a_report_counts_only_real_removals_and_keeps_pins_and_the_newest() {
        let store = store();
        let pinned = store.insert(item("pinned", T0)).unwrap();
        let removed = store.insert(item("removable", T0 + 1)).unwrap();
        let newest = store.insert(item("newest", T0 + 2)).unwrap();
        store.set_pinned(&pinned.id, true).unwrap();
        let settings = copypaste_ipc::ConfigData {
            history_limit: 1,
            ..settings()
        };

        assert_eq!(enforce_retention_report(&store, &settings), 1);
        assert_eq!(store.count().unwrap(), 2);
        assert!(store.get(&pinned.id).unwrap().is_some());
        assert!(store.get(&newest.id).unwrap().is_some());
        assert!(store.get(&removed.id).unwrap().is_none());
        assert_eq!(enforce_retention_report(&store, &settings), 0);
    }

    #[test]
    fn offered_clips_the_full_limits_would_delete_are_outside_retention() {
        let now = crate::now_ms();
        let store = store();
        let offer = |id: &str, created_at: i64, pinned: bool| ItemSummary {
            item_id: id.into(),
            created_at,
            deleted: false,
            content_hash: id.into(),
            origin_device_id: "peer".into(),
            pinned,
            pin_order: None,
            pin_updated_at: 0,
            forms_at: None,
            picture_form: false,
            forms_tag: 0,
        };
        let offered = [
            offer("old", now - 10_000, false),
            offer("old-pinned", now - 10_000, true),
            offer("org:v1:record", now - 10_000, false),
            offer("between", now - 1_500, false),
        ];
        let outside = |settings: &copypaste_ipc::ConfigData| {
            let mut ids: Vec<_> = outside_retention(&store, settings, &offered, true)
                .unwrap()
                .into_iter()
                .collect();
            ids.sort();
            ids
        };
        for age in [3_000, 2_000, 1_000] {
            store
                .insert(item(&format!("clip-{age}"), now - age))
                .unwrap();
        }
        let bytes = store.quota_usage().unwrap().unpinned_bytes;
        let mut limits = settings();
        limits.history_limit = 4;
        assert_eq!(outside(&limits), [""; 0], "one more fits");
        limits.history_limit = 3;
        assert_eq!(outside(&limits), ["old"]);

        let mut quota = settings();
        quota.storage_quota_bytes = bytes + 1;
        assert_eq!(outside(&quota), ["old"], "full since an earlier build");
        quota.storage_quota_bytes = bytes - 1;
        assert_eq!(enforce_retention_report(&store, &quota), 1);
        assert_eq!(outside(&quota), ["old"], "the last one dropped did not fit");
        quota.storage_quota_bytes = bytes;
        assert_eq!(outside(&quota), [""; 0], "the quota was raised");

        let days = copypaste_ipc::ConfigData {
            retention_days: 1,
            ..settings()
        };
        let expired = [offer("expired", now - 86_500_000, false)];
        let expired = outside_retention(&store, &days, &expired, true).unwrap();
        assert_eq!(expired.len(), 1);

        // Two are left, and room for 64 is left to offers that go nowhere.
        limits.history_limit = 13;
        let many: Vec<_> = (0..100)
            .map(|n| offer(&format!("offer-{n:03}"), now - 10_000 + n, false))
            .collect();
        let mut late: Vec<_> = outside_retention(&store, &limits, &many, true)
            .unwrap()
            .into_iter()
            .collect();
        late.sort();
        assert_eq!((late.len(), &*late[24]), (25, "offer-024"));
        let some_refused = outside_retention(&store, &limits, &many, false).unwrap();
        assert!(some_refused.is_empty());
    }

    /// The defaults keep forever: with no item limit and no retention period,
    /// only the storage quota may evict.
    #[test]
    fn the_default_policy_keeps_every_item_under_the_quota() {
        let store = store();
        for n in 0..25 {
            store.insert(item(&format!("item-{n}"), T0 + n)).unwrap();
        }

        assert_eq!(enforce_retention_report(&store, &settings()), 0);
        assert_eq!(store.count().unwrap(), 25);
    }

    #[test]
    fn a_batch_sweeps_once_when_it_ends_not_once_per_write() {
        let s = store();
        let settings = settings();

        sweeps::take();
        {
            let _batch = batch(&s, &settings);
            for n in 0..50 {
                s.insert(item(&format!("item-{n}"), T0 + n * 60_000))
                    .unwrap();
            }
            assert_eq!(sweeps::take(), 0, "a batch must not sweep while it is open");
        }
        assert_eq!(sweeps::take(), 1, "the sweep must run when the batch ends");
    }

    /// `finish` is for a caller that wants the limits enforced before it
    /// reports success; dropping the same batch again must not sweep twice.
    #[test]
    fn finishing_a_batch_sweeps_exactly_once() {
        let s = store();
        let settings = settings();

        sweeps::take();
        finish(batch(&s, &settings));
        assert_eq!(sweeps::take(), 1);
    }

    /// The sweep is owed however the batch exits — a `?` in the middle of an
    /// import must still leave the history bounded.
    #[test]
    fn an_early_return_still_pays_the_sweep() {
        let s = store();
        let settings = settings();

        sweeps::take();
        let bail = |store: &Store| -> Result<(), ()> {
            let _batch = batch(store, &settings);
            store.insert(item("only", T0)).unwrap();
            Err(())
        };
        assert!(bail(&s).is_err());
        assert_eq!(sweeps::take(), 1);
    }

    /// DMY-156: a batch that owes no sweep can be disarmed, and then nothing
    /// runs one — so an import that wrote no rows cannot evict existing history
    /// under a lowered cap.
    #[test]
    fn a_disarmed_batch_never_sweeps() {
        let s = store();
        let settings = settings();

        sweeps::take();
        disarm(batch(&s, &settings));
        assert_eq!(sweeps::take(), 0, "a disarmed batch must not sweep");
    }

    /// DMY-156: a panic during the batch must not run the sweep. The caller's
    /// pin restoration has not happened, and database work in a destructor
    /// during unwind can double-panic and abort the process.
    #[test]
    fn a_panic_during_a_batch_does_not_sweep() {
        let s = store();
        let settings = settings();

        sweeps::take();
        let result = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
            let _batch = batch(&s, &settings);
            s.insert(item("before the panic", T0)).unwrap();
            panic!("simulated failure");
        }));
        assert!(result.is_err());
        assert_eq!(
            sweeps::take(),
            0,
            "a panic must not trigger a sweep in the destructor"
        );
    }

    /// The batch must sweep the store it was opened on, not one a caller passed
    /// separately — that is what makes the token a proof rather than a flag.
    #[test]
    fn a_batch_sweeps_the_store_it_was_opened_on() {
        let s = store();
        let settings = settings();

        let open = batch(&s, &settings);
        s.insert(item("only", T0)).unwrap();
        assert_eq!(open.store().count().unwrap(), 1);
        assert_eq!(open.settings().history_limit, settings.history_limit);
        finish(open);
    }

    #[test]
    fn the_gate_lets_one_caller_through_per_window() {
        let gate = RetentionGate::default();
        assert!(gate.claim(), "the first caller owns the window");
        assert!(!gate.claim(), "a second caller in the same window does not");
    }

    #[test]
    fn a_relaxed_policy_acknowledgement_waits_for_an_old_sweep() {
        let s = store();
        s.insert(item("old", T0)).unwrap();
        s.insert(item("new", T0 + 1)).unwrap();
        let old = copypaste_ipc::ConfigData {
            history_limit: 1,
            ..settings()
        };
        let current = Arc::new(Mutex::new(old.clone()));
        let (sweep_ready_tx, sweep_ready_rx) = mpsc::channel();
        let (release_sweep_tx, release_sweep_rx) = mpsc::channel();
        let sweep = {
            let s = s.clone();
            let old = old.clone();
            std::thread::spawn(move || {
                s.with_retention(|| {
                    sweep_ready_tx.send(()).unwrap();
                    release_sweep_rx.recv().unwrap();
                    assert_eq!(enforce_retention_report_unlocked(&s, &old), 1);
                });
            })
        };
        sweep_ready_rx.recv().unwrap();
        let (attempt_tx, attempt_rx) = mpsc::channel();
        s.before_next_retention(move || attempt_tx.send(()).unwrap());
        let (ack_tx, ack_rx) = mpsc::channel();
        let worker = {
            let s = s.clone();
            let current = Arc::clone(&current);
            std::thread::spawn(move || {
                current.lock().unwrap().history_limit = 2;
                reconcile_policy(&s, || current.lock().unwrap().clone(), false);
                ack_tx.send(()).unwrap();
            })
        };
        attempt_rx.recv().unwrap();
        assert!(
            ack_rx.try_recv().is_err(),
            "acknowledgement passed the sweep"
        );

        release_sweep_tx.send(()).unwrap();
        sweep.join().unwrap();
        ack_rx.recv().unwrap();
        worker.join().unwrap();
        assert_eq!(s.count().unwrap(), 1);
    }

    #[test]
    fn reconciliation_reads_even_a_relaxed_policy_under_the_store_barrier() {
        let s = store();
        let reader_store = s.clone();
        assert_eq!(
            reconcile_policy(
                &s,
                move || {
                    assert!(
                        reader_store.retention_is_locked(),
                        "the policy reader escaped the retention barrier"
                    );
                    settings()
                },
                false,
            ),
            0
        );
    }
}
