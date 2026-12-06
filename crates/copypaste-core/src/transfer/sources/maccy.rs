//! Maccy (macOS): a SwiftData store, `ZHISTORYITEM` with one
//! `ZHISTORYITEMCONTENT` row per pasteboard type. Dates are seconds since
//! 2001; `ZPIN` holds the pin's shortcut letter; `ZAPPLICATION` the bundle ID.

use std::ops::ControlFlow;
use std::path::{Path, PathBuf};

use super::snapshot::Snapshot;
use super::{
    apple_seconds_to_ms, local_path, media, ImportPreview, ImportSource, Pick, ReadLimits,
    SourceError, SourceReader, SourceRow,
};

pub(super) fn locations(home: &Path) -> Vec<PathBuf> {
    vec![home.join(
        "Library/Containers/org.p0deje.Maccy/Data/Library/Application Support/Maccy/Storage.sqlite",
    )]
}

pub(super) struct Reader {
    store: Snapshot,
}

impl Reader {
    pub(super) fn new(store: Snapshot) -> Result<Self, SourceError> {
        if !store.has_table("ZHISTORYITEMCONTENT")? {
            return Err(SourceError::Unrecognized);
        }
        Ok(Self { store })
    }
}

impl SourceReader for Reader {
    fn source(&self) -> ImportSource {
        ImportSource::Maccy
    }

    fn preview(&mut self) -> Result<ImportPreview, SourceError> {
        let (count, oldest, newest) = self.store.connection().query_row(
            "SELECT COUNT(*), MIN(COALESCE(ZLASTCOPIEDAT, ZFIRSTCOPIEDAT)),
                    MAX(COALESCE(ZLASTCOPIEDAT, ZFIRSTCOPIEDAT))
             FROM ZHISTORYITEM",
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
            source: ImportSource::Maccy,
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
        let mut statement = self.store.connection().prepare(
            "SELECT i.Z_PK, COALESCE(i.ZLASTCOPIEDAT, i.ZFIRSTCOPIEDAT), i.ZPIN, i.ZAPPLICATION,
                    c.ZTYPE, length(c.ZVALUE),
                    CASE WHEN length(c.ZVALUE) <= ?1 THEN c.ZVALUE END
             FROM ZHISTORYITEM i
             LEFT JOIN ZHISTORYITEMCONTENT c ON c.ZITEM = i.Z_PK AND c.ZTYPE IN (
                 'public.file-url', 'public.utf8-plain-text', 'public.png', 'public.tiff',
                 'public.jpeg', 'public.rtf', 'public.html')
             ORDER BY i.Z_PK, c.Z_PK",
        )?;
        let cap = limits.text_bytes.max(limits.image_bytes);
        let mut rows = statement.query([i64::try_from(cap).unwrap_or(i64::MAX)])?;
        let mut current: Option<(i64, Pick)> = None;
        while let Some(row) = rows.next()? {
            let id: i64 = row.get(0)?;
            if current.as_ref().is_some_and(|(open, _)| *open != id) {
                if let Some((_, pick)) = current.take() {
                    if visit(pick.into_row()).is_break() {
                        return Ok(());
                    }
                }
            }
            let (_, pick) = current.get_or_insert_with(|| {
                let pin: Option<String> = row.get(2).ok().flatten();
                (
                    id,
                    Pick {
                        created_at: row
                            .get::<_, Option<f64>>(1)
                            .ok()
                            .flatten()
                            .and_then(apple_seconds_to_ms),
                        pinned: pin.is_some_and(|pin| !pin.is_empty()),
                        app_id: row.get(3).ok().flatten(),
                        ..Pick::default()
                    },
                )
            });
            let Some(kind) = row.get::<_, Option<String>>(4)? else {
                continue;
            };
            let size: i64 = row.get::<_, Option<i64>>(5)?.unwrap_or(0);
            let value: Option<Vec<u8>> = row.get(6)?;
            let within = |limit: u64| u64::try_from(size).is_ok_and(|size| size <= limit);
            match kind.as_str() {
                "public.png" | "public.tiff" | "public.jpeg" => {
                    pick.image(value.filter(|_| within(limits.image_bytes)), limits);
                }
                text_kind => {
                    let Some(value) = value.filter(|_| within(limits.text_bytes)) else {
                        pick.too_large = true;
                        continue;
                    };
                    let text = media::utf8(value);
                    match text_kind {
                        "public.file-url" => pick.files.extend(local_path(&text)),
                        "public.utf8-plain-text" => pick.text = Some(text),
                        "public.rtf" => pick.rtf = Some(text),
                        _ => pick.html = Some(text),
                    }
                }
            }
        }
        if let Some((_, pick)) = current {
            let _ = visit(pick.into_row());
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::super::testkit::{clips, store};
    use super::super::{open, ForeignContent, ImportSource};

    #[test]
    fn items_keep_their_preferred_representation_pin_app_and_date() {
        let file = std::env::temp_dir().join("report final.pdf");
        let url = url::Url::from_file_path(&file).unwrap();
        let (_dir, path) = store(
            "store.sqlite",
            &format!(
                "CREATE TABLE ZHISTORYITEM (Z_PK INTEGER PRIMARY KEY, ZAPPLICATION VARCHAR,
                 ZFIRSTCOPIEDAT TIMESTAMP, ZLASTCOPIEDAT TIMESTAMP, ZNUMBEROFCOPIES INTEGER,
                 ZPIN VARCHAR, ZTITLE VARCHAR);
             CREATE TABLE ZHISTORYITEMCONTENT (Z_PK INTEGER PRIMARY KEY, ZITEM INTEGER,
                 ZTYPE VARCHAR, ZVALUE BLOB);
             INSERT INTO ZHISTORYITEM VALUES
                 (1, 'com.apple.Safari', 700000000, 700000060, 2, 'b', 'hello'),
                 (2, NULL, 700000100, 700000100, 1, NULL, 'file'),
                 (3, NULL, 700000200, 700000200, 1, NULL, 'unknown');
             INSERT INTO ZHISTORYITEMCONTENT VALUES
                 (1, 1, 'public.rtf', CAST('{{\\rtf1 hello}}' AS BLOB)),
                 (2, 1, 'public.utf8-plain-text', CAST('hello' AS BLOB)),
                 (3, 2, 'public.file-url', CAST('{url}' AS BLOB)),
                 (4, 3, 'com.example.private', X'00');"
            ),
        );
        let mut reader = open(Some(ImportSource::Maccy), Some(&path)).unwrap();
        let preview = reader.preview().unwrap();
        assert_eq!(preview.count, 3);
        assert_eq!(preview.oldest_ms, Some(1_678_307_260_000));

        let (clips, unreadable) = clips(reader.as_mut());
        assert_eq!(unreadable, 1);
        let first = &clips[0];
        assert!(
            matches!(&first.content, ForeignContent::Text { text, content_type } if text == "hello" && *content_type == "text")
        );
        assert!(first.pinned);
        assert_eq!(first.app_id.as_deref(), Some("com.apple.Safari"));
        assert_eq!(first.created_at, 1_678_307_260_000);
        assert!(matches!(&clips[1].content, ForeignContent::Files(files) if files == &[file]));
    }
}
