use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::{Mutex, MutexGuard, PoisonError, RwLock};

use copypaste_fs::Visibility;

use crate::sync::{SyncCursor, EXCHANGE_REVISION};
use crate::ORGANIZATION_KINDS;

pub const DEFAULT_CURSOR_FILE_NAME: &str = "sync-cursors.json";

#[derive(Clone, Copy, Default, PartialEq, Eq, serde::Serialize, serde::Deserialize)]
struct Record {
    #[serde(default)]
    since_ms: i64,
    #[serde(default)]
    relay_floor_ms: Option<i64>,
    /// The organization record classes this device declared when it earned
    /// `since_ms`. Peers withhold newer classes from a device that declares
    /// fewer, so a cursor earned under fewer classes is not a cursor for them.
    #[serde(default)]
    organization_kinds: u32,
    /// The [`EXCHANGE_REVISION`] of the last session that completed.
    #[serde(default)]
    exchange_revision: u32,
}

impl Record {
    fn new(since_ms: i64, relay_floor_ms: Option<i64>) -> Self {
        Self {
            since_ms,
            relay_floor_ms,
            organization_kinds: ORGANIZATION_KINDS,
            exchange_revision: EXCHANGE_REVISION,
        }
    }
}

impl From<Record> for SyncCursor {
    fn from(record: Record) -> Self {
        let renew = record.exchange_revision < EXCHANGE_REVISION;
        Self {
            since_ms: if renew || record.organization_kinds < ORGANIZATION_KINDS {
                0
            } else {
                record.since_ms
            },
            relay_floor_ms: record.relay_floor_ms,
            renew,
        }
    }
}

#[derive(Default, serde::Serialize, serde::Deserialize)]
struct CursorFile {
    #[serde(default)]
    peers: BTreeMap<String, Record>,
    /// The oldest version a running session had asked for. The app can die
    /// after storing one and before noting whom it is owed to, so whoever opens
    /// this owes it to every peer.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    asked_ms: Option<i64>,
}

impl CursorFile {
    fn into_peers(mut self) -> BTreeMap<String, Record> {
        if let Some(asked_ms) = self.asked_ms {
            for record in self.peers.values_mut() {
                record.relay_floor_ms = Some(lower(record.relay_floor_ms, asked_ms));
            }
        }
        self.peers
    }
}

pub struct CursorStore {
    path: PathBuf,
    state: RwLock<BTreeMap<String, Record>>,
    /// Two devices can dial each other at once, so a peer can have more than
    /// one session. Never locked before `state`.
    running: Mutex<Running>,
}

#[derive(Default)]
struct Running {
    next_id: u64,
    sessions: BTreeMap<u64, RunningSession>,
}

struct RunningSession {
    pairing_id: String,
    /// The lowest floor noted since it began.
    floor_ms: Option<i64>,
    /// The oldest version it asked for, not known to be stored yet.
    asked_ms: Option<i64>,
    rewound: bool,
    unconfirmed: bool,
}

impl RunningSession {
    fn note(&mut self, floor_ms: i64) {
        self.floor_ms = Some(lower(self.floor_ms, floor_ms));
    }
}

fn lower(floor: Option<i64>, floor_ms: i64) -> i64 {
    floor.map_or(floor_ms, |floor| floor.min(floor_ms))
}

/// One running session's hold on the cursor of its peer. Dropped without
/// [`CursorStore::record_session`], it leaves the cursor as it is.
pub struct CursorSession<'a> {
    store: &'a CursorStore,
    id: u64,
    start: SyncCursor,
}

impl CursorSession<'_> {
    /// The cursor the session starts from.
    #[must_use]
    pub fn start(&self) -> SyncCursor {
        self.start
    }

    /// The peer may not have stored what it was sent: a version offered below
    /// its own cursor has to be offered again.
    pub fn unconfirmed(&self) {
        if let Some(running) = self.store.lock_running().sessions.get_mut(&self.id) {
            running.unconfirmed = true;
            if let Some(floor_ms) = self.start.relay_floor_ms {
                running.note(floor_ms);
            }
        }
    }

    /// Versions from `from_ms` on are about to be asked for. The peer takes
    /// them for delivered, so until this session is recorded our cursor must
    /// not be past one that may never be stored. Written even if it is not:
    /// see [`CursorFile::asked_ms`].
    pub fn expecting(&self, from_ms: i64) {
        self.store.mutate(|state| {
            let mut running = self.store.lock_running();
            let Some(own) = running.sessions.get_mut(&self.id) else {
                return false;
            };
            own.asked_ms = Some(from_ms);
            if let Some(record) = state.get_mut(&own.pairing_id) {
                record.since_ms = record.since_ms.min(from_ms);
            }
            true
        });
    }
}

impl Drop for CursorSession<'_> {
    fn drop(&mut self) {
        self.store.lock_running().sessions.remove(&self.id);
    }
}

impl std::fmt::Debug for CursorStore {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("CursorStore").finish_non_exhaustive()
    }
}

impl CursorStore {
    #[must_use]
    pub fn open(path: &Path) -> Self {
        // Resetting every cursor is safe but expensive — a full re-exchange with
        // every peer — so it is said out loud. Only a missing file is ordinary;
        // it is what the first run looks like. The kind is logged rather than
        // the error, because an `io::Error` may render the path (the privacy contract).
        let peers = match std::fs::read(path) {
            Ok(bytes) => serde_json::from_slice::<CursorFile>(&bytes)
                .map(CursorFile::into_peers)
                .unwrap_or_else(|_| {
                    tracing::warn!(
                        "the peer sync cursors are damaged; re-exchanging in full with every peer"
                    );
                    BTreeMap::new()
                }),
            Err(error) if error.kind() == std::io::ErrorKind::NotFound => BTreeMap::new(),
            Err(error) => {
                tracing::warn!(
                    kind = ?error.kind(),
                    "the peer sync cursors could not be read; re-exchanging in full with every peer"
                );
                BTreeMap::new()
            }
        };
        Self {
            path: path.to_path_buf(),
            state: RwLock::new(peers),
            running: Mutex::default(),
        }
    }

    #[must_use]
    pub fn get(&self, pairing_id: &str) -> SyncCursor {
        self.state
            .read()
            .ok()
            .and_then(|state| state.get(pairing_id).copied())
            // Nothing says what an unrecorded peer has read or is owed.
            .unwrap_or_else(|| Record::new(0, Some(0)))
            .into()
    }

    /// A version noted from here on can be too late for the session, so its
    /// floor outlives [`Self::record_session`].
    #[must_use]
    pub fn begin_session(&self, pairing_id: &str) -> CursorSession<'_> {
        let mut running = self.lock_running();
        let id = running.next_id;
        running.next_id += 1;
        running.sessions.insert(
            id,
            RunningSession {
                pairing_id: pairing_id.to_string(),
                floor_ms: None,
                asked_ms: None,
                rewound: false,
                unconfirmed: false,
            },
        );
        drop(running);
        // Read last: a version noted before the session was known is in it.
        CursorSession {
            store: self,
            id,
            start: self.get(pairing_id),
        }
    }

    /// `reached` also names what the session found that the peer still lacks.
    pub fn record_session(&self, session: &CursorSession<'_>, reached: SyncCursor) {
        self.mutate(|state| {
            let mut running = self.lock_running();
            let Some(mut ended) = running.sessions.remove(&session.id) else {
                return false;
            };
            // Another session with this peer can still fail to store its own.
            let asked = running.sessions.values().filter_map(|other| {
                other
                    .asked_ms
                    .filter(|_| other.pairing_id == ended.pairing_id)
            });
            let since_ms = asked.fold(reached.since_ms.max(0), i64::min);
            drop(running);
            if let Some(floor_ms) = reached.relay_floor_ms {
                ended.note(floor_ms);
            }
            let since_ms = if ended.rewound { 0 } else { since_ms };
            let mut record = Record::new(since_ms, ended.floor_ms);
            if session.start.renew && ended.unconfirmed {
                record.exchange_revision = 0;
            }
            state.insert(ended.pairing_id, record) != Some(record)
        });
    }

    /// Lower every *other* peer's floor to `floor_ms`, the peer it came from
    /// having it already.
    pub fn note_applied(&self, from_pairing_id: &str, floor_ms: i64) {
        // `""` used to mean "from no peer", which reads as a pairing id that
        // simply matches nothing — and it silently became the wrong call the
        // moment an id could be empty. [`Self::note_local`] is that case.
        debug_assert!(
            !from_pairing_id.is_empty(),
            "empty pairing id: use `note_local` for a version that came from no peer"
        );
        self.note_written(Some(from_pairing_id), floor_ms);
    }

    /// Lower *every* peer's floor: the version came from no peer, so none of
    /// them has it.
    pub fn note_local(&self, floor_ms: i64) {
        self.note_written(None, floor_ms);
    }

    /// Whatever our own cursor for a peer says: it is how far we have read
    /// that peer, and the peer can have read us further.
    fn note_written(&self, from_pairing_id: Option<&str>, floor_ms: i64) {
        self.mutate(|state| {
            for session in self.lock_running().sessions.values_mut() {
                if from_pairing_id != Some(session.pairing_id.as_str()) {
                    session.note(floor_ms);
                }
            }
            let mut changed = false;
            for (pairing_id, record) in state.iter_mut() {
                if from_pairing_id.is_some_and(|from| pairing_id == from) {
                    continue;
                }
                let lowered = Some(lower(record.relay_floor_ms, floor_ms));
                if record.relay_floor_ms != lowered {
                    record.relay_floor_ms = lowered;
                    changed = true;
                }
            }
            changed
        });
    }

    /// Re-exchange everything with one peer on its next session: its versions
    /// from the start, and ours from the start whatever its cursor says. The
    /// relay floor clears when that session is recorded; one already running
    /// is not that session.
    pub fn rewind(&self, pairing_id: &str) {
        self.mutate(|state| {
            for session in self.lock_running().sessions.values_mut() {
                if session.pairing_id == pairing_id {
                    session.rewound = true;
                    session.note(0);
                }
            }
            let record = Record::new(0, Some(0));
            state.insert(pairing_id.to_string(), record) != Some(record)
        });
    }

    pub fn forget(&self, pairing_id: &str) {
        self.mutate(|state| state.remove(pairing_id).is_some());
    }

    pub fn retain(&self, keep: &[String]) {
        self.mutate(|state| {
            let before = state.len();
            state.retain(|id, _| keep.iter().any(|k| k == id));
            state.len() != before
        });
    }

    fn lock_running(&self) -> MutexGuard<'_, Running> {
        self.running.lock().unwrap_or_else(PoisonError::into_inner)
    }

    fn mutate(&self, f: impl FnOnce(&mut BTreeMap<String, Record>) -> bool) {
        let Ok(mut state) = self.state.write() else {
            tracing::error!("sync-cursor store lock is poisoned");
            return;
        };
        let restore = state.clone();
        if !f(&mut state) {
            return;
        }
        let running = self.lock_running();
        let asked_ms = running.sessions.values().filter_map(|own| own.asked_ms);
        let file = CursorFile {
            peers: state.clone(),
            asked_ms: asked_ms.min(),
        };
        drop(running);
        if let Err(error) = write_atomically(&self.path, &file) {
            // Memory must never claim progress the disk does not have. A cursor
            // left ahead of the file skips history for the rest of this run that
            // a restart would go back and ask for, so the peer is told it is
            // caught up on rows it never received. Rolling back costs a
            // re-exchange and nothing else; that is the direction to fail in.
            *state = restore;
            tracing::warn!(
                kind = ?error.kind(),
                "could not persist the peer sync cursors; the in-memory cursors were rolled back"
            );
        }
    }
}

/// `fsync`ed before the rename publishes it, unlike the copy this replaced: a
/// rename that outlives its own contents leaves a file that will not parse, and
/// [`CursorStore::open`] answers that by resetting every cursor to zero — a full
/// re-exchange with every peer.
fn write_atomically(path: &Path, file: &CursorFile) -> Result<(), std::io::Error> {
    let json = serde_json::to_vec(file).map_err(std::io::Error::other)?;
    copypaste_fs::write_atomically(path, &json, Visibility::Inherited)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn store(dir: &tempfile::TempDir) -> CursorStore {
        CursorStore::open(&dir.path().join(DEFAULT_CURSOR_FILE_NAME))
    }

    fn complete(cursors: &CursorStore, pairing_id: &str, since_ms: i64) {
        cursors.record_session(&cursors.begin_session(pairing_id), reached(since_ms));
    }

    fn reached(since_ms: i64) -> SyncCursor {
        SyncCursor {
            since_ms,
            ..Default::default()
        }
    }

    #[test]
    fn unchanged_session_does_not_replace_cursor_file_but_relay_floor_is_cleared() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);
        // Replacing the path with a sentinel proves no file write was attempted.
        std::fs::write(&cursors.path, b"unchanged sentinel").unwrap();
        complete(&cursors, "phone", 5_000);
        assert_eq!(std::fs::read(&cursors.path).unwrap(), b"unchanged sentinel");
        cursors.note_local(4_000);
        assert_eq!(cursors.get("phone").relay_floor_ms, Some(4_000));
        complete(&cursors, "phone", 5_000);
        assert_eq!(
            CursorStore::open(&cursors.path).get("phone").relay_floor_ms,
            None
        );
    }

    #[test]
    fn a_rewound_peer_exchanges_full_history_once() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);
        cursors.rewind("phone");
        let rewound = store(&dir).get("phone");
        assert_eq!((rewound.since_ms, rewound.advertise_from(9_000)), (0, 0));
        complete(&cursors, "phone", 9_000);
        assert_eq!(cursors.get("phone").advertise_from(9_000), 9_000);
    }

    #[test]
    fn an_unknown_pairing_starts_from_the_beginning_of_history() {
        let dir = tempfile::tempdir().unwrap();
        assert_eq!(store(&dir).get("nobody").since_ms, 0);
    }

    /// The first session can end in the peer but not here.
    #[test]
    fn a_version_stored_before_the_first_recorded_session_is_owed() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        drop(cursors.begin_session("phone"));
        cursors.note_applied("laptop", 900);
        assert!(cursors.get("phone").advertise_from(5_000) <= 900);
    }

    #[test]
    fn a_recorded_session_survives_a_reopen() {
        let dir = tempfile::tempdir().unwrap();
        complete(&store(&dir), "laptop", 1_700);
        assert_eq!(store(&dir).get("laptop").since_ms, 1_700);
    }

    #[test]
    fn a_cursor_earned_before_library_records_reads_as_a_full_exchange_once() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        std::fs::write(&path, br#"{"peers":{"laptop":{"since_ms":1700}}}"#).unwrap();
        let cursors = CursorStore::open(&path);
        assert_eq!(cursors.get("laptop").since_ms, 0);

        complete(&cursors, "laptop", 1_800);
        assert_eq!(CursorStore::open(&path).get("laptop").since_ms, 1_800);
    }

    /// Until a session completes, whatever interrupts it.
    #[test]
    fn a_cursor_of_an_earlier_build_is_exchanged_in_full_once() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        let earlier = br#"{"peers":{"laptop":{"since_ms":1700,"organization_kinds":3}}}"#;
        std::fs::write(&path, earlier).unwrap();
        let cursors = CursorStore::open(&path);
        drop(cursors.begin_session("laptop"));
        cursors.note_local(1_500);

        let cursors = CursorStore::open(&path);
        let start = cursors.get("laptop");
        assert_eq!((start.since_ms, start.advertise_to(1_700, 1)), (0, 0));
        assert_eq!(
            start.advertise_to(1_700, 0),
            1_500,
            "a peer not updated yet"
        );

        complete(&cursors, "laptop", 1_800);
        let after = CursorStore::open(&path).get("laptop");
        assert_eq!((after.since_ms, after.relay_floor_ms), (1_800, None));
    }

    #[test]
    fn a_damaged_or_missing_file_reads_as_a_full_exchange() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        std::fs::write(&path, b"not json").unwrap();
        assert_eq!(CursorStore::open(&path).get("laptop").since_ms, 0);
    }

    #[test]
    fn applying_an_older_version_pulls_every_other_peer_back_to_it() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        complete(&cursors, "phone", 5_000);

        cursors.note_applied("phone", 900);

        assert_eq!(
            cursors.get("laptop").relay_floor_ms,
            Some(900),
            "the relayed version must be re-advertised to the other peer"
        );
        assert_eq!(
            cursors.get("phone").relay_floor_ms,
            None,
            "the peer it came from already has it"
        );
        assert_eq!(cursors.get("laptop").advertise_from(5_000), 900);
    }

    #[test]
    fn a_relayed_version_reaches_a_peer_that_has_read_us_further_than_we_read_it() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        // The phone has sent nothing yet, but has our versions up to 5 000.
        complete(&cursors, "phone", 0);

        cursors.note_applied("laptop", 900);

        assert_eq!(cursors.get("phone").advertise_from(5_000), 900);
    }

    #[test]
    fn a_version_relayed_during_a_session_is_advertised_in_the_next_one() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);

        // The phone and this device dialled each other at once.
        let dialled = cursors.begin_session("phone");
        let accepted = cursors.begin_session("phone");
        cursors.record_session(&dialled, reached(5_000));
        cursors.note_applied("laptop", 900);
        cursors.record_session(&accepted, reached(5_000));
        assert_eq!(cursors.get("phone").relay_floor_ms, Some(900));

        complete(&cursors, "phone", 5_000);
        assert_eq!(cursors.get("phone").relay_floor_ms, None);
    }

    /// The initiator is done once its last message is written, and the link
    /// can break before the peer stores it.
    #[test]
    fn versions_a_peer_never_confirmed_are_offered_again() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);
        cursors.note_applied("laptop", 900);

        let session = cursors.begin_session("phone");
        session.unconfirmed();
        cursors.record_session(&session, reached(5_000));

        assert_eq!(cursors.get("phone").relay_floor_ms, Some(900));
    }

    /// Also when another session with the peer completes in between.
    #[test]
    fn versions_asked_for_but_never_stored_are_read_again() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);

        let failing = cursors.begin_session("phone");
        failing.expecting(1_000);
        assert_eq!(store(&dir).get("phone").since_ms, 1_000, "the app can die");
        complete(&cursors, "phone", 5_000);
        drop(failing);
        assert_eq!(cursors.get("phone").since_ms, 1_000);

        complete(&cursors, "phone", 5_000);
        assert_eq!(cursors.get("phone").since_ms, 5_000);
    }

    /// The app can die with a version stored that no other peer is known to
    /// be owed yet. Once the session ended, whoever is owed is known.
    #[test]
    fn versions_asked_for_when_the_app_died_are_owed_to_every_peer() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);
        complete(&cursors, "laptop", 5_000);

        let session = cursors.begin_session("phone");
        session.expecting(1_000);
        assert_eq!(cursors.get("laptop").relay_floor_ms, None);
        assert_eq!(store(&dir).get("laptop").relay_floor_ms, Some(1_000));

        cursors.record_session(&session, reached(5_000));
        assert_eq!(store(&dir).get("laptop").relay_floor_ms, None);
    }

    #[test]
    fn a_rewind_survives_the_session_it_interrupts() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "phone", 5_000);

        let running = cursors.begin_session("phone");
        cursors.rewind("phone");
        cursors.record_session(&running, reached(5_000));

        let rewound = cursors.get("phone");
        assert_eq!((rewound.since_ms, rewound.advertise_from(9_000)), (0, 0));
    }

    #[test]
    fn writing_an_older_local_version_pulls_every_peer_back_to_it() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        complete(&cursors, "phone", 6_000);

        cursors.note_local(900);

        assert_eq!(cursors.get("laptop").advertise_from(5_000), 900);
        assert_eq!(cursors.get("phone").advertise_from(6_000), 900);
    }

    #[test]
    fn a_completed_session_clears_the_relay_floor() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        cursors.note_applied("phone", 900);
        assert_eq!(cursors.get("laptop").relay_floor_ms, Some(900));

        complete(&cursors, "laptop", 5_100);
        assert_eq!(cursors.get("laptop").relay_floor_ms, None);
        assert_eq!(cursors.get("laptop").advertise_from(5_100), 5_100);
    }

    #[test]
    fn the_lowest_of_several_relayed_versions_wins() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        cursors.note_applied("phone", 900);
        cursors.note_applied("phone", 400);
        cursors.note_applied("phone", 4_000);
        assert_eq!(cursors.get("laptop").relay_floor_ms, Some(400));
    }

    #[test]
    fn forgetting_a_pairing_drops_its_cursor() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        cursors.forget("laptop");
        assert_eq!(cursors.get("laptop").since_ms, 0);
        assert_eq!(store(&dir).get("laptop").since_ms, 0);
    }

    #[test]
    fn retain_drops_cursors_for_pairings_that_are_gone() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        complete(&cursors, "phone", 6_000);
        cursors.retain(&["phone".to_string()]);
        assert_eq!(cursors.get("laptop").since_ms, 0);
        assert_eq!(cursors.get("phone").since_ms, 6_000);
    }

    /// A cursor left ahead of the file would tell a peer it is caught up on
    /// rows this device never durably recorded, and a restart would not go back
    /// for them. Failing the other way costs one re-exchange.
    #[test]
    fn a_write_that_cannot_land_rolls_the_cursors_back() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        // A directory where the file goes. The write itself succeeds; the
        // rename that publishes it cannot, which is the failure the rollback is
        // for. A missing parent would not do: the writer creates one.
        std::fs::create_dir(&path).unwrap();
        let cursors = CursorStore::open(&path);

        complete(&cursors, "laptop", 5_000);

        assert_eq!(
            cursors.get("laptop").since_ms,
            0,
            "memory kept a cursor the disk never took"
        );
    }

    /// One *call* lowers every peer and reaches the disk. It does not count
    /// writes — two would pass this identically; the bound on how many happen
    /// is [`a_page_that_changes_nothing_does_not_write_at_all`]'s.
    #[test]
    fn one_call_lowers_every_peer_and_reaches_the_disk() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        let cursors = CursorStore::open(&path);
        complete(&cursors, "laptop", 5_000);
        complete(&cursors, "phone", 6_000);

        // Removing the file first makes the next write observable: whatever is
        // on disk afterwards was produced by this call alone.
        std::fs::remove_file(&path).unwrap();
        cursors.note_local(900);

        assert!(path.exists(), "the page never reached the disk");
        let reopened = CursorStore::open(&path);
        assert_eq!(reopened.get("laptop").advertise_from(5_000), 900);
        assert_eq!(reopened.get("phone").advertise_from(6_000), 900);
    }

    /// The counter half of the rule above: a page that moves nothing must not
    /// spend an fsync proving it.
    #[test]
    fn a_page_that_changes_nothing_does_not_write_at_all() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        let cursors = CursorStore::open(&path);
        complete(&cursors, "laptop", 5_000);
        cursors.note_local(900);

        std::fs::remove_file(&path).unwrap();
        cursors.note_local(900);

        assert!(
            !path.exists(),
            "an unchanged page rewrote the cursor file anyway"
        );
    }

    #[derive(Clone, Default)]
    struct Capture(std::sync::Arc<std::sync::Mutex<Vec<u8>>>);

    impl std::io::Write for Capture {
        fn write(&mut self, buf: &[u8]) -> std::io::Result<usize> {
            self.0.lock().expect("capture").extend_from_slice(buf);
            Ok(buf.len())
        }
        fn flush(&mut self) -> std::io::Result<()> {
            Ok(())
        }
    }

    impl<'a> tracing_subscriber::fmt::MakeWriter<'a> for Capture {
        type Writer = Self;
        fn make_writer(&'a self) -> Self::Writer {
            self.clone()
        }
    }

    fn logs_from(f: impl FnOnce()) -> String {
        let capture = Capture::default();
        let subscriber = tracing_subscriber::fmt()
            .with_writer(capture.clone())
            .with_ansi(false)
            .finish();
        tracing::subscriber::with_default(subscriber, f);
        let bytes = capture.0.lock().expect("capture").clone();
        String::from_utf8(bytes).expect("utf-8")
    }

    /// The store's path contains the local username, so the corruption warning
    /// is asserted on rather than read (the privacy contract).
    #[test]
    fn the_corruption_warning_names_no_path() {
        let dir = tempfile::tempdir().unwrap();
        let holder = dir.path().join("wilhelmina-and-co");
        std::fs::create_dir_all(&holder).unwrap();
        let path = holder.join(DEFAULT_CURSOR_FILE_NAME);
        std::fs::write(&path, b"not json").unwrap();

        let logs = logs_from(|| {
            let _ = CursorStore::open(&path);
        });

        assert!(logs.contains("damaged"), "the reset was never reported");
        assert!(!logs.contains("wilhelmina"), "leaked a path: {logs}");
        assert!(!logs.contains(DEFAULT_CURSOR_FILE_NAME), "leaked a path");
    }

    /// A missing file is the first run, not a fault, and must stay silent or the
    /// warning means nothing.
    #[test]
    fn a_missing_file_warns_about_nothing() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join(DEFAULT_CURSOR_FILE_NAME);
        let logs = logs_from(|| {
            let _ = CursorStore::open(&path);
        });
        assert!(logs.is_empty(), "a first run logged: {logs}");
    }

    #[test]
    fn the_cursor_file_holds_no_key_material() {
        let dir = tempfile::tempdir().unwrap();
        let cursors = store(&dir);
        complete(&cursors, "laptop", 5_000);
        let text = std::fs::read_to_string(dir.path().join(DEFAULT_CURSOR_FILE_NAME)).unwrap();
        assert!(text.contains("laptop"));
        assert!(!text.contains("psk"));
    }
}
