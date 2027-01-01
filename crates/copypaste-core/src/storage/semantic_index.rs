//! Encrypted, incremental module embeddings and bounded fragment reads.

use super::resource_revisions::ResourceRevisions;
use super::{connection::write_tx, Store, StoreError};
use rusqlite::{params, OptionalExtension};
use std::collections::{BTreeMap, VecDeque};
use std::sync::{Arc, PoisonError};

const FRAGMENT_BYTES: usize = 4096;

pub struct SemanticWork {
    pub item_id: String,
    pub content_hash: String,
    pub text: String,
    pub offset: usize,
    pub next_offset: usize,
    pub complete: bool,
}

/// What the indexer does next for one scope.
pub enum SemanticNext {
    /// A fragment to embed.
    Work(SemanticWork),
    /// The clip's stored text cannot be read as a fragment.
    Unreadable {
        item_id: String,
        content_hash: String,
    },
    /// Unfinished clips remain and every one of them was skipped.
    Deferred,
    /// Every text clip is indexed.
    Done,
}

/// The model identity binds continuation cursors. Scores come from live,
/// content-hash-bound records and may be reused only at the same database revision.
pub struct SemanticMatches {
    pub scope: String,
    pub scores: Arc<[(String, f64)]>,
}

const CACHE_ENTRIES: usize = 4;
const CACHE_BYTES: usize = 4 * 1024 * 1024;

#[derive(PartialEq, Eq)]
struct SemanticKey {
    generation: String,
    semantic: i64,
    scope: String,
    query: Vec<u32>,
    minimum: u32,
}
impl SemanticKey {
    fn new(rev: &ResourceRevisions, scope: &str, query: &[f32], minimum: f32) -> Self {
        Self {
            generation: rev.generation.clone(),
            semantic: rev.semantic,
            scope: scope.into(),
            query: query.iter().map(|v| v.to_bits()).collect(),
            minimum: minimum.to_bits(),
        }
    }
}
struct CacheEntry {
    key: SemanticKey,
    scores: Arc<[(String, f64)]>,
    bytes: usize,
}
#[derive(Default)]
pub(super) struct SemanticCache {
    entries: VecDeque<CacheEntry>,
    bytes: usize,
}
impl SemanticCache {
    fn get(&mut self, key: &SemanticKey) -> Option<Arc<[(String, f64)]>> {
        self.entries.retain(|entry| {
            entry.key.generation == key.generation && entry.key.semantic == key.semantic
        });
        self.bytes = self.entries.iter().map(|entry| entry.bytes).sum();
        let index = self.entries.iter().position(|entry| &entry.key == key)?;
        let entry = self.entries.remove(index)?;
        let scores = Arc::clone(&entry.scores);
        self.entries.push_back(entry);
        Some(scores)
    }
    fn insert(&mut self, key: SemanticKey, scores: Arc<[(String, f64)]>) {
        let bytes = key.generation.capacity()
            + key.scope.capacity()
            + key.query.capacity() * 4
            + std::mem::size_of::<CacheEntry>()
            + scores
                .iter()
                .map(|(id, _)| id.capacity() + std::mem::size_of::<(String, f64)>())
                .sum::<usize>();
        if bytes > CACHE_BYTES {
            return;
        }
        if let Some(index) = self.entries.iter().position(|entry| entry.key == key) {
            if let Some(old) = self.entries.remove(index) {
                self.bytes -= old.bytes;
            }
        }
        while self.entries.len() >= CACHE_ENTRIES || self.bytes + bytes > CACHE_BYTES {
            if let Some(entry) = self.entries.pop_front() {
                self.bytes -= entry.bytes;
            } else {
                break;
            }
        }
        self.bytes += bytes;
        self.entries.push_back(CacheEntry { key, scores, bytes });
    }
}

impl Store {
    /// The newest unfinished fragment, or `None` when every clip is indexed.
    pub fn semantic_work(&self, scope: &str) -> Result<Option<SemanticWork>, StoreError> {
        match self.next_semantic_work(scope, &[], &[])? {
            SemanticNext::Work(work) => Ok(Some(work)),
            SemanticNext::Unreadable { .. } => Err(StoreError::InvalidHistoryQuery),
            SemanticNext::Deferred | SemanticNext::Done => Ok(None),
        }
    }

    /// Chooses the newest unfinished clip and reads one fragment of it. Clips
    /// are named as `(item_id, content_hash)`: those in `last` are offered in
    /// that order once nothing else is left, those in `skip` not at all.
    ///
    /// The choice reads no clip text: text is fetched for the chosen clip only,
    /// so a pass over an indexed history never decrypts the full-text table.
    pub fn next_semantic_work(
        &self,
        scope: &str,
        last: &[(String, String)],
        skip: &[(String, String)],
    ) -> Result<SemanticNext, StoreError> {
        let mut conn = self.conn()?;
        // One snapshot: a clip finished or deleted between the two reads would
        // look unreadable.
        let tx = conn.transaction()?;
        let candidates = tx
            .prepare(
                "SELECT ci.id, ci.content_hash FROM clipboard_items ci \
                 LEFT JOIN module_search_documents d ON d.item_id = ci.id AND d.scope = ?1 \
                 WHERE ci.deleted = 0 AND ci.fts_rowid IS NOT NULL \
                 AND (ci.content_type = 'text' OR ci.content_type LIKE 'text/%') \
                 AND (d.item_id IS NULL OR d.content_hash != ci.content_hash OR d.complete = 0) \
                 ORDER BY ci.created_at DESC, ci.id DESC LIMIT ?2",
            )?
            .query_map(
                params![scope, (last.len() + skip.len()) as i64 + 1],
                |row| Ok((row.get::<_, String>(0)?, row.get::<_, String>(1)?)),
            )?
            .collect::<Result<Vec<_>, _>>()?;
        if candidates.is_empty() {
            return Ok(SemanticNext::Done);
        }
        let Some((item_id, content_hash)) = candidates
            .iter()
            .find(|clip| !skip.contains(clip) && !last.contains(clip))
            .or_else(|| last.iter().find(|clip| candidates.contains(clip)))
            .cloned()
        else {
            return Ok(SemanticNext::Deferred);
        };
        match Self::semantic_fragment(&tx, scope, &item_id) {
            // Nothing can be embedded from an empty clip.
            Ok(Some(work)) if !work.text.is_empty() => Ok(SemanticNext::Work(work)),
            Ok(_) | Err(StoreError::InvalidHistoryQuery) => Ok(SemanticNext::Unreadable {
                item_id,
                content_hash,
            }),
            Err(error) => Err(error),
        }
    }

    fn semantic_fragment(
        conn: &rusqlite::Connection,
        scope: &str,
        item_id: &str,
    ) -> Result<Option<SemanticWork>, StoreError> {
        let row = conn.query_row(
            "SELECT ci.id, ci.content_hash, CASE WHEN d.content_hash = ci.content_hash THEN d.next_offset ELSE 0 END, \
             length(CAST(fts.content_text AS BLOB)), \
             substr(CAST(fts.content_text AS BLOB), \
               CASE WHEN d.content_hash = ci.content_hash THEN d.next_offset + 1 ELSE 1 END, ?2) \
             FROM clipboard_items ci JOIN clipboard_fts fts ON fts.rowid = ci.fts_rowid \
             LEFT JOIN module_search_documents d ON d.item_id = ci.id AND d.scope = ?1 \
             WHERE ci.id = ?3 AND ci.deleted = 0",
            params![scope, FRAGMENT_BYTES as i64, item_id],
            |row| Ok((row.get::<_, String>(0)?, row.get::<_, String>(1)?, row.get::<_, usize>(2)?, row.get::<_, usize>(3)?, row.get::<_, Vec<u8>>(4)?)),
        ).optional()?;
        let Some((item_id, content_hash, offset, total, mut bytes)) = row else {
            return Ok(None);
        };
        if let Err(error) = std::str::from_utf8(&bytes) {
            if error.error_len().is_some() {
                return Err(StoreError::InvalidHistoryQuery);
            }
            bytes.truncate(error.valid_up_to());
        }
        let text = String::from_utf8(bytes).map_err(|_| StoreError::InvalidHistoryQuery)?;
        let complete = offset + text.len() >= total;
        let mut advance = text.len();
        // Overlap adjoining fragments so context across their boundary survives.
        if !complete && advance > 256 {
            advance -= 256;
            while !text.is_char_boundary(advance) {
                advance -= 1;
            }
        }
        if !complete && advance == 0 {
            return Err(StoreError::InvalidHistoryQuery);
        }
        Ok(Some(SemanticWork {
            item_id,
            content_hash,
            text,
            offset,
            next_offset: offset + advance,
            complete,
        }))
    }

    /// A late worker may never index a deleted or changed clip. The caller also
    /// holds the module lifecycle lease through this publication.
    pub fn save_semantic_work(
        &self,
        module_id: &str,
        scope: &str,
        work: &SemanticWork,
        vectors: &[Vec<f32>],
    ) -> Result<bool, StoreError> {
        if vectors.is_empty()
            || vectors.len() > 128
            || vectors.iter().any(|vector| {
                vector.is_empty()
                    || vector.len() > 4096
                    || vector.iter().any(|value| !value.is_finite())
            })
        {
            return Err(StoreError::InvalidHistoryQuery);
        }
        let mut conn = self.conn()?;
        let tx = write_tx(&mut conn)?;
        let live: bool = tx.query_row("SELECT EXISTS(SELECT 1 FROM clipboard_items WHERE id = ?1 AND content_hash = ?2 AND deleted = 0 AND fts_rowid IS NOT NULL)", params![work.item_id, work.content_hash], |row| row.get(0))?;
        if !live {
            return Ok(false);
        }
        tx.execute("DELETE FROM module_search_documents WHERE scope = ?1 AND item_id = ?2 AND content_hash != ?3", params![scope, work.item_id, work.content_hash])?;
        tx.execute("INSERT OR IGNORE INTO module_search_documents(scope, module_id, item_id, content_hash) VALUES (?1, ?2, ?3, ?4)", params![scope, module_id, work.item_id, work.content_hash])?;
        let offset: usize = tx.query_row(
            "SELECT next_offset FROM module_search_documents WHERE scope = ?1 AND item_id = ?2",
            params![scope, work.item_id],
            |row| row.get(0),
        )?;
        if offset != work.offset {
            return Ok(false);
        }
        let next_chunk: i64 = tx.query_row("SELECT COALESCE(MAX(chunk) + 1, 0) FROM module_search_vectors WHERE scope = ?1 AND item_id = ?2", params![scope, work.item_id], |row| row.get(0))?;
        for (index, vector) in vectors.iter().enumerate() {
            let bytes: Vec<_> = vector
                .iter()
                .flat_map(|value| value.to_le_bytes())
                .collect();
            tx.execute("INSERT INTO module_search_vectors(scope, item_id, chunk, vector) VALUES (?1, ?2, ?3, ?4)", params![scope, work.item_id, next_chunk + index as i64, bytes])?;
        }
        tx.execute("UPDATE module_search_documents SET next_offset = ?3, complete = ?4 WHERE scope = ?1 AND item_id = ?2", params![scope, work.item_id, work.next_offset as i64, work.complete])?;
        tx.commit()?;
        Ok(true)
    }

    pub fn semantic_matches(
        &self,
        scope: &str,
        query: &[f32],
        minimum: f32,
    ) -> Result<SemanticMatches, StoreError> {
        if query.is_empty()
            || query.len() > 4096
            || query.iter().any(|value| !value.is_finite())
            || !minimum.is_finite()
            || !(0.0..=1.0).contains(&minimum)
        {
            return Err(StoreError::InvalidHistoryQuery);
        }
        let conn = self.conn()?;
        let before = super::resource_revisions::read(&conn)?;
        let key = SemanticKey::new(&before, scope, query, minimum);
        if let Some(scores) = self
            .semantic_cache
            .lock()
            .unwrap_or_else(PoisonError::into_inner)
            .get(&key)
        {
            return Ok(SemanticMatches {
                scope: scope.into(),
                scores,
            });
        }
        let mut stmt = conn.prepare(
            "SELECT v.item_id, v.vector FROM module_search_vectors v \
            JOIN module_search_documents d ON d.scope = v.scope AND d.item_id = v.item_id \
            JOIN clipboard_items ci ON ci.id = d.item_id \
            WHERE v.scope = ?1 AND ci.deleted = 0 AND ci.fts_rowid IS NOT NULL AND ci.content_hash = d.content_hash \
            AND (ci.content_type = 'text' OR ci.content_type LIKE 'text/%')",
        )?;
        let mut rows = stmt.query([scope])?;
        let mut scores = BTreeMap::<String, f64>::new();
        while let Some(row) = rows.next()? {
            // Borrowed from the row: no allocation per stored vector.
            let bytes = row
                .get_ref(1)?
                .as_blob()
                .map_err(|_| StoreError::InvalidHistoryQuery)?;
            if bytes.len() != query.len() * 4 {
                return Err(StoreError::InvalidHistoryQuery);
            }
            let mut score = 0.0;
            for (bytes, value) in bytes.chunks_exact(4).zip(query) {
                let component = f32::from_le_bytes(
                    bytes
                        .try_into()
                        .map_err(|_| StoreError::InvalidHistoryQuery)?,
                );
                if !component.is_finite() {
                    return Err(StoreError::InvalidHistoryQuery);
                }
                score += f64::from(component) * f64::from(*value);
            }
            if score >= f64::from(minimum) {
                let id: String = row.get(0)?;
                let best = scores.entry(id).or_insert(score);
                *best = best.max(score).min(1.0);
            }
        }
        let best = scores.values().copied().fold(f64::from(minimum), f64::max);
        scores.retain(|_, score| *score >= best - 0.10);
        let scores: Arc<[(String, f64)]> = scores.into_iter().collect::<Vec<_>>().into();
        let after = super::resource_revisions::read(&conn)?;
        if before.generation == after.generation && before.semantic == after.semantic {
            self.semantic_cache
                .lock()
                .unwrap_or_else(PoisonError::into_inner)
                .insert(key, Arc::clone(&scores));
        }
        Ok(SemanticMatches {
            scope: scope.into(),
            scores,
        })
    }

    /// Release derived query scores when the semantic service is inactive.
    pub fn clear_semantic_cache(&self) {
        *self
            .semantic_cache
            .lock()
            .unwrap_or_else(PoisonError::into_inner) = SemanticCache::default();
    }

    pub fn clear_semantic_index(&self, module_id: &str) -> Result<(), StoreError> {
        self.conn()?.execute(
            "DELETE FROM module_search_documents WHERE module_id = ?1",
            [module_id],
        )?;
        self.clear_semantic_cache();
        Ok(())
    }

    pub fn prune_semantic_index(&self, module_id: &str, scope: &str) -> Result<(), StoreError> {
        self.conn()?.execute("DELETE FROM module_search_documents WHERE module_id = ?1 AND \
            (scope != ?2 OR NOT EXISTS(SELECT 1 FROM clipboard_items ci WHERE ci.id = item_id AND ci.deleted = 0 AND ci.content_hash = module_search_documents.content_hash))", params![module_id, scope])?;
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::storage::test_support::{item, store, T0};

    #[test]
    fn incremental_unicode_fragments_cover_the_entire_clip_and_bound_memory() {
        let s = store();
        let text = format!("{} endingmarker", "Україна 🏡 ".repeat(1500));
        let row = s.insert(item(&text, T0)).unwrap();
        let mut previous = 0;
        let mut seen_end = false;
        while let Some(work) = s.semantic_work("model-a").unwrap() {
            assert_eq!(work.item_id, row.id);
            assert_eq!(work.offset, previous);
            assert!(work.text.len() <= FRAGMENT_BYTES);
            assert!(text[work.offset..].starts_with(&work.text));
            seen_end |= work.text.contains("endingmarker");
            previous = work.next_offset;
            assert!(s
                .save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
                .unwrap());
        }
        assert!(seen_end);
        let matches = s.semantic_matches("model-a", &[1.0, 0.0], 0.8).unwrap();
        assert_eq!(matches.scores.len(), 1);
        assert_eq!(matches.scores[0].0, row.id);
    }

    #[test]
    fn a_skipped_clip_gives_way_to_older_ones_and_is_named_when_only_it_remains() {
        let s = store();
        let older = s.insert(item("older text", T0)).unwrap();
        let newest = s.insert(item("newest text", T0 + 1)).unwrap();
        let skip = [(newest.id.clone(), newest.content_hash.clone())];
        assert!(matches!(
            s.next_semantic_work("model-a", &skip, &[]).unwrap(),
            SemanticNext::Work(work) if work.item_id == older.id
        ));
        let SemanticNext::Work(work) = s.next_semantic_work("model-a", &[], &skip).unwrap() else {
            panic!("the older clip was not offered");
        };
        assert_eq!(work.item_id, older.id);
        s.save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap();
        assert!(matches!(
            s.next_semantic_work("model-a", &[], &skip).unwrap(),
            SemanticNext::Deferred
        ));
        let SemanticNext::Work(work) = s.next_semantic_work("model-a", &skip, &[]).unwrap() else {
            panic!("the skipped clip was not offered again");
        };
        assert_eq!(work.item_id, newest.id);
        s.save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap();
        assert!(matches!(
            s.next_semantic_work("model-a", &[], &[]).unwrap(),
            SemanticNext::Done
        ));
    }

    #[test]
    fn a_clip_without_readable_text_is_named_instead_of_failing_the_pass() {
        let s = store();
        let older = s.insert(item("older text", T0)).unwrap();
        let broken = s.insert(item("broken", T0 + 1)).unwrap();
        s.conn()
            .unwrap()
            .execute(
                "UPDATE clipboard_fts SET content_text = CAST(x'61ff62' AS TEXT) \
                 WHERE rowid = (SELECT fts_rowid FROM clipboard_items WHERE id = ?1)",
                [&broken.id],
            )
            .unwrap();
        let SemanticNext::Unreadable {
            item_id,
            content_hash,
        } = s.next_semantic_work("model-a", &[], &[]).unwrap()
        else {
            panic!("the unreadable clip was not named");
        };
        assert_eq!(item_id, broken.id);
        let SemanticNext::Work(work) = s
            .next_semantic_work("model-a", &[], &[(item_id, content_hash)])
            .unwrap()
        else {
            panic!("the readable clip was not offered");
        };
        assert_eq!(work.item_id, older.id);
    }

    #[test]
    fn late_work_cannot_index_deleted_or_changed_content() {
        let s = store();
        let row = s.insert(item("rent for October", T0)).unwrap();
        let work = s.semantic_work("model-a").unwrap().unwrap();
        assert!(s
            .save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap());
        s.delete(&row.id).unwrap();
        assert!(s
            .semantic_matches("model-a", &[1.0, 0.0], 0.8)
            .unwrap()
            .scores
            .is_empty());
        assert!(!s
            .save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap());
        s.clear_semantic_index("module-a").unwrap();
        let row = s.insert(item("changed content", T0 + 1)).unwrap();
        let work = s.semantic_work("model-a").unwrap().unwrap();
        s.conn()
            .unwrap()
            .execute(
                "UPDATE clipboard_items SET content_hash = 'different' WHERE id = ?1",
                [&row.id],
            )
            .unwrap();
        assert!(!s
            .save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap());
    }

    #[test]
    fn model_switch_rebuilds_index_and_rejects_invalid_query_vectors() {
        let s = store();
        s.insert(item("apartment lease", T0)).unwrap();
        let work = s.semantic_work("model-a").unwrap().unwrap();
        s.save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap();
        assert!(s.semantic_work("model-a").unwrap().is_none());
        assert!(s.semantic_work("model-b").unwrap().is_some());
        s.prune_semantic_index("module-a", "model-b").unwrap();
        assert!(s
            .semantic_matches("model-a", &[1.0, 0.0], 0.8)
            .unwrap()
            .scores
            .is_empty());
        assert!(s.semantic_matches("model-a", &[f32::NAN], 0.8).is_err());
    }
    #[test]
    fn cache_reuses_scores_and_invalidates_on_other_connection_write() {
        let s = store();
        let row = s.insert(item("semantic cache", T0)).unwrap();
        let work = s.semantic_work("model-a").unwrap().unwrap();
        s.save_semantic_work("module-a", "model-a", &work, &[vec![1.0, 0.0]])
            .unwrap();
        let first = s.semantic_matches("model-a", &[1.0, 0.0], 0.8).unwrap();
        let second = s.semantic_matches("model-a", &[1.0, 0.0], 0.8).unwrap();
        assert!(Arc::ptr_eq(&first.scores, &second.scores));
        let other = s.conn().unwrap();
        other
            .execute(
                "UPDATE clipboard_items SET deleted = 1 WHERE id = ?1",
                [&row.id],
            )
            .unwrap();
        let after = s.semantic_matches("model-a", &[1.0, 0.0], 0.8).unwrap();
        assert!(after.scores.is_empty());
        assert!(!Arc::ptr_eq(&first.scores, &after.scores));
    }

    #[test]
    fn semantic_cache_evicts_by_count_and_bytes() {
        let mut cache = SemanticCache::default();
        let rev = ResourceRevisions {
            generation: "g".into(),
            semantic: 1,
            facets: 1,
            snippets: 0,
            rules: 0,
            queue: 0,
        };
        for n in 0..CACHE_ENTRIES + 1 {
            cache.insert(
                SemanticKey::new(&rev, &n.to_string(), &[1.0], 0.8),
                vec![("id".into(), 1.0)].into(),
            );
        }
        assert_eq!(cache.entries.len(), CACHE_ENTRIES);
        assert!(cache
            .get(&SemanticKey::new(&rev, "0", &[1.0], 0.8))
            .is_none());
        let oversized: Arc<[(String, f64)]> = vec![("x".repeat(CACHE_BYTES), 1.0)].into();
        cache.insert(SemanticKey::new(&rev, "huge", &[1.0], 0.8), oversized);
        assert_eq!(cache.entries.len(), CACHE_ENTRIES);
        assert!(cache.bytes <= CACHE_BYTES);
    }
}
