//! Test doubles shared by every file in this module.
//!
//! One fake store and one fake transport, so that the push, pull, recovery and
//! cadence rules are all asserted against the same behaviour rather than
//! against four slightly different mocks. Nothing here opens a socket.
//!
//! This mirrors [`crate::auth::stub`], which plays the same role for the two
//! HTTP clients.

use std::collections::HashMap;
use std::sync::atomic::{AtomicI64, AtomicUsize, Ordering};
use std::sync::Mutex;
use std::time::Duration;

use super::*;
use crate::auth::{now_ms, Session};
use crate::crypto::{encrypt_row, SyncKey};
use crate::rest::{CloudItem, RowListing, RowPage};
use crate::CloudConfig;
use zeroize::Zeroizing;

pub(super) const PASS: &str = "correct horse battery staple";
pub(super) const ACCOUNT: &str = "acct-1";
const DEVICE: &str = "device-a";

/// The fixture key, derived once per binary and rebuilt from bytes after
/// that. Argon2id is deliberately expensive; a hundred-row fixture that
/// re-derived per row would take minutes.
pub(super) fn key() -> SyncKey {
    static KEY: std::sync::OnceLock<[u8; crate::crypto::KEY_LEN]> = std::sync::OnceLock::new();
    SyncKey::from_bytes(*KEY.get_or_init(|| {
        *crate::crypto::derive_sync_key(PASS, ACCOUNT)
            .unwrap()
            .to_bytes()
    }))
}

pub(super) fn config() -> CloudConfig {
    CloudConfig::new("https://proj.supabase.invalid", "anon").unwrap()
}

pub(super) fn session(access: &str) -> Session {
    Session {
        access_token: access.into(),
        refresh_token: "refresh-1".into(),
        user_id: "user-1".into(),
        expires_at_ms: now_ms() + 3_600_000,
    }
}

pub(super) fn item(id: &str, created_at: i64, content: &str) -> LocalItem {
    LocalItem {
        item_id: id.into(),
        content: Zeroizing::new(content.as_bytes().to_vec()),
        content_type: "text".into(),
        payload_metadata: None,
        created_at,
        deleted: false,
        origin_device_id: DEVICE.into(),
        source_app_bundle_id: None,
        source_app_name: None,
        representations: Vec::new(),
    }
}

pub(super) fn tombstone(id: &str, created_at: i64) -> LocalItem {
    LocalItem {
        item_id: id.into(),
        content: Zeroizing::new(Vec::new()),
        content_type: "text".into(),
        payload_metadata: None,
        created_at,
        deleted: true,
        origin_device_id: DEVICE.into(),
        source_app_bundle_id: None,
        source_app_name: None,
        representations: Vec::new(),
    }
}

/// A cloud row sealed *and signed* with the test key, as the backend would hold
/// it. Signed because an unsigned row is not one any device will accept — a
/// fixture that skipped it would be testing the refusal path by accident.
pub(super) fn cloud_row(id: &str, created_at: i64, content: &str) -> CloudItem {
    let (nonce, ciphertext) = encrypt_row(content.as_bytes(), &key(), id).unwrap();
    signed(CloudItem {
        item_id: id.into(),
        ciphertext,
        nonce,
        content_type: "text".into(),
        payload_metadata: None,
        source_app_bundle_id: None,
        source_app_name: None,
        created_at,
        deleted: false,
        origin_device_id: "device-b".into(),
        signature: String::new(),
        position: None,
    })
}

/// A cloud tombstone, signed.
pub(super) fn cloud_tombstone(id: &str, created_at: i64) -> CloudItem {
    signed(CloudItem::tombstone(id, "text", created_at, "device-b"))
}

/// Re-sign a row after a test has changed it, so that the test exercises the
/// rule it is about rather than the signature check.
pub(super) fn signed(mut row: CloudItem) -> CloudItem {
    row.sign(&key());
    row
}

pub(super) fn driver(rest: FakeRest, auth: FakeAuth) -> CloudSync<FakeRest, FakeAuth> {
    CloudSync::new(rest, auth, key(), config(), session("token-1")).without_retry_delays()
}

// The fake store

/// A store with the ordering the real one is required to have: newer
/// `created_at` wins, an exact tie keeps local. That tie rule is what makes
/// replay a no-op, so the idempotency tests are only meaningful with it.
#[derive(Default)]
pub(super) struct FakeSource {
    outgoing: Mutex<Vec<LocalItem>>,
    stored: Mutex<HashMap<String, LocalItem>>,
    cursor: Mutex<PullCursor>,
    /// Tracked separately from the download cursor, as a real source must —
    /// see [`CloudSource::upload_floor`].
    floor: Mutex<i64>,
    #[allow(dead_code)]
    applies: AtomicUsize,
    pub(super) batches: AtomicUsize,
    short_batch: bool,
    /// A space key the application holds, once a test hands it one.
    space: Mutex<Option<(u64, [u8; 32])>>,
}

impl FakeSource {
    pub(super) fn with_outgoing(items: Vec<LocalItem>) -> Self {
        Self {
            outgoing: Mutex::new(items),
            ..Self::default()
        }
    }

    pub(super) fn dropping_one_batch_outcome() -> Self {
        Self {
            short_batch: true,
            ..Self::default()
        }
    }

    pub(super) fn with_local(item: LocalItem) -> Self {
        let mut stored = HashMap::new();
        stored.insert(item.item_id.clone(), item.clone());
        Self {
            outgoing: Mutex::new(vec![item]),
            stored: Mutex::new(stored),
            ..Self::default()
        }
    }

    pub(super) fn get(&self, id: &str) -> Option<LocalItem> {
        self.stored.lock().unwrap().get(id).cloned()
    }

    /// Forget the cursor, as a device that lost its state would: the driver
    /// starts over and forgets what it had dealt with.
    pub(super) fn rewind(&self) {
        *self.cursor.lock().unwrap() = PullCursor::default();
    }

    /// Persist a cursor the driver did not write.
    pub(super) fn plant_cursor(&self, cursor: PullCursor) {
        *self.cursor.lock().unwrap() = cursor;
    }

    /// The application received the key of a later epoch.
    pub(super) fn adopt_space_key(&self, epoch: u64, key: &SyncKey) {
        *self.space.lock().unwrap() = Some((epoch, *key.to_bytes()));
    }

    /// What the owner of a source does after a round completes.
    pub(super) fn set_upload_floor(&self, ms: i64) {
        *self.floor.lock().unwrap() = ms;
    }
}

impl CloudSource for FakeSource {
    fn device_id(&self) -> String {
        DEVICE.into()
    }

    fn space_key(
        &self,
        _: Option<&[u8; 32]>,
    ) -> Result<Option<copypaste_sync::space::SpaceKey>, SyncError> {
        Ok(self
            .space
            .lock()
            .unwrap()
            .map(|(epoch, key)| copypaste_sync::space::SpaceKey {
                epoch,
                key: Zeroizing::new(key),
                active: true,
            }))
    }

    fn local_changes_since(&self, since_ms: i64) -> Result<Vec<LocalItem>, SyncError> {
        Ok(self
            .outgoing
            .lock()
            .unwrap()
            .iter()
            .filter(|i| i.created_at >= since_ms)
            .cloned()
            .collect())
    }

    fn apply_remote(&self, incoming: LocalItem) -> Result<Applied, SyncError> {
        self.applies.fetch_add(1, Ordering::SeqCst);
        let mut stored = self.stored.lock().unwrap();
        match stored.get(&incoming.item_id) {
            // Strict `>`: equal keeps local, which is what makes a replay
            // free (INV-I1).
            Some(local) if incoming.created_at <= local.created_at => {
                Ok(Applied::Declined(Box::new(incoming)))
            }
            _ => {
                stored.insert(incoming.item_id.clone(), incoming);
                Ok(Applied::Merged)
            }
        }
    }

    fn apply_remote_batch(&self, items: Vec<LocalItem>) -> Result<Vec<Applied>, SyncError> {
        self.batches.fetch_add(1, Ordering::SeqCst);
        let mut out: Vec<Applied> = items
            .into_iter()
            .map(|item| self.apply_remote(item))
            .collect::<Result<_, _>>()?;
        if self.short_batch {
            out.pop();
        }
        Ok(out)
    }

    fn pull_cursor(&self) -> Result<PullCursor, SyncError> {
        Ok(self.cursor.lock().unwrap().clone())
    }

    fn upload_floor(&self) -> Result<i64, SyncError> {
        Ok(*self.floor.lock().unwrap())
    }

    fn requeue_local_winner(&self, incoming: &LocalItem) -> Result<bool, SyncError> {
        let stored = self.stored.lock().unwrap();
        let Some(local) = stored.get(&incoming.item_id) else {
            return Ok(false);
        };
        if local.created_at > incoming.created_at {
            let mut floor = self.floor.lock().unwrap();
            *floor = (*floor).min(local.created_at);
            return Ok(true);
        }
        Ok(false)
    }

    /// The store's rule: only onto the live row of exactly that version.
    fn attach_representations(&self, set: VersionRepresentations) -> Result<bool, SyncError> {
        let mut stored = self.stored.lock().unwrap();
        let Some(local) = stored.get_mut(&set.item_id) else {
            return Ok(false);
        };
        if local.deleted
            || local.created_at != set.created_at
            || local.origin_device_id != set.origin_device_id
            || crate::crypto::representations::content_hash(&local.content) != set.content_hash
        {
            return Ok(false);
        }
        local.representations = set.representations;
        Ok(true)
    }

    fn set_pull_cursor(&self, cursor: &PullCursor) -> Result<(), SyncError> {
        let mut stored = self.cursor.lock().unwrap();
        // INV-N5, asserted for every test that pulls: the driver must never
        // hand back a lower cursor than it was given. Starting over for
        // another account or under a later key is not a step back.
        assert!(
            cursor.position >= stored.position
                || cursor.account != stored.account
                || cursor.epoch > stored.epoch,
            "the cursor moved backwards: {stored:?} -> {cursor:?}"
        );
        *stored = cursor.clone();
        Ok(())
    }
}

// The fake transport

#[derive(Debug, Clone)]
pub(super) enum Reply {
    Ok,
    Unauthorized,
    RateLimited(Option<Duration>),
    Transient,
    Permanent,
}

#[derive(Default)]
pub(super) struct FakeRest {
    /// Rows the backend holds, keyed on `item_id` — an upsert, like the
    /// real conflict target.
    pub(super) rows: Mutex<HashMap<String, CloudItem>>,
    /// Scripted failures, consumed in order before any request succeeds.
    script: Mutex<Vec<Reply>>,
    pub(super) upserts: AtomicUsize,
    pub(super) fetches: AtomicUsize,
    /// Tokens seen, so a test can assert the refreshed one was used.
    pub(super) tokens: Mutex<Vec<String>>,
    /// Cut every page after this many rows, as the byte budget does.
    pub(super) cut_after: Option<usize>,
    /// Rows delivered as the transport delivers an oversized one.
    pub(super) oversized: Vec<String>,
    /// Order and filter ids case-insensitively, as a database collation does.
    pub(super) collated: bool,
    /// The backend's clock: every write takes the next position.
    pub(super) clock: AtomicI64,
    pub(super) lists: AtomicUsize,
    /// Rows a listing still names that are gone when they are fetched.
    pub(super) vanished: Vec<String>,
}

impl FakeRest {
    pub(super) fn scripted(script: Vec<Reply>) -> Self {
        Self {
            script: Mutex::new(script),
            ..Self::default()
        }
    }

    /// A backend that took each row as a write of its own, in this order.
    pub(super) fn seeded(rows: Vec<CloudItem>) -> Self {
        let rest = Self::default();
        for row in rows {
            rest.write(vec![row]);
        }
        rest
    }

    /// One write: its rows share the position the backend's clock gives it.
    /// Positions step by ten so a test can place a row between two writes.
    pub(super) fn write(&self, batch: Vec<CloudItem>) {
        let position = self.clock.fetch_add(10, Ordering::SeqCst) + 10;
        let mut rows = self.rows.lock().unwrap();
        for mut row in batch {
            row.position = Some(position);
            rows.insert(row.item_id.clone(), row);
        }
    }

    fn next(&self, token: &str) -> Option<TransportFault> {
        self.tokens.lock().unwrap().push(token.to_owned());
        let mut script = self.script.lock().unwrap();
        if script.is_empty() {
            return None;
        }
        match script.remove(0) {
            Reply::Ok => None,
            Reply::Unauthorized => Some(TransportFault::Unauthorized),
            Reply::RateLimited(after) => Some(TransportFault::RateLimited { retry_after: after }),
            Reply::Transient => Some(TransportFault::Transient("backend unavailable")),
            Reply::Permanent => Some(TransportFault::Permanent("rejected")),
        }
    }

    /// Ties under the collation are broken by bytes, as a deterministic
    /// database collation does.
    fn id_key(&self, id: &str) -> (String, String) {
        let folded = if self.collated {
            id.to_ascii_lowercase()
        } else {
            id.to_owned()
        };
        (folded, id.to_owned())
    }

    /// A row the backend never placed sorts last, as an unreadable position
    /// does.
    fn place(row: &CloudItem) -> i64 {
        row.position.unwrap_or(i64::MAX)
    }

    /// The row stored for `item_id` under [`key`], as its row id names it.
    pub(super) fn row(&self, item_id: &str) -> CloudItem {
        let id = crate::crypto::row_id::seal_id(&key(), item_id).unwrap();
        self.rows.lock().unwrap()[&id].clone()
    }

    pub(super) fn sorted_rows(&self) -> Vec<CloudItem> {
        let mut rows: Vec<CloudItem> = self.rows.lock().unwrap().values().cloned().collect();
        // A total, tie-free order — INV-N1.
        rows.sort_by(|a, b| {
            Self::place(a)
                .cmp(&Self::place(b))
                .then_with(|| self.id_key(&a.item_id).cmp(&self.id_key(&b.item_id)))
        });
        rows
    }
}

impl RestApi for FakeRest {
    /// Lists exactly as the deployment does: inclusive on the position alone,
    /// strictly after the pair once the tie-break is known.
    async fn list_since(
        &self,
        token: &str,
        position: i64,
        after_item_id: Option<&str>,
        limit: u32,
    ) -> Result<Vec<RowListing>, TransportFault> {
        if let Some(fault) = self.next(token) {
            return Err(fault);
        }
        self.lists.fetch_add(1, Ordering::SeqCst);
        Ok(self
            .sorted_rows()
            .into_iter()
            .filter(|r| match after_item_id {
                Some(id) => (Self::place(r), self.id_key(&r.item_id)) > (position, self.id_key(id)),
                None => Self::place(r) >= position,
            })
            .take(limit as usize)
            .map(|row| RowListing {
                position: Self::place(&row),
                item_id: row.item_id,
                created_at: row.created_at,
                deleted: row.deleted,
                origin_device_id: row.origin_device_id,
                signature: row.signature,
            })
            .collect())
    }

    async fn fetch_rows(
        &self,
        token: &str,
        item_ids: &[String],
    ) -> Result<RowPage, TransportFault> {
        if let Some(fault) = self.next(token) {
            return Err(fault);
        }
        self.fetches.fetch_add(1, Ordering::SeqCst);
        let mut page = RowPage::default();
        for row in self
            .sorted_rows()
            .into_iter()
            .filter(|row| item_ids.contains(&row.item_id) && !self.vanished.contains(&row.item_id))
        {
            if Some(page.rows.len()) == self.cut_after {
                page.cut = true;
                break;
            }
            if self.oversized.contains(&row.item_id) {
                page.oversized.push(row.item_id.clone());
                page.rows.push(CloudItem {
                    ciphertext: String::new(),
                    ..row
                });
            } else {
                page.rows.push(row);
            }
        }
        Ok(page)
    }

    /// Validates like the real transport does, so a test cannot upload a row
    /// the deployment would refuse — an unsigned one above all.
    async fn upsert(&self, token: &str, items: &[CloudItem]) -> Result<(), TransportFault> {
        if let Some(fault) = self.next(token) {
            return Err(fault);
        }
        for item in items {
            if item.signature.is_empty() {
                return Err(TransportFault::Permanent(
                    "the row's metadata was never signed",
                ));
            }
        }
        self.upserts.fetch_add(items.len(), Ordering::SeqCst);
        self.write(items.to_vec());
        Ok(())
    }
}

#[derive(Default)]
pub(super) struct FakeAuth {
    pub(super) refreshes: AtomicUsize,
    fault: Option<AuthFault>,
}

impl FakeAuth {
    pub(super) fn failing(fault: AuthFault) -> Self {
        Self {
            fault: Some(fault),
            ..Self::default()
        }
    }
}

impl AuthApi for FakeAuth {
    async fn refresh(&self, _refresh_token: &str) -> Result<Session, AuthFault> {
        self.refreshes.fetch_add(1, Ordering::SeqCst);
        match &self.fault {
            Some(f) => Err(f.clone()),
            None => Ok(session("token-refreshed")),
        }
    }
}
