//! Tiny synthetic stores for the reader tests. Test-only.

use std::ops::ControlFlow;
use std::path::PathBuf;

use super::{ForeignClip, ReadLimits, SourceReader, SourceRow};

pub(crate) const LIMITS: ReadLimits = ReadLimits {
    text_bytes: 1 << 20,
    image_bytes: 1 << 20,
    decoded_image_bytes: 16 << 20,
};

/// A SQLite store named `name` in a fresh folder, built by `sql`.
pub(crate) fn store(name: &str, sql: &str) -> (tempfile::TempDir, PathBuf) {
    let dir = tempfile::tempdir().unwrap();
    let path = dir.path().join(name);
    rusqlite::Connection::open(&path)
        .unwrap()
        .execute_batch(sql)
        .unwrap();
    (dir, path)
}

/// Every clip the reader yields, and how many rows it could not read.
pub(crate) fn clips(reader: &mut dyn SourceReader) -> (Vec<ForeignClip>, usize) {
    let mut clips = Vec::new();
    let mut unreadable = 0;
    reader
        .read(LIMITS, &mut |row| {
            match row {
                SourceRow::Clip(clip) => clips.push(clip),
                SourceRow::TooLarge | SourceRow::Unreadable => unreadable += 1,
            }
            ControlFlow::Continue(())
        })
        .unwrap();
    (clips, unreadable)
}

/// A one-pixel PNG.
pub(crate) fn png() -> Vec<u8> {
    let mut out = std::io::Cursor::new(Vec::new());
    image::DynamicImage::new_rgb8(1, 1)
        .write_to(&mut out, image::ImageFormat::Png)
        .unwrap();
    out.into_inner()
}
