//! Images and text as other managers store them, in the forms History keeps.

use std::io::Cursor;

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
