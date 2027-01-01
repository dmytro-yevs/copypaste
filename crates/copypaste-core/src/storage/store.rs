//! The [`Store`] handle: what it takes to get a keyed, schema-validated, pooled
//! connection, and nothing about what is then done with it.

use std::path::{Path, PathBuf};
use std::sync::atomic::AtomicBool;
use std::sync::{Arc, Mutex, PoisonError};
use std::time::Duration;

use rusqlite::OpenFlags;
use zeroize::Zeroizing;

use super::connection::{build_pool, limit_process_heap, release_cached_pages, run_pragma};
use super::model::StoreError;
use super::pool::{Pool, PooledConnection, OPEN_POOLS};
use super::schema::create;

#[cfg(test)]
type BeforeRetentionHook = Box<dyn FnOnce() + Send>;

/// The clipboard store.
///
/// Cheap to clone (the pool is reference-counted) and safe to share across
/// threads.
///
/// Methods live in one `impl Store` block per domain, one file each under
/// `storage/`: rows and history reads (`items`, `history`, `page`, `search`),
/// sync (`versions`, `receipt`, `state`, `identity`), files (`file_*`), the
/// library (`organization`, `rules`, `transforms`), the paste queue, module
/// data (`organization/module_records`, `semantic_index`) and retention.
/// Methods no other crate calls are `pub(crate)`.
#[derive(Clone)]
pub struct Store {
    pool: Pool,
    pub(super) file_operation_changes:
        tokio::sync::broadcast::Sender<copypaste_ipc::FileOperationUpdate>,
    pub(super) path: Option<Arc<PathBuf>>,
    retention: Arc<Mutex<()>>,
    pub(super) semantic_cache: Arc<Mutex<super::semantic_index::SemanticCache>>,
    pub(super) facet_cache: Arc<Mutex<Option<super::history::FacetCache>>>,
    pub(super) reclaiming: Arc<AtomicBool>,
    pub(super) reclaim_requested: Arc<AtomicBool>,
    pub(super) incremental_reclaim: bool,
    /// Held by every caller-facing handle, never by the space worker itself.
    pub(super) space_worker: Option<Arc<super::space::SpaceWorker>>,
    _space_lock: Option<Arc<std::fs::File>>,
    #[cfg(test)]
    before_retention: Arc<Mutex<Option<BeforeRetentionHook>>>,
}

impl std::fmt::Debug for Store {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        // Deliberately opaque: a derived Debug would print the database path,
        // and a path discloses the local username.
        f.write_str("Store { .. }")
    }
}

impl Store {
    /// Opens the database at `path`, creating the canonical schema only when
    /// the file did not exist. The parent directory must already exist.
    ///
    /// `db_key` is the raw 32-byte SQLCipher key. A key that does not open an
    /// existing file yields [`StoreError::InvalidKey`]; there is no fallback
    /// read and no unkeyed plaintext probe.
    pub fn open(path: &Path, db_key: &[u8; 32]) -> Result<Self, StoreError> {
        if let Some(parent) = path.parent() {
            if super::summary_workspace_cleanup::cleanup(parent).is_err() {
                tracing::warn!("could not clean abandoned sync workspaces");
            }
        }
        let (space_lock, exclusive) = super::space::lock_store(path)?;
        let db_key = Zeroizing::new(*db_key);
        let flags = OpenFlags::SQLITE_OPEN_READ_WRITE | OpenFlags::SQLITE_OPEN_NO_MUTEX;
        let conn = if path.try_exists()? {
            let backups = path
                .parent()
                .map(|parent| parent.join(crate::upgrade_backups::DIR_NAME));
            super::dbfile::open_validated_with(path, &db_key, backups.as_deref())?
        } else {
            super::creation::create_and_publish(path, &db_key)?;
            super::dbfile::open_validated(path, &db_key)?
        };
        // A restart onto a populated history would otherwise plan every query
        // from default guesses until the pool first retires a connection.
        let _ = run_pragma(&conn, "PRAGMA optimize");
        // Full legacy-file conversion is confined to opening a store, before
        // this runtime can issue rowid-based clear/undo boundaries.
        if exclusive {
            if let Some(parent) = path.parent() {
                crate::file_transfer::remove_abandoned_copies(parent);
            }
            conn.execute("UPDATE file_operations SET phase='finished',record=json_set(record,'$.phase','interrupted','$.finished_at',?1,'$.error','The operation was interrupted by application shutdown. Try again.') WHERE phase='running'", [crate::now_ms()])?;
            if let Err(error) = super::space::prepare(&conn) {
                tracing::warn!(%error, "deferred history space maintenance");
            }
            copypaste_fs::file_lock::unlock(&space_lock)?;
            copypaste_fs::file_lock::lock_shared(&space_lock)?;
        }
        let incremental_reclaim =
            conn.pragma_query_value(None, "auto_vacuum", |r| r.get::<_, u32>(0))? == 2;
        limit_process_heap(&conn)?;
        drop(conn);

        let pool = build_pool(path.to_owned(), flags, db_key, false)?;
        Ok(Self {
            pool,
            file_operation_changes: tokio::sync::broadcast::channel(16).0,
            path: Some(Arc::new(path.to_owned())),
            incremental_reclaim,
            _space_lock: Some(Arc::new(space_lock)),
            retention: Arc::new(Mutex::new(())),
            semantic_cache: Arc::new(Mutex::new(Default::default())),
            facet_cache: Arc::new(Mutex::new(None)),
            reclaiming: Arc::new(AtomicBool::new(false)),
            reclaim_requested: Arc::new(AtomicBool::new(false)),
            space_worker: Some(Arc::default()),
            #[cfg(test)]
            before_retention: Arc::new(Mutex::new(None)),
        })
    }

    /// Opens a private in-memory database. A named shared-cache URI, because
    /// `:memory:` would give every pooled connection its *own* empty database;
    /// the pool keeps one connection open, never lent, so the database is not
    /// dropped when the pool goes quiet.
    pub fn open_in_memory(db_key: &[u8; 32]) -> Result<Self, StoreError> {
        let db_key = Zeroizing::new(*db_key);
        let uri = format!(
            "file:copypaste-{}?mode=memory&cache=shared",
            uuid::Uuid::new_v4()
        );
        let flags = OpenFlags::SQLITE_OPEN_READ_WRITE
            | OpenFlags::SQLITE_OPEN_CREATE
            | OpenFlags::SQLITE_OPEN_URI
            | OpenFlags::SQLITE_OPEN_NO_MUTEX;
        let pool = build_pool(PathBuf::from(uri), flags, db_key, true)?;
        let mut conn = pool.get()?;
        limit_process_heap(&conn)?;
        create(&mut conn)?;
        drop(conn);
        Ok(Self {
            pool,
            file_operation_changes: tokio::sync::broadcast::channel(16).0,
            path: None,
            incremental_reclaim: false,
            _space_lock: None,
            retention: Arc::new(Mutex::new(())),
            semantic_cache: Arc::new(Mutex::new(Default::default())),
            facet_cache: Arc::new(Mutex::new(None)),
            reclaiming: Arc::new(AtomicBool::new(false)),
            reclaim_requested: Arc::new(AtomicBool::new(false)),
            space_worker: Some(Arc::default()),
            #[cfg(test)]
            before_retention: Arc::new(Mutex::new(None)),
        })
    }

    /// The handle the space worker runs on: it must not keep its own
    /// thread's joiner alive.
    pub(super) fn without_space_worker(&self) -> Self {
        Self {
            space_worker: None,
            ..self.clone()
        }
    }

    /// Checks a connection out of the pool. `pub(super)` so the query modules
    /// share one pool without exposing it to callers.
    pub(super) fn conn(&self) -> Result<PooledConnection, StoreError> {
        self.pool.get()
    }

    /// Waits until every store in this process has closed its connections, or
    /// `timeout` passes, and returns whether they all closed.
    ///
    /// For a process about to exit, so that a write still running on another
    /// thread finishes. A store closes when its last clone drops.
    pub fn wait_for_all_closed(timeout: Duration) -> bool {
        OPEN_POOLS.wait_until_closed(timeout)
    }

    /// Returns cached database pages to the allocator, for an OS memory-pressure
    /// signal. Never waits for a connection: when none is idle, the pages are
    /// serving work in flight and releasing them would only cost a re-read.
    pub fn release_memory(&self) -> Result<(), StoreError> {
        match self.pool.try_get() {
            Some(conn) => Ok(release_cached_pages(&conn)?),
            None => Ok(()),
        }
    }

    /// Serialises destructive retention with settings publication. The closure
    /// cannot escape this boundary, so it cannot be held across an await.
    pub(crate) fn with_retention<T>(&self, work: impl FnOnce() -> T) -> T {
        let _retention = self
            .retention
            .lock()
            .unwrap_or_else(PoisonError::into_inner);
        work()
    }

    #[cfg(test)]
    pub(crate) fn before_next_retention(&self, hook: impl FnOnce() + Send + 'static) {
        *self
            .before_retention
            .lock()
            .unwrap_or_else(PoisonError::into_inner) = Some(Box::new(hook));
    }

    #[cfg(test)]
    pub(crate) fn run_before_retention_hook(&self) {
        let hook = self
            .before_retention
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .take();
        if let Some(hook) = hook {
            hook();
        }
    }

    #[cfg(test)]
    pub(crate) fn retention_is_locked(&self) -> bool {
        self.retention.try_lock().is_err()
    }
}

#[cfg(test)]
mod tests {
    use tempfile::TempDir;

    use super::super::test_support::{item, store, KEY, OTHER_KEY, T0};
    use super::*;

    #[test]
    fn file_backed_store_round_trips_and_rejects_a_wrong_key() {
        let dir = TempDir::new().unwrap();
        let path = dir.path().join("copypaste-v2.db");

        let id = {
            let s = Store::open(&path, &KEY).unwrap();
            let stored = s.insert(item("persisted payload", T0)).unwrap();
            assert_eq!(s.count().unwrap(), 1);
            stored.id
        };

        // Re-opening with the right key validates the schema and keeps the data.
        let s = Store::open(&path, &KEY).unwrap();
        assert_eq!(
            s.get(&id).unwrap().unwrap().content_ciphertext,
            b"ct:persisted payload"
        );
        assert_eq!(s.search("persisted", 10).unwrap().len(), 1);
        drop(s);

        // The wrong key must fail closed — never a fallback read.
        let err = Store::open(&path, &OTHER_KEY).unwrap_err();
        assert!(
            matches!(err, StoreError::InvalidKey),
            "expected InvalidKey, got {err:?}"
        );

        // And the error must not leak the path (it discloses the username).
        let rendered = err.to_string();
        assert!(!rendered.contains(&*path.to_string_lossy()));
        assert!(!rendered.contains("copypaste-v2.db"));
    }

    #[test]
    fn in_memory_pool_shares_one_database() {
        // Every pooled connection must see the same in-memory database, so hold
        // one while working through another.
        let s = store();
        let held = s.conn().unwrap();
        let stored = s.insert(item("across connections", T0)).unwrap();
        assert_eq!(s.count().unwrap(), 1);
        assert!(s.get(&stored.id).unwrap().is_some());
        drop(held);
    }

    #[test]
    fn opening_bounds_sqlite_heap_and_release_never_waits_for_the_pool() {
        let dir = TempDir::new().unwrap();
        let s = Store::open(&dir.path().join("copypaste-v2.db"), &KEY).unwrap();
        let stored = s.insert(item("kept across a release", T0)).unwrap();
        {
            let conn = s.conn().unwrap();
            let limit: i64 = conn
                .query_row("PRAGMA soft_heap_limit", [], |r| r.get(0))
                .unwrap();
            assert_eq!(limit, 10 * 1024 * 1024);
            // Without it the page cache is per connection: the limit could not
            // recycle across the pool and one shrink would not release it all.
            let options = conn
                .prepare("PRAGMA compile_options")
                .unwrap()
                .query_map([], |r| r.get::<_, String>(0))
                .unwrap()
                .collect::<rusqlite::Result<Vec<_>>>()
                .unwrap();
            assert!(options.iter().any(|o| o == "ENABLE_MEMORY_MANAGEMENT"));
        }

        s.release_memory().unwrap();
        // A pool with no idle connection is skipped, not waited on for the
        // ten-second checkout timeout.
        let busy: Vec<_> = (0..4).map(|_| s.conn().unwrap()).collect();
        s.release_memory().unwrap();
        drop(busy);
        assert_eq!(
            s.get(&stored.id).unwrap().unwrap().content_ciphertext,
            b"ct:kept across a release"
        );
    }
}
