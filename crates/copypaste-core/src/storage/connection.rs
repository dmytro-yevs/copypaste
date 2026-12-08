//! Keying a connection, the per-connection pragmas, and the pool that re-applies
//! both to every connection it opens. None of these settings persist in the
//! file, so the pool's opener and the probe connection in [`super::store`]
//! must run the same sequence in the same order.

use std::path::PathBuf;
use std::time::Duration;

use rusqlite::{functions::FunctionFlags, Connection, OpenFlags, Transaction, TransactionBehavior};
use zeroize::Zeroizing;

use super::model::{is_not_a_database, StoreError};
use super::pool::{Limits, Pool};

/// Open a transaction that is going to write. **Every write path must use this**
/// rather than `Connection::transaction`.
///
/// `transaction()` is DEFERRED: it takes no lock until its first statement, so a
/// transaction that reads before it writes upgrades a read lock to a write lock
/// mid-way. In WAL that upgrade returns `SQLITE_BUSY_SNAPSHOT` the instant
/// another connection is writing, and — unlike ordinary lock contention —
/// `busy_timeout` does not retry it, because the reader's snapshot is already
/// stale and no amount of waiting fixes that. The daemon has two connections to
/// one file (the store's pool and `meta`'s), so "another connection is writing"
/// is the ordinary case during a sync round, not a rare one.
///
/// IMMEDIATE takes the write lock up front, which `busy_timeout` *does* wait on.
///
/// Found by `demo-p2p.sh`: a capture during a peer sync round failed with
/// "the item could not be stored" as soon as [`super::Store::insert_or_bump`]
/// began probing for a dedup match inside its own transaction.
pub(super) fn write_tx(conn: &mut Connection) -> rusqlite::Result<Transaction<'_>> {
    conn.transaction_with_behavior(TransactionBehavior::Immediate)
}

/// WAL gives many concurrent readers and one writer; four connections is what
/// required by the daemon (`CopyPaste-j8p`).
const POOL_SIZE: usize = 4;

/// File pools: how long a checkout waits, when a surplus idle connection
/// closes, and when any connection is replaced. An in-memory pool never closes
/// one: its database lives only while a connection to it is open.
const FILE_POOL_LIMITS: Limits = Limits {
    max_size: POOL_SIZE,
    checkout_timeout: Duration::from_secs(10),
    idle_timeout: Some(Duration::from_secs(10 * 60)),
    max_lifetime: Some(Duration::from_secs(30 * 60)),
};
const MEMORY_POOL_LIMITS: Limits = Limits {
    idle_timeout: None,
    max_lifetime: None,
    ..FILE_POOL_LIMITS
};

/// Per-connection pragmas, applied in order *after* `PRAGMA key`.
const CONNECTION_PRAGMAS: &[&str] = &[
    // Without it a reader and the writer race instantly and surface a silent
    // SQLITE_BUSY.
    "PRAGMA busy_timeout = 5000",
    "PRAGMA journal_mode = WAL",
    "PRAGMA synchronous = NORMAL",
    "PRAGMA foreign_keys = ON",
    // Keeps temp B-trees (which hold decrypted intermediates) off the disk.
    "PRAGMA temp_store = MEMORY",
    // Zeroes freed cells inside pages a delete writes anyway, so a deleted
    // clip does not linger in them. FAST adds no page writes.
    "PRAGMA secure_delete = FAST",
    "PRAGMA wal_autocheckpoint = 1000",
    "PRAGMA journal_size_limit = 67108864",
    "PRAGMA cache_size = -8192",
    // Bounds what `PRAGMA optimize` will do: without it each analysed index is
    // scanned in full, which is the cost this is meant to avoid paying.
    "PRAGMA analysis_limit = 400",
];

/// Process-wide soft cap on SQLite heap memory.
///
/// `.cargo/config.toml` enables `SQLITE_ENABLE_MEMORY_MANAGEMENT`, so every
/// connection shares one page-cache LRU and this limit recycles clean pages
/// across the pool instead of letting each connection keep its own 8 MiB
/// target warm. It is soft: no allocation fails because of it. 10 MiB is the
/// smallest limit that still fits one connection's full target above the
/// ~1.2 MiB of schema, statement and codec state measured for four
/// connections. `temp_store = MEMORY` keeps the sorter from spilling decrypted
/// rows to disk when this limit is reached.
const SOFT_HEAP_LIMIT_PRAGMA: &str = "PRAGMA soft_heap_limit = 10485760";

pub(super) fn limit_process_heap(conn: &Connection) -> rusqlite::Result<()> {
    run_pragma(conn, SOFT_HEAP_LIMIT_PRAGMA)
}

/// Frees every unpinned cached page in the process. Because the page cache is
/// shared, shrinking through one connection releases the whole pool's pages.
pub(super) fn release_cached_pages(conn: &Connection) -> rusqlite::Result<()> {
    run_pragma(conn, "PRAGMA shrink_memory")
}

/// Runs `PRAGMA optimize` as the pool retires a connection.
///
/// Nothing else in the tree writes `sqlite_stat1`, so the planner works from
/// default selectivity guesses and picks `idx_items_history` — seeking on
/// `pinned`, a two-valued column — over the `created_at` range that
/// `idx_items_evictable` was built for. `optimize` analyses only what changed
/// enough to be worth it. It runs on the thread returning a connection, so it
/// never waits for a writer: a busy file skips it until the next retirement.
fn optimize_before_close(conn: &Connection) {
    let _ = conn.busy_timeout(Duration::ZERO);
    let _ = run_pragma(conn, "PRAGMA optimize");
}

/// `target` is a file path, or a shared-cache URI with `in_memory`.
pub(super) fn build_pool(
    target: PathBuf,
    flags: OpenFlags,
    db_key: Zeroizing<[u8; 32]>,
    in_memory: bool,
) -> Result<Pool, StoreError> {
    // The key has to live as long as the pool: every connection the pool opens
    // later needs it. That is inherent to pooling an encrypted database.
    let open = move || {
        let conn = Connection::open_with_flags(&target, flags)?;
        apply_key(&conn, &db_key)?;
        apply_connection_pragmas(&conn)?;
        register_semantic_functions(&conn)?;
        Ok(conn)
    };
    let limits = if in_memory {
        MEMORY_POOL_LIMITS
    } else {
        FILE_POOL_LIMITS
    };
    Pool::new(Box::new(open), optimize_before_close, limits, in_memory)
}

fn register_semantic_functions(conn: &Connection) -> rusqlite::Result<()> {
    conn.create_scalar_function(
        "copypaste_semantic_kind",
        2,
        FunctionFlags::SQLITE_UTF8 | FunctionFlags::SQLITE_DETERMINISTIC,
        |context| {
            let content_type = context.get::<String>(0)?;
            let Some(content) = context.get::<Option<String>>(1)? else {
                // Binary and unindexed rows have no joined FTS content.
                return Ok(None);
            };
            Ok(crate::classify_semantic(&content_type, &content)
                .map(|classification| classification.kind.as_str()))
        },
    )
}

/// `PRAGMA key` in SQLCipher raw-key form. **Must be the first statement on
/// every connection**, before any other pragma or query.
///
/// The `x'<64 lowercase hex>'` form takes the 32 bytes as the page key directly
/// and skips PBKDF2. No other cipher parameter is set: the SQLCipher 4 defaults
/// are what we want, and `cipher_page_size` / `kdf_iter` /
/// `cipher_hmac_algorithm` would change the derived key or the page layout.
pub(super) fn apply_key(conn: &Connection, db_key: &[u8; 32]) -> rusqlite::Result<()> {
    let key_hex = Zeroizing::new(hex::encode(db_key));
    let stmt = Zeroizing::new(format!("PRAGMA key = \"x'{}'\"", key_hex.as_str()));
    run_pragma(conn, &stmt)
}

pub(super) fn apply_connection_pragmas(conn: &Connection) -> rusqlite::Result<()> {
    for pragma in CONNECTION_PRAGMAS {
        run_pragma(conn, pragma)?;
    }
    Ok(())
}

/// Runs a pragma, tolerating the ones that return a row (`journal_mode`,
/// `busy_timeout`, …). `Connection::execute` rejects those.
pub(super) fn run_pragma(conn: &Connection, sql: &str) -> rusqlite::Result<()> {
    let mut stmt = conn.prepare(sql)?;
    let mut rows = stmt.query([])?;
    while rows.next()?.is_some() {}
    Ok(())
}

/// Proves the key is right before anything else touches the file. Fails closed:
/// a wrong key is an error, never a fallback to an unkeyed read.
pub(super) fn validate_key(conn: &Connection) -> Result<(), StoreError> {
    match conn.query_row("SELECT COUNT(*) FROM sqlite_master", [], |r| {
        r.get::<_, i64>(0)
    }) {
        Ok(_) => Ok(()),
        Err(e) if is_not_a_database(&e) => Err(StoreError::InvalidKey),
        Err(e) => Err(e.into()),
    }
}

#[cfg(test)]
mod tests {
    use tempfile::TempDir;

    use super::super::test_support::{item, KEY, T0};
    use super::super::Store;
    use super::*;

    #[test]
    fn every_file_pool_connection_is_keyed_configured_and_sees_one_file() {
        let dir = TempDir::new().unwrap();
        let flags = OpenFlags::SQLITE_OPEN_READ_WRITE
            | OpenFlags::SQLITE_OPEN_CREATE
            | OpenFlags::SQLITE_OPEN_NO_MUTEX;
        let pool = build_pool(
            dir.path().join("pool.db"),
            flags,
            Zeroizing::new(KEY),
            false,
        )
        .unwrap();

        let first = pool.get().unwrap();
        first
            .execute("CREATE TABLE pool_test (value INTEGER)", [])
            .unwrap();
        first
            .execute("INSERT INTO pool_test VALUES (42)", [])
            .unwrap();
        let connections: Vec<_> = (0..3).map(|_| pool.get().unwrap()).collect();
        for conn in connections.iter().chain([&first]) {
            let value: i64 = conn
                .query_row("SELECT value FROM pool_test", [], |row| row.get(0))
                .unwrap();
            assert_eq!(value, 42);
            let timeout: i64 = conn
                .query_row("PRAGMA busy_timeout", [], |row| row.get(0))
                .unwrap();
            assert_eq!(timeout, 5000);
            let secure_delete: i64 = conn
                .query_row("PRAGMA secure_delete", [], |row| row.get(0))
                .unwrap();
            assert_eq!(secure_delete, 2, "deleted cells must be zeroed (FAST)");
            conn.query_row(
                "SELECT copypaste_semantic_kind('text/plain', 'x')",
                [],
                |_| Ok(()),
            )
            .unwrap();
        }
        assert!(matches!(
            build_pool(
                dir.path().join("pool.db"),
                flags,
                Zeroizing::new(super::super::test_support::OTHER_KEY),
                false
            ),
            Err(StoreError::Pool(_))
        ));
    }

    #[test]
    fn memory_pool_keeps_shared_database_alive() {
        let uri = format!(
            "file:pool-{}?mode=memory&cache=shared",
            uuid::Uuid::new_v4()
        );
        let flags = OpenFlags::SQLITE_OPEN_READ_WRITE
            | OpenFlags::SQLITE_OPEN_CREATE
            | OpenFlags::SQLITE_OPEN_URI
            | OpenFlags::SQLITE_OPEN_NO_MUTEX;
        let pool = build_pool(PathBuf::from(uri), flags, Zeroizing::new(KEY), true).unwrap();
        {
            let conn = pool.get().unwrap();
            conn.execute("CREATE TABLE pool_test (value INTEGER)", [])
                .unwrap();
            conn.execute("INSERT INTO pool_test VALUES (42)", [])
                .unwrap();
        }
        let conn = pool.get().unwrap();
        let value: i64 = conn
            .query_row("SELECT value FROM pool_test", [], |row| row.get(0))
            .unwrap();
        assert_eq!(value, 42);
    }

    #[test]
    fn dropping_the_store_closes_every_connection_before_drop_returns() {
        let dir = TempDir::new().unwrap();
        let path = dir.path().join("copypaste-v2.db");
        let s = Store::open(&path, &KEY).unwrap();
        s.insert(item("written through the pool", T0)).unwrap();
        let lent: Vec<_> = (0..4).map(|_| s.conn().unwrap()).collect();
        drop(lent);
        let wal = dir.path().join("copypaste-v2.db-wal");
        assert!(wal.exists());

        drop(s);
        // SQLite deletes the WAL as the last connection to the file closes.
        assert!(!wal.exists());
    }

    #[test]
    fn database_is_encrypted_on_disk_and_in_wal_mode() {
        let dir = TempDir::new().unwrap();
        let path = dir.path().join("copypaste-v2.db");
        let s = Store::open(&path, &KEY).unwrap();
        s.insert(item("plaintext marker chinchilla", T0)).unwrap();
        {
            let conn = s.conn().unwrap();
            let mode: String = conn
                .query_row("PRAGMA journal_mode", [], |r| r.get(0))
                .unwrap();
            assert_eq!(mode, "wal");
            run_pragma(&conn, "PRAGMA wal_checkpoint(TRUNCATE)").unwrap();
        }
        drop(s);

        let bytes = std::fs::read(&path).unwrap();
        assert!(!bytes.starts_with(b"SQLite format 3\0"));
        assert!(!bytes
            .windows(b"chinchilla".len())
            .any(|w| w == b"chinchilla"));
    }
}
