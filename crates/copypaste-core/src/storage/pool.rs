//! A fixed-size pool of keyed connections with no thread of its own.
//!
//! Every connection is opened, keyed, lent, retired and closed on the thread
//! that asked for it or returned it, and dropping the last [`Pool`] clone
//! closes the rest before `drop` returns. Exit handlers in SQLCipher and
//! OpenSSL free their heaps and mutexes; a pool thread still opening or closing
//! a connection while they ran read freed memory and crashed the exit.

use std::ops::{Deref, DerefMut};
use std::sync::{Arc, Condvar, Mutex, MutexGuard, PoisonError};
use std::time::{Duration, Instant};

use rusqlite::Connection;

use super::model::StoreError;

/// Opens one connection, keyed and configured, on the calling thread.
pub(super) type Opener = Box<dyn Fn() -> rusqlite::Result<Connection> + Send + Sync>;

/// Why the pool could not lend a connection. Neither variant carries a path.
#[derive(Debug, thiserror::Error)]
pub enum PoolError {
    #[error("timed out waiting for a free connection")]
    Timeout,
    #[error("could not open a connection: {0}")]
    Open(rusqlite::Error),
}

#[derive(Clone, Copy, Debug)]
pub(super) struct Limits {
    pub max_size: usize,
    pub checkout_timeout: Duration,
    /// Idle connections other than the most recently returned one close after
    /// this long.
    pub idle_timeout: Option<Duration>,
    /// Any connection closes once it is this old.
    pub max_lifetime: Option<Duration>,
}

/// Cheap to clone; every clone lends from the same connections.
#[derive(Clone)]
pub(super) struct Pool {
    shared: Arc<Shared>,
}

struct Shared {
    open: Opener,
    retire: fn(&Connection),
    limits: Limits,
    state: Mutex<State>,
    returned: Condvar,
    registry: &'static OpenPools,
}

struct State {
    /// Least recently returned first; checkout takes from the end.
    idle: Vec<Idle>,
    /// Lent, idle and being opened. Never above `limits.max_size`.
    open: usize,
    /// Never lent. Holds a shared-cache in-memory database open.
    keeper: Option<Connection>,
}

struct Idle {
    conn: Lent,
    since: Instant,
}

struct Lent {
    conn: Connection,
    born: Instant,
}

impl Pool {
    /// Opens the first connection before returning, so a key or schema that
    /// cannot be opened fails here. With `keep_one_open` that connection is
    /// never lent and stays open for the life of the pool.
    pub(super) fn new(
        open: Opener,
        retire: fn(&Connection),
        limits: Limits,
        keep_one_open: bool,
    ) -> Result<Self, StoreError> {
        Self::with_registry(open, retire, limits, keep_one_open, &OPEN_POOLS)
    }

    fn with_registry(
        open: Opener,
        retire: fn(&Connection),
        limits: Limits,
        keep_one_open: bool,
        registry: &'static OpenPools,
    ) -> Result<Self, StoreError> {
        registry.opened();
        let pool = Self {
            shared: Arc::new(Shared {
                open,
                retire,
                limits,
                state: Mutex::new(State {
                    idle: Vec::with_capacity(limits.max_size),
                    open: 0,
                    keeper: None,
                }),
                returned: Condvar::new(),
                registry,
            }),
        };
        let first = (pool.shared.open)().map_err(PoolError::Open)?;
        let mut state = pool.shared.lock();
        if keep_one_open {
            state.keeper = Some(first);
        } else {
            state.open = 1;
            state.idle.push(Idle {
                conn: Lent::new(first),
                since: Instant::now(),
            });
        }
        drop(state);
        Ok(pool)
    }

    /// Lends an idle connection, opens one when fewer than `max_size` exist,
    /// and otherwise waits up to the checkout timeout for one to come back.
    pub(super) fn get(&self) -> Result<PooledConnection, StoreError> {
        let deadline = Instant::now() + self.shared.limits.checkout_timeout;
        let mut state = self.shared.lock();
        loop {
            if let Some(idle) = state.idle.pop() {
                return Ok(self.lend(idle.conn));
            }
            if state.open < self.shared.limits.max_size {
                state.open += 1;
                drop(state);
                return self.open_and_lend();
            }
            let left = deadline.saturating_duration_since(Instant::now());
            if left.is_zero() {
                return Err(PoolError::Timeout.into());
            }
            state = self
                .shared
                .returned
                .wait_timeout(state, left)
                .unwrap_or_else(PoisonError::into_inner)
                .0;
        }
    }

    /// Lends an idle connection without opening one or waiting.
    pub(super) fn try_get(&self) -> Option<PooledConnection> {
        let idle = self.shared.lock().idle.pop()?;
        Some(self.lend(idle.conn))
    }

    fn open_and_lend(&self) -> Result<PooledConnection, StoreError> {
        match (self.shared.open)() {
            Ok(conn) => Ok(self.lend(Lent::new(conn))),
            Err(error) => {
                self.shared.lock().open -= 1;
                self.shared.returned.notify_one();
                Err(PoolError::Open(error).into())
            }
        }
    }

    fn lend(&self, conn: Lent) -> PooledConnection {
        PooledConnection {
            pool: self.clone(),
            conn: Some(conn),
        }
    }

    /// Takes a connection back and closes what has outlived the limits.
    ///
    /// A connection left inside a transaction is rolled back, and closed when
    /// that fails, so the next borrower never inherits someone else's
    /// uncommitted work.
    fn check_in(&self, lent: Lent) {
        let reusable = lent.conn.is_autocommit()
            || (lent.conn.execute_batch("ROLLBACK").is_ok() && lent.conn.is_autocommit());
        let limits = self.shared.limits;
        let now = Instant::now();
        let mut retiring = Vec::new();
        {
            let mut state = self.shared.lock();
            if reusable && !limits.outlived(&lent, now) {
                state.idle.push(Idle {
                    conn: lent,
                    since: now,
                });
            } else {
                retiring.push(lent);
            }
            let newest = state.idle.len().saturating_sub(1);
            let mut index = 0;
            retiring.extend(
                state
                    .idle
                    .extract_if(.., |idle| {
                        let expired = limits.outlived(&idle.conn, now)
                            || (index < newest && limits.idled_out(idle, now));
                        index += 1;
                        expired
                    })
                    .map(|idle| idle.conn),
            );
            state.open -= retiring.len();
        }
        self.shared.returned.notify_all();
        for lent in retiring {
            (self.shared.retire)(&lent.conn);
        }
    }

    #[cfg(test)]
    fn counts(&self) -> (usize, usize) {
        let state = self.shared.lock();
        (state.open, state.idle.len())
    }
}

impl Shared {
    fn lock(&self) -> MutexGuard<'_, State> {
        self.state.lock().unwrap_or_else(PoisonError::into_inner)
    }
}

impl Drop for Shared {
    fn drop(&mut self) {
        let state = self.state.get_mut().unwrap_or_else(PoisonError::into_inner);
        state.idle.clear();
        state.keeper = None;
        self.registry.closed();
    }
}

impl Limits {
    fn outlived(&self, lent: &Lent, now: Instant) -> bool {
        self.max_lifetime
            .is_some_and(|lifetime| now.duration_since(lent.born) >= lifetime)
    }

    fn idled_out(&self, idle: &Idle, now: Instant) -> bool {
        self.idle_timeout
            .is_some_and(|timeout| now.duration_since(idle.since) >= timeout)
    }
}

impl Lent {
    fn new(conn: Connection) -> Self {
        Self {
            conn,
            born: Instant::now(),
        }
    }
}

/// A lent connection; dropping it returns the connection to the pool.
pub(super) struct PooledConnection {
    pool: Pool,
    conn: Option<Lent>,
}

impl Deref for PooledConnection {
    type Target = Connection;

    fn deref(&self) -> &Connection {
        &self.conn.as_ref().expect("lent until dropped").conn
    }
}

impl DerefMut for PooledConnection {
    fn deref_mut(&mut self) -> &mut Connection {
        &mut self.conn.as_mut().expect("lent until dropped").conn
    }
}

impl Drop for PooledConnection {
    fn drop(&mut self) {
        if let Some(lent) = self.conn.take() {
            self.pool.check_in(lent);
        }
    }
}

/// How many pools this process has not finished closing.
pub(super) struct OpenPools {
    count: Mutex<usize>,
    changed: Condvar,
}

pub(super) static OPEN_POOLS: OpenPools = OpenPools::new();

impl OpenPools {
    const fn new() -> Self {
        Self {
            count: Mutex::new(0),
            changed: Condvar::new(),
        }
    }

    fn opened(&self) {
        *self.lock() += 1;
    }

    fn closed(&self) {
        *self.lock() -= 1;
        self.changed.notify_all();
    }

    /// Waits until every pool has closed its connections, or `timeout` passes.
    /// Returns whether they all closed.
    pub(super) fn wait_until_closed(&self, timeout: Duration) -> bool {
        let (count, _) = self
            .changed
            .wait_timeout_while(self.lock(), timeout, |count| *count > 0)
            .unwrap_or_else(PoisonError::into_inner);
        *count == 0
    }

    fn lock(&self) -> MutexGuard<'_, usize> {
        self.count.lock().unwrap_or_else(PoisonError::into_inner)
    }
}

#[cfg(test)]
mod tests {
    use std::sync::atomic::{AtomicBool, Ordering};
    use std::thread::{self, ThreadId};

    use rusqlite::functions::FunctionFlags;

    use super::*;

    const LIMITS: Limits = Limits {
        max_size: 4,
        checkout_timeout: Duration::from_secs(10),
        idle_timeout: None,
        max_lifetime: None,
    };

    /// Records the thread that opened and the thread that closed each
    /// connection. SQLite drops a function's closure when the connection that
    /// registered it closes, so that drop marks the close.
    #[derive(Clone, Default)]
    struct Witness {
        opened: Arc<Mutex<Vec<ThreadId>>>,
        closed: Arc<Mutex<Vec<ThreadId>>>,
    }

    struct CloseMarker(Arc<Mutex<Vec<ThreadId>>>);

    impl Drop for CloseMarker {
        fn drop(&mut self) {
            self.0.lock().unwrap().push(thread::current().id());
        }
    }

    impl Witness {
        fn opener(&self) -> Opener {
            let witness = self.clone();
            Box::new(move || {
                let conn = Connection::open_in_memory()?;
                witness.opened.lock().unwrap().push(thread::current().id());
                let marker = CloseMarker(Arc::clone(&witness.closed));
                conn.create_scalar_function("marker", 0, FunctionFlags::SQLITE_UTF8, move |_| {
                    let _ = &marker;
                    Ok(0)
                })?;
                Ok(conn)
            })
        }

        fn opened(&self) -> Vec<ThreadId> {
            self.opened.lock().unwrap().clone()
        }

        fn closed(&self) -> Vec<ThreadId> {
            self.closed.lock().unwrap().clone()
        }
    }

    fn retire_nothing(_: &Connection) {}

    fn leaked_registry() -> &'static OpenPools {
        Box::leak(Box::new(OpenPools::new()))
    }

    fn pool_with(witness: &Witness, limits: Limits) -> Pool {
        Pool::with_registry(
            witness.opener(),
            retire_nothing,
            limits,
            false,
            leaked_registry(),
        )
        .unwrap()
    }

    #[test]
    fn opens_one_connection_up_front_and_the_rest_on_demand() {
        let witness = Witness::default();
        let pool = pool_with(&witness, LIMITS);
        assert_eq!(pool.counts(), (1, 1));

        let lent: Vec<_> = (0..4).map(|_| pool.get().unwrap()).collect();
        assert_eq!(pool.counts(), (4, 0));
        assert!(pool.try_get().is_none(), "try_get never opens");
        drop(lent);
        assert_eq!(pool.counts(), (4, 4));
    }

    #[test]
    fn every_connection_opens_and_closes_on_the_thread_that_used_the_pool() {
        let witness = Witness::default();
        let pool = pool_with(&witness, LIMITS);
        let lent: Vec<_> = (0..4).map(|_| pool.get().unwrap()).collect();
        drop(lent);
        let worker = thread::spawn({
            let pool = pool.clone();
            move || {
                let _held: Vec<_> = (0..4).map(|_| pool.get().unwrap()).collect();
                thread::current().id()
            }
        })
        .join()
        .unwrap();
        assert!(witness.closed().is_empty());

        // The worker only borrowed; nothing opened or closed there.
        drop(pool);
        let here = thread::current().id();
        assert_eq!(witness.opened(), vec![here; 4]);
        assert_eq!(witness.closed(), vec![here; 4]);
        assert!(!witness.closed().contains(&worker));
    }

    #[test]
    fn a_full_pool_waits_for_a_return_and_otherwise_times_out() {
        let witness = Witness::default();
        let limits = Limits {
            checkout_timeout: Duration::from_millis(50),
            ..LIMITS
        };
        let pool = pool_with(&witness, limits);
        let mut lent: Vec<_> = (0..4).map(|_| pool.get().unwrap()).collect();
        assert!(matches!(
            pool.get(),
            Err(StoreError::Pool(PoolError::Timeout))
        ));

        let returning = lent.pop().unwrap();
        let waiter = thread::spawn({
            let pool = pool.clone();
            move || pool.get().map(drop).is_ok()
        });
        thread::sleep(Duration::from_millis(10));
        drop(returning);
        assert!(waiter.join().unwrap());
        assert_eq!(witness.opened().len(), 4);
    }

    #[test]
    fn a_failed_open_frees_its_slot() {
        let refuse = Arc::new(AtomicBool::new(false));
        let witness = Witness::default();
        let opener = witness.opener();
        let gate = Arc::clone(&refuse);
        let pool = Pool::with_registry(
            Box::new(move || {
                if gate.load(Ordering::SeqCst) {
                    return Err(rusqlite::Error::InvalidQuery);
                }
                opener()
            }),
            retire_nothing,
            LIMITS,
            false,
            leaked_registry(),
        )
        .unwrap();
        let first = pool.get().unwrap();
        refuse.store(true, Ordering::SeqCst);
        assert!(matches!(
            pool.get(),
            Err(StoreError::Pool(PoolError::Open(_)))
        ));
        assert_eq!(pool.counts(), (1, 0));
        refuse.store(false, Ordering::SeqCst);
        let _second = pool.get().unwrap();
        drop(first);
        assert_eq!(pool.counts(), (2, 1));
    }

    #[test]
    fn surplus_idle_connections_close_after_the_idle_timeout() {
        let witness = Witness::default();
        let limits = Limits {
            idle_timeout: Some(Duration::from_millis(20)),
            ..LIMITS
        };
        let pool = pool_with(&witness, limits);
        drop((0..3).map(|_| pool.get().unwrap()).collect::<Vec<_>>());
        assert_eq!(pool.counts(), (3, 3));

        thread::sleep(Duration::from_millis(40));
        drop(pool.get().unwrap());
        // The connection just returned is the warm one; the others idled out.
        assert_eq!(pool.counts(), (1, 1));
        assert_eq!(witness.closed().len(), 2);
    }

    #[test]
    fn an_old_connection_closes_when_it_comes_back() {
        let witness = Witness::default();
        let limits = Limits {
            max_lifetime: Some(Duration::from_millis(20)),
            ..LIMITS
        };
        let pool = pool_with(&witness, limits);
        let old = pool.get().unwrap();
        thread::sleep(Duration::from_millis(40));
        drop(old);
        assert_eq!(pool.counts(), (0, 0));
        assert_eq!(witness.closed().len(), 1);
        drop(pool.get().unwrap());
        assert_eq!(pool.counts(), (1, 1));
    }

    #[test]
    fn retiring_runs_the_hook_on_the_returning_thread() {
        static RETIRED_ON: Mutex<Vec<ThreadId>> = Mutex::new(Vec::new());
        fn record(_: &Connection) {
            RETIRED_ON.lock().unwrap().push(thread::current().id());
        }
        let witness = Witness::default();
        let limits = Limits {
            max_lifetime: Some(Duration::ZERO),
            ..LIMITS
        };
        let pool = Pool::with_registry(witness.opener(), record, limits, false, leaked_registry())
            .unwrap();
        drop(pool.get().unwrap());
        assert_eq!(*RETIRED_ON.lock().unwrap(), vec![thread::current().id()]);
    }

    #[test]
    fn a_connection_returned_inside_a_transaction_is_rolled_back() {
        let witness = Witness::default();
        let pool = pool_with(&witness, LIMITS);
        {
            let conn = pool.get().unwrap();
            conn.execute_batch("BEGIN; CREATE TABLE abandoned (x INTEGER);")
                .unwrap();
            assert!(!conn.is_autocommit());
        }
        let conn = pool.get().unwrap();
        assert!(conn.is_autocommit());
        let tables: i64 = conn
            .query_row("SELECT COUNT(*) FROM sqlite_master", [], |r| r.get(0))
            .unwrap();
        assert_eq!(tables, 0);
        assert_eq!(
            witness.opened().len(),
            1,
            "the rolled-back connection is reused"
        );
    }

    #[test]
    fn the_kept_connection_is_never_lent_and_closes_with_the_pool() {
        let witness = Witness::default();
        let pool = Pool::with_registry(
            witness.opener(),
            retire_nothing,
            LIMITS,
            true,
            leaked_registry(),
        )
        .unwrap();
        assert_eq!(pool.counts(), (0, 0));
        let lent: Vec<_> = (0..4).map(|_| pool.get().unwrap()).collect();
        assert_eq!(witness.opened().len(), 5);
        drop(lent);
        drop(pool);
        assert_eq!(witness.closed().len(), 5);
    }

    #[test]
    fn waiting_for_open_pools_ends_when_the_last_clone_drops_elsewhere() {
        let registry = leaked_registry();
        let witness = Witness::default();
        let pool =
            Pool::with_registry(witness.opener(), retire_nothing, LIMITS, false, registry).unwrap();
        assert!(!registry.wait_until_closed(Duration::ZERO));

        let holder = thread::spawn({
            let pool = pool.clone();
            move || {
                let _conn = pool.get().unwrap();
                thread::sleep(Duration::from_millis(50));
            }
        });
        drop(pool);
        assert!(registry.wait_until_closed(Duration::from_secs(10)));
        // Closed by the holder's thread, and finished before the wait returned.
        assert_eq!(witness.closed().len(), 1);
        holder.join().unwrap();
    }

    #[test]
    fn a_pool_that_cannot_open_its_first_connection_is_not_counted() {
        let registry = leaked_registry();
        let opened = Pool::with_registry(
            Box::new(|| Err(rusqlite::Error::InvalidQuery)),
            retire_nothing,
            LIMITS,
            false,
            registry,
        );
        assert!(matches!(opened, Err(StoreError::Pool(PoolError::Open(_)))));
        assert!(registry.wait_until_closed(Duration::ZERO));
    }
}
