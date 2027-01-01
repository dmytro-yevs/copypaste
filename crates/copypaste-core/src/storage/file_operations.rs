//! Bounded durable records; progress notifications carry no file metadata.
use super::{connection::write_tx, content_bytes::content_bytes_sql, Store, StoreError};
use copypaste_ipc::{FileOperation, FileOperationPhase};
use rusqlite::{params, OptionalExtension};

impl Store {
    pub(crate) fn write_file_operation(&self, operation: &FileOperation) -> Result<(), StoreError> {
        let mut operation = operation.clone();
        let phase = if operation.phase == FileOperationPhase::Running {
            "running"
        } else {
            "finished"
        };
        let mut conn = self.conn()?;
        let tx = conn.transaction()?;
        let hidden: bool = tx.query_row("SELECT COALESCE((SELECT json_extract(payload_metadata,'$.privacy.secret') FROM clipboard_items WHERE id=?1),0)", [&operation.item_id], |row| row.get(0))?;
        if hidden {
            operation.name = "Hidden file".into();
        }
        let record = serde_json::to_string(&operation).map_err(|_| StoreError::InvalidPayload)?;
        tx.execute("INSERT INTO file_operations VALUES (?1,?2,?3,?4,?5) ON CONFLICT(id) DO UPDATE SET item_id=excluded.item_id,phase=excluded.phase,record=excluded.record", params![operation.id,operation.item_id,phase,operation.started_at,record])?;
        tx.commit()?;
        let _ = self
            .file_operation_changes
            .send(copypaste_ipc::FileOperationUpdate {
                id: Some(operation.id.clone()),
                phase: Some(operation.phase.clone()),
                written: operation.written,
                total: operation.total,
            });
        Ok(())
    }

    pub fn file_operations(
        &self,
        clear: bool,
        before: Option<&str>,
        id: Option<&str>,
    ) -> Result<Vec<FileOperation>, StoreError> {
        let conn = self.conn()?;
        if clear {
            if let Some(id) = id {
                conn.execute(
                    "DELETE FROM file_operations WHERE id=?1 AND phase='finished'",
                    [id],
                )?;
            } else {
                conn.execute("DELETE FROM file_operations WHERE phase='finished'", [])?;
            }
            let _ = self
                .file_operation_changes
                .send(copypaste_ipc::FileOperationUpdate::default());
        }
        let (sql, argument) = if let Some(id) = id {
            ("SELECT record,COALESCE((SELECT json_extract(payload_metadata,'$.privacy.secret') FROM clipboard_items WHERE id=file_operations.item_id),0),EXISTS(SELECT 1 FROM file_download_partials p WHERE p.item_id=file_operations.item_id) FROM file_operations WHERE id=?1", id)
        } else if let Some(before) = before {
            ("SELECT record,COALESCE((SELECT json_extract(payload_metadata,'$.privacy.secret') FROM clipboard_items WHERE id=file_operations.item_id),0),EXISTS(SELECT 1 FROM file_download_partials p WHERE p.item_id=file_operations.item_id) FROM file_operations WHERE phase='running' OR id IN (SELECT id FROM file_operations WHERE phase='finished' AND (started_at,id)<(SELECT started_at,id FROM file_operations WHERE id=?1) ORDER BY started_at DESC,id DESC LIMIT 50) ORDER BY started_at DESC,id DESC", before)
        } else {
            ("SELECT record,COALESCE((SELECT json_extract(payload_metadata,'$.privacy.secret') FROM clipboard_items WHERE id=file_operations.item_id),0),EXISTS(SELECT 1 FROM file_download_partials p WHERE p.item_id=file_operations.item_id) FROM file_operations WHERE phase='running' OR id IN (SELECT id FROM file_operations WHERE phase='finished' ORDER BY started_at DESC,id DESC LIMIT 50) ORDER BY started_at DESC,id DESC", "")
        };
        let mut query = conn.prepare(sql)?;
        let mut rows = if id.is_some() || before.is_some() {
            query.query([argument])?
        } else {
            query.query([])?
        };
        let mut records = Vec::new();
        while let Some(row) = rows.next()? {
            let record: String = row.get(0)?;
            let mut operation: FileOperation =
                serde_json::from_str(&record).map_err(|_| StoreError::InvalidPayload)?;
            operation.resumable = row.get::<_, bool>(2)?
                && operation.kind == copypaste_ipc::FileOperationKind::Receive
                && matches!(
                    operation.phase,
                    FileOperationPhase::Interrupted | FileOperationPhase::Failed
                )
                && operation.local_path.is_some();
            if row.get::<_, bool>(1)? {
                // The manager must not bypass History's protected file actions.
                operation.name = "Hidden file".into();
                operation.local_path = None;
            }
            operation.resumable &= operation.local_path.is_some();
            records.push(operation);
        }
        Ok(records)
    }
    pub(crate) fn downloaded_member_checksum(
        &self,
        id: &str,
        index: usize,
    ) -> Result<Option<String>, StoreError> {
        Ok(self
            .conn()?
            .query_row(
                "SELECT sha256 FROM downloaded_files WHERE item_id=?1 AND file_index=?2",
                params![id, index as i64],
                |r| r.get(0),
            )
            .optional()?)
    }
    pub(crate) fn set_downloaded_file_checksum(
        &self,
        id: &str,
        path: &str,
        hash: &str,
    ) -> Result<(), StoreError> {
        self.set_downloaded_member(id, 0, path, hash)
    }
    pub(crate) fn set_downloaded_member(
        &self,
        id: &str,
        index: usize,
        path: &str,
        hash: &str,
    ) -> Result<(), StoreError> {
        self.conn()?.execute("INSERT INTO downloaded_files (item_id,destination,sha256,file_index) VALUES (?1,?2,?3,?4) ON CONFLICT(item_id,file_index) DO UPDATE SET destination=excluded.destination,sha256=excluded.sha256", params![id,path,hash,index as i64])?;
        Ok(())
    }
    /// Saved member copies in set order; a member may be missing.
    pub(crate) fn downloaded_members(&self, id: &str) -> Result<Vec<(usize, String)>, StoreError> {
        let conn = self.conn()?;
        let mut query = conn.prepare(
            "SELECT file_index,destination FROM downloaded_files WHERE item_id=?1 ORDER BY file_index",
        )?;
        let rows = query.query_map([id], |r| Ok((r.get::<_, i64>(0)? as usize, r.get(1)?)))?;
        Ok(rows.collect::<Result<_, _>>()?)
    }
    pub fn subscribe_file_operations(
        &self,
    ) -> tokio::sync::broadcast::Receiver<copypaste_ipc::FileOperationUpdate> {
        self.file_operation_changes.subscribe()
    }

    pub fn file_reference(
        &self,
        id: &str,
    ) -> Result<Option<(String, u64, Option<String>)>, StoreError> {
        Ok(self.file_references(id)?.into_iter().next())
    }

    /// Every member's (reference, size, modified) in set order.
    pub fn file_references(
        &self,
        id: &str,
    ) -> Result<Vec<(String, u64, Option<String>)>, StoreError> {
        let conn = self.conn()?;
        let mut query = conn.prepare(
            "SELECT reference,size_bytes,modified FROM file_references WHERE item_id=?1 ORDER BY file_index",
        )?;
        let rows = query.query_map([id], |r| Ok((r.get(0)?, r.get(1)?, r.get(2)?)))?;
        Ok(rows.collect::<Result<_, _>>()?)
    }

    /// Whether a live clip still needs this local path: it links there and
    /// keeps no copy of its own.
    pub fn references_file(&self, reference: &str) -> Result<bool, StoreError> {
        Ok(self.conn()?.query_row(
            "SELECT EXISTS(SELECT 1 FROM file_references r JOIN clipboard_items i ON i.id = r.item_id \
             WHERE r.reference = ?1 AND i.deleted = 0 AND NOT EXISTS(SELECT 1 FROM file_copies k \
             WHERE k.item_id = r.item_id AND k.file_index = r.file_index))",
            [reference],
            |row| row.get(0),
        )?)
    }

    /// `sha256` is the content of a single file whose path does not identify
    /// it: a clip that keeps the same content under the same name is recopied.
    pub(crate) fn insert_file_reference(
        &self,
        mut item: super::NewItem,
        members: &[(&str, u64, Option<&str>)],
        sha256: Option<&str>,
        deduplicate: bool,
        after: Option<super::items::AfterWrite<'_>>,
    ) -> Result<crate::Ingested, StoreError> {
        let mut conn = self.conn()?;
        let tx = write_tx(&mut conn)?;
        let (metadata, source_icon_id) = super::source_icons::normalise(
            &tx,
            item.app_bundle_id.as_deref(),
            &item.content_type,
            item.created_at,
            item.payload_metadata.as_deref(),
        )?;
        item.payload_metadata = metadata;
        let existing = if deduplicate {
            match (same_file_set(&tx, members)?, sha256) {
                (None, Some(sha256)) => {
                    same_kept_content(&tx, sha256, item.payload_metadata.as_deref())?
                }
                (existing, _) => existing,
            }
        } else {
            None
        };
        if let Some((id, previous)) = existing {
            // Keep the original authenticated offer and source version on recopy.
            if let (Some(mut next), Some(previous)) = (
                item.payload_metadata
                    .as_deref()
                    .and_then(|m| crate::PayloadMetadata::from_json(m, "file")),
                previous
                    .as_deref()
                    .and_then(|m| crate::PayloadMetadata::from_json(m, "file")),
            ) {
                next.merge_privacy(&previous);
                if let (Some(file), Some(old)) = (&mut next.file, previous.file) {
                    file.transfer = old.transfer;
                    file.source_reference = old.source_reference;
                }
                item.payload_metadata = next.to_json("file");
            }
            tx.execute(
                concat!(
                    "UPDATE clipboard_items SET created_at=MAX(created_at+1,?2),payload_metadata=?3,content_bytes=",
                    content_bytes_sql!("?3"),
                    " WHERE id=?1"
                ),
                params![id,item.created_at,item.payload_metadata],
            )?;
            super::source_icons::replace_source(
                &tx,
                &id,
                item.app_bundle_id.as_deref(),
                item.app_name.as_deref(),
                source_icon_id.as_deref(),
            )?;
            if let Some(after) = after {
                after(&tx, &id)?;
            }
            tx.commit()?;
            drop(conn);
            return self
                .get(&id)?
                .map(crate::Ingested::Duplicate)
                .ok_or(StoreError::NotFound);
        }
        let id = item.id.clone();
        tx.execute("INSERT INTO clipboard_items (id,content_ciphertext,nonce,content_type,content_hash,created_at,app_bundle_id,app_name,payload_metadata,content_bytes,source_icon_id) VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11)", params![item.id,item.content_ciphertext,item.nonce,item.content_type,item.content_hash,item.created_at,item.app_bundle_id,item.app_name,item.payload_metadata,item.content_ciphertext.len()+item.payload_metadata.as_ref().map_or(0, String::len),source_icon_id])?;
        for (index, (reference, size, modified)) in members.iter().enumerate() {
            tx.execute(
                "INSERT INTO file_references (item_id,reference,size_bytes,modified,file_index) VALUES (?1,?2,?3,?4,?5)",
                params![item.id, reference, size, modified, index as i64],
            )?;
        }
        if let Some(after) = after {
            after(&tx, &id)?;
        }
        tx.commit()?;
        drop(conn);
        self.get(&id)?
            .map(crate::Ingested::Stored)
            .ok_or(StoreError::NotFound)
    }
    pub fn retains_file_reference(&self, reference: &str) -> Result<bool, StoreError> {
        Ok(self.conn()?.query_row("SELECT EXISTS(SELECT 1 FROM file_references f JOIN clipboard_items i ON i.id=f.item_id WHERE f.reference=?1 AND i.deleted=0)", [reference], |row| row.get(0))?)
    }
}

/// The newest live clip that keeps a copy of this content as its only file,
/// under the name in `metadata`.
fn same_kept_content(
    tx: &rusqlite::Connection,
    sha256: &str,
    metadata: Option<&str>,
) -> Result<Option<(String, Option<String>)>, StoreError> {
    Ok(tx
        .query_row(
            "SELECT i.id,i.payload_metadata FROM file_copies k JOIN clipboard_items i ON i.id=k.item_id WHERE k.blob_id=?1 AND i.deleted=0 AND json_extract(i.payload_metadata,'$.file.filename')=json_extract(?2,'$.file.filename') AND (SELECT COUNT(*) FROM file_references m WHERE m.item_id=i.id)=1 ORDER BY i.created_at DESC,i.id DESC LIMIT 1",
            params![sha256, metadata],
            |row| Ok((row.get(0)?, row.get(1)?)),
        )
        .optional()?)
}

/// The newest live clip holding exactly these members, in order.
fn same_file_set(
    tx: &rusqlite::Connection,
    members: &[(&str, u64, Option<&str>)],
) -> Result<Option<(String, Option<String>)>, StoreError> {
    let Some((reference, size, modified)) = members.first() else {
        return Ok(None);
    };
    let mut query = tx.prepare(
        "SELECT i.id,i.payload_metadata FROM file_references f JOIN clipboard_items i ON i.id=f.item_id WHERE f.file_index=0 AND f.reference=?1 AND f.size_bytes=?2 AND f.modified IS ?3 AND i.deleted=0 AND (SELECT COUNT(*) FROM file_references m WHERE m.item_id=i.id)=?4 ORDER BY i.created_at DESC,i.id DESC LIMIT 8",
    )?;
    let candidates = query
        .query_map(
            params![reference, size, modified, members.len() as i64],
            |row| Ok((row.get::<_, String>(0)?, row.get(1)?)),
        )?
        .collect::<Result<Vec<(String, Option<String>)>, _>>()?;
    for candidate in candidates {
        let mut stored = tx.prepare(
            "SELECT reference,size_bytes,modified FROM file_references WHERE item_id=?1 ORDER BY file_index",
        )?;
        let same = stored
            .query_map([&candidate.0], |r| {
                Ok((
                    r.get::<_, String>(0)?,
                    r.get::<_, u64>(1)?,
                    r.get::<_, Option<String>>(2)?,
                ))
            })?
            .collect::<Result<Vec<_>, _>>()?
            .iter()
            .zip(members)
            .all(|(stored, member)| {
                stored.0 == member.0 && stored.1 == member.1 && stored.2.as_deref() == member.2
            });
        if same {
            return Ok(Some(candidate));
        }
    }
    Ok(None)
}

#[cfg(test)]
mod tests {
    use super::*;
    use copypaste_ipc::FileOperationKind;

    #[test]
    fn a_copied_file_keeps_showing_its_source_application() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("report.txt");
        std::fs::write(&path, b"report").unwrap();
        let keys = crate::Keyring::from_secret(&[48; 32]);
        let store = Store::open_in_memory(&keys.db_key()).unwrap();
        let settings = copypaste_ipc::ConfigData::default();
        let context = crate::PayloadMetadata {
            source_app_icon: Some(super::super::source_icons::tests::icon()),
            ..Default::default()
        };
        let metadata = crate::FileMetadata::new("report.txt", "text/plain").unwrap();
        let app = Some("com.example.files");
        let reference = path.to_str().unwrap();
        let referenced = |now, app, context| {
            crate::file_reference::FileReference::prepare(reference, u64::MAX, None)
                .unwrap()
                .publish(
                    &store,
                    &keys.item_key(),
                    crate::FileMetadata::with_source_reference(
                        "report.txt",
                        "text/plain",
                        reference,
                    )
                    .unwrap(),
                    now,
                    app,
                    app,
                    context,
                    &settings,
                    false,
                )
                .unwrap()
                .into_item()
        };
        let stored = |now, app, context| {
            crate::file_transfer::import(
                &store,
                &keys,
                &path,
                metadata.clone(),
                now,
                app,
                app,
                context,
                &settings,
                false,
            )
            .unwrap()
        };
        let named = [
            referenced(1, app, Some(&context)),
            stored(2, app, Some(&context)),
        ];
        // The same file seen again once its application is gone.
        let unnamed = [referenced(3, None, None), stored(4, None, None)];
        for (item, first) in unnamed.into_iter().zip(named) {
            assert_eq!(item.id, first.id);
            assert_eq!(item.app_bundle_id.as_deref(), app);
            assert_eq!(item.app_name.as_deref(), app);
            assert_eq!(item.source_icon_id, first.source_icon_id);
            let icon = item.source_icon_id.as_deref().expect("a linked icon");
            assert_eq!(
                store.source_app_icon_by_id(icon).unwrap(),
                context.source_app_icon
            );
        }
    }

    #[test]
    fn history_survives_reopen_pages_without_loss_and_clear_preserves_active_and_files() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("history.db");
        let saved = directory.path().join("saved.bin");
        std::fs::write(&saved, b"keep").unwrap();
        let key = [47; 32];
        let store = Store::open(&path, &key).unwrap();
        for index in 0..55 {
            let operation = FileOperation {
                id: format!("operation-{index:03}"),
                item_id: "file".into(),
                name: "file.bin".into(),
                kind: FileOperationKind::Receive,
                phase: FileOperationPhase::Completed,
                source_device: "Phone".into(),
                destination_device: "Desktop".into(),
                written: 4,
                total: 4,
                started_at: index,
                finished_at: Some(index),
                error: None,
                local_path: Some(saved.to_string_lossy().into()),
                file_count: 1,
                resumable: false,
            };
            store.write_file_operation(&operation).unwrap();
        }
        let first = store.file_operations(false, None, None).unwrap();
        assert_eq!(first.len(), 50);
        let earlier = store
            .file_operations(false, Some(&first.last().unwrap().id), None)
            .unwrap();
        assert_eq!(earlier.len(), 5);
        let mut active = first[0].clone();
        active.id = "active".into();
        active.phase = FileOperationPhase::Running;
        active.finished_at = None;
        store.write_file_operation(&active).unwrap();
        let cleared = store.file_operations(true, None, None).unwrap();
        assert_eq!(cleared.len(), 1);
        assert_eq!(cleared[0].phase, FileOperationPhase::Running);
        assert!(saved.exists());
        drop(store);
        let reopened = Store::open(&path, &key).unwrap();
        assert_eq!(
            reopened.file_operations(false, None, None).unwrap()[0].phase,
            FileOperationPhase::Interrupted
        );
    }

    #[test]
    fn removing_one_history_record_preserves_other_records_and_download() {
        let directory = tempfile::tempdir().unwrap();
        let path = directory.path().join("history.db");
        let saved = directory.path().join("saved.bin");
        std::fs::write(&saved, b"keep").unwrap();
        let store = Store::open(&path, &[47; 32]).unwrap();
        let operation = |id: &str, phase: FileOperationPhase| FileOperation {
            id: id.into(),
            item_id: format!("file-{id}"),
            name: "file.bin".into(),
            kind: FileOperationKind::Receive,
            phase,
            source_device: "Phone".into(),
            destination_device: "Desktop".into(),
            written: 4,
            total: 4,
            started_at: 1,
            finished_at: Some(1),
            error: None,
            local_path: Some(saved.to_string_lossy().into()),
            file_count: 1,
            resumable: false,
        };
        let first = operation("first", FileOperationPhase::Completed);
        let second = operation("second", FileOperationPhase::Completed);
        let mut active = operation("active", FileOperationPhase::Running);
        active.finished_at = None;
        store.write_file_operation(&first).unwrap();
        store.write_file_operation(&second).unwrap();
        store.write_file_operation(&active).unwrap();
        store
            .conn()
            .unwrap()
            .execute(
                "INSERT INTO clipboard_items(id,content_type,content_hash,created_at) VALUES (?1,'file','',0)",
                [&first.item_id],
            )
            .unwrap();
        store
            .set_downloaded_file(&first.item_id, saved.to_str().unwrap())
            .unwrap();

        store.file_operations(true, None, Some(&first.id)).unwrap();

        let records = store.file_operations(false, None, None).unwrap();
        assert_eq!(records.len(), 2);
        assert!(!records.iter().any(|record| record.id == first.id));
        assert!(records.iter().any(|record| record.id == second.id));
        assert!(records.iter().any(|record| record.id == active.id));
        assert_eq!(
            store.downloaded_file(&first.item_id).unwrap().as_deref(),
            saved.to_str()
        );
        assert!(saved.exists());
    }
}
