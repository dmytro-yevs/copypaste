//! Images and text as other managers store them, in the forms History keeps.

use std::io::{Cursor, Read as _};
use std::path::Path;

use copypaste_ipc::content_type;
use image::{DynamicImage, ImageDecoder, ImageFormat, ImageReader, Limits};

use super::ReadLimits;

/// PNG and TIFF as they are; any other raster format this build decodes is
/// re-encoded as PNG within the decoded-image budget.
pub(super) fn image(bytes: Vec<u8>, limits: ReadLimits) -> Option<(Vec<u8>, &'static str)> {
    let format = image::guess_format(&bytes).ok()?;
    match format {
        ImageFormat::Png => Some((bytes, content_type::IMAGE_PNG)),
        ImageFormat::Tiff => Some((bytes, content_type::IMAGE_TIFF)),
        _ => {
            let mut reader = ImageReader::with_format(Cursor::new(bytes.as_slice()), format);
            reader.limits(decode_limits(limits));
            png(reader.decode().ok()?)
        }
    }
}

/// A Windows `CF_DIB`: a bitmap without its file header.
pub(super) fn dib(bytes: &[u8], limits: ReadLimits) -> Option<(Vec<u8>, &'static str)> {
    let mut decoder =
        image::codecs::bmp::BmpDecoder::new_without_file_header(Cursor::new(bytes)).ok()?;
    decoder.set_limits(decode_limits(limits)).ok()?;
    png(DynamicImage::from_decoder(decoder).ok()?)
}

fn png(image: DynamicImage) -> Option<(Vec<u8>, &'static str)> {
    let mut out = Cursor::new(Vec::new());
    image.write_to(&mut out, ImageFormat::Png).ok()?;
    Some((out.into_inner(), content_type::IMAGE_PNG))
}

fn decode_limits(limits: ReadLimits) -> Limits {
    let mut decode = Limits::default();
    decode.max_alloc = Some(limits.decoded_image_bytes);
    decode
}

/// A regular file's bytes, or `None` when it is over `limit`. A missing,
/// unreadable or special file reads as empty, which no format accepts. The
/// read stays bounded even if the file grows after its size was checked.
pub(super) fn file_within(path: &Path, limit: u64) -> Option<Vec<u8>> {
    match std::fs::metadata(path) {
        Ok(metadata) if !metadata.is_file() => return Some(Vec::new()),
        Ok(metadata) if metadata.len() > limit => return None,
        Ok(_) => {}
        Err(_) => return Some(Vec::new()),
    }
    let mut bytes = Vec::new();
    let read = std::fs::File::open(path)
        .and_then(|file| file.take(limit.saturating_add(1)).read_to_end(&mut bytes));
    match read {
        Ok(_) if bytes.len() as u64 > limit => None,
        Ok(_) => Some(bytes),
        Err(_) => Some(Vec::new()),
    }
}

/// Bytes stored as text, decoded the way capture decodes a clipboard read.
pub(super) fn utf8(bytes: Vec<u8>) -> String {
    String::from_utf8(bytes)
        .unwrap_or_else(|error| String::from_utf8_lossy(error.as_bytes()).into_owned())
}

/// NUL-terminated UTF-16LE, as Windows keeps `CF_UNICODETEXT`.
pub(super) fn utf16le(bytes: &[u8]) -> String {
    let units: Vec<u16> = bytes
        .chunks_exact(2)
        .map(|pair| u16::from_le_bytes([pair[0], pair[1]]))
        .take_while(|unit| *unit != 0)
        .collect();
    String::from_utf16_lossy(&units)
}

#[cfg(test)]
mod tests {
    use super::file_within;

    #[test]
    fn a_file_read_is_bounded_and_skips_special_files() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("image.png");
        std::fs::write(&path, [1_u8; 16]).unwrap();
        assert_eq!(file_within(&path, 16), Some(vec![1; 16]));
        assert_eq!(file_within(&path, 15), None);
        assert_eq!(file_within(dir.path(), 16), Some(Vec::new()));
        #[cfg(unix)]
        assert_eq!(
            file_within(std::path::Path::new("/dev/zero"), 16),
            Some(Vec::new())
        );
    }
}
