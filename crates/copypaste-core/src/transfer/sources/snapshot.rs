//! Another manager's SQLite store, read from a private copy.

use std::io::Read;
use std::path::Path;

use rusqlite::{Connection, OpenFlags};

use super::SourceError;

const SQLITE_HEADER: &[u8; 16] = b"SQLite format 3\0";

pub(super) fn is_sqlite(path: &Path) -> Result<bool, SourceError> {
    let mut header = [0u8; 16];
    let mut file = std::fs::File::open(path)?;
    Ok(file.read_exact(&mut header).is_ok() && &header == SQLITE_HEADER)
}

/// A copy of a store and its write-ahead log in a folder only this user can
/// read, removed when the snapshot drops. The other manager's files are only
/// ever read, so a store it holds open is neither locked nor rewritten, and
/// rows it has not checkpointed yet are still included.
pub(super) struct Snapshot {
    connection: Connection,
    _copy: tempfile::TempDir,
}

impl Snapshot {
    pub(super) fn open(path: &Path) -> Result<Self, SourceError> {
        if !is_sqlite(path)? {
            return Err(SourceError::Unrecognized);
        }
        let dir = tempfile::Builder::new()
            .prefix("copypaste-import-")
            .tempdir()?;
        let copy = dir.path().join("store.db");
        std::fs::copy(path, &copy)?;
        let mut wal = path.as_os_str().to_owned();
        wal.push("-wal");
        match std::fs::copy(&wal, dir.path().join("store.db-wal")) {
            Ok(_) => {}
            Err(error) if error.kind() == std::io::ErrorKind::NotFound => {}
            Err(error) => return Err(error.into()),
        }
        let connection = Connection::open_with_flags(
            &copy,
            OpenFlags::SQLITE_OPEN_READ_WRITE | OpenFlags::SQLITE_OPEN_NO_MUTEX,
        )?;
        connection.pragma_update(None, "query_only", true)?;
        Ok(Self {
            connection,
            _copy: dir,
        })
    }

    pub(super) fn connection(&self) -> &Connection {
        &self.connection
    }

    pub(super) fn has_table(&self, name: &str) -> Result<bool, SourceError> {
        Ok(self.connection.query_row(
            "SELECT EXISTS(SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = ?1)",
            [name],
            |row| row.get(0),
        )?)
    }

    pub(super) fn has_column(&self, table: &str, column: &str) -> Result<bool, SourceError> {
        Ok(self.connection.query_row(
            "SELECT EXISTS(SELECT 1 FROM pragma_table_info(?1) WHERE name = ?2)",
            [table, column],
            |row| row.get(0),
        )?)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_snapshot_reads_the_log_and_leaves_the_store_untouched() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("other app's store.db");
        let source = Connection::open(&path).unwrap();
        source
            .execute_batch(
                "PRAGMA journal_mode = WAL;
                 PRAGMA wal_autocheckpoint = 0;
                 CREATE TABLE notes(body TEXT);
                 INSERT INTO notes VALUES ('kept in the log');",
            )
            .unwrap();
        let listing = || {
            let mut files: Vec<_> = std::fs::read_dir(dir.path())
                .unwrap()
                .map(|entry| {
                    let entry = entry.unwrap();
                    (entry.file_name(), std::fs::read(entry.path()).unwrap())
                })
                .collect();
            files.sort();
            files
        };
        let before = listing();

        let copy = Snapshot::open(&path).unwrap();
        let rows: i64 = copy
            .connection()
            .query_row("SELECT COUNT(*) FROM notes", [], |row| row.get(0))
            .unwrap();
        assert_eq!(rows, 1, "the copy must include the write-ahead log");
        drop(copy);

        assert_eq!(listing(), before, "the source files changed");
        drop(source);
    }

    #[test]
    fn a_file_that_is_not_a_database_is_refused() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("notes.txt");
        std::fs::write(&path, "plain text").unwrap();
        assert!(matches!(
            Snapshot::open(&path),
            Err(SourceError::Unrecognized)
        ));
    }
}
