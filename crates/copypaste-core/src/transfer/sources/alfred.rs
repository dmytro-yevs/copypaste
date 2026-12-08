//! Alfred (macOS): `clipboard.alfdb`, one `clipboard` row per clip. `ts` is
//! seconds since 2001 and `app` the source app's name. `dataType` 1 is an
//! image kept as the file `dataHash` in the `clipboard.alfdb.data` folder; 2
//! is a list of files, which is not carried over. There are no pins.

use std::ops::ControlFlow;
use std::path::{Path, PathBuf};

use super::snapshot::Snapshot;
use super::{
    apple_seconds_to_ms, ImportPreview, ImportSource, Pick, ReadLimits, SourceError, SourceReader,
    SourceRow,
};

pub(super) fn locations(home: &Path) -> Vec<PathBuf> {
    ["Alfred", "Alfred 3"]
        .into_iter()
        .map(|app| {
            home.join("Library/Application Support")
                .join(app)
                .join("Databases/clipboard.alfdb")
        })
        .collect()
}

pub(super) struct Reader {
    store: Snapshot,
    images: PathBuf,
    typed: bool,
}

impl Reader {
    pub(super) fn new(store: Snapshot, path: &Path) -> Result<Self, SourceError> {
        if !store.has_column("clipboard", "item")? || !store.has_column("clipboard", "ts")? {
            return Err(SourceError::Unrecognized);
        }
        let typed = store.has_column("clipboard", "dataType")?
            && store.has_column("clipboard", "dataHash")?;
        let mut images = path.as_os_str().to_owned();
        images.push(".data");
        Ok(Self {
            store,
            images: PathBuf::from(images),
            typed,
        })
    }
}

impl SourceReader for Reader {
    fn source(&self) -> ImportSource {
        ImportSource::Alfred
    }

    fn preview(&mut self) -> Result<ImportPreview, SourceError> {
        let (count, oldest, newest) = self.store.connection().query_row(
            "SELECT COUNT(*), MIN(ts), MAX(ts) FROM clipboard",
            [],
            |row| {
                Ok((
                    row.get::<_, i64>(0)?,
                    row.get::<_, Option<f64>>(1)?,
                    row.get::<_, Option<f64>>(2)?,
                ))
            },
        )?;
        Ok(ImportPreview {
            source: ImportSource::Alfred,
            count: u64::try_from(count).unwrap_or(0),
            oldest_ms: oldest.and_then(apple_seconds_to_ms),
            newest_ms: newest.and_then(apple_seconds_to_ms),
        })
    }

    fn read(
        &mut self,
        limits: ReadLimits,
        visit: &mut dyn FnMut(SourceRow) -> ControlFlow<()>,
    ) -> Result<(), SourceError> {
        let typed = if self.typed {
            "dataType, dataHash"
        } else {
            "0, NULL"
        };
        let mut statement = self.store.connection().prepare(&format!(
            "SELECT ts, app, length(CAST(item AS BLOB)),
                    CASE WHEN length(CAST(item AS BLOB)) <= ?1 THEN item END, {typed}
             FROM clipboard ORDER BY rowid"
        ))?;
        let limit = i64::try_from(limits.text_bytes).unwrap_or(i64::MAX);
        let mut rows = statement.query([limit])?;
        while let Some(row) = rows.next()? {
            let mut pick = Pick {
                created_at: row.get::<_, Option<f64>>(0)?.and_then(apple_seconds_to_ms),
                app_name: row.get(1).ok().flatten(),
                ..Pick::default()
            };
            match row.get::<_, Option<i64>>(4)?.unwrap_or(0) {
                0 => match row.get::<_, Option<String>>(3)? {
                    Some(text) => pick.text = Some(text),
                    None => pick.too_large = row.get::<_, Option<i64>>(2)?.unwrap_or(0) > 0,
                },
                1 => {
                    let file = row
                        .get::<_, Option<String>>(5)?
                        .filter(|name| {
                            Path::new(name).file_name() == Some(std::ffi::OsStr::new(name))
                        })
                        .map(|name| self.images.join(name));
                    if let Some(file) = file {
                        pick.image(read_within(&file, limits.image_bytes), limits);
                    }
                }
                _ => {}
            }
            if visit(pick.into_row()).is_break() {
                break;
            }
        }
        Ok(())
    }
}

/// A file's bytes, or `None` when it is over `limit`. A missing or
/// unreadable file reads as empty, which no format accepts.
fn read_within(path: &Path, limit: u64) -> Option<Vec<u8>> {
    match std::fs::metadata(path) {
        Ok(metadata) if metadata.len() > limit => None,
        _ => Some(std::fs::read(path).unwrap_or_default()),
    }
}

#[cfg(test)]
mod tests {
    use super::super::testkit::{clips, png, store};
    use super::super::{open, ForeignContent, ImportSource};

    #[test]
    fn text_and_images_carry_their_app_and_date() {
        let (dir, path) = store(
            "clipboard.alfdb",
            "CREATE TABLE clipboard (item TEXT, ts DECIMAL, app TEXT, apppath TEXT,
                 dataType INTEGER, dataHash TEXT);
             INSERT INTO clipboard VALUES
                 ('ssh-rsa notes', 700000000, 'Terminal', '/System/Applications/Utilities/Terminal.app', 0, NULL),
                 ('Image: 1×1', 700000060, 'Preview', '/Applications/Preview.app', 1, 'pixel.png'),
                 ('Files', 700000120, 'Finder', '/System/Library/CoreServices/Finder.app', 2, 'files.plist'),
                 ('escape', 700000180, 'Finder', NULL, 1, '../outside.png');",
        );
        std::fs::create_dir(dir.path().join("clipboard.alfdb.data")).unwrap();
        std::fs::write(dir.path().join("clipboard.alfdb.data/pixel.png"), png()).unwrap();

        let mut reader = open(Some(ImportSource::Alfred), Some(&path)).unwrap();
        assert_eq!(reader.preview().unwrap().count, 4);
        let (clips, unreadable) = clips(reader.as_mut());
        assert_eq!(unreadable, 2, "a file list and a path outside the folder");
        assert!(
            matches!(&clips[0].content, ForeignContent::Text { text, .. } if text == "ssh-rsa notes")
        );
        assert_eq!(clips[0].app_name.as_deref(), Some("Terminal"));
        assert_eq!(clips[0].created_at, 1_678_307_200_000);
        assert!(
            matches!(&clips[1].content, ForeignContent::Image { content_type, .. } if *content_type == "image/png")
        );
    }
}
