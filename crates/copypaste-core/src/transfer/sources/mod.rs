//! Reading the history other clipboard managers keep on this device.
//!
//! Every store is read, never written: a database is copied to a private
//! temporary folder before it is opened, and a preview opens the original as
//! immutable. Rows stream one at a time; a blob larger than the user's limit
//! is never loaded. A row that cannot be read is counted and skipped.
//! What each source keeps and what is carried over is in `IMPORT.md`.

mod alfred;
mod copyq;
mod ditto;
mod ecopaste;
mod maccy;
mod media;
mod qt_stream;
mod snapshot;

use std::ops::ControlFlow;
use std::path::{Path, PathBuf};

pub use copypaste_ipc::import_sources::{DetectedImportSource, ImportPreview, ImportSource};

/// One clip read from another manager's store.
#[derive(Debug)]
pub struct ForeignClip {
    pub content: ForeignContent,
    pub created_at: i64,
    pub pinned: bool,
    /// The other manager marked the clip sensitive.
    pub secret: bool,
    pub app_id: Option<String>,
    pub app_name: Option<String>,
}

#[derive(Debug)]
pub enum ForeignContent {
    Text {
        text: String,
        content_type: &'static str,
    },
    Image {
        bytes: Vec<u8>,
        content_type: &'static str,
    },
    Files(Vec<PathBuf>),
}

#[derive(Debug)]
pub enum SourceRow {
    Clip(ForeignClip),
    /// Larger than the user's limit, so never loaded.
    TooLarge,
    /// Damaged, encrypted or in a form this build does not read.
    Unreadable,
}

/// The user's per-item limits, applied before a blob is loaded.
#[derive(Debug, Clone, Copy)]
pub struct ReadLimits {
    pub text_bytes: u64,
    pub image_bytes: u64,
    pub decoded_image_bytes: u64,
}

impl ReadLimits {
    #[must_use]
    pub fn from_settings(settings: &copypaste_ipc::ConfigData) -> Self {
        Self {
            text_bytes: settings.capture_limit_bytes(copypaste_ipc::content_type::TEXT),
            image_bytes: settings.capture_limit_bytes(copypaste_ipc::content_type::IMAGE_PNG),
            decoded_image_bytes: u64::from(settings.max_decoded_image_mb) * 1024 * 1024,
        }
    }
}

/// Failures that stop a whole source. Pathless, like every client error.
#[derive(Debug, thiserror::Error)]
pub enum SourceError {
    #[error("the clipboard history was not found")]
    NotFound,
    #[error("the file is not a clipboard history this app can import")]
    Unrecognized,
    #[error("this app is not allowed to read that clipboard history")]
    PermissionDenied,
    #[error("the clipboard history could not be read")]
    Unreadable,
}

impl From<std::io::Error> for SourceError {
    fn from(error: std::io::Error) -> Self {
        match error.kind() {
            std::io::ErrorKind::NotFound => Self::NotFound,
            std::io::ErrorKind::PermissionDenied => Self::PermissionDenied,
            _ => Self::Unreadable,
        }
    }
}

impl From<rusqlite::Error> for SourceError {
    fn from(error: rusqlite::Error) -> Self {
        match error.sqlite_error_code() {
            Some(rusqlite::ErrorCode::PermissionDenied) => Self::PermissionDenied,
            Some(rusqlite::ErrorCode::NotADatabase) => Self::Unrecognized,
            _ => Self::Unreadable,
        }
    }
}

/// One source's store, opened for reading.
pub trait SourceReader {
    fn source(&self) -> ImportSource;
    /// How many clips the store holds and their date range.
    fn preview(&mut self) -> Result<ImportPreview, SourceError>;
    /// Hands every row to `visit` until it breaks.
    fn read(
        &mut self,
        limits: ReadLimits,
        visit: &mut dyn FnMut(SourceRow) -> ControlFlow<()>,
    ) -> Result<(), SourceError>;
}

/// The sources whose store is at its usual place on this device.
#[must_use]
pub fn detect() -> Vec<DetectedImportSource> {
    ImportSource::ALL
        .into_iter()
        .filter(|source| default_location(*source).is_some())
        .map(|source| DetectedImportSource {
            source,
            app_id: app_id(source).map(str::to_owned),
        })
        .collect()
}

/// Opens the store at `path`, or `source`'s at its usual place. Without
/// `source`, the format of `path` decides which manager wrote it.
pub fn open(
    source: Option<ImportSource>,
    path: Option<&Path>,
) -> Result<Box<dyn SourceReader>, SourceError> {
    let path = match (path, source) {
        (Some(path), _) => path.to_path_buf(),
        (None, Some(source)) => default_location(source).ok_or(SourceError::NotFound)?,
        (None, None) => return Err(SourceError::NotFound),
    };
    let metadata = std::fs::metadata(&path)?;
    let tabs = metadata.is_dir() || copyq::is_tab_file(&path);
    match source {
        Some(ImportSource::Copyq) => return Ok(Box::new(copyq::Reader::open(&path)?)),
        None if tabs => return Ok(Box::new(copyq::Reader::open(&path)?)),
        _ if metadata.is_dir() => return Err(SourceError::Unrecognized),
        _ => {}
    }
    let store = snapshot::Snapshot::open(&path)?;
    let source = match source {
        Some(source) => source,
        None => recognize(&store)?,
    };
    Ok(match source {
        ImportSource::Maccy => Box::new(maccy::Reader::new(store)?),
        ImportSource::Alfred => Box::new(alfred::Reader::new(store, &path)?),
        ImportSource::Ditto => Box::new(ditto::Reader::new(store)?),
        ImportSource::Ecopaste => Box::new(ecopaste::Reader::new(store, &path)?),
        ImportSource::Copyq => return Err(SourceError::Unrecognized),
    })
}

fn recognize(store: &snapshot::Snapshot) -> Result<ImportSource, SourceError> {
    if store.has_table("ZHISTORYITEM")? {
        Ok(ImportSource::Maccy)
    } else if store.has_table("clipboard_items")? {
        Ok(ImportSource::Ecopaste)
    } else if store.has_table("Main")? && store.has_table("Data")? {
        Ok(ImportSource::Ditto)
    } else if store.has_column("clipboard", "dataType")? {
        Ok(ImportSource::Alfred)
    } else {
        Err(SourceError::Unrecognized)
    }
}

/// The identifier capture attribution records for the manager itself here.
fn app_id(source: ImportSource) -> Option<&'static str> {
    match source {
        ImportSource::Maccy if cfg!(target_os = "macos") => Some("org.p0deje.Maccy"),
        ImportSource::Alfred if cfg!(target_os = "macos") => Some("com.runningwithcrayons.Alfred"),
        ImportSource::Ditto if cfg!(windows) => Some("ditto.exe"),
        ImportSource::Copyq if cfg!(target_os = "macos") => Some("io.github.hluk.CopyQ"),
        ImportSource::Copyq if cfg!(windows) => Some("copyq.exe"),
        ImportSource::Copyq if cfg!(target_os = "linux") => Some("com.github.hluk.copyq"),
        ImportSource::Ecopaste if cfg!(target_os = "macos") => Some("com.ayangweb.eco-paste"),
        ImportSource::Ecopaste if cfg!(windows) => Some("ecopaste.exe"),
        _ => None,
    }
}

/// The first usual location of `source` that exists on this device.
fn default_location(source: ImportSource) -> Option<PathBuf> {
    let dirs = directories::BaseDirs::new()?;
    let candidates: Vec<PathBuf> = match source {
        ImportSource::Maccy => maccy::locations(dirs.home_dir()),
        ImportSource::Alfred => alfred::locations(dirs.home_dir()),
        ImportSource::Ditto => ditto::locations(dirs.data_dir(), dirs.data_local_dir()),
        ImportSource::Copyq => copyq::locations(&dirs),
        ImportSource::Ecopaste => ecopaste::locations(dirs.data_local_dir()),
    };
    candidates
        .into_iter()
        .find(|path| std::fs::symlink_metadata(probe(path)).is_ok())
}

/// What detection looks at: a sandboxed macOS manager's container folder
/// itself, which any app may see, never a file inside it, which would ask
/// the user for access to another app's data just to list the sources.
fn probe(path: &Path) -> &Path {
    path.ancestors()
        .find(|folder| {
            folder.parent().and_then(Path::file_name) == Some(std::ffi::OsStr::new("Containers"))
        })
        .unwrap_or(path)
}

/// Milliseconds from seconds since 2001-01-01, the Apple reference date.
fn apple_seconds_to_ms(seconds: f64) -> Option<i64> {
    unix_seconds_to_ms(seconds + 978_307_200.0)
}

fn unix_seconds_to_ms(seconds: f64) -> Option<i64> {
    let ms = (seconds * 1000.0).round();
    (ms.is_finite() && ms > 0.0 && ms < i64::MAX as f64).then_some(ms as i64)
}

/// The representations one clip was stored with. Like a capture, the clip
/// becomes the first of: files, plain text, image, rich text, HTML.
#[derive(Default)]
struct Pick {
    files: Vec<PathBuf>,
    text: Option<String>,
    image: Option<(Vec<u8>, &'static str)>,
    rtf: Option<String>,
    html: Option<String>,
    too_large: bool,
    created_at: Option<i64>,
    pinned: bool,
    secret: bool,
    app_id: Option<String>,
    app_name: Option<String>,
}

impl Pick {
    fn into_row(self) -> SourceRow {
        use copypaste_ipc::content_type::{HTML, RICH_TEXT, TEXT};
        let non_blank = |text: Option<String>| text.filter(|text| !text.trim().is_empty());
        let content = if !self.files.is_empty() {
            ForeignContent::Files(self.files)
        } else if let Some(text) = non_blank(self.text) {
            ForeignContent::Text {
                text,
                content_type: TEXT,
            }
        } else if let Some((bytes, content_type)) = self.image {
            ForeignContent::Image {
                bytes,
                content_type,
            }
        } else if let Some(text) = non_blank(self.rtf) {
            ForeignContent::Text {
                text,
                content_type: RICH_TEXT,
            }
        } else if let Some(text) = non_blank(self.html) {
            ForeignContent::Text {
                text,
                content_type: HTML,
            }
        } else if self.too_large {
            return SourceRow::TooLarge;
        } else {
            return SourceRow::Unreadable;
        };
        let Some(created_at) = self.created_at else {
            return SourceRow::Unreadable;
        };
        SourceRow::Clip(ForeignClip {
            content,
            created_at,
            pinned: self.pinned,
            secret: self.secret,
            app_id: self.app_id.filter(|id| !id.is_empty()),
            app_name: self.app_name.filter(|name| !name.is_empty()),
        })
    }

    /// An image representation, or `None` when it was over the limit. PNG is
    /// preferred over any other format, as capture prefers it.
    fn image(&mut self, bytes: Option<Vec<u8>>, limits: ReadLimits) {
        let png = copypaste_ipc::content_type::IMAGE_PNG;
        let Some(bytes) = bytes else {
            self.too_large = true;
            return;
        };
        if matches!(self.image, Some((_, kind)) if kind == png) {
            return;
        }
        if let Some(image) = media::image(bytes, limits) {
            if self.image.is_none() || image.1 == png {
                self.image = Some(image);
            }
        }
    }
}

/// The text a file URL or plain path names, if it is a local absolute path.
fn local_path(entry: &str) -> Option<PathBuf> {
    let entry = entry.trim_matches(|c: char| c == '\0' || c.is_whitespace());
    if entry.starts_with("file:") {
        return url::Url::parse(entry).ok()?.to_file_path().ok();
    }
    let path = PathBuf::from(entry);
    path.is_absolute().then_some(path)
}

#[cfg(test)]
pub(crate) mod testkit;
