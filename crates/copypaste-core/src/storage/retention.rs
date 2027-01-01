//! What stays and what goes: the lookup and the restamp behind dedup, and the
//! sweeps that enforce the history cap, the age limit and the storage quota.
//!
//! One rule spans all of it and is the reason they share a module: **a pinned
//! item is never removed by anything in here.** Dedup folds one into a bump
//! rather than away, and no sweep can select one.

use std::collections::HashSet;

use rusqlite::{params, Connection, OptionalExtension, Transaction};

use super::connection::write_tx;
use super::model::{
    is_constraint_violation, item_columns, item_columns_preview_ci, row_to_item, ItemColumns,
    StoreError, StoredItem,
};
use super::store::Store;

/// Width of the UNIQUE-index dedup bucket, in milliseconds.
///
/// This is **not** a dedup window — [`Store::insert_or_bump`] matches across all
/// of history (manifest 01 I-23) and this only sizes the buckets of the index
/// that backstops it against a concurrent double-insert. Two captures further
/// apart than this land in different buckets and the index lets both through;
/// the application-level probe is what collapses them.
///
/// A genuine 60-second interval. Bucketing on `(wall_time / 60)` where
/// `wall_time` is *milliseconds*, so its "minute" bucket was really 60 ms; that
/// wart is reference-only now.
pub const DEDUP_WINDOW_MS: i64 = 60_000;

/// The same number, named for the schema's `created_at / 60000`. Kept equal to
/// [`DEDUP_WINDOW_MS`] so the index and the code that resolves its violations
/// agree about where a bucket starts.
const DEDUP_BUCKET_MS: i64 = DEDUP_WINDOW_MS;

pub(crate) const EVICTION_BATCH: i64 = 500;

pub(super) fn live_count(conn: &Connection) -> rusqlite::Result<u64> {
    let live: i64 = conn.query_row(LIVE_COUNT_SQL, [], |r| r.get(0))?;
    Ok(live.max(0) as u64)
}

const LIVE_COUNT_SQL: &str = "SELECT live FROM clipboard_live_count";

fn unpinned_bytes(conn: &Connection) -> rusqlite::Result<u64> {
    let total: i64 = conn.query_row(BYTE_CAP_TOTAL_SQL, [], |r| r.get(0))?;
    Ok(total.max(0) as u64)
}

const BYTE_CAP_TOTAL_SQL: &str = "SELECT COALESCE(SUM(content_bytes), 0) \
    FROM clipboard_items INDEXED BY idx_items_unpinned_bytes \
    WHERE deleted = 0 AND pinned = 0";

/// What the byte quota weighs, and the first row it would evict.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct QuotaUsage {
    /// Bytes [`Store::evict_over_byte_cap`] compares with the quota.
    pub unpinned_bytes: u64,
    /// `created_at` of the oldest unpinned live row, when one exists.
    pub oldest_unpinned_at: Option<i64>,
}

/// Offered clips that may never be stored: too large, or the same copy twice.
const SPARE_ARRIVALS: usize = 64;

/// Size of the last row [`Store::evict_over_byte_cap`] removed, which did not
/// fit beside the newer ones.
const QUOTA_VICTIM_BYTES: &str = "retention_quota_victim_bytes";

const OLDEST_UNPINNED_SQL: &str = concat!(
    "SELECT created_at, content_bytes FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 ORDER BY created_at ASC, id ASC LIMIT 1"
);

// `INDEXED BY idx_items_evictable` throughout: nothing writes `sqlite_stat1`
// (`connection::OptimizeOnRelease`), so the planner guesses `idx_items_history`
// and sorts — 1.147 ms against 0.003 ms forced at 10 000 rows.
//
// Each also gates on its own connection before promoting it to an IMMEDIATE
// transaction and re-checks inside, so what gets deleted is unchanged and a
// no-op sweep stops taking the write lock. Sweeping later deletes less, later.

/// The newest unpinned live row — the one [`Store::evict_over_cap`] documents as
/// never evictable. Empty-string sentinel, so `id <> ?1` matches every real row.
fn keep_newest(conn: &Connection) -> rusqlite::Result<String> {
    Ok(conn
        .query_row(KEEP_NEWEST_SQL, [], |r| r.get::<_, String>(0))
        .optional()?
        .unwrap_or_default())
}

const KEEP_NEWEST_SQL: &str = concat!(
    "SELECT id FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 ORDER BY created_at DESC, id DESC LIMIT 1"
);

/// Is there a second unpinned live row behind the protected newest one? Without
/// one the quota is unreachable and the victim scan can only come back empty —
/// so an item larger than the quota re-ranked the history on every capture.
fn has_byte_victim(conn: &Connection) -> rusqlite::Result<bool> {
    let found: i64 = conn.query_row(BYTE_CAP_HAS_VICTIM_SQL, [], |r| r.get(0))?;
    Ok(found >= 2)
}

fn has_expired(conn: &Connection, cutoff_ms: i64) -> rusqlite::Result<bool> {
    conn.query_row(AGE_GATE_SQL, [cutoff_ms], |r| r.get(0))
}

const BYTE_CAP_HAS_VICTIM_SQL: &str = concat!(
    "SELECT COUNT(*) FROM (SELECT 1 FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 LIMIT 2)"
);

/// A clip a pending paste-queue entry references is never evicted; the
/// entry would otherwise turn unavailable before it is pasted.
macro_rules! unqueued {
    () => {
        " AND NOT EXISTS (SELECT 1 FROM paste_queue_entries q \
          WHERE q.clip_id = clipboard_items.id AND q.status = 'pending')"
    };
}

const CAP_VICTIMS_SQL: &str = concat!(
    "SELECT id FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 AND id <> ?1",
    unqueued!(),
    " ORDER BY created_at ASC, id ASC LIMIT ?2"
);

/// Keys in the order [`CAP_VICTIMS_SQL`] deletes their rows.
const VICTIM_KEYS_SQL: &str = concat!(
    "SELECT created_at, id FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0",
    unqueued!(),
    " ORDER BY created_at ASC, id ASC LIMIT ?1"
);

fn victim_keys(conn: &Connection, count: usize) -> rusqlite::Result<Vec<(i64, String)>> {
    let mut stmt = conn.prepare_cached(VICTIM_KEYS_SQL)?;
    let rows = stmt.query_map([count as i64], |r| Ok((r.get(0)?, r.get(1)?)))?;
    rows.collect()
}

/// Covering: ranking runs in index order so the window needs no sort, and the
/// sizes come out of the index, so weighing the history fetches no payload.
const BYTE_VICTIMS_SQL: &str = concat!(
    "WITH ranked AS ( \
        SELECT id, content_bytes AS row_bytes, \
               SUM(content_bytes) OVER ( \
                   ORDER BY created_at ASC, id ASC ROWS UNBOUNDED PRECEDING \
               ) AS cumulative_bytes \
          FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 AND id <> ?1",
    unqueued!(),
    ") SELECT id, row_bytes, cumulative_bytes FROM ranked WHERE cumulative_bytes - row_bytes < ?2"
);

const AGE_GATE_SQL: &str = concat!(
    "SELECT EXISTS(SELECT 1 FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 AND created_at < ?1",
    unqueued!(),
    ")"
);

const AGE_VICTIMS_SQL: &str = concat!(
    "SELECT id FROM ",
    "clipboard_items INDEXED BY idx_items_evictable",
    " WHERE deleted = 0 AND pinned = 0 AND created_at < ?1",
    unqueued!(),
    " ORDER BY created_at ASC, id ASC LIMIT ?2"
);

impl Store {
    /// The quota gate's own total plus one seek for the oldest evictable row.
    /// Both are answered from partial indexes; no payload is read.
    pub fn quota_usage(&self) -> Result<QuotaUsage, StoreError> {
        let conn = self.conn()?;
        Ok(QuotaUsage {
            unpinned_bytes: unpinned_bytes(&conn)?,
            oldest_unpinned_at: conn
                .query_row(OLDEST_UNPINNED_SQL, [], |r| r.get(0))
                .optional()?,
        })
    }

    /// Most recent live item with this content hash at or after `since_ms`.
    ///
    /// A bounded probe, for callers that want "was this copied *recently*".
    /// Dedup itself does not use it — [`Store::insert_or_bump`] searches all of
    /// history — so passing `i64::MIN` is the unbounded question.
    pub fn find_recent_by_hash(
        &self,
        content_hash: &str,
        since_ms: i64,
    ) -> Result<Option<StoredItem>, StoreError> {
        let conn = self.conn()?;
        Ok(newest_live_with_hash(&conn, content_hash, since_ms)?)
    }

    /// Enforces the history cap: hard-deletes the oldest unpinned items until at
    /// most `max_items` live items remain. Returns how many were removed.
    ///
    /// Two load-bearing rules:
    ///
    /// * **Pinned items are never evicted** (I9). If pins alone exceed the cap,
    ///   the cap is simply not reached.
    /// * **The newest unpinned item is never evicted**, so "user copies a huge
    ///   item and it instantly vanishes" cannot happen.
    ///
    /// Eviction is a hard delete, not a tombstone: it is local housekeeping, not
    /// a user-visible delete event to propagate.
    pub fn evict_over_cap(&self, max_items: u64) -> Result<u64, StoreError> {
        let mut conn = self.conn()?;
        if live_count(&conn)? <= max_items {
            return Ok(0);
        }
        let tx = write_tx(&mut conn)?;
        let live = live_count(&tx)?;
        if live <= max_items {
            return Ok(0);
        }
        let excess = live - max_items;

        let keep_id = keep_newest(&tx)?;
        let victims: Vec<String> = {
            let mut stmt = tx.prepare_cached(CAP_VICTIMS_SQL)?;
            let rows = stmt.query_map(params![keep_id, excess as i64], |r| r.get(0))?;
            rows.collect::<rusqlite::Result<Vec<_>>>()?
        };

        let removed = hard_delete_in_tx(&tx, &victims)?;
        tx.commit()?;
        drop(conn);
        self.request_space_reclaim();
        Ok(removed)
    }

    /// Hard-deletes the oldest unpinned live rows until their ciphertext fits
    /// within `max_bytes`, while preserving the newest unpinned live row.
    ///
    /// The quota covers ciphertext and payload metadata, not FTS plaintext or
    /// database pages. Tombstones retain neither and stay available for sync.
    pub fn evict_over_byte_cap(&self, max_bytes: u64) -> Result<u64, StoreError> {
        let mut conn = self.conn()?;
        if !has_byte_victim(&conn)? || unpinned_bytes(&conn)? <= max_bytes {
            return Ok(0);
        }
        let tx = write_tx(&mut conn)?;
        let total = unpinned_bytes(&tx)?;
        if total <= max_bytes {
            return Ok(0);
        }

        let keep_id = keep_newest(&tx)?;
        let excess =
            i64::try_from(total).unwrap_or(i64::MAX) - i64::try_from(max_bytes).unwrap_or(i64::MAX);
        let mut stmt = tx.prepare_cached(BYTE_VICTIMS_SQL)?;
        let (mut victims, mut newest) = (Vec::<String>::new(), (0i64, 0i64));
        for row in stmt.query_map(params![keep_id, excess], |r| {
            Ok((r.get(0)?, (r.get(2)?, r.get(1)?)))
        })? {
            let (id, weight) = row?;
            victims.push(id);
            newest = newest.max(weight);
        }
        drop(stmt);

        let removed = hard_delete_in_tx(&tx, &victims)?;
        if removed > 0 {
            tx.execute(
                "INSERT INTO sync_device_state (key, value) VALUES (?1, ?2) \
                 ON CONFLICT(key) DO UPDATE SET value = excluded.value",
                params![QUOTA_VICTIM_BYTES, newest.1.to_string()],
            )?;
        }
        tx.commit()?;
        drop(conn);
        self.request_space_reclaim();
        Ok(removed)
    }

    /// The oldest clip both caps would keep if `arriving` came too, or `None`
    /// while they have room for an older one.
    ///
    /// Up to [`SPARE_ARRIVALS`] of `arriving` may turn out not to be storable,
    /// so that many more than fit are let in. The byte cap cannot weigh them.
    /// It has no room as long as the last clip it removed would still not fit:
    /// whatever is older went, and would go again, before that one. 0.1.8 did
    /// not note its size, so until then the oldest clip kept stands in for it.
    pub(crate) fn oldest_kept(
        &self,
        max_items: Option<u64>,
        max_bytes: u64,
        arriving: Vec<(i64, String)>,
    ) -> Result<Option<(i64, String)>, StoreError> {
        let removed: Option<u64> = self
            .state(QUOTA_VICTIM_BYTES)?
            .and_then(|bytes| bytes.parse().ok());
        let conn = self.conn()?;
        let removed = match removed {
            Some(bytes) => bytes,
            None => conn
                .query_row(OLDEST_UNPINNED_SQL, [], |r| r.get(1))
                .optional()?
                .unwrap_or(0),
        };
        let mut oldest = None;
        if unpinned_bytes(&conn)?.saturating_add(removed) > max_bytes {
            oldest = victim_keys(&conn, 1)?.pop();
        }
        if let Some(max_items) = max_items {
            let (live, max) = (live_count(&conn)? as usize, max_items as usize);
            let over = live.checked_sub(max);
            let crowded = (live + arriving.len()).saturating_sub(max + SPARE_ARRIVALS);
            let mut keys = victim_keys(&conn, over.unwrap_or(0).max(crowded) + 1)?;
            // The newest one stays, however many are pinned.
            oldest = oldest.max(over.and_then(|over| keys.get(over).or(keys.last()).cloned()));
            if crowded > 0 {
                keys.extend(arriving);
                keys.sort_unstable();
                keys.truncate(crowded + 1);
                oldest = oldest.max(keys.pop());
            }
        }
        Ok(oldest)
    }

    /// Clips that a pin record names as pinned, here or not.
    pub(crate) fn pinned_by_record(&self) -> Result<HashSet<String>, StoreError> {
        let conn = self.conn()?;
        let mut stmt = conn.prepare("SELECT clip_id FROM history_pin_state WHERE pinned = 1")?;
        let rows = stmt.query_map([], |r| r.get(0))?;
        Ok(rows.collect::<rusqlite::Result<_>>()?)
    }

    /// Enforces a TTL: hard-deletes unpinned live items created before
    /// `cutoff_ms`. Returns how many were removed.
    ///
    /// Pinned items are never TTL-deleted (I9).
    pub fn evict_older_than(&self, cutoff_ms: i64) -> Result<u64, StoreError> {
        let mut conn = self.conn()?;
        if !has_expired(&conn, cutoff_ms)? {
            return Ok(0);
        }
        let mut removed = 0u64;
        loop {
            let tx = write_tx(&mut conn)?;
            let victims: Vec<String> = {
                let mut stmt = tx.prepare_cached(AGE_VICTIMS_SQL)?;
                let rows = stmt.query_map(params![cutoff_ms, EVICTION_BATCH], |r| r.get(0))?;
                rows.collect::<rusqlite::Result<Vec<_>>>()?
            };
            if victims.is_empty() {
                return Ok(removed);
            }
            let batch = victims.len() as i64;
            removed += hard_delete_in_tx(&tx, &victims)?;
            tx.commit()?;
            self.request_space_reclaim();
            if batch < EVICTION_BATCH {
                return Ok(removed);
            }
        }
    }
}

/// Newest live row carrying the raw `content_hash`, at or after `since_ms`.
///
/// This supports the public bounded raw-hash probe. Dedup uses
/// [`newest_live_with_representation`] so matching bytes in different clipboard
/// representations remain separate history rows.
///
/// `deleted = 0` is mandatory: tombstones keep their `content_hash`, and without
/// the filter a re-copy of a deleted item would match the tombstone and never
/// come back.
pub(super) fn newest_live_with_hash(
    conn: &Connection,
    content_hash: &str,
    since_ms: i64,
) -> rusqlite::Result<Option<StoredItem>> {
    if content_hash.is_empty() {
        return Ok(None);
    }
    let mut stmt = conn.prepare_cached(concat!(
        "SELECT ",
        item_columns!(),
        " FROM clipboard_items \
          WHERE content_hash = ?1 AND created_at >= ?2 AND deleted = 0 \
          ORDER BY created_at DESC, id DESC LIMIT 1"
    ))?;
    let columns = ItemColumns::resolve(&stmt)?;
    stmt.query_row(params![content_hash, since_ms], |row| {
        row_to_item(row, &columns)
    })
    .optional()
}

/// Newest live row with the same raw bytes and clipboard representation.
///
/// Raw `content_hash` alone is deliberately not a dedup identity: a text clip,
/// a file, and an image can have identical bytes while retaining distinct user
/// actions and paste behavior. The row comes back without its payload.
/// With `pin_holding`, a pinned row matches only when it holds that id.
pub(super) fn newest_live_with_representation(
    conn: &Connection,
    content_hash: &str,
    content_type: &str,
    since_ms: i64,
    pin_holding: Option<&str>,
) -> rusqlite::Result<Option<StoredItem>> {
    if content_hash.is_empty() {
        return Ok(None);
    }
    let mut stmt = conn.prepare_cached(concat!(
        "SELECT ",
        item_columns_preview_ci!(),
        " FROM clipboard_items ci \
          WHERE ci.content_hash = ?1 AND ci.content_type = ?2 AND ci.created_at >= ?3 \
            AND ci.deleted = 0 AND (?4 IS NULL OR ci.pinned = 0 OR ci.id = ?4) \
          ORDER BY ci.created_at DESC, ci.id DESC LIMIT 1"
    ))?;
    let columns = ItemColumns::resolve(&stmt)?;
    stmt.query_row(
        params![content_hash, content_type, since_ms, pin_holding],
        |row| row_to_item(row, &columns),
    )
    .optional()
}

/// Moves a row's version stamp to `created_at`, in the caller's transaction.
///
/// Forward only (T-37). `pinned` and `pin_order` are untouched, so a pin a
/// bump reaches keeps its slot instead of jumping to the top (INV-31).
///
/// With `restamp` the stamp always moves, past the row's own and past a dedup
/// bucket another row holds: the caller changes what the version carries, and
/// peers would never ask for a change under an old stamp.
///
/// A copy that names no application keeps the clip's known source: its id,
/// name and icon together.
pub(super) fn bump_in_tx(
    tx: &Transaction<'_>,
    existing: StoredItem,
    created_at: i64,
    restamp: bool,
    app_bundle_id: &Option<String>,
    app_name: &Option<String>,
    source_icon_id: &Option<String>,
) -> rusqlite::Result<StoredItem> {
    let named = app_bundle_id.is_some() || app_name.is_some();
    let (app_bundle_id, app_name, source_icon_id) = if named {
        (app_bundle_id, app_name, source_icon_id)
    } else {
        let known = &existing;
        (&known.app_bundle_id, &known.app_name, &known.source_icon_id)
    };
    let (app_bundle_id, app_name, source_icon_id) = (
        app_bundle_id.clone(),
        app_name.clone(),
        source_icon_id.clone(),
    );
    let first = if restamp {
        created_at.max(existing.created_at.saturating_add(1))
    } else {
        created_at
    };
    let stamps = std::iter::successors(Some(first), |stamp| {
        restamp
            .then(|| (stamp / DEDUP_BUCKET_MS + 1).checked_mul(DEDUP_BUCKET_MS))
            .flatten()
    });
    for created_at in stamps.take_while(|stamp| *stamp > existing.created_at) {
        match tx.execute(
            "UPDATE clipboard_items \
             SET created_at = ?2, app_bundle_id = ?3, app_name = ?4, source_icon_id = ?5 \
             WHERE id = ?1 AND deleted = 0",
            params![
                &existing.id,
                created_at,
                app_bundle_id,
                app_name,
                source_icon_id
            ],
        ) {
            Ok(_) => {
                return Ok(StoredItem {
                    created_at,
                    app_bundle_id,
                    app_name,
                    source_icon_id,
                    ..existing
                })
            }
            // The new stamp lands in a dedup bucket another live row already
            // holds. Leaving the row where it is costs a recency bump; failing
            // here would cost the capture, and data loss is the worse outcome.
            Err(e) if is_constraint_violation(&e) => {}
            Err(e) => return Err(e),
        }
    }
    Ok(existing)
}

/// Resolves the row that won a dedup race, inside the caller's transaction,
/// without its payload.
pub(super) fn find_in_bucket(
    tx: &Transaction<'_>,
    content_hash: &str,
    content_type: &str,
    created_at: i64,
) -> rusqlite::Result<Option<StoredItem>> {
    if content_hash.is_empty() {
        return Ok(None);
    }
    let mut stmt = tx.prepare(concat!(
        "SELECT ",
        item_columns_preview_ci!(),
        " FROM clipboard_items ci \
          WHERE ci.content_hash = ?1 AND ci.content_type = ?2 AND ci.created_at / ?3 = ?4 \
            AND ci.deleted = 0 \
          ORDER BY ci.created_at DESC, ci.id DESC LIMIT 1"
    ))?;
    let columns = ItemColumns::resolve(&stmt)?;
    stmt.query_row(
        params![
            content_hash,
            content_type,
            DEDUP_BUCKET_MS,
            created_at / DEDUP_BUCKET_MS
        ],
        |row| row_to_item(row, &columns),
    )
    .optional()
}

/// Hard-deletes rows and their FTS entries in the caller's transaction, so the
/// index can never drift from the table.
fn hard_delete_in_tx(tx: &Transaction<'_>, ids: &[String]) -> rusqlite::Result<u64> {
    if ids.is_empty() {
        return Ok(0);
    }
    let mut removed = 0u64;
    for chunk in ids.chunks(EVICTION_BATCH as usize) {
        let placeholders = std::iter::repeat_n("?", chunk.len())
            .collect::<Vec<_>>()
            .join(",");
        let fts_sql = format!(
            "DELETE FROM clipboard_fts WHERE rowid IN (               SELECT fts_rowid FROM clipboard_items                 WHERE id IN ({placeholders}) AND fts_rowid IS NOT NULL)"
        );
        let item_sql = format!("DELETE FROM clipboard_items WHERE id IN ({placeholders})");
        tx.execute(&fts_sql, rusqlite::params_from_iter(chunk.iter()))?;
        removed += tx.execute(&item_sql, rusqlite::params_from_iter(chunk.iter()))? as u64;
    }
    Ok(removed)
}

/// The raw-byte component of the dedup identity: the **full** 64-character
/// lowercase SHA-256 hex digest of the pre-encryption bytes. The content type
/// supplies the representation component.
///
/// Never truncate it. Truncating the digest to 16 bytes / 32 hex
/// chars, which threw away second-preimage resistance for nothing
/// (`CopyPaste-y4v1`). Hashing the content only — not the source app or any
/// other metadata — is what makes the same text copied from two apps dedup.
pub use copypaste_sync_model::protocol::plaintext_content_hash as compute_content_hash;

#[cfg(test)]
mod tests {
    use super::super::test_support::{fts_row_count, hash_of, item, plan_of, store, T0};
    use super::*;

    /// Every sweep query must reach its index. `INDEXED BY` makes a mismatched
    /// partial predicate an error rather than a silent scan, so these assert the
    /// half `INDEXED BY` cannot: that the index supplies the order too, and that
    /// the byte scan never leaves the index to weigh a payload.
    #[test]
    fn every_eviction_query_seeks_its_index_and_needs_no_sort() {
        let s = store();
        s.insert(item("payload", T0)).unwrap();

        for (label, sql) in [
            ("keep newest", KEEP_NEWEST_SQL),
            ("cap victims", CAP_VICTIMS_SQL),
            ("byte victims", BYTE_VICTIMS_SQL),
            ("age gate", AGE_GATE_SQL),
            ("age victims", AGE_VICTIMS_SQL),
            ("byte victim probe", BYTE_CAP_HAS_VICTIM_SQL),
        ] {
            let plan = plan_of(&s, sql);
            assert!(
                plan.iter().any(|d| d.contains("idx_items_evictable")),
                "{label} must use idx_items_evictable, got {plan:?}"
            );
            assert!(
                !plan.iter().any(|d| d.contains("TEMP B-TREE")),
                "{label} must take its order from the index, got {plan:?}"
            );
        }
    }

    /// The byte sweep weighs every candidate row. Reading those sizes off the
    /// index is the difference between measuring the history and decrypting it,
    /// and `content_bytes` is the column that makes it possible: an index on the
    /// bare `LENGTH(...)` expression left the plan a non-covering `SCAN`.
    #[test]
    fn the_byte_sweep_weighs_the_history_without_fetching_a_payload() {
        let s = store();
        s.insert(item("payload", T0)).unwrap();
        let gate = plan_of(&s, BYTE_CAP_TOTAL_SQL);
        let victims = plan_of(&s, BYTE_VICTIMS_SQL);
        assert!(
            gate.iter().any(|d| d.contains("COVERING INDEX"))
                && victims.iter().any(|d| d.contains("COVERING INDEX")),
            "gate {gate:?} victims {victims:?}"
        );
    }

    /// `content_bytes` is derived state written by hand, so no writer may leave
    /// it disagreeing with the ciphertext and metadata it measures.
    #[test]
    fn no_write_path_leaves_content_bytes_disagreeing_with_its_payload() {
        let s = store();

        let mut short_item = item(&"a".repeat(10), T0);
        short_item.payload_metadata = Some("m".repeat(64));
        let short = s.insert(short_item).unwrap();
        let long = s.insert(item(&"b".repeat(500), T0 + 60_000)).unwrap();
        assert_no_byte_drift(&s, "insert");
        assert_eq!(
            bytes_of(&s, &short.id),
            (short.content_ciphertext.len() + 64) as i64
        );
        assert_eq!(bytes_of(&s, &long.id), long.content_ciphertext.len() as i64);

        // A bump restamps without touching the payload.
        s.insert_or_bump(item(&"a".repeat(10), T0 + 600_000))
            .unwrap();
        assert_no_byte_drift(&s, "bump");

        // A tombstone drops its payload, so its share of the quota goes with it
        // rather than being remembered by a stale count.
        s.delete(&long.id).unwrap();
        assert_eq!(bytes_of(&s, &long.id), 0);
        assert_no_byte_drift(&s, "soft delete");

        // The sync writer is the other insert path, on both of its branches.
        let remote = crate::storage::IncomingItem {
            id: "from-a-peer",
            content_ciphertext: Some(&[7u8; 321]),
            nonce: Some(&[1u8; 24]),
            content_type: "text",
            content_hash: "peerhash",
            created_at: T0 + 900_000,
            deleted: false,
            origin_device_id: "peer",
            app_bundle_id: None,
            app_name: None,
            pinned: false,
            pin_order: None,
            pin_updated_at: 0,
            search_text: Some("from a peer"),
            payload_metadata: None,
        };
        s.upsert(&remote).unwrap();
        assert_eq!(bytes_of(&s, "from-a-peer"), 321);
        assert_no_byte_drift(&s, "upsert insert");

        s.upsert(&crate::storage::IncomingItem {
            content_ciphertext: Some(&[7u8; 40]),
            created_at: T0 + 960_000,
            ..remote
        })
        .unwrap();
        assert_eq!(bytes_of(&s, "from-a-peer"), 40);
        assert_no_byte_drift(&s, "upsert replace");
    }

    #[test]
    fn metadata_counts_toward_the_byte_quota() {
        let s = store();
        for (index, stamp) in (0..3).zip([T0, T0 + 1, T0 + 2]) {
            let mut row = item(&format!("row-{index}"), stamp);
            row.content_ciphertext = vec![0; 1];
            row.payload_metadata = Some("m".repeat(10));
            s.insert(row).unwrap();
        }

        assert_eq!(s.evict_over_byte_cap(15).unwrap(), 2);
        assert_eq!(s.count().unwrap(), 1);
    }

    fn bytes_of(s: &Store, id: &str) -> i64 {
        s.conn()
            .unwrap()
            .query_row(
                "SELECT content_bytes FROM clipboard_items WHERE id = ?1",
                [id],
                |row| row.get(0),
            )
            .unwrap()
    }

    #[track_caller]
    fn assert_no_byte_drift(s: &Store, after: &str) {
        let drifted: i64 = s
            .conn()
            .unwrap()
            .query_row(
                "SELECT COUNT(*) FROM clipboard_items \
                  WHERE content_bytes <> LENGTH(COALESCE(content_ciphertext, X'')) \
                    + LENGTH(COALESCE(payload_metadata, ''))",
                [],
                |row| row.get(0),
            )
            .unwrap();
        assert_eq!(drifted, 0, "content_bytes drifted after {after}");
    }

    /// One item bigger than the whole quota is permanently over it, and it is
    /// also the protected newest row, so nothing may be deleted. That state used
    /// to re-rank the entire history on every capture, for ever.
    #[test]
    fn a_lone_oversized_item_is_kept_and_stops_the_rescan() {
        let s = store();
        let only = s.insert(item(&"a".repeat(100), T0)).unwrap();

        for _ in 0..3 {
            assert_eq!(s.evict_over_byte_cap(10).unwrap(), 0);
        }
        assert!(s.get(&only.id).unwrap().is_some(), "the sole row is kept");

        // A second row makes the first evictable again, and the sweep resumes.
        s.insert(item(&"b".repeat(100), T0 + 60_000)).unwrap();
        assert_eq!(s.evict_over_byte_cap(10).unwrap(), 1);
        assert!(s.get(&only.id).unwrap().is_none());
    }

    /// A sweep with nothing to do must not take the write lock. Held open by
    /// another connection, an IMMEDIATE transaction it does not need is the
    /// difference between returning and waiting out `busy_timeout` — and an
    /// import ran three of them per item.
    ///
    /// On a file store, so the WAL writer lock is the real one — a shared-cache
    /// in-memory database locks per table and would prove something else.
    #[test]
    fn a_sweep_with_nothing_to_do_never_takes_the_write_lock() {
        let dir = tempfile::TempDir::new().unwrap();
        let s = Store::open(
            &dir.path().join("copypaste-v2.db"),
            &super::super::test_support::KEY,
        )
        .unwrap();
        s.insert(item("only", T0)).unwrap();

        let mut blocker = s.conn().unwrap();
        let held = super::write_tx(&mut blocker).unwrap();
        held.execute("UPDATE clipboard_live_count SET live = live", [])
            .unwrap();

        // Each of these would otherwise open its own IMMEDIATE transaction,
        // wait out `busy_timeout`, and fail.
        assert_eq!(s.evict_over_cap(1_000).unwrap(), 0);
        assert_eq!(s.evict_over_byte_cap(u64::MAX).unwrap(), 0);
        assert_eq!(s.evict_older_than(T0 - 1).unwrap(), 0);

        held.rollback().unwrap();
    }

    #[test]
    fn dedup_window_hit_and_miss() {
        let s = store();
        let hash = hash_of("repeated clipboard content");
        let first = s.insert(item("repeated clipboard content", T0)).unwrap();

        let hit = s
            .find_recent_by_hash(&hash, (T0 + 30_000) - DEDUP_WINDOW_MS)
            .unwrap();
        assert_eq!(hit.map(|i| i.id), Some(first.id.clone()));

        let miss = s
            .find_recent_by_hash(&hash, (T0 + 90_000) - DEDUP_WINDOW_MS)
            .unwrap();
        assert!(miss.is_none());

        assert!(s
            .find_recent_by_hash(&hash_of("never copied"), T0 - DEDUP_WINDOW_MS)
            .unwrap()
            .is_none());

        // A tombstone must not satisfy the probe, or a re-copy of a deleted item
        // could never come back.
        s.delete(&first.id).unwrap();
        assert!(s
            .find_recent_by_hash(&hash, T0 - DEDUP_WINDOW_MS)
            .unwrap()
            .is_none());
        let recopy = s.insert(item("repeated clipboard content", T0)).unwrap();
        assert_ne!(recopy.id, first.id);
        assert_eq!(s.count().unwrap(), 1);
    }

    #[test]
    fn dedup_index_makes_a_same_bucket_reinsert_idempotent() {
        let s = store();
        let first = s.insert(item("same content", T0)).unwrap();
        // Same bucket (well inside 60s): no new row, the winner comes back.
        let again = s.insert(item("same content", T0 + 5_000)).unwrap();
        assert_eq!(again.id, first.id);
        assert_eq!(s.count().unwrap(), 1);
    }

    /// Manifest 01 I-23 / T-36 / T-39: dedup has no window. A re-copy of
    /// something captured long ago promotes the original row; it does not make a
    /// second one. Until this landed, `Ingested::Duplicate` was only reachable
    /// inside 60 s and history grew a copy every time after that.
    #[test]
    fn a_recopy_far_outside_any_window_bumps_the_original_row() {
        let s = store();
        let first = s.insert(item("same content", T0)).unwrap();
        s.insert(item("something else", T0 + 60_000)).unwrap();

        let a_week_later = s
            .insert_or_bump(item("same content", T0 + 7 * 86_400_000))
            .unwrap();
        assert!(a_week_later.is_bump());
        assert_eq!(a_week_later.item().id, first.id);
        assert_eq!(a_week_later.item().created_at, T0 + 7 * 86_400_000);
        assert_eq!(s.count().unwrap(), 2, "history must not have grown");

        // ...and the bump is what puts it back on top (D9).
        assert_eq!(s.list(10, 0).unwrap()[0].id, first.id);
    }

    /// T-37: a bump never moves a stamp backwards. An out-of-order or
    /// clock-skewed capture must not demote the row it matched, or a peer that
    /// already holds the later version would win the merge and undo it.
    #[test]
    fn a_recopy_that_names_no_application_keeps_the_known_source() {
        let s = store();
        let copy = |created_at, app: Option<&str>| {
            let mut copied = item("text", created_at);
            copied.app_bundle_id = app.map(str::to_owned);
            copied.app_name = app.map(str::to_owned);
            copied.payload_metadata = app.and_then(|_| {
                crate::PayloadMetadata {
                    source_app_icon: Some(super::super::source_icons::tests::icon()),
                    ..Default::default()
                }
                .to_json("text")
            });
            s.insert(copied).unwrap()
        };
        let source = |row: &StoredItem| {
            [&row.app_bundle_id, &row.app_name, &row.source_icon_id].map(Clone::clone)
        };
        let named = copy(T0, Some("com.example.editor"));
        assert!(named.source_icon_id.is_some());

        let recopied = copy(T0 + 60_000, None);

        assert_eq!(recopied.created_at, T0 + 60_000);
        assert_eq!(source(&recopied), source(&named));
        assert_eq!(source(&s.get(&named.id).unwrap().unwrap()), source(&named));
    }

    #[test]
    fn a_bump_only_ever_moves_the_stamp_forward() {
        let s = store();
        let first = s.insert(item("same content", T0 + 600_000)).unwrap();
        let earlier = s.insert_or_bump(item("same content", T0)).unwrap();
        assert!(earlier.is_bump());
        assert_eq!(earlier.item().created_at, T0 + 600_000);
        assert_eq!(s.get(&first.id).unwrap().unwrap().created_at, T0 + 600_000);
    }

    /// A capture belongs in History even when a pin holds the same content:
    /// the pin keeps its slot and stamp (INV-31), and the capture gets an
    /// unpinned row that later captures bump.
    #[test]
    fn a_capture_matching_a_pin_gets_its_own_row_and_leaves_the_pin_alone() {
        let s = store();
        let pinned = s.insert(item("worth keeping", T0)).unwrap();
        let ordinary = s.insert(item("ordinary", T0 + 2_000)).unwrap();
        s.set_pinned(&pinned.id, true).unwrap();
        let pin = s.get(&pinned.id).unwrap().unwrap();

        let capture = s
            .insert_or_bump(item("worth keeping", T0 + 900_000))
            .unwrap();
        assert!(!capture.is_bump());
        assert_ne!(capture.item().id, pinned.id);
        assert!(!capture.item().pinned);
        assert_eq!(s.get(&pinned.id).unwrap().unwrap(), pin);

        let again = s
            .insert_or_bump(item("worth keeping", T0 + 1_800_000))
            .unwrap();
        assert!(again.is_bump());
        assert_eq!(again.item().id, capture.item().id);
        assert_eq!(s.get(&pinned.id).unwrap().unwrap(), pin);

        let ids: Vec<String> = s.list(10, 0).unwrap().into_iter().map(|i| i.id).collect();
        assert_eq!(ids, [pinned.id, capture.item().id.clone(), ordinary.id]);
    }

    /// A re-copy after a delete is a genuinely new item: the tombstone keeps its
    /// content hash, and matching against it would mean deleted content could
    /// never come back.
    #[test]
    fn a_recopy_after_a_delete_is_a_fresh_row_not_a_bump() {
        let s = store();
        let first = s.insert(item("gone", T0)).unwrap();
        s.delete(&first.id).unwrap();

        let again = s.insert_or_bump(item("gone", T0 + 120_000)).unwrap();
        assert!(!again.is_bump());
        assert_ne!(again.item().id, first.id);
        assert_eq!(s.count().unwrap(), 1);
    }

    #[test]
    fn the_live_count_tracks_every_liveness_change() {
        let s = store();
        assert_counter_matches(&s, "empty store");

        let ids: Vec<String> = (0..4)
            .map(|n| {
                s.insert(item(&format!("item {n}"), T0 + n * 60_000))
                    .unwrap()
                    .id
            })
            .collect();
        assert_counter_matches(&s, "inserts");

        s.insert_or_bump(item("item 0", T0 + 7 * 86_400_000))
            .unwrap();
        assert_counter_matches(&s, "dedup bump");

        assert!(s.delete(&ids[1]).unwrap());
        assert!(!s.delete(&ids[1]).unwrap());
        assert_counter_matches(&s, "soft delete");

        assert!(s.set_pinned(&ids[0], true).unwrap());
        assert_eq!(s.evict_over_cap(2).unwrap(), 1);
        assert_counter_matches(&s, "cap purge");

        s.delete_all().unwrap();
        assert_eq!(s.count().unwrap(), 1, "the pinned item survives");
        assert_counter_matches(&s, "bulk delete");

        s.insert(item("after the sweep", T0 + 8 * 86_400_000))
            .unwrap();
        assert_counter_matches(&s, "insert after purge");
    }

    #[test]
    fn the_history_cap_gate_reads_only_the_counter() {
        let s = store();
        s.insert(item("payload", T0)).unwrap();
        let conn = s.conn().unwrap();
        let plan = conn
            .prepare(&format!("EXPLAIN QUERY PLAN {LIVE_COUNT_SQL}"))
            .unwrap()
            .query_map([], |row| row.get::<_, String>(3))
            .unwrap()
            .collect::<rusqlite::Result<Vec<_>>>()
            .unwrap();
        assert!(
            !plan.iter().any(|detail| detail.contains("clipboard_items")),
            "the cap gate must not read the items table: {plan:?}"
        );
    }

    #[track_caller]
    fn assert_counter_matches(s: &Store, after: &str) {
        let scanned: i64 = s
            .conn()
            .unwrap()
            .query_row(
                "SELECT COUNT(*) FROM clipboard_items WHERE deleted = 0",
                [],
                |row| row.get(0),
            )
            .unwrap();
        assert_eq!(s.count().unwrap(), scanned as u64, "drift after {after}");
    }

    #[test]
    fn eviction_respects_pins() {
        let s = store();
        let mut ids = Vec::new();
        for n in 0..5 {
            ids.push(
                s.insert(item(&format!("item {n}"), T0 + n * 60_000))
                    .unwrap()
                    .id,
            );
        }
        // Pin the oldest — it must survive even though it is the first victim by
        // age.
        assert!(s.set_pinned(&ids[0], true).unwrap());

        assert_eq!(s.evict_over_cap(10).unwrap(), 0);

        let removed = s.evict_over_cap(2).unwrap();
        assert_eq!(removed, 3);
        assert_eq!(s.count().unwrap(), 2);

        assert!(s.get(&ids[0]).unwrap().is_some());
        assert!(s.get(&ids[4]).unwrap().is_some());
        for id in &ids[1..4] {
            assert!(s.get(id).unwrap().is_none());
            // Evicted rows leave no FTS orphans.
            assert_eq!(fts_row_count(&s, id), 0);
        }

        // Pins alone can hold the store over the cap; they are never evicted.
        assert_eq!(s.evict_over_cap(0).unwrap(), 0);
        assert!(s.get(&ids[0]).unwrap().is_some());
    }

    #[test]
    fn byte_eviction_removes_oldest_unpinned_ciphertexts_and_their_fts_rows() {
        let s = store();
        let oldest = s.insert(item(&"a".repeat(10), T0)).unwrap();
        let middle = s.insert(item(&"b".repeat(20), T0 + 60_000)).unwrap();
        let newest = s.insert(item(&"c".repeat(30), T0 + 120_000)).unwrap();

        assert_eq!(s.evict_over_byte_cap(45).unwrap(), 2);
        assert!(s.get(&oldest.id).unwrap().is_none());
        assert!(s.get(&middle.id).unwrap().is_none());
        assert!(s.get(&newest.id).unwrap().is_some());
        assert_eq!(fts_row_count(&s, &oldest.id), 0);
        assert_eq!(fts_row_count(&s, &middle.id), 0);
        assert_eq!(fts_row_count(&s, &newest.id), 1);
    }

    #[test]
    fn byte_eviction_keeps_pins_and_the_newest_unpinned_item_over_quota() {
        let s = store();
        let pinned = s.insert(item(&"a".repeat(10), T0)).unwrap();
        let old = s.insert(item(&"b".repeat(20), T0 + 60_000)).unwrap();
        let newest = s.insert(item(&"c".repeat(30), T0 + 120_000)).unwrap();
        assert!(s.set_pinned(&pinned.id, true).unwrap());

        assert_eq!(s.evict_over_byte_cap(40).unwrap(), 1);
        assert!(s.get(&pinned.id).unwrap().is_some());
        assert!(s.get(&old.id).unwrap().is_none());
        assert!(s.get(&newest.id).unwrap().is_some());

        assert_eq!(s.evict_over_byte_cap(1).unwrap(), 0);
        assert!(s.get(&pinned.id).unwrap().is_some());
        assert!(s.get(&newest.id).unwrap().is_some());
    }

    /// "Used" is the number the byte sweep compares with the quota: pins are
    /// outside it, and it follows deletes and evictions without a recount.
    #[test]
    fn quota_usage_weighs_what_the_byte_sweep_weighs() {
        let s = store();
        assert_eq!(
            s.quota_usage().unwrap(),
            QuotaUsage {
                unpinned_bytes: 0,
                oldest_unpinned_at: None,
            }
        );

        let pinned = s.insert(item(&"a".repeat(10), T0)).unwrap();
        let old = s.insert(item(&"b".repeat(20), T0 + 60_000)).unwrap();
        let newest = s.insert(item(&"c".repeat(30), T0 + 120_000)).unwrap();
        let weigh = |id: &str| bytes_of(&s, id) as u64;
        let usage = s.quota_usage().unwrap();
        assert_eq!(
            usage.unpinned_bytes,
            weigh(&pinned.id) + weigh(&old.id) + weigh(&newest.id)
        );
        assert_eq!(usage.oldest_unpinned_at, Some(T0));

        assert!(s.set_pinned(&pinned.id, true).unwrap());
        let usage = s.quota_usage().unwrap();
        assert_eq!(usage.unpinned_bytes, weigh(&old.id) + weigh(&newest.id));
        assert_eq!(usage.oldest_unpinned_at, Some(T0 + 60_000));

        let quota = weigh(&newest.id);
        assert_eq!(s.evict_over_byte_cap(quota).unwrap(), 1);
        let usage = s.quota_usage().unwrap();
        assert_eq!(usage.unpinned_bytes, quota);
        assert_eq!(usage.oldest_unpinned_at, Some(T0 + 120_000));

        assert!(s.delete(&newest.id).unwrap());
        assert_eq!(
            s.quota_usage().unwrap(),
            QuotaUsage {
                unpinned_bytes: 0,
                oldest_unpinned_at: None,
            }
        );
    }

    #[test]
    fn quota_usage_finds_the_oldest_row_by_an_index_seek() {
        let s = store();
        let plan = plan_of(&s, OLDEST_UNPINNED_SQL);
        assert!(
            plan.iter()
                .any(|detail| detail.contains("idx_items_evictable")),
            "{plan:?}"
        );
        assert!(
            !plan.iter().any(|detail| detail.contains("TEMP B-TREE")),
            "the oldest row must come out of index order, got {plan:?}"
        );
    }

    #[test]
    fn byte_cap_gate_uses_the_unpinned_bytes_index() {
        let s = store();
        s.insert(item("payload", T0)).unwrap();
        let conn = s.conn().unwrap();
        let plan = conn
            .prepare(&format!("EXPLAIN QUERY PLAN {BYTE_CAP_TOTAL_SQL}"))
            .unwrap()
            .query_map([], |row| row.get::<_, String>(3))
            .unwrap()
            .collect::<rusqlite::Result<Vec<_>>>()
            .unwrap();
        assert!(
            plan.iter()
                .any(|detail| detail.contains("idx_items_unpinned_bytes")),
            "byte quota gate must use its expression index, got {plan:?}"
        );
    }

    #[test]
    fn age_eviction_deletes_in_bounded_batches() {
        let s = store();
        for n in 0..1_050 {
            s.insert(item(&format!("stale {n}"), T0 + n)).unwrap();
        }
        s.insert(item("fresh", T0 + 600_000)).unwrap();
        assert_eq!(s.evict_older_than(T0 + 300_000).unwrap(), 1_050);
        assert_eq!(s.count().unwrap(), 1);
        assert_eq!(s.search("fresh", 10).unwrap().len(), 1);
    }

    #[test]
    fn ttl_eviction_respects_pins() {
        let s = store();
        let old = s.insert(item("stale", T0)).unwrap();
        let old_pinned = s.insert(item("stale but pinned", T0 + 1)).unwrap();
        let fresh = s.insert(item("fresh", T0 + 600_000)).unwrap();
        assert!(s.set_pinned(&old_pinned.id, true).unwrap());

        assert_eq!(s.evict_older_than(T0 + 300_000).unwrap(), 1);
        assert!(s.get(&old.id).unwrap().is_none());
        assert!(s.get(&old_pinned.id).unwrap().is_some());
        assert!(s.get(&fresh.id).unwrap().is_some());
    }

    #[test]
    fn content_hash_is_the_full_sha256_hex() {
        let empty = compute_content_hash(b"");
        assert_eq!(empty.len(), 64);
        assert_eq!(
            empty,
            "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
        );
        assert_eq!(
            compute_content_hash(b"abc"),
            "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
        );
        assert_eq!(compute_content_hash(b"abc"), compute_content_hash(b"abc"));
        assert_ne!(compute_content_hash(b"abc"), compute_content_hash(b"abd"));
    }
}
