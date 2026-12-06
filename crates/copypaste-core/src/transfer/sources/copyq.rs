//! CopyQ (macOS, Windows, Linux): one `copyq_tab_*.dat` file per tab, each a
//! Qt data stream of items, newest first. An item maps MIME types to bytes;
//! large values live in separate data files named by path. CopyQ records no
//! copy time, so clips are dated from the tab file's last change, one second
//! apart in tab order. Encrypted and synchronized tabs are not carried over.

use std::fs::File;
use std::io::{self, BufReader};
use std::ops::ControlFlow;
use std::path::{Path, PathBuf};

use super::qt_stream::QtStream;
use super::{
    local_path, media, ImportPreview, ImportSource, Pick, ReadLimits, SourceError, SourceReader,
    SourceRow,
};

const TAB_PREFIX: &str = "copyq_tab_";
/// CopyQ's own bound on one tab.
const MAX_ITEMS: i32 = 100_000;
const PINNED: &str = "application/x-copyq-item-pinned";
const SECRET: &str = "application/x-copyq-secret";
/// Values kept in a separate data file carry this prefix on their MIME type.
const DATA_FILE: &str = "FILE:";

pub(super) fn is_tab_file(path: &Path) -> bool {
    path.file_name()
        .and_then(|name| name.to_str())
        .is_some_and(|name| name.starts_with(TAB_PREFIX) && name.ends_with(".dat"))
}

/// Folders that hold tab files: the data folder of current versions, then the
/// configuration folder earlier versions kept them in.
pub(super) fn locations(dirs: &directories::BaseDirs) -> Vec<PathBuf> {
    let home = dirs.home_dir();
    let data = dirs.data_local_dir();
    let mut folders = vec![data.join("copyq").join("copyq"), data.join("copyq")];
    if cfg!(windows) {
        folders.push(dirs.data_dir().join("copyq"));
    } else {
        folders.push(home.join(".config").join("copyq"));
    }
    folders
        .into_iter()
        .filter(|folder| !tabs_in(folder).is_empty())
        .collect()
}

fn tabs_in(folder: &Path) -> Vec<PathBuf> {
    let Ok(entries) = std::fs::read_dir(folder) else {
        return Vec::new();
    };
    let mut tabs: Vec<PathBuf> = entries
        .filter_map(|entry| entry.ok().map(|entry| entry.path()))
        .filter(|path| is_tab_file(path))
        .collect();
    tabs.sort();
    tabs
}

pub(super) struct Reader {
    tabs: Vec<PathBuf>,
}

impl Reader {
    /// A folder of tabs, or one tab file.
    pub(super) fn open(path: &Path) -> Result<Self, SourceError> {
        let tabs = if std::fs::metadata(path)?.is_dir() {
            tabs_in(path)
        } else {
            vec![path.to_path_buf()]
        };
        let readable = tabs.iter().any(|tab| matches!(Tab::open(tab), Ok(Some(_))));
        if !readable {
            return Err(SourceError::Unrecognized);
        }
        Ok(Self { tabs })
    }
}

impl SourceReader for Reader {
    fn source(&self) -> ImportSource {
        ImportSource::Copyq
    }

    fn preview(&mut self) -> Result<ImportPreview, SourceError> {
        let mut preview = ImportPreview {
            source: ImportSource::Copyq,
            count: 0,
            oldest_ms: None,
            newest_ms: None,
        };
        for tab in &self.tabs {
            let Ok(Some(tab)) = Tab::open(tab) else {
                continue;
            };
            if tab.count == 0 {
                continue;
            }
            preview.count += u64::from(tab.count.unsigned_abs());
            let oldest = tab.stamp(tab.count - 1);
            preview.oldest_ms = Some(preview.oldest_ms.map_or(oldest, |at| at.min(oldest)));
            preview.newest_ms = Some(
                preview
                    .newest_ms
                    .map_or(tab.modified, |at| at.max(tab.modified)),
            );
        }
        Ok(preview)
    }

    fn read(
        &mut self,
        limits: ReadLimits,
        visit: &mut dyn FnMut(SourceRow) -> ControlFlow<()>,
    ) -> Result<(), SourceError> {
        for path in &self.tabs {
            let Ok(Some(mut tab)) = Tab::open(path) else {
                continue;
            };
            for index in 0..tab.count {
                let row = match tab.item(limits) {
                    Ok(mut pick) => {
                        pick.created_at = Some(tab.stamp(index));
                        pick.into_row()
                    }
                    // The rest of a damaged tab cannot be found again.
                    Err(_) => {
                        let _ = visit(SourceRow::Unreadable);
                        break;
                    }
                };
                if visit(row).is_break() {
                    return Ok(());
                }
            }
        }
        Ok(())
    }
}

struct Tab {
    stream: QtStream<BufReader<File>>,
    count: i32,
    modified: i64,
}

impl Tab {
    /// `None` for a tab another CopyQ plugin wrote, such as an encrypted one,
    /// whose stream starts with a header string instead of an item count.
    fn open(path: &Path) -> io::Result<Option<Self>> {
        let file = File::open(path)?;
        let modified = file
            .metadata()?
            .modified()
            .ok()
            .and_then(|at| at.duration_since(std::time::UNIX_EPOCH).ok())
            .and_then(|at| i64::try_from(at.as_millis()).ok())
            .unwrap_or_else(crate::now_ms);
        let mut header = QtStream::new(BufReader::new(File::open(path)?));
        if header
            .string()
            .is_ok_and(|header| header.starts_with("CopyQ"))
        {
            return Ok(None);
        }
        let mut stream = QtStream::new(BufReader::new(file));
        let count = stream.i32()?;
        if !(0..=MAX_ITEMS).contains(&count) {
            return Ok(None);
        }
        Ok(Some(Self {
            stream,
            count,
            modified,
        }))
    }

    /// Newest first, one second apart.
    fn stamp(&self, index: i32) -> i64 {
        self.modified - i64::from(index) * 1000
    }

    fn item(&mut self, limits: ReadLimits) -> io::Result<Pick> {
        let mut pick = Pick::default();
        let version = self.stream.i32()?;
        if version == -3 {
            // Encrypted with a key only CopyQ holds.
            self.stream.i32()?;
            self.stream.skip_bytes()?;
            return Ok(pick);
        }
        if version != -2 {
            return Err(io::ErrorKind::InvalidData.into());
        }
        let size = self.stream.i32()?;
        for _ in 0..size {
            let mime = decompress_mime(&self.stream.string()?)?;
            let compressed = self.stream.bool()?;
            let (mime, data_file) = match mime.strip_prefix(DATA_FILE) {
                Some(mime) => (mime.to_owned(), true),
                None => (mime, false),
            };
            let limit = if mime.starts_with("image/") {
                limits.image_bytes
            } else {
                limits.text_bytes
            };
            let wanted = matches!(
                mime.as_str(),
                "text/plain" | "text/plain;charset=utf-8" | "text/html" | "text/uri-list"
            ) || mime.starts_with("image/");
            if mime == PINNED || mime == SECRET {
                pick.pinned |= mime == PINNED;
                pick.secret |= mime == SECRET;
                self.stream.skip_bytes()?;
                continue;
            }
            if !wanted || compressed {
                self.stream.skip_bytes()?;
                continue;
            }
            let value = if data_file {
                self.stream
                    .bytes(u64::from(u16::MAX))?
                    .and_then(|path| read_data_file(&media::utf8(path), limit))
            } else {
                self.stream.bytes(limit)?
            };
            let Some(value) = value else {
                pick.too_large = true;
                continue;
            };
            if mime.starts_with("image/") {
                pick.image(Some(value), limits);
                continue;
            }
            let text = media::utf8(value);
            match mime.as_str() {
                "text/html" => pick.html = Some(text),
                "text/uri-list" => pick.files.extend(
                    text.lines()
                        .filter(|line| line.starts_with("file:"))
                        .filter_map(local_path),
                ),
                _ => pick.text = Some(text),
            }
        }
        Ok(pick)
    }
}

/// A value CopyQ moved to its own file, within `limit`.
fn read_data_file(path: &str, limit: u64) -> Option<Vec<u8>> {
    match std::fs::metadata(path) {
        Ok(metadata) if metadata.len() > limit => None,
        _ => Some(std::fs::read(path).unwrap_or_default()),
    }
}

/// CopyQ shortens common MIME prefixes to one hexadecimal digit.
fn decompress_mime(mime: &str) -> io::Result<String> {
    let mut chars = mime.chars();
    let prefix = match chars.next().and_then(|digit| digit.to_digit(16)) {
        Some(0) => "",
        Some(1) => "application/x-copyq-owner-window-title",
        Some(2) => "application/x-copyq-item-notes",
        Some(3) => "application/x-copyq-",
        Some(4) => "text/plain",
        Some(5) => "text/html",
        Some(6) => "text/uri-list",
        Some(7) => "image/",
        Some(8) => "text/",
        Some(9) => "application/",
        Some(10) => "audio/",
        Some(11) => "video/",
        _ => return Err(io::ErrorKind::InvalidData.into()),
    };
    Ok(format!("{prefix}{}", chars.as_str()))
}

#[cfg(test)]
mod tests {
    use super::super::qt_stream::write;
    use super::super::testkit::{clips, png};
    use super::super::{open, ForeignContent, ImportSource};

    fn item(out: &mut Vec<u8>, values: &[(&str, &[u8])]) {
        write::i32(out, -2);
        write::i32(out, values.len() as i32);
        for (mime, value) in values {
            write::string(out, mime);
            out.push(0);
            write::bytes(out, value);
        }
    }

    #[test]
    fn a_tab_yields_text_images_pins_and_skips_encrypted_tabs() {
        let dir = tempfile::tempdir().unwrap();
        let image = dir.path().join("large.dat");
        std::fs::write(&image, png()).unwrap();
        let mut tab = Vec::new();
        write::i32(&mut tab, 3);
        item(&mut tab, &[("4", b"newest note"), ("3item-pinned", b"")]);
        item(
            &mut tab,
            &[("0FILE:image/png", image.to_string_lossy().as_bytes())],
        );
        write::i32(&mut tab, -3);
        write::i32(&mut tab, 3);
        write::bytes(&mut tab, b"xyz");
        std::fs::write(dir.path().join("copyq_tab_JmNsaXBib2FyZA==.dat"), tab).unwrap();
        let mut encrypted = Vec::new();
        write::string(&mut encrypted, "CopyQ_encrypted_tab");
        std::fs::write(dir.path().join("copyq_tab_c2VjcmV0.dat"), encrypted).unwrap();

        let mut reader = open(None, Some(dir.path())).unwrap();
        assert_eq!(reader.source(), ImportSource::Copyq);
        let preview = reader.preview().unwrap();
        assert_eq!(preview.count, 3);
        let (clips, unreadable) = clips(reader.as_mut());
        assert_eq!(unreadable, 1, "the encrypted item");
        assert!(
            matches!(&clips[0].content, ForeignContent::Text { text, .. } if text == "newest note")
        );
        assert!(clips[0].pinned);
        assert_eq!(clips[0].created_at, preview.newest_ms.unwrap());
        assert!(clips[1].created_at < clips[0].created_at);
        assert!(matches!(&clips[1].content, ForeignContent::Image { .. }));
    }
}
