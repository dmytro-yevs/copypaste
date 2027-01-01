//! A clip's extra representations, sealed per content type beside its row.
//!
//! Their ciphertext counts toward the row's `content_bytes`, so the byte quota
//! sees a rich copy at its real size. The release triggers of migration 016
//! drop them whenever the clip's content changes or the clip goes away. Each is
//! ordered by the stamp of the copy it came from, not by the row's version: a
//! device that never had the forms can publish a newer version without them.

use std::collections::HashMap;

use rusqlite::{params, Connection, OptionalExtension};

use super::model::StoreError;
use super::store::Store;

/// One extra, sealed for the clip it belongs to.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SealedRepresentation {
    pub content_type: String,
    pub ciphertext: Vec<u8>,
    /// See [`crate::Representation::captured_at`].
    pub captured_at: i64,
    /// Of the plaintext. Orders two forms copied in one millisecond, so that
    /// every device keeps the same one. 0 for a form older than this field.
    pub digest: u32,
}

impl SealedRepresentation {
    fn age(&self) -> (i64, u32) {
        (self.captured_at, self.digest)
    }

    /// What it adds to the tag of its set. One without a digest is told by its
    /// type, as in migration 017.
    fn tag(&self) -> i64 {
        match self.digest {
            0 => 1 << crate::representations::rank(&self.content_type).min(3),
            digest => i64::from(digest),
        }
    }
}

/// What is known of the extras of one content.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub(crate) struct SealedForms {
    /// The stamp of the newest copy whose extras are all known; any extra
    /// captured before it is gone. `None` when none is known completely.
    pub captured_at: Option<i64>,
    pub forms: Vec<SealedRepresentation>,
}

impl SealedForms {
    /// Every extra of a copy captured here and stamped `created_at`.
    pub(crate) fn captured(mut forms: Vec<SealedRepresentation>, created_at: i64) -> Self {
        for form in &mut forms {
            form.captured_at = created_at;
        }
        Self {
            captured_at: Some(created_at),
            forms,
        }
    }

    /// No form is newer than the version that carries it, and that stamp is
    /// the one checked against clock skew.
    pub(crate) fn cap_stamps(&mut self, created_at: i64) {
        self.captured_at = self.captured_at.map(|at| at.min(created_at));
        for form in &mut self.forms {
            form.captured_at = form.captured_at.min(created_at);
        }
    }

    /// [`crate::representations::retain_allowed`] for sealed extras.
    pub(crate) fn retain_allowed(&mut self, allows: impl Fn(&str) -> bool) {
        let known = self.forms.len();
        self.forms.retain(|form| allows(&form.content_type));
        if self.forms.len() != known {
            self.captured_at = None;
        }
    }

    /// Whether joining these extras to `stated` changes it.
    pub(crate) fn adds_to(&self, stated: &Self) -> bool {
        join(self, stated).stamps() != stated.view().stamps()
    }

    pub(super) fn view(&self) -> FormsView<'_> {
        FormsView {
            captured_at: self.captured_at,
            forms: self.forms.iter().collect(),
        }
    }
}

/// [`SealedForms`] borrowed from the sets it was joined from.
pub(super) struct FormsView<'a> {
    captured_at: Option<i64>,
    forms: Vec<&'a SealedRepresentation>,
}

impl FormsView<'_> {
    pub(super) fn sealed_len(&self) -> i64 {
        self.forms
            .iter()
            .map(|form| form.ciphertext.len() as i64)
            .sum()
    }

    fn stamps(&self) -> (Option<i64>, Vec<(&str, i64, u32)>) {
        let mut forms: Vec<_> = self
            .forms
            .iter()
            .map(|form| (form.content_type.as_str(), form.captured_at, form.digest))
            .collect();
        forms.sort_unstable();
        (self.captured_at, forms)
    }
}

/// Joins two sets of extras of one content. Each form is last-write-wins on
/// its own stamp, and a complete set also retires every form captured before
/// it. So a set that lacks a form without saying so never deletes one, and the
/// result is the same whatever order the sets arrive in.
pub(super) fn join<'a>(incoming: &'a SealedForms, held: &'a SealedForms) -> FormsView<'a> {
    let captured_at = incoming.captured_at.max(held.captured_at);
    let mut forms: Vec<&SealedRepresentation> = Vec::new();
    for form in held.forms.iter().chain(&incoming.forms) {
        if Some(form.captured_at) < captured_at {
            continue;
        }
        match forms.iter_mut().find(|kept| same_slot(kept, form)) {
            Some(kept) if form.age() > kept.age() => *kept = form,
            Some(_) => {}
            None => forms.push(form),
        }
    }
    // Two sets within the clip budget can exceed it together.
    forms.sort_by_key(|form| std::cmp::Reverse(form.age()));
    let mut budget = copypaste_ipc::MAX_REPRESENTATION_BYTES as u64;
    forms.retain(|form| {
        let left = budget.checked_sub(crate::binary::sealed_payload_len(&form.ciphertext));
        budget = left.unwrap_or(budget);
        left.is_some()
    });
    FormsView { captured_at, forms }
}

/// Whether one form takes the place of the other: a copy keeps one image,
/// whatever its format.
fn same_slot(one: &SealedRepresentation, other: &SealedRepresentation) -> bool {
    let image = |form: &SealedRepresentation| {
        copypaste_ipc::content_type::classify(&form.content_type)
            == copypaste_ipc::ContentClass::Image
    };
    one.content_type == other.content_type || (image(one) && image(other))
}

/// What is known of the extras of `item_id`, or `None` unless its live row
/// holds exactly this content.
pub(super) fn of_content_in_tx(
    tx: &Connection,
    item_id: &str,
    content_hash: &str,
    content_type: &str,
) -> Result<Option<SealedForms>, StoreError> {
    let same = tx
        .prepare_cached(
            "SELECT 1 FROM clipboard_items \
             WHERE id = ?1 AND content_hash = ?2 AND content_type = ?3 AND deleted = 0",
        )?
        .exists([item_id, content_hash, content_type])?;
    if same {
        read(tx, item_id).map(Some)
    } else {
        Ok(None)
    }
}

fn read(conn: &Connection, item_id: &str) -> Result<SealedForms, StoreError> {
    let captured_at = conn
        .prepare_cached("SELECT captured_at FROM clip_form_sets WHERE item_id = ?1")?
        .query_row([item_id], |row| row.get(0))
        .optional()?;
    let forms = conn
        .prepare_cached(
            "SELECT content_type, ciphertext, captured_at, digest FROM clip_representations \
             WHERE item_id = ?1",
        )?
        .query_map([item_id], |row| {
            Ok(SealedRepresentation {
                content_type: row.get(0)?,
                ciphertext: row.get(1)?,
                captured_at: row.get(2)?,
                digest: row.get(3)?,
            })
        })?
        .collect::<rusqlite::Result<Vec<_>>>()?;
    Ok(SealedForms { captured_at, forms })
}

/// Put `forms` in place of whatever extras `item_id` had and keep its byte
/// count in step.
pub(super) fn replace_in_tx(
    tx: &Connection,
    item_id: &str,
    forms: &SealedForms,
) -> Result<(), StoreError> {
    replace_view_in_tx(tx, item_id, &forms.view())
}

fn replace_view_in_tx(
    tx: &Connection,
    item_id: &str,
    forms: &FormsView<'_>,
) -> Result<(), StoreError> {
    let removed: i64 = tx.query_row(
        "SELECT COALESCE(SUM(LENGTH(ciphertext)), 0) FROM clip_representations WHERE item_id = ?1",
        [item_id],
        |row| row.get(0),
    )?;
    replace_rows_in_tx(tx, item_id, forms)?;
    let delta = forms.sealed_len() - removed;
    if delta != 0 {
        tx.execute(
            "UPDATE clipboard_items SET content_bytes = MAX(content_bytes + ?2, 0) WHERE id = ?1",
            params![item_id, delta],
        )?;
    }
    Ok(())
}

/// Replace the extras of a row whose `content_bytes` already counts `forms`.
pub(super) fn replace_rows_in_tx(
    tx: &Connection,
    item_id: &str,
    forms: &FormsView<'_>,
) -> Result<(), StoreError> {
    tx.execute(
        "DELETE FROM clip_representations WHERE item_id = ?1",
        [item_id],
    )?;
    tx.execute("DELETE FROM clip_form_sets WHERE item_id = ?1", [item_id])?;
    let mut insert = tx.prepare_cached(
        "INSERT INTO clip_representations \
             (item_id, content_type, ciphertext, captured_at, digest) \
         VALUES (?1, ?2, ?3, ?4, ?5)",
    )?;
    for form in &forms.forms {
        insert.execute(params![
            item_id,
            form.content_type,
            form.ciphertext,
            form.captured_at,
            form.digest
        ])?;
    }
    if let Some(captured_at) = forms.captured_at {
        let tag: i64 = forms.forms.iter().map(|form| form.tag()).sum();
        tx.execute(
            "INSERT INTO clip_form_sets (item_id, captured_at, tag) VALUES (?1, ?2, ?3)",
            params![item_id, captured_at, tag],
        )?;
    }
    Ok(())
}

impl Store {
    /// Join `incoming` into the extras of `item_id` while its live row holds
    /// this content, at whatever version. `false` changed nothing, and then
    /// `applying` was not called either.
    pub(crate) fn join_forms(
        &self,
        item_id: &str,
        content_hash: &str,
        content_type: &str,
        incoming: &SealedForms,
        applying: impl FnOnce(),
    ) -> Result<bool, StoreError> {
        let held = of_content_in_tx(&*self.conn()?, item_id, content_hash, content_type)?;
        if !held.is_some_and(|held| incoming.adds_to(&held)) {
            return Ok(false);
        }
        applying();
        let mut conn = self.conn()?;
        let tx = super::connection::write_tx(&mut conn)?;
        let Some(held) = of_content_in_tx(&tx, item_id, content_hash, content_type)? else {
            return Ok(false);
        };
        let joined = join(incoming, &held);
        if joined.stamps() == held.view().stamps() {
            return Ok(false);
        }
        replace_view_in_tx(&tx, item_id, &joined)?;
        tx.commit()?;
        Ok(true)
    }

    /// What is known of one clip's extras.
    pub(crate) fn forms(&self, item_id: &str) -> Result<SealedForms, StoreError> {
        read(&*self.conn()?, item_id)
    }

    /// The sealed extras of one clip.
    pub fn representations(&self, item_id: &str) -> Result<Vec<SealedRepresentation>, StoreError> {
        Ok(self.forms(item_id)?.forms)
    }

    /// One sealed extra of a clip, without reading its others.
    pub fn representation(
        &self,
        item_id: &str,
        content_type: &str,
    ) -> Result<Option<SealedRepresentation>, StoreError> {
        let conn = self.conn()?;
        let mut statement = conn.prepare_cached(
            "SELECT ciphertext, captured_at, digest FROM clip_representations \
             WHERE item_id = ?1 AND content_type = ?2",
        )?;
        Ok(statement
            .query_row([item_id, content_type], |row| {
                Ok(SealedRepresentation {
                    content_type: content_type.to_owned(),
                    ciphertext: row.get(0)?,
                    captured_at: row.get(1)?,
                    digest: row.get(2)?,
                })
            })
            .optional()?)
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

    fn sealed(content_type: &str, len: usize, at: i64) -> SealedRepresentation {
        SealedRepresentation {
            content_type: content_type.into(),
            ciphertext: vec![9; len],
            captured_at: at,
            digest: len as u32,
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
        let id = capture(&s, "same", T0, vec![sealed("text/html", 100, 0)]);
        assert_eq!(stored_bytes(&s, &id), 40 + 100);
        assert_eq!(
            s.representations(&id).unwrap(),
            [sealed("text/html", 100, T0)]
        );

        let again = capture(&s, "same", T0 + 1, vec![sealed("image/png", 7, 0)]);
        assert_eq!(again, id, "a recopy promotes the same clip");
        assert_eq!(
            s.representations(&id).unwrap(),
            [sealed("image/png", 7, T0 + 1)]
        );
        assert_eq!(stored_bytes(&s, &id), 40 + 7);
        assert_eq!(
            s.representation_types(&[id.as_str(), "absent"]).unwrap(),
            HashMap::from([(id.clone(), vec!["image/png".to_owned()])])
        );
    }

    /// Neither set below says it is complete, so each form is decided by its
    /// own stamp, and a copy still keeps one picture.
    #[test]
    fn partial_sets_join_to_the_newest_of_each_form_in_either_order() {
        let set = |captured_at, forms: &[SealedRepresentation]| SealedForms {
            captured_at,
            forms: forms.to_vec(),
        };
        let one = set(
            None,
            &[sealed("text/html", 1, 5), sealed("image/png", 1, 3)],
        );
        let other = set(
            None,
            &[sealed("text/html", 2, 4), sealed("image/tiff", 2, 6)],
        );
        let whole = set(Some(6), &[sealed("image/tiff", 2, 6)]);
        let stamps = |a, b| {
            let joined = join(a, b);
            let (at, forms) = joined.stamps();
            (
                at,
                forms
                    .into_iter()
                    .map(|(kind, at, _)| (kind.to_owned(), at))
                    .collect::<Vec<_>>(),
            )
        };
        let newest = vec![("image/tiff".to_owned(), 6), ("text/html".to_owned(), 5)];
        assert_eq!(stamps(&one, &other), (None, newest.clone()));
        assert_eq!(stamps(&other, &one), (None, newest.clone()));
        assert_eq!(stamps(&whole, &one), (Some(6), newest[..1].to_vec()));
        assert_eq!(stamps(&one, &whole), (Some(6), newest[..1].to_vec()));

        // Copied in the same millisecond with other bytes.
        let same = set(None, &[sealed("text/html", 3, 5)]);
        for joined in [join(&one, &same), join(&same, &one)] {
            assert_eq!(joined.stamps().1[1], ("text/html", 5, 3));
        }
    }

    #[test]
    fn a_content_change_or_a_delete_releases_the_extras() {
        let s = store();
        let edited = capture(&s, "edited", T0, vec![sealed("text/html", 5, 0)]);
        s.conn()
            .unwrap()
            .execute(
                "UPDATE clipboard_items SET content_ciphertext = X'00' WHERE id = ?1",
                [&edited],
            )
            .unwrap();
        assert!(s.representations(&edited).unwrap().is_empty());

        let deleted = capture(&s, "deleted", T0, vec![sealed("text/rtf", 5, 0)]);
        assert!(s.delete(&deleted).unwrap());
        assert!(s.representations(&deleted).unwrap().is_empty());
    }
}
