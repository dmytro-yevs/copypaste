//! EcoPaste 1.x (macOS, Windows): `db/clipboard.db`, one `clipboard_items`
//! row per clip. `kind` is text (with `sub_kind` rtf or html for formatted
//! source), image (`content` names a PNG under `resources/clipboard-images`)
//! or files (`content` is one path per line). Dates are RFC 3339 text.
//! Pinned and favourite clips are pinned; sensitive ones stay secret.

use std::ops::ControlFlow;
use std::path::{Path, PathBuf};

use super::snapshot::Snapshot;
use super::{ImportPreview, ImportSource, Pick, ReadLimits, SourceError, SourceReader, SourceRow};

pub(super) fn locations(local_data: &Path) -> Vec<PathBuf> {
    vec![local_data
        .join("com.ayangweb.eco-paste")
        .join("prod")
        .join("db")
        .join("clipboard.db")]
}

pub(super) struct Reader {
    store: Snapshot,
    images: Option<PathBuf>,
}

impl Reader {
    pub(super) fn new(store: Snapshot, path: &Path) -> Result<Self, SourceError> {
        if !store.has_column("clipboard_items", "kind")? {
            return Err(SourceError::Unrecognized);
        }
        let images = path.parent().and_then(Path::parent).map(|root| {
            root.join("resources")
                .join("clipboard-images")
                .join("origin")
        });
        Ok(Self { store, images })
    }
}

impl SourceReader for Reader {
    fn source(&self) -> ImportSource {
        ImportSource::Ecopaste
    }

    fn preview(&mut self) -> Result<ImportPreview, SourceError> {
        let (count, oldest, newest) = self.store.connection().query_row(
            "SELECT COUNT(*), MIN(created_at), MAX(created_at) FROM clipboard_items",
            [],
            |row| {
                Ok((
                    row.get::<_, i64>(0)?,
                    row.get::<_, Option<String>>(1)?,
                    row.get::<_, Option<String>>(2)?,
                ))
            },
        )?;
        Ok(ImportPreview {
            source: ImportSource::Ecopaste,
            count: u64::try_from(count).unwrap_or(0),
            oldest_ms: oldest.as_deref().and_then(timestamp_ms),
            newest_ms: newest.as_deref().and_then(timestamp_ms),
        })
    }

    fn read(
        &mut self,
        limits: ReadLimits,
        visit: &mut dyn FnMut(SourceRow) -> ControlFlow<()>,
    ) -> Result<(), SourceError> {
        let mut statement = self.store.connection().prepare(
            "SELECT i.kind, i.sub_kind, i.created_at, i.is_pinned, i.is_favorite,
                    i.is_sensitive, i.source_app_id, a.name,
                    length(CAST(i.content AS BLOB)),
                    CASE WHEN length(CAST(i.content AS BLOB)) <= ?1 THEN i.content END
             FROM clipboard_items i
             LEFT JOIN clipboard_apps a ON a.id = i.source_app_id
             ORDER BY i.created_at, i.rowid",
        )?;
        let limit = i64::try_from(limits.text_bytes).unwrap_or(i64::MAX);
        let mut rows = statement.query([limit])?;
        while let Some(row) = rows.next()? {
            let flag = |index: usize| {
                row.get::<_, Option<bool>>(index)
                    .ok()
                    .flatten()
                    .unwrap_or(false)
            };
            let mut pick = Pick {
                created_at: row
                    .get::<_, Option<String>>(2)?
                    .as_deref()
                    .and_then(timestamp_ms),
                pinned: flag(3) || flag(4),
                secret: flag(5),
                app_id: row.get::<_, Option<String>>(6)?.map(|id| app_id(&id)),
                app_name: row.get(7)?,
                ..Pick::default()
            };
            let kind: String = row.get(0)?;
            match row.get::<_, Option<String>>(9)? {
                None => pick.too_large = row.get::<_, Option<i64>>(8)?.unwrap_or(0) > 0,
                Some(content) => match (kind.as_str(), row.get::<_, Option<String>>(1)?.as_deref())
                {
                    ("text", Some("rtf")) => pick.rtf = Some(content),
                    ("text", Some("html")) => pick.html = Some(content),
                    ("text", _) => pick.text = Some(content),
                    ("files", _) => pick.files.extend(
                        content
                            .lines()
                            .map(PathBuf::from)
                            .filter(|path| path.is_absolute()),
                    ),
                    ("image", _) => {
                        if let Some(file) = self.image_file(&content) {
                            let bytes = match std::fs::metadata(&file) {
                                Ok(metadata) if metadata.len() > limits.image_bytes => None,
                                _ => Some(std::fs::read(&file).unwrap_or_default()),
                            };
                            pick.image(bytes, limits);
                        }
                    }
                    _ => {}
                },
            }
            if visit(pick.into_row()).is_break() {
                break;
            }
        }
        Ok(())
    }
}

impl Reader {
    /// `origin/<first two characters>/<name>`, for a bare file name only.
    fn image_file(&self, name: &str) -> Option<PathBuf> {
        let shard = name.get(..2)?;
        let plain = Path::new(name).file_name() == Some(std::ffi::OsStr::new(name));
        plain.then(|| self.images.as_ref().map(|root| root.join(shard).join(name)))?
    }
}

/// A bundle ID on macOS; on Windows the executable's path, which capture
/// attribution names by its lowercase file name.
fn app_id(id: &str) -> String {
    match id.rsplit(['\\', '/']).next() {
        Some(name) if name.to_ascii_lowercase().ends_with(".exe") => name.to_ascii_lowercase(),
        _ => id.to_owned(),
    }
}

fn timestamp_ms(text: &str) -> Option<i64> {
    let at: jiff::Timestamp = text.trim().parse().ok()?;
    Some(at.as_millisecond())
}

#[cfg(test)]
mod tests {
    use super::super::testkit::{clips, png, store};
    use super::super::{open, ForeignContent, ImportSource};

    #[test]
    fn rows_carry_kind_flags_app_and_image_files() {
        let (dir, path) = store(
            "clipboard.db",
            "CREATE TABLE clipboard_apps (id TEXT PRIMARY KEY, name TEXT NOT NULL,
                 icon_file TEXT, platform TEXT NOT NULL, created_at TEXT NOT NULL,
                 updated_at TEXT NOT NULL);
             CREATE TABLE clipboard_items (id TEXT PRIMARY KEY, kind TEXT NOT NULL,
                 sub_kind TEXT, group_id TEXT, source_app_id TEXT, content TEXT NOT NULL,
                 content_hash TEXT NOT NULL, search_text TEXT, summary TEXT, file_types TEXT,
                 size INTEGER, width INTEGER, height INTEGER, use_count INTEGER NOT NULL DEFAULT 1,
                 is_favorite INTEGER NOT NULL DEFAULT 0, is_pinned INTEGER NOT NULL DEFAULT 0,
                 is_sensitive INTEGER NOT NULL DEFAULT 0, platform TEXT NOT NULL, note TEXT,
                 created_at TEXT NOT NULL, updated_at TEXT NOT NULL);
             INSERT INTO clipboard_apps VALUES
                 ('C:\\Program Files\\Code\\Code.exe', 'Visual Studio Code', NULL, 'windows', '', '');
             INSERT INTO clipboard_items (id, kind, sub_kind, source_app_id, content, content_hash,
                     is_favorite, is_sensitive, platform, created_at, updated_at) VALUES
                 ('a', 'text', 'html', 'C:\\Program Files\\Code\\Code.exe', '<b>bold</b>', 'h1', 1, 0,
                     'windows', '2026-07-22T03:23:25.5+00:00', ''),
                 ('b', 'text', NULL, NULL, 'p@ssw0rd', 'h2', 0, 1, 'macos', '2026-07-22T03:24:00Z', ''),
                 ('c', 'image', NULL, NULL, 'ab12.png', 'h3', 0, 0, 'macos', '2026-07-22T03:25:00Z', '');",
        );
        let shard = dir.path().join("resources/clipboard-images/origin/ab");
        std::fs::create_dir_all(&shard).unwrap();
        std::fs::write(shard.join("ab12.png"), png()).unwrap();
        let db = dir.path().join("db");
        std::fs::create_dir(&db).unwrap();
        std::fs::rename(&path, db.join("clipboard.db")).unwrap();

        let mut reader = open(None, Some(&db.join("clipboard.db"))).unwrap();
        assert_eq!(reader.source(), ImportSource::Ecopaste);
        assert_eq!(reader.preview().unwrap().oldest_ms, Some(1_784_690_605_500));
        let (clips, unreadable) = clips(reader.as_mut());
        assert_eq!((clips.len(), unreadable), (3, 0));
        assert!(
            matches!(&clips[0].content, ForeignContent::Text { content_type, .. } if *content_type == "text/html")
        );
        assert!(clips[0].pinned);
        assert_eq!(clips[0].app_id.as_deref(), Some("code.exe"));
        assert_eq!(clips[0].app_name.as_deref(), Some("Visual Studio Code"));
        assert!(clips[1].secret);
        assert!(matches!(&clips[2].content, ForeignContent::Image { .. }));
    }
}
