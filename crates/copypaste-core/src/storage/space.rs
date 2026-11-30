//! Return unused encrypted pages without rebuilding a live store or polling.

use std::sync::atomic::Ordering;
use std::sync::{Mutex, PoisonError};
use std::thread::JoinHandle;
use std::time::Duration;

use copypaste_fs::file_lock::{lock_shared, try_lock_exclusive, TryLock};
use rusqlite::Connection;

use super::{connection::run_pragma, Store};

const LEGACY_RECLAIM_BYTES: u64 = 8 * 1024 * 1024;
/// Temp databases stay in memory (`temp_store = MEMORY`, compiled in on
/// Android), so VACUUM holds every live page in RAM. Cap that at the largest
/// buffer one IPC frame may hold; a larger file keeps its mode and only loses
/// reclaim.
const LEGACY_CONVERSION_LIVE_BYTES: u64 = copypaste_ipc::MAX_FRAME_BYTES as u64;
/// Recorded before the rebuild and removed if it fails, so only a process
/// that died mid-rebuild leaves it behind and blocks a repeat.
const LEGACY_CONVERSION_ATTEMPT_KEY: &str = "storage:auto_vacuum_conversion_attempted";
const PAGES_PER_BATCH: u64 = 256;

/// Every published Store keeps a shared lease. Legacy conversion needs the
/// exclusive lease, including against other handles in this process. The OS
/// releases it after a crash; the empty coordination file is never removed.
pub(super) fn lock_store(path: &std::path::Path) -> std::io::Result<(std::fs::File, bool)> {
    let mut lock_path = path.as_os_str().to_owned();
    lock_path.push(".space-lock");
    let file = std::fs::OpenOptions::new()
        .read(true)
        .write(true)
        .create(true)
        .truncate(false)
        .open(lock_path)?;
    // Fresh-file publication already has a concurrent-winner protocol. Both
    // creators can share this lease because new files need no VACUUM.
    if !path.try_exists()? {
        lock_shared(&file)?;
        return Ok((file, false));
    }
    match try_lock_exclusive(&file)? {
        TryLock::Acquired => Ok((file, true)),
        TryLock::WouldBlock => {
            lock_shared(&file)?;
            Ok((file, false))
        }
    }
}

/// Existing databases need a one-time rebuild to acquire pointer-map pages.
/// Run only before the runtime publishes this Store, never after a mutation:
/// VACUUM may renumber implicit rowids used by pending clear-history actions.
/// Avoid rebuilding a large, mostly occupied file merely to change its mode.
pub(super) fn prepare(conn: &Connection) -> rusqlite::Result<()> {
    prepare_within(conn, LEGACY_CONVERSION_LIVE_BYTES)
}

fn prepare_within(conn: &Connection, max_live_bytes: u64) -> rusqlite::Result<()> {
    let mode: u32 = conn.pragma_query_value(None, "auto_vacuum", |r| r.get(0))?;
    if mode == 0 {
        let free: u64 = conn.pragma_query_value(None, "freelist_count", |r| r.get(0))?;
        let pages: u64 = conn.pragma_query_value(None, "page_count", |r| r.get(0))?;
        // SQLCipher exposes this pragma as TEXT; plain SQLite returns INTEGER.
        let page_size: u64 = conn.pragma_query_value(None, "page_size", |r| {
            match r.get::<_, rusqlite::types::Value>(0)? {
                rusqlite::types::Value::Integer(value) if value > 0 => Ok(value as u64),
                rusqlite::types::Value::Text(value) => {
                    value.parse().map_err(|_| rusqlite::Error::InvalidQuery)
                }
                _ => Err(rusqlite::Error::InvalidQuery),
            }
        })?;
        if free.saturating_mul(page_size) < LEGACY_RECLAIM_BYTES
            || free < pages / 4
            || pages.saturating_sub(free).saturating_mul(page_size) > max_live_bytes
        {
            return Ok(());
        }
        let recorded = conn.execute(
            "INSERT INTO sync_device_state (key, value) VALUES (?1, '1') \
             ON CONFLICT(key) DO NOTHING",
            [LEGACY_CONVERSION_ATTEMPT_KEY],
        )?;
        if recorded == 0 {
            return Ok(());
        }
        let converted = conn
            .pragma_update(None, "auto_vacuum", 2)
            .and_then(|()| run_pragma(conn, "VACUUM"));
        if let Err(error) = converted {
            let _ = conn.execute(
                "DELETE FROM sync_device_state WHERE key = ?1",
                [LEGACY_CONVERSION_ATTEMPT_KEY],
            );
            return Err(error);
        }
    }
    reclaim(conn, WalTruncation::Always)
}

/// Store open also retries a truncation an earlier busy reader deferred. A
/// deletion that freed no whole page (most text rows) leaves the WAL to the
/// ordinary autocheckpoint instead of forcing a checkpoint per capture.
#[derive(Clone, Copy, PartialEq, Eq)]
enum WalTruncation {
    Always,
    AfterReclaim,
}

fn reclaim(conn: &Connection, truncation: WalTruncation) -> rusqlite::Result<()> {
    // Maintenance yields to captures, sync and readers. A later deletion or
    // store open retries deferred work; no timer or permanent worker exists.
    conn.busy_timeout(Duration::ZERO)?;
    let result = (|| {
        let mode: u32 = conn.pragma_query_value(None, "auto_vacuum", |r| r.get(0))?;
        if mode != 2 {
            return Ok(());
        }
        let mut reclaimed = false;
        loop {
            let before: u64 = conn.pragma_query_value(None, "freelist_count", |r| r.get(0))?;
            if before == 0 {
                break;
            }
            run_pragma(
                conn,
                &format!("PRAGMA incremental_vacuum({PAGES_PER_BATCH})"),
            )?;
            let after: u64 = conn.pragma_query_value(None, "freelist_count", |r| r.get(0))?;
            if after >= before {
                break;
            }
            reclaimed = true;
            std::thread::yield_now();
        }
        if !reclaimed && truncation == WalTruncation::AfterReclaim {
            return Ok(());
        }
        // A busy reader leaves the WAL intact. Never wait for it or delete
        // journal files directly. SQLite reports that case in the result row.
        run_pragma(conn, "PRAGMA wal_checkpoint(TRUNCATE)")
    })();
    let restored = conn.busy_timeout(Duration::from_secs(5));
    result.and(restored)
}

/// The background space worker's thread. Dropping the last caller-facing
/// `Store` joins it, so no SQLite work outlives the store into process exit,
/// where the SQLCipher and OpenSSL exit handlers free what it would read.
#[derive(Default)]
pub(crate) struct SpaceWorker {
    thread: Mutex<Option<JoinHandle<()>>>,
}

impl Drop for SpaceWorker {
    fn drop(&mut self) {
        let thread = self
            .thread
            .get_mut()
            .unwrap_or_else(PoisonError::into_inner);
        if let Some(thread) = thread.take() {
            let _ = thread.join();
        }
    }
}

impl Store {
    pub(super) fn request_space_reclaim(&self) {
        if !self.incremental_reclaim {
            return;
        }
        let Some(owner) = &self.space_worker else {
            return;
        };
        self.reclaim_requested.store(true, Ordering::Release);
        if self
            .reclaiming
            .compare_exchange(false, true, Ordering::AcqRel, Ordering::Acquire)
            .is_err()
        {
            return;
        }
        let mut slot = owner.thread.lock().unwrap_or_else(PoisonError::into_inner);
        if let Some(finished) = slot.take() {
            let _ = finished.join();
        }
        let store = self.without_space_worker();
        let spawned = std::thread::Builder::new()
            .name("history-space".into())
            .spawn(move || store.reclaim_until_quiet());
        match spawned {
            Ok(thread) => *slot = Some(thread),
            Err(_) => self.reclaiming.store(false, Ordering::Release),
        }
    }

    fn reclaim_until_quiet(&self) {
        loop {
            self.reclaim_requested.store(false, Ordering::Release);
            let result = self
                .conn()
                .and_then(|conn| reclaim(&conn, WalTruncation::AfterReclaim).map_err(Into::into));
            if let Err(error) = &result {
                tracing::debug!(%error, "deferred history space maintenance");
            }
            self.reclaiming.store(false, Ordering::Release);
            // A deletion arriving after the last freelist read must not
            // disappear merely because it was coalesced with this worker.
            let again = result.is_ok()
                && self.reclaim_requested.swap(false, Ordering::AcqRel)
                && self
                    .reclaiming
                    .compare_exchange(false, true, Ordering::AcqRel, Ordering::Acquire)
                    .is_ok();
            if !again {
                return;
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage::test_support::{item, KEY, T0};

    fn bytes(path: &std::path::Path) -> u64 {
        std::fs::metadata(path).unwrap().len()
            + std::fs::metadata(format!("{}-wal", path.display())).map_or(0, |m| m.len())
    }

    fn store_mode(path: &std::path::Path) -> u32 {
        let conn = crate::storage::dbfile::open_validated(path, &KEY).unwrap();
        conn.pragma_query_value(None, "auto_vacuum", |r| r.get(0))
            .unwrap()
    }
    fn store_free(path: &std::path::Path) -> u64 {
        let conn = crate::storage::dbfile::open_validated(path, &KEY).unwrap();
        conn.pragma_query_value(None, "freelist_count", |r| r.get(0))
            .unwrap()
    }

    #[test]
    fn incremental_reclaim_shrinks_disk_and_preserves_pins_search_and_clear_boundary() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("history.db");
        let store = Store::open(&path, &KEY).unwrap();
        // Drive maintenance synchronously so assertions observe its completion.
        store.reclaiming.store(true, Ordering::Release);
        let pinned = store.insert(item("retained pin", T0)).unwrap();
        store.set_pinned(&pinned.id, true).unwrap();
        let mut large = item("discarded large clip", T0 + 1);
        large.content_ciphertext = vec![42; 12 * 1024 * 1024];
        store.insert(large).unwrap();
        let through = store.max_rowid().unwrap();
        let later = store.insert(item("later capture", T0 + 2)).unwrap();
        let conn = store.conn().unwrap();
        run_pragma(&conn, "PRAGMA wal_checkpoint(TRUNCATE)").unwrap();
        let before = bytes(&path);
        assert_eq!(store.delete_all_through(through).unwrap(), 1);
        reclaim(&conn, WalTruncation::AfterReclaim).unwrap();
        assert!(
            bytes(&path) + 8 * 1024 * 1024 < before,
            "before={before}, after={}, mode={}, free={}",
            bytes(&path),
            store_mode(&path),
            store_free(&path)
        );
        assert!(store.get(&pinned.id).unwrap().unwrap().pinned);
        assert!(store.get(&later.id).unwrap().is_some());
        assert_eq!(store.max_rowid().unwrap(), through + 1);
        assert_eq!(store.search("retained", 10).unwrap().len(), 1);
        assert!(store.search("discarded", 10).unwrap().is_empty());
        crate::storage::dbfile::verify_integrity(&conn).unwrap();
        drop(conn);
        drop(store);
        let reopened = Store::open(&path, &KEY).unwrap();
        assert_eq!(reopened.count().unwrap(), 2);
        assert_eq!(reopened.search("retained", 10).unwrap().len(), 1);
    }

    #[test]
    fn a_deletion_that_frees_no_page_does_not_force_a_wal_truncation() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("history.db");
        let store = Store::open(&path, &KEY).unwrap();
        store.reclaiming.store(true, Ordering::Release);
        let removed = store.insert(item("short clip", T0)).unwrap();
        store.insert(item("neighbour clip", T0 + 1)).unwrap();
        assert!(store.delete(&removed.id).unwrap());
        let conn = store.conn().unwrap();
        assert_eq!(store_free(&path), 0);
        let wal = format!("{}-wal", path.display());
        let before = std::fs::metadata(&wal).unwrap().len();
        assert!(before > 0);

        reclaim(&conn, WalTruncation::AfterReclaim).unwrap();

        assert_eq!(std::fs::metadata(&wal).unwrap().len(), before);
    }

    #[test]
    fn legacy_conversion_is_deferred_until_open_and_preserves_versions_and_search() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("legacy.db");
        let store = Store::open(&path, &KEY).unwrap();
        store.reclaiming.store(true, Ordering::Release);
        {
            let conn = store.conn().unwrap();
            conn.pragma_update(None, "auto_vacuum", 0).unwrap();
            run_pragma(&conn, "VACUUM").unwrap();
        }
        let pin = store.insert(item("legacy pin", T0)).unwrap();
        store.set_pinned(&pin.id, true).unwrap();
        let mut large = item("legacy removed", T0 + 1);
        large.content_ciphertext = vec![42; 12 * 1024 * 1024];
        let removed = store.insert(large).unwrap();
        store.delete(&removed.id).unwrap();
        let conn = store.conn().unwrap();
        run_pragma(&conn, "PRAGMA wal_checkpoint(TRUNCATE)").unwrap();
        assert_eq!(
            conn.pragma_query_value(None, "auto_vacuum", |r| r.get::<_, u32>(0))
                .unwrap(),
            0
        );
        let before = bytes(&path);
        drop(conn);
        drop(store);
        let reopened = Store::open(&path, &KEY).unwrap();
        assert!(
            bytes(&path) + 8 * 1024 * 1024 < before,
            "before={before}, after={}, mode={}, free={}",
            bytes(&path),
            store_mode(&path),
            store_free(&path)
        );
        assert!(reopened.get(&pin.id).unwrap().unwrap().pinned);
        assert!(reopened.version(&removed.id).unwrap().unwrap().deleted);
        assert_eq!(reopened.search("legacy", 10).unwrap().len(), 1);
        assert!(reopened.incremental_reclaim);
    }

    #[test]
    fn legacy_conversion_skips_large_live_data_and_is_attempted_once() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("legacy.db");
        let store = Store::open(&path, &KEY).unwrap();
        store.reclaiming.store(true, Ordering::Release);
        let conn = store.conn().unwrap();
        conn.pragma_update(None, "auto_vacuum", 0).unwrap();
        run_pragma(&conn, "VACUUM").unwrap();
        store.insert(item("legacy kept", T0)).unwrap();
        let mut large = item("legacy removed", T0 + 1);
        large.content_ciphertext = vec![42; 12 * 1024 * 1024];
        let removed = store.insert(large).unwrap();
        store.delete(&removed.id).unwrap();
        let mode = || store_mode(&path);

        prepare_within(&conn, 4096).unwrap();
        assert_eq!(mode(), 0, "live data above the bound must not be rebuilt");

        conn.execute(
            "INSERT INTO sync_device_state (key, value) VALUES (?1, '1')",
            [LEGACY_CONVERSION_ATTEMPT_KEY],
        )
        .unwrap();
        prepare_within(&conn, LEGACY_CONVERSION_LIVE_BYTES).unwrap();
        assert_eq!(mode(), 0, "an interrupted conversion must not be retried");
    }

    #[test]
    fn another_handle_cannot_vacuum_while_a_clear_boundary_is_live() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("shared.db");
        let first = Store::open(&path, &KEY).unwrap();
        first.reclaiming.store(true, Ordering::Release);
        let mut large = item("removed", T0);
        large.content_ciphertext = vec![42; 12 * 1024 * 1024];
        let removed = first.insert(large).unwrap();
        let keep = first.insert(item("keep", T0 + 1)).unwrap();
        let through = first.max_rowid().unwrap();
        {
            let conn = first.conn().unwrap();
            conn.pragma_update(None, "auto_vacuum", 0).unwrap();
            run_pragma(&conn, "VACUUM").unwrap();
        }
        first.delete(&removed.id).unwrap();
        let later = first.insert(item("after boundary", T0 + 2)).unwrap();
        let second = Store::open(&path, &KEY).unwrap();
        assert!(
            !second.incremental_reclaim,
            "legacy conversion must wait for every live Store"
        );
        assert_eq!(second.max_rowid().unwrap(), through + 1);
        assert_eq!(first.delete_all_through(through).unwrap(), 1);
        assert!(first.get(&keep.id).unwrap().is_none());
        assert!(first.get(&later.id).unwrap().is_some());
    }
}
