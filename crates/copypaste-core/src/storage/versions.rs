//! The history as a sync session sees it: every version, tombstones included,
//! and the last-write-wins write that stores the one that won.
//!
//! One rule the transports depend on and cannot check for itself:
//!
//! * **A tombstone is a version.** It keeps its item's `content_hash`.
//!   [`Store::delete`] restamps `created_at` so the tombstone wins on merge
//!   key 1; key 3 (`deleted`) still breaks an exact-stamp tie.

use std::collections::{HashMap, HashSet};

use rusqlite::{params, OptionalExtension};

use super::connection::write_tx;
use super::model::{
    is_constraint_violation, item_columns, row_to_item, ItemColumns, StoreError, StoredItem,
};
use super::search::{delete_fts_row_in_tx, insert_fts_in_tx};
use super::store::Store;

/// The version identity of one row — the four merge keys and the id.
///
/// Lean on purpose: a session advertises up to
/// `copypaste_sync_model::protocol::MAX_SUMMARIES_PER_MESSAGE` of these, and
/// reading every ciphertext to compare four scalars would hold the whole
/// history in memory to answer "what has changed".
#[derive(Debug, Clone, PartialEq)]
pub struct Version {
    pub id: String,
    pub created_at: i64,
    pub content_hash: String,
    pub deleted: bool,
    pub pinned: bool,
    pub pin_order: Option<f64>,
    pub pin_updated_at: i64,
    /// Empty means "captured on this device" — see [`origin_or`].
    pub origin_device_id: String,
}

/// One version arriving from another device, already sealed under the local key.
pub struct IncomingItem<'a> {
    pub id: &'a str,
    /// `None` on a tombstone: the soft delete wipes the payload.
    pub content_ciphertext: Option<&'a [u8]>,
    pub nonce: Option<&'a [u8]>,
    pub content_type: &'a str,
    pub content_hash: &'a str,
    pub created_at: i64,
    pub deleted: bool,
    pub origin_device_id: &'a str,
    pub app_bundle_id: Option<&'a str>,
    pub app_name: Option<&'a str>,
    /// P2P pin state. `None` is the explicit unpinned order.
    pub pinned: bool,
    pub pin_order: Option<f64>,
    pub pin_updated_at: i64,
    /// Plaintext for the search index. Ignored for tombstones.
    pub search_text: Option<&'a str>,
    pub payload_metadata: Option<&'a str>,
}

/// The origin of a row, resolving the empty sentinel to `here`.
///
/// A locally captured item stores no origin: the alternative is writing this
/// device's own id onto every capture, which costs a column of duplicated UUIDs
/// and an extra argument on the ingest path for a value every reader already
/// knows. Every reader that compares or displays an origin must go through
/// this, or two rows that are in fact from the same device compare unequal on
/// merge key 4.
#[must_use]
pub fn origin_or<'a>(stored: &'a str, here: &'a str) -> &'a str {
    if stored.is_empty() {
        here
    } else {
        stored
    }
}

/// Ids per `IN (...)` read. Comfortably under SQLite's default 999-parameter
/// ceiling, which a page-sized merge would otherwise reach as a runtime error.
const SUMMARY_CHUNK: usize = 500;

/// The projection behind [`Version`], in the order [`row_to_version`] reads and
/// in the order `idx_items_syncable` carries, so the covering read and the
/// index stay recognisably one thing.
macro_rules! version_columns {
    () => {
        "created_at, id, content_hash, deleted, origin_device_id, \
         pinned, pin_order, pin_updated_at"
    };
}

/// [`item_columns!`] with the payload, nonce and metadata read as empty.
const HEADER_COLUMNS: &str = "id, X'' AS content_ciphertext, NULL AS shared_ciphertext, NULL AS nonce, content_type, content_hash, created_at, pinned, pin_order, pin_updated_at, deleted, origin_device_id, app_bundle_id, app_name, NULL AS payload_metadata, source_icon_id";

const ORGANIZATION_VERSION_COLUMNS: &str = "created_at, id, content_hash, deleted, origin_device_id, 0 AS pinned, NULL AS pin_order, 0 AS pin_updated_at";

/// Keeps only legacy-class organization records, as an equality so the read
/// seeks `idx_organization_kind_versions` instead of stepping over newer ones.
const LEGACY_CLASS_FILTER: &str = "kind_class = 1 AND ";
/// Peers that accept library records but not large module records.
const LIBRARY_CLASS_FILTER: &str = "kind_class IN (1, 2) AND ";

const _: () = assert!(copypaste_sync_model::ORGANIZATION_KINDS == 3);

fn summary_query(predicate: &str) -> String {
    format!("SELECT {} FROM clipboard_items WHERE {predicate} UNION ALL SELECT {ORGANIZATION_VERSION_COLUMNS} FROM organization_records WHERE {predicate}", version_columns!())
}

/// Bound each indexed stream before merging metadata. Range reads over the
/// payload-bearing UNION view otherwise materialize and sort ciphertext.
fn version_ctes(changes: bool, newest: bool) -> String {
    version_ctes_classes(changes, newest, "")
}

/// [`version_ctes`] with an extra predicate on the organization stream.
fn version_ctes_classes(changes: bool, newest: bool, class_filter: &str) -> String {
    let local_stamp = if changes {
        "MAX(created_at, pin_updated_at)"
    } else {
        "created_at"
    };
    let direction = if newest { "DESC" } else { "ASC" };
    format!("WITH local_versions AS MATERIALIZED (        SELECT {} FROM clipboard_items         WHERE {local_stamp} > ?1 OR ({local_stamp} = ?1 AND (?2 IS NULL OR id > ?2))         ORDER BY {local_stamp} {direction}, id {direction} LIMIT ?3),         organization_versions AS MATERIALIZED (        SELECT {ORGANIZATION_VERSION_COLUMNS} FROM organization_records         WHERE {class_filter}(created_at > ?1 OR (created_at = ?1 AND (?2 IS NULL OR id > ?2)))         ORDER BY created_at {direction}, id {direction} LIMIT ?3),         version_candidates AS (SELECT *, {local_stamp} AS change_stamp FROM local_versions         UNION ALL SELECT *, created_at AS change_stamp FROM organization_versions),         bounded_versions AS MATERIALIZED (SELECT * FROM version_candidates         ORDER BY change_stamp {direction}, id {direction} LIMIT ?3) ", version_columns!())
}

fn row_to_version(row: &rusqlite::Row<'_>) -> rusqlite::Result<Version> {
    Ok(Version {
        created_at: row.get(0)?,
        id: row.get(1)?,
        content_hash: row.get(2)?,
        deleted: row.get::<_, i64>(3)? != 0,
        origin_device_id: row.get(4)?,
        pinned: row.get(5)?,
        pin_order: row.get(6)?,
        pin_updated_at: row.get(7)?,
    })
}

pub(super) fn version_summaries_on(
    conn: &rusqlite::Connection,
    ids: &[&str],
) -> Result<HashMap<String, Version>, StoreError> {
    let unique: Vec<&str> = {
        let mut seen = HashSet::with_capacity(ids.len());
        ids.iter().copied().filter(|id| seen.insert(*id)).collect()
    };
    let mut found = HashMap::with_capacity(unique.len());
    for chunk in unique.chunks(SUMMARY_CHUNK) {
        let placeholders = (1..=chunk.len())
            .map(|index| format!("?{index}"))
            .collect::<Vec<_>>()
            .join(",");
        let sql = summary_query(&format!("id IN ({placeholders})"));
        let mut stmt = conn.prepare(&sql)?;
        let rows = stmt.query_map(rusqlite::params_from_iter(chunk), row_to_version)?;
        for row in rows {
            let row = row?;
            found.insert(row.id.clone(), row);
        }
    }
    Ok(found)
}

impl Store {
    /// Apply a P2P pin-state version without touching the content version.
    ///
    /// Cloud rows deliberately have no pin metadata. Keeping this write
    /// separate prevents a local pin from re-uploading older content.
    pub(crate) fn apply_pin_state(
        &self,
        id: &str,
        pinned: bool,
        pin_order: Option<f64>,
        pin_updated_at: i64,
    ) -> Result<bool, StoreError> {
        let mut conn = self.conn()?;
        let tx = write_tx(&mut conn)?;
        let organization_stamp: Option<i64> = tx
            .query_row(
                "SELECT updated_at FROM history_pin_state WHERE clip_id=?1",
                [id],
                |r| r.get(0),
            )
            .optional()?;
        if organization_stamp.is_some_and(|stamp| stamp >= pin_updated_at) {
            return Ok(false);
        }
        let written = tx.execute(
            "UPDATE clipboard_items \
                SET pinned = ?2, pin_order = ?3, pin_updated_at = ?4 \
              WHERE id = ?1 AND deleted = 0",
            params![id, pinned, pin_order, pin_updated_at],
        )?;
        tx.commit()?;
        Ok(written != 0)
    }

    /// Everything eligible to sync, newest first, tombstones included.
    ///
    pub fn summaries(&self, limit: i64) -> Result<Vec<Version>, StoreError> {
        let conn = self.conn()?;
        let sql = format!(
            "{} SELECT {} FROM bounded_versions ORDER BY change_stamp DESC, id DESC",
            version_ctes(false, true),
            version_columns!()
        );
        let mut stmt = conn.prepare_cached(&sql)?;
        let rows = stmt.query_map(
            params![i64::MIN, Option::<&str>::None, limit],
            row_to_version,
        )?;
        Ok(rows.collect::<rusqlite::Result<Vec<_>>>()?)
    }

    /// The same view, from a cursor: everything whose version *or pin state*
    /// moved at or after `since_ms`, oldest change first.
    ///
    /// Ordered and bounded on `MAX(created_at, pin_updated_at)`, not on
    /// `created_at`. Pinning does not restamp the content version — that is the
    /// whole point of `pin_updated_at` — so a `created_at` cursor would stop
    /// carrying pin and unpin for any item older than it, permanently.
    ///
    /// `after_id` breaks the tie the way [`Store::versions_after`] does: a
    /// stamp-only floor cannot drain a page of rows that share its boundary.
    pub fn summaries_since(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: i64,
    ) -> Result<Vec<Version>, StoreError> {
        let conn = self.conn()?;
        let sql = format!(
            "{} SELECT {} FROM bounded_versions ORDER BY change_stamp ASC, id ASC",
            version_ctes(true, false),
            version_columns!()
        );
        let mut stmt = conn.prepare_cached(&sql)?;
        let rows = stmt.query_map(params![since_ms, after_id, limit], row_to_version)?;
        Ok(rows.collect::<rusqlite::Result<Vec<_>>>()?)
    }

    /// [`Store::summaries_since`] for a peer that accepts organization record
    /// classes up to `organization_kinds`. A legacy peer declines every newer
    /// record without moving its cursor, so offering one would make it ask
    /// again in every session; it is offered the legacy class only.
    pub fn summaries_since_for(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: i64,
        organization_kinds: u32,
    ) -> Result<Vec<Version>, StoreError> {
        if organization_kinds >= copypaste_sync_model::ORGANIZATION_KINDS {
            return self.summaries_since(since_ms, after_id, limit);
        }
        let conn = self.conn()?;
        let sql = format!(
            "{} SELECT {} FROM bounded_versions ORDER BY change_stamp ASC, id ASC",
            version_ctes_classes(
                true,
                false,
                if organization_kinds <= 1 {
                    LEGACY_CLASS_FILTER
                } else {
                    LIBRARY_CLASS_FILTER
                }
            ),
            version_columns!()
        );
        let mut stmt = conn.prepare_cached(&sql)?;
        let rows = stmt.query_map(params![since_ms, after_id, limit], row_to_version)?;
        Ok(rows.collect::<rusqlite::Result<Vec<_>>>()?)
    }

    /// One row's version identity, without its payload.
    ///
    /// [`Store::version`] for a caller that only compares metadata: the merge
    /// reads eight scalars and the full projection makes it read and copy the
    /// ciphertext BLOB to do it.
    pub(crate) fn version_summary(&self, id: &str) -> Result<Option<Version>, StoreError> {
        let conn = self.conn()?;
        let mut stmt = conn.prepare_cached(&summary_query("id = ?1"))?;
        Ok(stmt.query_row([id], row_to_version).optional()?)
    }

    /// [`Store::version_summary`] for a whole page, in one connection checkout.
    ///
    /// A cloud pull hands the merge up to `PULL_PAGE_LIMIT` rows at once and a
    /// peer session up to `MAX_ITEMS_PER_MESSAGE`. Reading them one id at a
    /// time takes one pooled connection per row, and the pool is four deep, so
    /// a page-sized merge spends most of its time queueing behind itself.
    pub(crate) fn version_summaries(
        &self,
        ids: &[&str],
    ) -> Result<HashMap<String, Version>, StoreError> {
        if ids.is_empty() {
            return Ok(HashMap::new());
        }
        let conn = self.conn()?;
        version_summaries_on(&conn, ids)
    }

    /// The content type of each clip among `ids`, tombstones included.
    /// Organization records are not clips and are absent from the answer.
    pub(crate) fn content_types(
        &self,
        ids: &[String],
    ) -> Result<HashMap<String, String>, StoreError> {
        let conn = self.conn()?;
        let mut found = HashMap::with_capacity(ids.len());
        for chunk in ids.chunks(SUMMARY_CHUNK) {
            let placeholders = (1..=chunk.len())
                .map(|index| format!("?{index}"))
                .collect::<Vec<_>>()
                .join(",");
            let sql = format!(
                "SELECT id, content_type FROM clipboard_items WHERE id IN ({placeholders})"
            );
            let mut stmt = conn.prepare(&sql)?;
            let rows = stmt.query_map(rusqlite::params_from_iter(chunk), |row| {
                Ok((row.get(0)?, row.get(1)?))
            })?;
            for row in rows {
                let (id, content_type) = row?;
                found.insert(id, content_type);
            }
        }
        Ok(found)
    }

    /// One row as the merge sees it — live or tombstoned.
    pub fn version(&self, id: &str) -> Result<Option<StoredItem>, StoreError> {
        let conn = self.conn()?;
        let mut stmt = conn.prepare_cached(concat!(
            "SELECT ",
            item_columns!(),
            " FROM sync_records AS clipboard_items WHERE id = ?1"
        ))?;
        let columns = ItemColumns::resolve(&stmt)?;
        Ok(stmt
            .query_row([id], |row| row_to_item(row, &columns))
            .optional()?)
    }

    /// The rows behind a request, still encrypted. Unknown ids are omitted.
    pub(crate) fn versions(&self, ids: &[String]) -> Result<Vec<StoredItem>, StoreError> {
        self.versions_projected(item_columns!(), ids)
    }

    /// [`Store::versions`] in the same order, with [`HEADER_COLUMNS`] only.
    pub fn version_headers(&self, ids: &[String]) -> Result<Vec<StoredItem>, StoreError> {
        self.versions_projected(HEADER_COLUMNS, ids)
    }

    fn versions_projected(
        &self,
        projection: &str,
        ids: &[String],
    ) -> Result<Vec<StoredItem>, StoreError> {
        if ids.is_empty() {
            return Ok(Vec::new());
        }
        // Duplicates in the request would otherwise duplicate the reply.
        let unique: Vec<&String> = {
            let mut seen = HashSet::with_capacity(ids.len());
            ids.iter().filter(|id| seen.insert(id.as_str())).collect()
        };
        let conn = self.conn()?;
        // One statement per batch size. A peer's batch sizes are few and
        // repeat, so they stay cached; a larger one would only evict them.
        let cached = unique.len() <= copypaste_sync_model::protocol::MAX_ITEMS_PER_MESSAGE;
        let placeholders = std::iter::repeat_n("?", unique.len())
            .collect::<Vec<_>>()
            .join(",");
        let sql = format!(
            "SELECT {projection} FROM sync_records AS clipboard_items WHERE id IN ({placeholders})"
        );
        let mut stmt = conn.prepare_cached(&sql)?;
        let rows = ItemColumns::resolve(&stmt).and_then(|columns| {
            stmt.query_map(rusqlite::params_from_iter(unique), |row| {
                row_to_item(row, &columns)
            })?
            .collect::<rusqlite::Result<Vec<_>>>()
        });
        if !cached {
            stmt.discard();
        }
        Ok(rows?)
    }

    /// The stored size (`content_bytes`) of each clip among `ids`. A size
    /// bounds the row's plaintext from above, so a reader can group rows
    /// into reads of a known size. Organization records are absent.
    pub(crate) fn stored_sizes(&self, ids: &[String]) -> Result<HashMap<String, u64>, StoreError> {
        let conn = self.conn()?;
        let mut found = HashMap::with_capacity(ids.len());
        for chunk in ids.chunks(SUMMARY_CHUNK) {
            let placeholders = std::iter::repeat_n("?", chunk.len())
                .collect::<Vec<_>>()
                .join(",");
            let sql = format!(
                "SELECT id, content_bytes FROM clipboard_items WHERE id IN ({placeholders})"
            );
            let mut stmt = conn.prepare(&sql)?;
            let rows = stmt.query_map(rusqlite::params_from_iter(chunk), |row| {
                Ok((row.get::<_, String>(0)?, row.get::<_, i64>(1)?))
            })?;
            for row in rows {
                let (id, bytes) = row?;
                found.insert(id, u64::try_from(bytes).unwrap_or(0));
            }
        }
        Ok(found)
    }

    /// Every version stamped at or after `since_ms`, oldest first.
    ///
    /// `>=` rather than `>` because the cursor is inclusive — re-sending the
    /// boundary row costs one idempotent upsert, and excluding it loses every
    /// row that shares the boundary millisecond.
    ///
    /// A local [`Store::delete`] restamps `created_at`, so a tombstone of an
    /// older item still appears after the cursor. Remote tombstones use the
    /// stamp they carried on the wire and follow the same keyset.
    pub fn versions_since(&self, since_ms: i64, limit: i64) -> Result<Vec<StoredItem>, StoreError> {
        self.versions_after(since_ms, None, limit)
    }

    /// Every version after the inclusive `created_at` boundary or, when an id
    /// is present, strictly after the compound `(created_at, id)` keyset.
    ///
    /// The upload cursor needs the same tie-break as the download cursor. A
    /// millisecond-only floor cannot drain a full page of rows that share its
    /// boundary stamp: the next scan reads that first page again forever.
    pub(crate) fn versions_after(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: i64,
    ) -> Result<Vec<StoredItem>, StoreError> {
        self.versions_after_projected(item_columns!(), since_ms, after_id, limit)
    }

    /// [`Store::versions_after`] in the same order, with [`HEADER_COLUMNS`]
    /// only, so a byte-bounded reader can load payloads one row at a time.
    pub fn version_headers_after(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: i64,
    ) -> Result<Vec<StoredItem>, StoreError> {
        self.versions_after_projected(HEADER_COLUMNS, since_ms, after_id, limit)
    }

    fn versions_after_projected(
        &self,
        projection: &str,
        since_ms: i64,
        after_id: Option<&str>,
        limit: i64,
    ) -> Result<Vec<StoredItem>, StoreError> {
        let conn = self.conn()?;
        let sql = format!("{} SELECT {projection} FROM sync_records AS clipboard_items WHERE id IN (SELECT id FROM bounded_versions)", version_ctes(false, false));
        let mut stmt = conn.prepare_cached(&sql)?;
        let columns = ItemColumns::resolve(&stmt)?;
        let rows = stmt.query_map(params![since_ms, after_id, limit], |row| {
            row_to_item(row, &columns)
        })?;
        let mut rows = rows.collect::<rusqlite::Result<Vec<_>>>()?;
        rows.sort_by(|a, b| a.created_at.cmp(&b.created_at).then(a.id.cmp(&b.id)));
        Ok(rows)
    }

    /// The stamp of the oldest version this device would ever offer, if any.
    ///
    /// Used to reset a sync cursor to "everything": a bulk delete has to
    /// re-offer versions the cursor has already passed, and this is the bound
    /// on how far back that goes.
    pub(crate) fn oldest_version_ms(&self) -> Result<Option<i64>, StoreError> {
        let conn = self.conn()?;
        let oldest: Option<i64> = conn.query_row(
            "SELECT MIN(stamp) FROM (SELECT MIN(created_at) AS stamp FROM clipboard_items UNION ALL SELECT MIN(created_at) FROM organization_records)",
            [],
            |row| row.get(0),
        )?;
        Ok(oldest)
    }

    /// Store the version a session decided should win.
    ///
    /// The one write the insert-only API cannot express, and the only path that
    /// may overwrite an existing row. `Ok(false)` means the store refused it
    /// because the dedup index already holds a different id from the same
    /// origin with this content in the same bucket. Different origins remain
    /// separate items: collapsing them would leave replicas with incompatible
    /// item ids and make later deletes diverge.
    ///
    /// P2P carries pin state as ordinary version metadata. The incoming value
    /// replaces the local one wholesale, including an explicit `NULL` order on
    /// unpin, because OR-merging pin state leaves replicas permanently apart.
    pub fn upsert(&self, incoming: &IncomingItem<'_>) -> Result<bool, StoreError> {
        let mut conn = self.conn()?;
        let tx = write_tx(&mut conn)?;
        // A refusal must leave nothing behind, and the `fts` delete has already
        // run by then: dropping the transaction unwritten is the rollback.
        if !upsert_in_tx(&tx, incoming)? {
            return Ok(false);
        }
        tx.commit()?;
        drop(conn);
        if incoming.deleted {
            self.request_space_reclaim();
        }
        Ok(true)
    }

    /// [`Store::upsert`] for a whole page, under one write transaction.
    ///
    /// Answers positionally, one `bool` per input, so a caller can pair the
    /// outcomes back onto the versions it offered.
    ///
    /// One IMMEDIATE transaction rather than one per row: a 500-row cloud page
    /// otherwise takes 500 write locks and 500 commits, and each commit is an
    /// fsync the next row immediately waits on. Each row still gets its own
    /// SAVEPOINT, because a version that collides with the dedup index under
    /// another id is refused *individually* — rolling the page back around it
    /// would let one such row discard 499 good merges.
    pub(crate) fn upsert_all(
        &self,
        incoming: &[IncomingItem<'_>],
    ) -> Result<Vec<bool>, StoreError> {
        if incoming.is_empty() {
            return Ok(Vec::new());
        }
        let mut conn = self.conn()?;
        let mut tx = write_tx(&mut conn)?;
        let mut stored = Vec::with_capacity(incoming.len());
        for item in incoming {
            let mut savepoint = tx.savepoint()?;
            let written = upsert_in_tx(&savepoint, item)?;
            if written {
                savepoint.commit()?;
            } else {
                savepoint.rollback()?;
            }
            stored.push(written);
        }
        tx.commit()?;
        drop(conn);
        if incoming.iter().any(|item| item.deleted) {
            self.request_space_reclaim();
        }
        Ok(stored)
    }
}

fn locally_expired(tx: &rusqlite::Connection, id: &str) -> Result<bool, StoreError> {
    Ok(tx
        .query_row("SELECT 1 FROM expired_ids WHERE clip_id = ?1", [id], |_| {
            Ok(())
        })
        .optional()?
        .is_some())
}

/// The body of one upsert, inside a caller-owned transaction or savepoint.
///
/// `Ok(false)` is the dedup-index refusal, and the caller must discard this
/// row's writes: the `fts` delete has already run by then.
pub(super) fn upsert_in_tx(
    tx: &rusqlite::Connection,
    incoming: &IncomingItem<'_>,
) -> Result<bool, StoreError> {
    if incoming.content_type == super::organization::CONTENT_TYPE {
        return super::organization::upsert_in_tx(tx, incoming);
    }
    if super::organization::is_record_id(incoming.id) {
        return Ok(false);
    }
    // A clip this device purged on expiry stays gone; reporting the
    // re-arrival as stored lets the sender's cursor move past it.
    if locally_expired(tx, incoming.id)?
        || super::receipt::on_received(tx, incoming)? == super::receipt::ReceiptOutcome::Discard
    {
        return Ok(true);
    }
    // Before the write below clears `fts_rowid`, and rolled back with it if
    // the dedup index refuses the version.
    delete_fts_row_in_tx(tx, incoming.id)?;
    let (mut metadata, source_icon_id) = if incoming.deleted {
        (None, None)
    } else {
        super::source_icons::normalise(
            tx,
            incoming.app_bundle_id,
            incoming.content_type,
            incoming.created_at,
            incoming.payload_metadata,
        )?
    };
    let mut created_at = incoming.created_at;
    if !incoming.deleted {
        let existing: Option<String> = tx
            .query_row(
                "SELECT payload_metadata FROM clipboard_items WHERE id = ?1 AND content_hash = ?2",
                params![incoming.id, incoming.content_hash],
                |row| row.get(0),
            )
            .optional()?
            .flatten();
        let mut previous = existing
            .as_deref()
            .and_then(|json| crate::PayloadMetadata::from_json(json, incoming.content_type))
            .unwrap_or_default();
        previous.privacy = existing
            .as_deref()
            .map(crate::PayloadMetadata::privacy_from_json)
            .unwrap_or_default();
        let mut value = metadata
            .as_deref()
            .and_then(|json| crate::PayloadMetadata::from_json(json, incoming.content_type))
            .unwrap_or_default();
        value.privacy = metadata
            .as_deref()
            .map(crate::PayloadMetadata::privacy_from_json)
            .unwrap_or_default();
        let original = value.clone();
        let remote_choice = value.secret_override;
        value.merge_privacy(&previous);
        if value.secret_override != remote_choice {
            // Publish the merged choice back to a peer carrying an older hint.
            created_at = created_at.saturating_add(1);
        }
        if value != original {
            metadata = value.to_json(incoming.content_type);
        }
    }
    let secret = metadata
        .as_deref()
        .is_some_and(|json| crate::PayloadMetadata::privacy_from_json(json).secret);
    if secret {
        tx.execute(
            "DELETE FROM module_search_documents WHERE item_id = ?1",
            [incoming.id],
        )?;
        tx.execute(
            "DELETE FROM module_search_vectors WHERE item_id = ?1",
            [incoming.id],
        )?;
    }
    let (pinned, pin_order, pin_updated_at) = if incoming.deleted {
        (false, None, 0)
    } else {
        (incoming.pinned, incoming.pin_order, incoming.pin_updated_at)
    };

    let indexable = incoming
        .search_text
        .filter(|t| !secret && !incoming.deleted && !t.trim().is_empty());
    let fts_rowid = match indexable {
        Some(text) => insert_fts_in_tx(tx, incoming.id, text, incoming.content_type)?,
        None => None,
    };

    let written = tx.execute(
            "INSERT INTO clipboard_items \
                 (id, content_ciphertext, nonce, content_type, content_hash, \
                  pinned, pin_order, pin_updated_at, created_at, deleted, origin_device_id, app_bundle_id, app_name, \
                  payload_metadata, fts_rowid, source_icon_id, content_bytes) \
             VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, ?11, ?12, ?13, ?14, ?15, ?16, \
                     ?17 + LENGTH(COALESCE(?14, ''))) \
             ON CONFLICT(id) DO UPDATE SET \
                 content_ciphertext = excluded.content_ciphertext, \
                 content_bytes      = excluded.content_bytes, \
                 nonce              = excluded.nonce, \
                 content_type       = excluded.content_type, \
                 content_hash       = excluded.content_hash, \
                 created_at         = excluded.created_at, \
                 deleted            = excluded.deleted, \
                 origin_device_id   = excluded.origin_device_id, \
                 app_bundle_id      = excluded.app_bundle_id, \
                 app_name           = excluded.app_name, \
                 payload_metadata   = excluded.payload_metadata, \
                 source_icon_id     = excluded.source_icon_id, \
                 pinned             = excluded.pinned, \
                 pin_order          = excluded.pin_order, \
                 pin_updated_at     = excluded.pin_updated_at, \
                 fts_rowid          = excluded.fts_rowid",
            params![
                incoming.id,
                incoming.content_ciphertext.map(super::file_payloads::row_ciphertext),
                incoming.nonce,
                incoming.content_type,
                incoming.content_hash,
                pinned,
                pin_order,
                pin_updated_at,
                created_at,
                incoming.deleted,
                incoming.origin_device_id,
                incoming.app_bundle_id,
                incoming.app_name,
                metadata,
                fts_rowid,
                source_icon_id,
                incoming.content_ciphertext.map_or(0, |bytes| bytes.len()),
            ],
        );

    match written {
        Ok(_) => {
            super::organization::apply_pin_projection(tx, incoming.id)?;
            super::expiry::after_received(tx, incoming)?;
            super::receipt::after_stored(tx, incoming)?;
            if let Some(bytes) = incoming.content_ciphertext {
                super::file_payloads::link(tx, incoming.id, incoming.content_hash, bytes)?;
            }
            Ok(true)
        }
        Err(e) if is_constraint_violation(&e) => {
            tracing::warn!(
                "an incoming item collides with the dedup index under another id; skipping it"
            );
            Ok(false)
        }
        Err(e) => Err(e.into()),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage::test_support::{fts_row_count, item, plan_of, store, T0};

    fn incoming<'a>(id: &'a str, hash: &'a str, created_at: i64) -> IncomingItem<'a> {
        IncomingItem {
            id,
            content_ciphertext: Some(&[9, 9, 9]),
            nonce: Some(&[8, 8, 8]),
            content_type: "text",
            content_hash: hash,
            created_at,
            deleted: false,
            origin_device_id: "device-a",
            app_bundle_id: None,
            app_name: None,
            pinned: false,
            pin_order: None,
            pin_updated_at: 0,
            search_text: Some("remote text"),
            payload_metadata: None,
        }
    }

    #[test]
    fn a_rearrival_of_a_locally_expired_clip_is_reported_stored_and_not_kept() {
        let s = store();
        s.conn()
            .unwrap()
            .execute("INSERT INTO expired_ids VALUES ('gone', 1)", [])
            .unwrap();
        assert!(s.upsert(&incoming("gone", "hash", T0)).unwrap());
        assert!(s.version("gone").unwrap().is_none());
        assert!(s.search("remote text", 10).unwrap().is_empty());
    }

    #[test]
    fn a_legacy_peer_is_offered_clips_and_legacy_records_but_no_library_record() {
        use crate::storage::organization::{PreferenceRecord, Record};
        let s = store();
        let key = crate::Keyring::from_secret(&[5; 32]).item_key();
        let clip = s.insert(item("pinned", T0)).unwrap();
        s.set_pinned_synced(&clip.id, true, &key).unwrap();
        let preference = Record::Preference(PreferenceRecord {
            namespace: "snippets".into(),
            key: "sort".into(),
            value_json: "1".into(),
        });
        s.write_organization_record(&key, preference).unwrap();
        let library: String = s
            .conn()
            .unwrap()
            .query_row(
                "SELECT id FROM organization_records WHERE kind_class = 2",
                [],
                |row| row.get(0),
            )
            .unwrap();

        let ids = |kinds| -> Vec<String> {
            let page = s.summaries_since_for(0, None, 100, kinds).unwrap();
            page.into_iter().map(|version| version.id).collect()
        };
        let legacy = ids(1);
        assert_eq!(legacy.len(), 2, "the clip and its pin record");
        assert!(legacy.contains(&clip.id) && !legacy.contains(&library));
        assert!(ids(copypaste_sync_model::ORGANIZATION_KINDS).contains(&library));

        let sql = version_ctes_classes(true, false, LEGACY_CLASS_FILTER)
            + "SELECT id FROM bounded_versions";
        let plan = plan_of(&s, &sql);
        assert!(
            plan.iter()
                .any(|step| step.contains("idx_organization_kind_versions")),
            "the class filter must use its index, got {plan:?}"
        );
    }

    #[test]
    fn summaries_include_live_items_and_tombstones() {
        let s = store();
        let plain = s.insert(item("plain", T0)).unwrap();
        let other = s.insert(item("other", T0 + 60_000)).unwrap();
        let gone = s.insert(item("gone", T0 + 120_000)).unwrap();
        assert!(s.delete(&gone.id).unwrap());

        let summaries = s.summaries(100).unwrap();
        let ids: Vec<&str> = summaries.iter().map(|v| v.id.as_str()).collect();
        assert!(ids.contains(&plain.id.as_str()), "{ids:?}");
        assert!(
            ids.contains(&gone.id.as_str()),
            "a tombstone is a version, not an absence"
        );
        assert!(ids.contains(&other.id.as_str()), "{ids:?}");

        let tombstone = summaries.iter().find(|v| v.id == gone.id).unwrap();
        assert!(tombstone.deleted);
        assert_eq!(
            tombstone.content_hash, gone.content_hash,
            "a tombstone keeps the hash of what it deleted"
        );
    }

    #[test]
    fn versions_omit_unknown_ids_and_never_duplicate() {
        let s = store();
        let plain = s.insert(item("plain", T0)).unwrap();
        let other = s.insert(item("other", T0 + 60_000)).unwrap();

        let rows = s
            .versions(&[
                plain.id.clone(),
                plain.id.clone(),
                other.id.clone(),
                "never-existed".to_string(),
            ])
            .unwrap();
        assert_eq!(rows.len(), 2);
        let row_by_id: HashMap<&str, &StoredItem> =
            rows.iter().map(|row| (row.id.as_str(), row)).collect();
        assert_eq!(row_by_id[plain.id.as_str()].content_ciphertext, b"ct:plain");
        assert_eq!(row_by_id[other.id.as_str()].content_ciphertext, b"ct:other");
        assert!(s.versions(&[]).unwrap().is_empty());
    }

    /// `version` includes tombstones because the merge has to compare against
    /// them.
    #[test]
    fn version_returns_tombstones() {
        let s = store();
        let gone = s.insert(item("gone", T0 + 60_000)).unwrap();
        s.delete(&gone.id).unwrap();

        let tombstone = s.version(&gone.id).unwrap().unwrap();
        assert!(tombstone.deleted);
        assert!(tombstone.content_ciphertext.is_empty());
        assert!(s.version("never-existed").unwrap().is_none());
    }

    #[test]
    fn an_item_with_no_recorded_origin_reads_as_this_device() {
        let s = store();
        let stored = s.insert(item("mine", T0)).unwrap();
        assert_eq!(stored.origin_device_id, "");
        assert_eq!(
            origin_or(&stored.origin_device_id, "device-here"),
            "device-here"
        );
        assert_eq!(origin_or("device-b", "device-here"), "device-b");
    }

    #[test]
    fn an_upsert_stores_an_unknown_item_with_its_remote_identity() {
        let s = store();
        assert!(s
            .upsert(&incoming("from-peer", "hash-remote", 5_000))
            .unwrap());

        let stored = s.get("from-peer").unwrap().expect("stored");
        assert_eq!(stored.created_at, 5_000);
        assert_eq!(stored.content_hash, "hash-remote");
        assert_eq!(stored.origin_device_id, "device-a");
        assert!(!s.search("remote", 10).unwrap().is_empty());
    }

    #[test]
    fn an_upsert_of_a_tombstone_wipes_the_row_and_unindexes_it() {
        let s = store();
        let doomed = s.insert(item("doomed", T0)).unwrap();
        s.set_pinned(&doomed.id, true).unwrap();

        s.upsert(&IncomingItem {
            content_ciphertext: None,
            nonce: None,
            deleted: true,
            search_text: None,
            ..incoming(&doomed.id, &doomed.content_hash, T0 + 1)
        })
        .unwrap();

        assert!(s.get(&doomed.id).unwrap().is_none(), "still live");
        assert!(s.search("doomed", 10).unwrap().is_empty());
        let row = s.version(&doomed.id).unwrap().unwrap();
        assert!(row.deleted);
        assert!(!row.pinned, "a tombstone has nothing to be pinned to");
    }

    #[test]
    fn an_upsert_counts_tombstoning_and_resurrection() {
        let s = store();
        let row = s.insert(item("contested", T0)).unwrap();

        let tombstone = IncomingItem {
            content_ciphertext: None,
            nonce: None,
            deleted: true,
            search_text: None,
            ..incoming(&row.id, &row.content_hash, T0 + 1)
        };
        s.upsert(&tombstone).unwrap();
        assert_eq!(s.count().unwrap(), 0);
        s.upsert(&tombstone).unwrap();
        assert_eq!(s.count().unwrap(), 0, "reapplying must not decrement twice");

        s.upsert(&incoming(&row.id, "newer-hash", T0 + 900_000))
            .unwrap();
        assert_eq!(s.count().unwrap(), 1);
    }

    #[test]
    fn an_incoming_version_replaces_pin_state() {
        let s = store();
        let kept = s.insert(item("kept", T0)).unwrap();
        s.set_pinned(&kept.id, true).unwrap();

        s.upsert(&incoming(&kept.id, "hash-newer", T0 + 900_000))
            .unwrap();
        let row = s.get(&kept.id).unwrap().unwrap();
        assert!(!row.pinned);
        assert_eq!(row.pin_order, None);
    }

    #[test]
    fn tombstones_clear_pin_metadata_even_if_the_caller_supplies_it() {
        let s = store();
        let doomed = s.insert(item("doomed", T0)).unwrap();
        s.upsert(&IncomingItem {
            deleted: true,
            pinned: true,
            pin_order: Some(99.0),
            pin_updated_at: T0 + 1,
            ..incoming(&doomed.id, "gone", T0 + 1)
        })
        .unwrap();
        let row = s.version(&doomed.id).unwrap().unwrap();
        assert!(row.deleted);
        assert!(!row.pinned);
        assert_eq!(row.pin_order, None);
        assert_eq!(row.pin_updated_at, 0);
    }

    #[test]
    fn a_collision_with_the_dedup_index_is_refused_not_an_error() {
        let s = store();
        let mine = s.insert(item("mine", T0)).unwrap();

        // Same content hash and type, same bucket, different id: the dedup
        // index owns that pair.
        let applied = s
            .upsert(&IncomingItem {
                origin_device_id: "",
                search_text: Some("leaking remote text"),
                ..incoming("theirs", &mine.content_hash, T0 + 500)
            })
            .unwrap();
        assert!(!applied, "the collision must be reported, not stored");
        assert!(s.get("theirs").unwrap().is_none());
        assert!(s.get(&mine.id).unwrap().is_some(), "no local data lost");
        assert!(s.search("leaking", 10).unwrap().is_empty());
        assert_eq!(fts_row_count(&s, "theirs"), 0);
        assert_eq!(fts_row_count(&s, &mine.id), 1);
    }

    #[test]
    fn versions_since_is_inclusive_and_oldest_first() {
        let s = store();
        let a = s.insert(item("a", T0)).unwrap();
        let b = s.insert(item("b", T0 + 60_000)).unwrap();
        let c = s.insert(item("c", T0 + 120_000)).unwrap();

        let rows = s.versions_since(T0, 100).unwrap();
        let ids: Vec<&str> = rows.iter().map(|r| r.id.as_str()).collect();
        assert_eq!(ids, [a.id.as_str(), b.id.as_str(), c.id.as_str()]);
        assert_eq!(s.versions_since(T0 + 60_000, 100).unwrap().len(), 2);
        assert_eq!(s.oldest_version_ms().unwrap(), Some(T0));
    }

    #[test]
    fn versions_after_drains_a_same_millisecond_boundary_by_id() {
        let s = store();
        let a = s.insert(item("a", T0)).unwrap();
        let b = s.insert(item("b", T0)).unwrap();
        let c = s.insert(item("c", T0)).unwrap();
        let mut ids = [a.id, b.id, c.id];
        ids.sort();

        let first = s.versions_after(T0, None, 2).unwrap();
        assert_eq!(first.len(), 2);
        let second = s.versions_after(T0, Some(&first[1].id), 2).unwrap();
        assert_eq!(
            second.iter().map(|row| &row.id).collect::<Vec<_>>(),
            [&ids[2]]
        );
    }

    #[test]
    fn version_headers_keep_the_order_and_keys_without_the_payload() {
        let s = store();
        for (id, at) in [("a", T0 + 1), ("b", T0), ("c", T0)] {
            s.insert(item(id, at)).unwrap();
        }
        let full = s.versions_after(T0, None, 10).unwrap();
        let headers = s.version_headers_after(T0, None, 10).unwrap();
        let key = |row: &StoredItem| (row.id.clone(), row.created_at, row.content_type.clone());
        assert_eq!(
            headers.iter().map(key).collect::<Vec<_>>(),
            full.iter().map(key).collect::<Vec<_>>()
        );
        assert!(full.iter().all(|row| !row.content_ciphertext.is_empty()));
        assert!(headers.iter().all(|row| row.content_ciphertext.is_empty()));
        let ids: Vec<String> = full.iter().map(|row| row.id.clone()).collect();
        assert_eq!(
            s.version_headers(&ids)
                .unwrap()
                .iter()
                .map(key)
                .collect::<Vec<_>>(),
            s.versions(&ids)
                .unwrap()
                .iter()
                .map(key)
                .collect::<Vec<_>>()
        );
        let sizes = s.stored_sizes(&ids).unwrap();
        assert!(full
            .iter()
            .all(|row| sizes[&row.id] >= row.content_ciphertext.len() as u64));
    }

    #[test]
    fn an_empty_history_has_no_oldest_version() {
        assert_eq!(store().oldest_version_ms().unwrap(), None);
    }

    /// F-STOR-2. Without an index the sync read scans `clipboard_items` — whose
    /// rows are dominated by the ciphertext this projection discards — and then
    /// materialises a temp B-tree over every qualifying row. Measured 9.06 ms →
    /// 0.86 ms at 5 000 rows.
    ///
    /// The projection and sort order have to match `idx_items_syncable`, or
    /// SQLite silently declines the index (`CopyPaste-crh3.3`).
    #[test]
    fn the_sync_read_is_served_by_its_covering_index_without_a_sort() {
        let s = store();
        s.insert(item("something", T0)).unwrap();
        let plan = plan_of(
            &s,
            concat!(
                "SELECT ",
                version_columns!(),
                " FROM clipboard_items \
                  ORDER BY created_at DESC, id DESC LIMIT ?1"
            ),
        );
        assert!(
            plan.iter().any(|d| d.contains("idx_items_syncable")),
            "the sync read must use its index, got {plan:?}"
        );
        assert!(
            !plan.iter().any(|d| d.contains("TEMP B-TREE")),
            "the index must supply the order, got {plan:?}"
        );
    }

    #[test]
    fn the_sync_cursor_seeks_rather_than_scanning() {
        let s = store();
        s.insert(item("something", T0)).unwrap();
        let plan = plan_of(
            &s,
            concat!(
                "SELECT ",
                version_columns!(),
                " FROM clipboard_items \
                   WHERE MAX(created_at, pin_updated_at) > ?1 \
                          OR (MAX(created_at, pin_updated_at) = ?1 \
                              AND (?2 IS NULL OR id > ?2)) \
                   ORDER BY MAX(created_at, pin_updated_at) ASC, id ASC LIMIT ?3"
            ),
        );
        assert!(
            plan.iter().any(|d| d.contains("idx_items_sync_cursor")),
            "the cursor must use its index, got {plan:?}"
        );
        assert!(
            !plan.iter().any(|d| d.contains("TEMP B-TREE")),
            "the index must supply the order, got {plan:?}"
        );
    }

    /// Manifest 05 §3.6. A pin does **not** restamp `created_at` — that is the
    /// entire reason `pin_updated_at` is a separate column — so a cursor over
    /// `created_at` alone would advertise the pin change to nobody, for ever.
    #[test]
    fn the_cursor_carries_a_pin_change_on_an_item_older_than_itself() {
        let s = store();
        let old = s.insert(item("pinned later", T0)).unwrap();
        s.insert(item("newer", T0 + 600_000)).unwrap();

        // Everything up to here is behind the reader.
        let cursor = T0 + 600_000;
        assert!(s.summaries_since(cursor + 1, None, 100).unwrap().is_empty());

        s.apply_pin_state(&old.id, true, Some(1.0), cursor + 5_000)
            .unwrap();
        let moved = s.summaries_since(cursor + 1, None, 100).unwrap();
        assert_eq!(
            moved.iter().map(|v| v.id.as_str()).collect::<Vec<_>>(),
            [old.id.as_str()],
            "a pin on an old item must cross the cursor"
        );
        assert!(moved[0].pinned);
        assert_eq!(moved[0].created_at, T0, "the content version must not move");
    }

    #[test]
    fn the_cursor_is_inclusive_ordered_and_drains_a_shared_boundary_by_id() {
        let s = store();
        let a = s.insert(item("a", T0)).unwrap();
        let b = s.insert(item("b", T0)).unwrap();
        let c = s.insert(item("c", T0 + 60_000)).unwrap();
        let mut first_two = [a.id.clone(), b.id.clone()];
        first_two.sort();

        let all = s.summaries_since(T0, None, 100).unwrap();
        assert_eq!(all.len(), 3, "the bound is inclusive");
        assert_eq!(all[2].id, c.id, "oldest change first");

        let page = s.summaries_since(T0, None, 1).unwrap();
        assert_eq!(page[0].id, first_two[0]);
        let rest = s.summaries_since(T0, Some(&page[0].id), 1).unwrap();
        assert_eq!(rest[0].id, first_two[1], "the boundary must drain by id");
    }

    /// `version_summary` is `version` without the ciphertext, for the merge.
    #[test]
    fn a_version_summary_carries_merge_metadata_and_no_payload() {
        let s = store();
        let gone = s.insert(item("gone", T0 + 60_000)).unwrap();
        s.delete(&gone.id).unwrap();

        let tombstone = s.version_summary(&gone.id).unwrap().unwrap();
        assert!(tombstone.deleted);

        // Same answer as the full read, minus the payload.
        let full = s.version(&gone.id).unwrap().unwrap();
        assert_eq!(tombstone.content_hash, full.content_hash);
        assert_eq!(tombstone.origin_device_id, full.origin_device_id);
        assert_eq!(tombstone.pin_updated_at, full.pin_updated_at);

        assert!(s.version_summary("never-existed").unwrap().is_none());
    }

    /// One write transaction for the page, and a per-row savepoint inside it.
    ///
    /// The savepoint is what makes the two properties hold together: a version
    /// the dedup index refuses is reported `false` and leaves nothing behind,
    /// and it does not take the rest of the page down with it. Rolling the
    /// whole page back around one such row would let a single collision
    /// discard every other merge in a 500-row cloud page.
    #[test]
    fn a_refused_row_in_a_page_leaves_the_rest_of_the_page_stored() {
        let s = store();
        // `idx_items_dedup` includes (content_hash, content_type, minute,
        // origin): a second id carrying the same representation from the same
        // origin in the same bucket is the refusal being exercised.
        assert!(s.upsert(&incoming("original", "shared-hash", T0)).unwrap());

        let written = s
            .upsert_all(&[
                incoming("first", "hash-a", T0),
                incoming("collides", "shared-hash", T0),
                incoming("last", "hash-b", T0),
            ])
            .expect("a refused row must not fail the page");

        assert_eq!(written, vec![true, false, true]);
        assert!(s.get("first").unwrap().is_some());
        assert!(s.get("last").unwrap().is_some());
        assert!(
            s.get("collides").unwrap().is_none(),
            "a refused row was stored anyway"
        );
        // The refused row's `fts` delete is rolled back with it, so the row it
        // collided with keeps its index entry.
        assert_eq!(fts_row_count(&s, "original"), 1);
    }

    #[test]
    fn a_page_answers_positionally_and_an_empty_page_writes_nothing() {
        let s = store();
        assert_eq!(s.upsert_all(&[]).unwrap(), Vec::<bool>::new());

        let written = s
            .upsert_all(&[incoming("a", "hash-a", T0), incoming("b", "hash-b", T0 + 1)])
            .unwrap();
        assert_eq!(written, vec![true, true]);
        assert_eq!(s.count().unwrap(), 2);
        assert_eq!(fts_row_count(&s, "a"), 1);
        assert_eq!(fts_row_count(&s, "b"), 1);
    }

    /// The read half. A page-sized merge used to ask for every local version
    /// one id at a time, taking one pooled connection each on a pool four deep.
    #[test]
    fn local_versions_for_a_page_are_read_in_one_go_and_ignore_duplicates() {
        let s = store();
        s.upsert(&incoming("a", "hash-a", T0)).unwrap();
        s.upsert(&incoming("b", "hash-b", T0 + 1)).unwrap();

        let found = s.version_summaries(&["a", "b", "a", "missing"]).unwrap();
        assert_eq!(found.len(), 2);
        assert_eq!(found["a"].content_hash, "hash-a");
        assert_eq!(found["b"].created_at, T0 + 1);
        assert!(!found.contains_key("missing"));
        assert!(s.version_summaries(&[]).unwrap().is_empty());
    }

    /// The page read must answer exactly as the one-at-a-time read does, for
    /// every row it is given — including tombstones the merge has to compare
    /// against.
    #[test]
    fn a_page_read_agrees_with_reading_the_same_rows_one_at_a_time() {
        let s = store();
        s.upsert(&incoming("live", "hash-a", T0)).unwrap();
        s.upsert(&IncomingItem {
            deleted: true,
            ..incoming("gone", "hash-b", T0)
        })
        .unwrap();

        let ids = ["live", "gone"];
        let page = s.version_summaries(&ids).unwrap();
        for id in ids {
            assert_eq!(
                page.get(id),
                s.version_summary(id).unwrap().as_ref(),
                "the page read disagreed about {id}"
            );
        }
    }
}
