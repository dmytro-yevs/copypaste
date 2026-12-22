//! A clip's extra representations, sealed per content type beside its row.
//!
//! Their ciphertext counts toward the row's `content_bytes`, so the byte quota
//! sees a rich copy at its real size. The release triggers of migration 016
//! drop them whenever the clip's content changes or the clip goes away.

use std::collections::HashMap;

use rusqlite::{params, Connection, OptionalExtension};

use super::model::StoreError;
use super::store::Store;

/// One extra, sealed for the clip it belongs to.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SealedRepresentation {
    pub content_type: String,
    pub ciphertext: Vec<u8>,
}

pub(super) fn sealed_len(sealed: &[SealedRepresentation]) -> i64 {
    sealed.iter().map(|rep| rep.ciphertext.len() as i64).sum()
}

/// Put `sealed` in place of whatever extras `item_id` had and keep its byte
/// count in step.
pub(super) fn replace_in_tx(
    tx: &Connection,
    item_id: &str,
    sealed: &[SealedRepresentation],
) -> Result<(), StoreError> {
    let removed: i64 = tx.query_row(
        "SELECT COALESCE(SUM(LENGTH(ciphertext)), 0) FROM clip_representations WHERE item_id = ?1",
        [item_id],
        |row| row.get(0),
    )?;
    replace_rows_in_tx(tx, item_id, sealed)?;
    let delta = sealed_len(sealed) - removed;
    if delta != 0 {
        tx.execute(
            "UPDATE clipboard_items SET content_bytes = MAX(content_bytes + ?2, 0) WHERE id = ?1",
            params![item_id, delta],
        )?;
    }
    Ok(())
}

/// Replace the extras of a row whose `content_bytes` already counts `sealed`.
pub(super) fn replace_rows_in_tx(
    tx: &Connection,
    item_id: &str,
    sealed: &[SealedRepresentation],
) -> Result<(), StoreError> {
    tx.execute(
        "DELETE FROM clip_representations WHERE item_id = ?1",
        [item_id],
    )?;
    insert_in_tx(tx, item_id, sealed)
}

/// Insert extras for a row whose `content_bytes` already counts them.
pub(super) fn insert_in_tx(
    tx: &Connection,
    item_id: &str,
    sealed: &[SealedRepresentation],
) -> Result<(), StoreError> {
    let mut insert = tx.prepare_cached(
        "INSERT INTO clip_representations (item_id, content_type, ciphertext) VALUES (?1, ?2, ?3)",
    )?;
    for rep in sealed {
        insert.execute(params![item_id, rep.content_type, rep.ciphertext])?;
    }
    Ok(())
}

impl Store {
    /// Put `sealed` in place of the extras of `item_id` while its live row is
    /// still the version stamped `created_at` by `origin_device_id` (the
    /// column as stored) holding `content_hash`. `false` changes nothing.
    pub(crate) fn replace_version_representations(
        &self,
        item_id: &str,
        created_at: i64,
        origin_device_id: &str,
        content_hash: &str,
        sealed: &[SealedRepresentation],
    ) -> Result<bool, StoreError> {
        let mut conn = self.conn()?;
        let tx = super::connection::write_tx(&mut conn)?;
        let current = tx
            .query_row(
                "SELECT 1 FROM clipboard_items WHERE id = ?1 AND deleted = 0 \
                 AND created_at = ?2 AND origin_device_id = ?3 AND content_hash = ?4",
                params![item_id, created_at, origin_device_id, content_hash],
                |_| Ok(()),
            )
            .optional()?
            .is_some();
        if !current {
            return Ok(false);
        }
        replace_in_tx(&tx, item_id, sealed)?;
        tx.commit()?;
        Ok(true)
    }

    /// The sealed extras of one clip.
    pub fn representations(&self, item_id: &str) -> Result<Vec<SealedRepresentation>, StoreError> {
        let conn = self.conn()?;
        let mut statement = conn.prepare_cached(
            "SELECT content_type, ciphertext FROM clip_representations WHERE item_id = ?1",
        )?;
        let rows = statement
            .query_map([item_id], |row| {
                Ok(SealedRepresentation {
                    content_type: row.get(0)?,
                    ciphertext: row.get(1)?,
                })
            })?
            .collect::<rusqlite::Result<Vec<_>>>()?;
        Ok(rows)
    }

    /// One sealed extra of a clip, without reading its others.
    pub fn representation(
        &self,
        item_id: &str,
        content_type: &str,
    ) -> Result<Option<SealedRepresentation>, StoreError> {
        let conn = self.conn()?;
        let mut statement = conn.prepare_cached(
            "SELECT ciphertext FROM clip_representations WHERE item_id = ?1 AND content_type = ?2",
        )?;
        let ciphertext: Option<Vec<u8>> = statement
            .query_row([item_id, content_type], |row| row.get(0))
            .optional()?;
        Ok(ciphertext.map(|ciphertext| SealedRepresentation {
            content_type: content_type.to_owned(),
            ciphertext,
        }))
    }

    /// The extra content types of each clip among `ids`, without any payload.
    /// Clips without extras are absent.
    pub fn representation_types(
        &self,
        ids: &[&str],
    ) -> Result<HashMap<String, Vec<String>>, StoreError> {
        let mut types: HashMap<String, Vec<String>> = HashMap::new();
        if ids.is_empty() {
            return Ok(types);
        }
        let conn = self.conn()?;
        for chunk in ids.chunks(500) {
            let placeholders = vec!["?"; chunk.len()].join(",");
            let mut statement = conn.prepare(&format!(
                "SELECT item_id, content_type FROM clip_representations \
                 WHERE item_id IN ({placeholders})"
            ))?;
            let rows = statement.query_map(rusqlite::params_from_iter(chunk), |row| {
                Ok((row.get::<_, String>(0)?, row.get::<_, String>(1)?))
            })?;
            for row in rows {
                let (id, content_type) = row?;
                types.entry(id).or_default().push(content_type);
            }
        }
        for list in types.values_mut() {
            list.sort_by_key(|content_type| crate::representations::rank(content_type));
        }
        Ok(types)
    }
}

#[cfg(test)]
mod tests {
    use super::super::test_support::{item, store, T0};
    use super::*;
    use crate::ingest::{DuplicatePayload, PinnedDuplicate};

    fn sealed(content_type: &str, len: usize) -> SealedRepresentation {
        SealedRepresentation {
            content_type: content_type.into(),
            ciphertext: vec![9; len],
        }
    }

    fn stored_bytes(s: &Store, id: &str) -> i64 {
        s.conn()
            .unwrap()
            .query_row(
                "SELECT content_bytes FROM clipboard_items WHERE id = ?1",
                [id],
                |row| row.get(0),
            )
            .unwrap()
    }

    fn capture(s: &Store, text: &str, at: i64, extras: Vec<SealedRepresentation>) -> String {
        let seal = move |_: &str| Ok::<_, StoreError>(extras.clone());
        s.insert_or_bump_late_sealed(
            item(text, at),
            Some(text),
            || Ok((vec![1; 24], vec![2; 40])),
            None,
            Some(&seal),
            DuplicatePayload::Omit,
            PinnedDuplicate::Skip,
        )
        .unwrap()
        .0
        .into_item()
        .id
    }

    #[test]
    fn a_capture_counts_its_extras_and_a_recopy_replaces_them() {
        let s = store();
        let id = capture(&s, "same", T0, vec![sealed("text/html", 100)]);
        assert_eq!(stored_bytes(&s, &id), 40 + 100);
        assert_eq!(s.representations(&id).unwrap(), [sealed("text/html", 100)]);

        let again = capture(&s, "same", T0 + 1, vec![sealed("image/png", 7)]);
        assert_eq!(again, id, "a recopy promotes the same clip");
        assert_eq!(s.representations(&id).unwrap(), [sealed("image/png", 7)]);
        assert_eq!(stored_bytes(&s, &id), 40 + 7);
        assert_eq!(
            s.representation_types(&[id.as_str(), "absent"]).unwrap(),
            HashMap::from([(id.clone(), vec!["image/png".to_owned()])])
        );
    }

    #[test]
    fn a_content_change_or_a_delete_releases_the_extras() {
        let s = store();
        let edited = capture(&s, "edited", T0, vec![sealed("text/html", 5)]);
        s.conn()
            .unwrap()
            .execute(
                "UPDATE clipboard_items SET content_ciphertext = X'00' WHERE id = ?1",
                [&edited],
            )
            .unwrap();
        assert!(s.representations(&edited).unwrap().is_empty());

        let deleted = capture(&s, "deleted", T0, vec![sealed("text/rtf", 5)]);
        assert!(s.delete(&deleted).unwrap());
        assert!(s.representations(&deleted).unwrap().is_empty());
    }
}
