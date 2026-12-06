//! Ditto (Windows): `Ditto.db`, one `Main` row per clip and one `Data` row per
//! clipboard format, holding the raw clipboard bytes. `lDate` is Unix seconds;
//! a sticky clip, Ditto's pin, has a `stickyClipOrder`. Group rows are folders,
//! not clips. Ditto does not record the source app.

use std::ops::ControlFlow;
use std::path::{Path, PathBuf};

use super::snapshot::Snapshot;
use super::{
    media, unix_seconds_to_ms, ImportPreview, ImportSource, Pick, ReadLimits, SourceError,
    SourceReader, SourceRow,
};

/// Ditto's "not sticky" value.
const NOT_STICKY: f64 = -2_147_483_647.0;

pub(super) fn locations(roaming: &Path, local: &Path) -> Vec<PathBuf> {
    vec![
        roaming.join("Ditto").join("Ditto.db"),
        local.join("Ditto_WindowsApp").join("Ditto.db"),
        local.join("Ditto_ChocolateyApp").join("Ditto.db"),
    ]
}

pub(super) struct Reader {
    store: Snapshot,
    sticky: bool,
}

impl Reader {
    pub(super) fn new(store: Snapshot) -> Result<Self, SourceError> {
        if !store.has_column("Main", "lDate")? || !store.has_column("Data", "ooData")? {
            return Err(SourceError::Unrecognized);
        }
        let sticky = store.has_column("Main", "stickyClipOrder")?;
        Ok(Self { store, sticky })
    }
}

impl SourceReader for Reader {
    fn source(&self) -> ImportSource {
        ImportSource::Ditto
    }

    fn preview(&mut self) -> Result<ImportPreview, SourceError> {
        let (count, oldest, newest) = self.store.connection().query_row(
            "SELECT COUNT(*), MIN(lDate), MAX(lDate) FROM Main WHERE IFNULL(bIsGroup, 0) = 0",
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
            source: ImportSource::Ditto,
            count: u64::try_from(count).unwrap_or(0),
            oldest_ms: oldest.and_then(unix_seconds_to_ms),
            newest_ms: newest.and_then(unix_seconds_to_ms),
        })
    }

    fn read(
        &mut self,
        limits: ReadLimits,
        visit: &mut dyn FnMut(SourceRow) -> ControlFlow<()>,
    ) -> Result<(), SourceError> {
        let sticky = if self.sticky {
            "m.stickyClipOrder"
        } else {
            "NULL"
        };
        let mut statement = self.store.connection().prepare(&format!(
            "SELECT m.lID, m.lDate, {sticky}, d.strClipBoardFormat, length(d.ooData),
                    CASE WHEN length(d.ooData) <= ?1 THEN d.ooData END
             FROM Main m
             LEFT JOIN Data d ON d.lParentID = m.lID AND d.strClipBoardFormat IN (
                 'CF_HDROP', 'CF_UNICODETEXT', 'CF_TEXT', 'PNG', 'CF_DIB', 'Rich Text Format')
             WHERE IFNULL(m.bIsGroup, 0) = 0
             ORDER BY m.lID, d.lID"
        ))?;
        let cap = limits.text_bytes.saturating_mul(2).max(limits.image_bytes);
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
                let order: Option<f64> = row.get(2).ok().flatten();
                (
                    id,
                    Pick {
                        created_at: row
                            .get::<_, Option<f64>>(1)
                            .ok()
                            .flatten()
                            .and_then(unix_seconds_to_ms),
                        pinned: order.is_some_and(|order| order != NOT_STICKY),
                        ..Pick::default()
                    },
                )
            });
            let Some(format) = row.get::<_, Option<String>>(3)? else {
                continue;
            };
            let size: u64 = row
                .get::<_, Option<i64>>(4)?
                .and_then(|size| u64::try_from(size).ok())
                .unwrap_or(0);
            let value: Option<Vec<u8>> = row.get(5)?;
            let is_image = matches!(format.as_str(), "PNG" | "CF_DIB");
            let limit = if is_image {
                limits.image_bytes
            } else {
                // UTF-16 takes up to twice the bytes of the text it holds.
                limits.text_bytes.saturating_mul(2)
            };
            let Some(value) = value.filter(|_| size <= limit) else {
                pick.too_large = true;
                continue;
            };
            match format.as_str() {
                "CF_HDROP" => pick.files.extend(drop_files(&value)),
                "CF_UNICODETEXT" => pick.text = Some(media::utf16le(&value)),
                "CF_TEXT" if pick.text.is_none() => {
                    let end = value
                        .iter()
                        .position(|byte| *byte == 0)
                        .unwrap_or(value.len());
                    pick.text = Some(media::utf8(value[..end].to_vec()));
                }
                "PNG" => pick.image(Some(value), limits),
                "CF_DIB" if pick.image.is_none() => pick.image = media::dib(&value, limits),
                "Rich Text Format" => {
                    let end = value
                        .iter()
                        .position(|byte| *byte == 0)
                        .unwrap_or(value.len());
                    pick.rtf = Some(media::utf8(value[..end].to_vec()));
                }
                _ => {}
            }
        }
        if let Some((_, pick)) = current {
            let _ = visit(pick.into_row());
        }
        Ok(())
    }
}

/// The paths of a `CF_HDROP`: a `DROPFILES` header, then NUL-terminated names,
/// wide when its `fWide` is set, ending with an empty one.
fn drop_files(bytes: &[u8]) -> Vec<PathBuf> {
    let word = |at: usize| {
        bytes
            .get(at..at + 4)
            .map(|word| u32::from_le_bytes([word[0], word[1], word[2], word[3]]))
    };
    let (Some(offset), Some(wide)) = (word(0), word(16)) else {
        return Vec::new();
    };
    let Some(names) = bytes.get(offset as usize..) else {
        return Vec::new();
    };
    let text = if wide != 0 {
        let units: Vec<u16> = names
            .chunks_exact(2)
            .map(|pair| u16::from_le_bytes([pair[0], pair[1]]))
            .collect();
        String::from_utf16_lossy(&units)
    } else {
        String::from_utf8_lossy(names).into_owned()
    };
    text.split('\0')
        .take_while(|name| !name.is_empty())
        .map(PathBuf::from)
        .filter(|path| path.is_absolute())
        .collect()
}

#[cfg(test)]
mod tests {
    use super::super::testkit::{clips, store};
    use super::super::{open, ForeignContent, ImportSource};

    fn utf16(text: &str) -> String {
        text.encode_utf16()
            .chain([0])
            .flat_map(u16::to_le_bytes)
            .map(|byte| format!("{byte:02X}"))
            .collect()
    }

    #[test]
    fn clips_read_their_formats_stickiness_and_skip_groups() {
        // A 1×1 24-bit bitmap without its file header.
        let dib = "280000000100000001000000010018000000000000000000000000000000000000000000000000000000FF00";
        let (_dir, path) = store(
            "Ditto.db",
            &format!(
                "CREATE TABLE Main (lID INTEGER PRIMARY KEY AUTOINCREMENT, lDate INTEGER,
                     mText TEXT, lShortCut INTEGER, lDontAutoDelete INTEGER, CRC INTEGER,
                     bIsGroup INTEGER, lParentID INTEGER, QuickPasteText TEXT, clipOrder REAL,
                     clipGroupOrder REAL, globalShortCut INTEGER, lastPasteDate INTEGER,
                     stickyClipOrder REAL, stickyClipGroupOrder REAL,
                     MoveToGroupShortCut INTEGER, GlobalMoveToGroupShortCut INTEGER);
                 CREATE TABLE Data (lID INTEGER PRIMARY KEY AUTOINCREMENT, lParentID INTEGER,
                     strClipBoardFormat TEXT, ooData BLOB);
                 INSERT INTO Main (lID, lDate, mText, bIsGroup, stickyClipOrder) VALUES
                     (1, 1700000000, 'Привіт', 0, 1.0),
                     (2, 1700000060, 'Folder', 1, -2147483647),
                     (3, 1700000120, 'image', 0, -2147483647);
                 INSERT INTO Data (lParentID, strClipBoardFormat, ooData) VALUES
                     (1, 'CF_TEXT', X'3F3F3F00'),
                     (1, 'CF_UNICODETEXT', X'{text}'),
                     (3, 'CF_DIB', X'{dib}');",
                text = utf16("Привіт"),
            ),
        );
        let mut reader = open(Some(ImportSource::Ditto), Some(&path)).unwrap();
        assert_eq!(reader.preview().unwrap().count, 2);
        let (clips, unreadable) = clips(reader.as_mut());
        assert_eq!((clips.len(), unreadable), (2, 0));
        assert!(matches!(&clips[0].content, ForeignContent::Text { text, .. } if text == "Привіт"));
        assert!(clips[0].pinned);
        assert_eq!(clips[0].created_at, 1_700_000_000_000);
        assert!(!clips[1].pinned);
        assert!(
            matches!(&clips[1].content, ForeignContent::Image { content_type, .. } if *content_type == "image/png")
        );
    }
}
