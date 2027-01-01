//! Windows bitmap paste-back for stored images.
//!
//! Every decode is bounded by `max_decoded_image_mb`; synced or imported image
//! metadata cannot be trusted to describe the allocation it will require.

use std::borrow::Cow;
use std::io::{BufReader, Cursor, Read, Seek, SeekFrom, Write};

use image::{DynamicImage, ImageDecoder, ImageError, ImageFormat, ImageReader, Limits, RgbImage};

pub(super) enum CapturedImage {
    Image(Vec<u8>),
    TooLarge(u64),
    DecodedTooLarge,
    Invalid,
}

/// The most a stored image may decode to for paste-back, in megabytes: enough
/// for an 8K screen. A larger one is offered as its file.
pub(super) const PASTE_DECODED_IMAGE_MB: u32 = 256;

/// Publish the original native representation as well as a bitmap for older
/// Windows applications. The bitmap alone loses alpha, colour depth and TIFF
/// metadata that the macOS paste-back preserves.
pub(super) struct PasteImage<'a> {
    /// Encodings by content type, the stored one first when Windows names it.
    /// A PNG is always among them, so applications that read only PNG keep
    /// transparency.
    pub(super) encoded: Vec<(&'static str, Cow<'a, [u8]>)>,
    pub(super) bitmap: Vec<u8>,
}

pub(super) fn paste_image<'a>(
    encoded: &'a [u8],
    content_type: &str,
    decoded_memory_mb: u32,
) -> Option<PasteImage<'a>> {
    use copypaste_ipc::content_type::{IMAGE_GIF, IMAGE_JPEG, IMAGE_PNG, IMAGE_TIFF};
    let format = image::guess_format(encoded).ok()?;
    let stored = match (content_type, format) {
        (IMAGE_PNG, ImageFormat::Png) => Some(IMAGE_PNG),
        (IMAGE_TIFF, ImageFormat::Tiff) => Some(IMAGE_TIFF),
        (IMAGE_GIF, ImageFormat::Gif) => Some(IMAGE_GIF),
        (IMAGE_JPEG, ImageFormat::Jpeg) => Some(IMAGE_JPEG),
        (IMAGE_PNG | IMAGE_TIFF, _) => return None,
        _ => None,
    };
    let image = guess_and_decode(encoded, decoded_memory_mb)?;
    let mut offered: Vec<(&'static str, Cow<'a, [u8]>)> = stored
        .map(|kind| (kind, Cow::Borrowed(encoded)))
        .into_iter()
        .collect();
    if stored != Some(IMAGE_PNG) {
        let mut png = Vec::new();
        image
            .write_to(&mut Cursor::new(&mut png), ImageFormat::Png)
            .ok()?;
        offered.push((IMAGE_PNG, Cow::Owned(png)));
    }
    let bitmap = encode_bitmap(image.into_rgb8())?;
    Some(PasteImage {
        encoded: offered,
        bitmap,
    })
}

/// A stored image, as the bitmap `SetClipboardData` wants.
///
/// Flattened to 8-bit RGB: `CreateDIBitmap` is fed a `BI_RGB` header, and an
/// alpha channel that the clipboard cannot carry is better dropped here than
/// reinterpreted as colour by whichever application pastes it.
#[cfg(test)]
pub(super) fn to_bitmap(encoded: &[u8], decoded_memory_mb: u32) -> Option<Vec<u8>> {
    let image = guess_and_decode(encoded, decoded_memory_mb)?;
    encode_bitmap(image.into_rgb8())
}

/// Verify a registered image representation before retaining its compressed
/// bytes. A tiny image can describe an unbounded decoded bitmap, so the
/// capture boundary enforces the same decoded-memory limit as paste-back.
/// A PNG is sized from its header and its image data is then validated one
/// row at a time; the TIFF decoder charges its own buffers to the limit, so
/// only a full decode matches it.
pub(super) fn checked_image(
    encoded: Vec<u8>,
    format: ImageFormat,
    decoded_memory_mb: u32,
) -> CapturedImage {
    let checked = match format {
        ImageFormat::Png => check_decoded_size(&encoded, format, decoded_memory_mb)
            .and_then(|()| drain_png_rows(&encoded, decoded_memory_mb)),
        _ => decode(Cursor::new(&encoded), format, decoded_memory_mb).map(drop),
    };
    match checked {
        Ok(_) => CapturedImage::Image(encoded),
        Err(ImageError::Limits(_)) => CapturedImage::DecodedTooLarge,
        Err(_) => CapturedImage::Invalid,
    }
}

/// Convert a `CF_DIB` payload into the PNG representation CopyPaste stores.
///
/// `BmpDecoder::new_without_file_header` is image-rs's native DIB path. The
/// clipboard API exposes its allocation size before `get_vec` copies it; this
/// helper applies the decoded-memory cap before image-rs allocates pixels.
pub(super) fn png_from_dib(
    dib: Vec<u8>,
    decoded_memory_mb: u32,
    encoded_cap: u64,
) -> CapturedImage {
    let decoded = decode_dib(&dib, decoded_memory_mb);
    drop(dib);
    match decoded {
        Ok(image) => encode_png_bounded(image, encoded_cap),
        Err(ImageError::Limits(_)) => CapturedImage::DecodedTooLarge,
        Err(_) => CapturedImage::Invalid,
    }
}

fn decode_dib(dib: &[u8], decoded_memory_mb: u32) -> image::ImageResult<DynamicImage> {
    let header_size = dib
        .get(..4)
        .map(|bytes| u32::from_le_bytes(bytes.try_into().unwrap()));
    let canonical_bitfields = match header_size {
        Some(size @ (108 | 124)) => dib.get(..size as usize).is_some_and(|header| {
            let field = |offset| u32::from_le_bytes(header[offset..offset + 4].try_into().unwrap());
            field(16) == 3 && field(32) == 0 && !matches!(field(56), 0x4d424544 | 0x4c494e4b)
        }),
        _ => false,
    };
    if canonical_bitfields {
        // image-rs 0.25.10's headerless path skips 12 external bit-mask bytes
        // even for V4/V5, whose masks are inside the header. An explicit BMP
        // pixel offset makes its normal decoder seek to the actual pixels.
        // Restrict this workaround to screenshots without a colour table or
        // embedded/linked profile. Other layouts keep the maintained decoder
        // path. The virtual prefix avoids copying the large DIB again.
        let reader = DibWithFileHeader::new(dib, header_size.unwrap());
        let decoder = image::codecs::bmp::BmpDecoder::new(BufReader::new(reader))?;
        return decode_bitmap(decoder, decoded_memory_mb);
    }
    let decoder = image::codecs::bmp::BmpDecoder::new_without_file_header(Cursor::new(dib))?;
    decode_bitmap(decoder, decoded_memory_mb)
}

fn decode_bitmap(
    mut decoder: impl ImageDecoder,
    decoded_memory_mb: u32,
) -> image::ImageResult<DynamicImage> {
    let mut limits = limits(decoded_memory_mb);
    limits.reserve(decoder.total_bytes())?;
    decoder.set_limits(limits)?;
    DynamicImage::from_decoder(decoder)
}

struct DibWithFileHeader<'a> {
    header: [u8; 14],
    dib: &'a [u8],
    position: u64,
}

impl<'a> DibWithFileHeader<'a> {
    fn new(dib: &'a [u8], pixel_offset: u32) -> Self {
        let mut header = [0; 14];
        header[..2].copy_from_slice(b"BM");
        header[10..14].copy_from_slice(&(14 + pixel_offset).to_le_bytes());
        Self {
            header,
            dib,
            position: 0,
        }
    }
}

impl Read for DibWithFileHeader<'_> {
    fn read(&mut self, output: &mut [u8]) -> std::io::Result<usize> {
        let source = if self.position < 14 {
            &self.header[self.position as usize..]
        } else {
            self.dib
                .get(usize::try_from(self.position - 14).unwrap_or(usize::MAX)..)
                .unwrap_or_default()
        };
        let count = output.len().min(source.len());
        output[..count].copy_from_slice(&source[..count]);
        self.position += count as u64;
        Ok(count)
    }
}

impl Seek for DibWithFileHeader<'_> {
    fn seek(&mut self, position: SeekFrom) -> std::io::Result<u64> {
        let position = match position {
            SeekFrom::Start(offset) => i128::from(offset),
            SeekFrom::Current(offset) => i128::from(self.position) + i128::from(offset),
            SeekFrom::End(offset) => self.dib.len() as i128 + 14 + i128::from(offset),
        };
        self.position = u64::try_from(position).map_err(|_| {
            std::io::Error::new(std::io::ErrorKind::InvalidInput, "invalid bitmap seek")
        })?;
        Ok(self.position)
    }
}

fn guess_and_decode(bytes: &[u8], decoded_memory_mb: u32) -> Option<DynamicImage> {
    let mut reader = ImageReader::new(Cursor::new(bytes))
        .with_guessed_format()
        .ok()?;
    reader.limits(limits(decoded_memory_mb));
    reader.decode().ok()
}

fn decode(
    bytes: Cursor<impl AsRef<[u8]>>,
    format: ImageFormat,
    decoded_memory_mb: u32,
) -> image::ImageResult<DynamicImage> {
    let mut reader = ImageReader::with_format(bytes, format);
    reader.limits(limits(decoded_memory_mb));
    reader.decode()
}

fn check_decoded_size(
    bytes: &[u8],
    format: ImageFormat,
    decoded_memory_mb: u32,
) -> image::ImageResult<()> {
    let mut reader = ImageReader::with_format(Cursor::new(bytes), format);
    reader.limits(limits(decoded_memory_mb));
    let decoder = reader.into_decoder()?;
    limits(decoded_memory_mb).reserve(decoder.total_bytes())
}

/// The rows `PngDecoder::read_image` would decode, with its settings, into one
/// reused row buffer.
fn drain_png_rows(bytes: &[u8], decoded_memory_mb: u32) -> image::ImageResult<()> {
    let max_bytes = usize::try_from(limits(decoded_memory_mb).max_alloc.unwrap_or(u64::MAX))
        .unwrap_or(usize::MAX);
    let mut decoder =
        png::Decoder::new_with_limits(Cursor::new(bytes), png::Limits { bytes: max_bytes });
    decoder.set_ignore_text_chunk(false);
    decoder.set_transformations(png::Transformations::EXPAND);
    let drained = decoder.read_info().and_then(|mut reader| {
        while reader.next_row()?.is_some() {}
        Ok(())
    });
    drained.map_err(|error| match error {
        png::DecodingError::LimitsExceeded => ImageError::Limits(
            image::error::LimitError::from_kind(image::error::LimitErrorKind::InsufficientMemory),
        ),
        error => ImageError::IoError(std::io::Error::new(std::io::ErrorKind::InvalidData, error)),
    })
}

fn limits(decoded_memory_mb: u32) -> Limits {
    let mut limits = Limits::default();
    limits.max_alloc = Some(u64::from(decoded_memory_mb).saturating_mul(1024 * 1024));
    limits
}

#[cfg(test)]
fn encode(image: DynamicImage, format: ImageFormat) -> Option<Vec<u8>> {
    let mut encoded = Vec::new();
    image
        .write_to(&mut Cursor::new(&mut encoded), format)
        .ok()?;
    Some(encoded)
}

fn encode_bitmap(image: RgbImage) -> Option<Vec<u8>> {
    let row = (u64::from(image.width()) * 3).next_multiple_of(4);
    let size = row
        .checked_mul(u64::from(image.height()))
        .and_then(|pixels| usize::try_from(pixels.checked_add(54)?).ok())?;
    let mut encoded = Vec::with_capacity(size);
    image
        .write_to(&mut Cursor::new(&mut encoded), ImageFormat::Bmp)
        .ok()?;
    Some(encoded)
}

fn encode_png_bounded(image: DynamicImage, cap: u64) -> CapturedImage {
    let mut encoded = BoundedVec::new(cap);
    match image.write_to(&mut encoded, ImageFormat::Png) {
        Ok(()) => CapturedImage::Image(encoded.into_inner()),
        Err(_) => encoded
            .exceeded()
            .map(CapturedImage::TooLarge)
            .unwrap_or(CapturedImage::Invalid),
    }
}

struct BoundedVec {
    bytes: Vec<u8>,
    cap: u64,
    position: u64,
    exceeded: Option<u64>,
}

impl BoundedVec {
    fn new(cap: u64) -> Self {
        Self {
            bytes: Vec::new(),
            cap,
            position: 0,
            exceeded: None,
        }
    }

    fn into_inner(self) -> Vec<u8> {
        self.bytes
    }

    fn exceeded(&self) -> Option<u64> {
        self.exceeded
    }
}

impl Write for BoundedVec {
    fn write(&mut self, bytes: &[u8]) -> std::io::Result<usize> {
        let end = self.position.saturating_add(bytes.len() as u64);
        if end > self.cap {
            self.exceeded = Some(end);
            return Err(std::io::Error::new(
                std::io::ErrorKind::WriteZero,
                "encoded image exceeds the capture limit",
            ));
        }
        let end = usize::try_from(end).map_err(|_| {
            std::io::Error::new(std::io::ErrorKind::WriteZero, "encoded image is too large")
        })?;
        let start = self.position as usize;
        if end > self.bytes.len() {
            self.bytes.resize(end, 0);
        }
        self.bytes[start..end].copy_from_slice(bytes);
        self.position = end as u64;
        Ok(bytes.len())
    }

    fn flush(&mut self) -> std::io::Result<()> {
        Ok(())
    }
}

impl Seek for BoundedVec {
    fn seek(&mut self, position: SeekFrom) -> std::io::Result<u64> {
        let base = match position {
            SeekFrom::Start(position) => 0i128.checked_add(position as i128),
            SeekFrom::Current(offset) => (self.position as i128).checked_add(offset as i128),
            SeekFrom::End(offset) => (self.bytes.len() as i128).checked_add(offset as i128),
        }
        .ok_or_else(|| std::io::Error::new(std::io::ErrorKind::InvalidInput, "invalid seek"))?;
        let position = u64::try_from(base)
            .map_err(|_| std::io::Error::new(std::io::ErrorKind::InvalidInput, "invalid seek"))?;
        if position > self.cap {
            self.exceeded = Some(position);
            return Err(std::io::Error::new(
                std::io::ErrorKind::WriteZero,
                "encoded image exceeds the capture limit",
            ));
        }
        self.position = position;
        Ok(position)
    }
}

#[cfg(test)]
mod tests {
    use image::{ImageBuffer, Rgb};

    use super::*;

    fn png(width: u32, height: u32) -> Vec<u8> {
        let image = ImageBuffer::from_pixel(width, height, Rgb([0x24u8, 0x65, 0xa8]));
        encode(DynamicImage::ImageRgb8(image), ImageFormat::Png).unwrap()
    }

    #[test]
    fn a_stored_png_becomes_a_bitmap_the_clipboard_can_take() {
        let bmp = to_bitmap(&png(8, 8), 50).expect("the png must transcode");
        assert_eq!(&bmp[..2], b"BM");
    }

    /// The budget is the whole reason this goes through `ImageReader` rather
    /// than `image::load_from_memory`: any application can put a bitmap on the
    /// clipboard claiming dimensions that would allocate gigabytes.
    #[test]
    fn an_image_beyond_the_decoded_budget_is_refused_rather_than_allocated() {
        let image = png(1024, 1024);
        assert!(to_bitmap(&image, 1).is_none());
        assert!(to_bitmap(&image, 50).is_some());
    }

    #[test]
    fn a_payload_that_is_not_an_image_is_refused() {
        assert!(to_bitmap(b"not an image", 50).is_none());
    }

    #[test]
    fn png_paste_back_retains_transparency_and_the_original_bytes() {
        let image = ImageBuffer::from_pixel(2, 2, image::Rgba([17u8, 34, 51, 63]));
        let encoded = encode(DynamicImage::ImageRgba8(image), ImageFormat::Png).unwrap();
        let prepared = paste_image(&encoded, copypaste_ipc::content_type::IMAGE_PNG, 50)
            .expect("prepare the native image and bitmap fallback");
        assert_eq!(
            prepared.encoded,
            [(
                copypaste_ipc::content_type::IMAGE_PNG,
                Cow::Borrowed(&encoded[..])
            )]
        );
        assert_eq!(
            image::load_from_memory(&prepared.encoded[0].1)
                .unwrap()
                .into_rgba8()
                .get_pixel(0, 0)
                .0,
            [17, 34, 51, 63]
        );
        let fallback = image::load_from_memory(&prepared.bitmap).unwrap();
        assert_eq!((fallback.width(), fallback.height()), (2, 2));
        assert_eq!(fallback.into_rgb8().get_pixel(0, 0).0, [17, 34, 51]);
    }

    #[test]
    fn tiff_paste_back_retains_the_original_representation() {
        let image = ImageBuffer::from_pixel(2, 2, image::Rgba([17u16, 34, 51, 12345]));
        let encoded = encode(DynamicImage::ImageRgba16(image), ImageFormat::Tiff).unwrap();
        let prepared = paste_image(&encoded, copypaste_ipc::content_type::IMAGE_TIFF, 50)
            .expect("prepare the native TIFF and bitmap fallback");
        assert_eq!(
            prepared.encoded[0],
            (
                copypaste_ipc::content_type::IMAGE_TIFF,
                Cow::Borrowed(&encoded[..])
            )
        );
        assert_eq!(
            image::load_from_memory(&prepared.encoded[0].1)
                .unwrap()
                .into_rgba16()
                .get_pixel(0, 0)
                .0,
            [17, 34, 51, 12345]
        );
    }

    #[test]
    fn image_paste_back_still_enforces_the_decoded_budget() {
        assert!(paste_image(&png(1024, 1024), "image/png", 1).is_none());
        assert!(paste_image(b"invalid", "image/png", 50).is_none());
    }

    #[test]
    fn a_5k_screenshot_can_be_pasted_back() {
        let image = ImageBuffer::from_pixel(5120, 2880, image::Rgba([17u8, 34, 51, 255]));
        let encoded = encode(DynamicImage::ImageRgba8(image), ImageFormat::Png).unwrap();
        assert!(paste_image(&encoded, "image/png", PASTE_DECODED_IMAGE_MB).is_some());
    }

    #[test]
    fn native_image_format_must_match_the_declared_clipboard_type() {
        assert!(paste_image(&png(2, 2), copypaste_ipc::content_type::IMAGE_TIFF, 50).is_none());
        let tiff = encode(
            DynamicImage::ImageRgb8(ImageBuffer::from_pixel(2, 2, Rgb([1u8, 2, 3]))),
            ImageFormat::Tiff,
        )
        .unwrap();
        assert!(paste_image(&tiff, copypaste_ipc::content_type::IMAGE_PNG, 50).is_none());
    }

    #[test]
    fn synced_jpeg_gif_and_webp_images_can_be_pasted_on_windows() {
        use copypaste_ipc::content_type::{IMAGE_GIF, IMAGE_JPEG, IMAGE_PNG};
        for (format, content_type, offered) in [
            (ImageFormat::Jpeg, IMAGE_JPEG, &[IMAGE_JPEG, IMAGE_PNG][..]),
            (ImageFormat::Gif, IMAGE_GIF, &[IMAGE_GIF, IMAGE_PNG][..]),
            (ImageFormat::WebP, "image/webp", &[IMAGE_PNG][..]),
        ] {
            let image = DynamicImage::ImageRgb8(ImageBuffer::from_pixel(3, 2, Rgb([17u8, 34, 51])));
            let encoded = encode(image, format).expect("encode the interoperability fixture");
            let prepared = paste_image(&encoded, content_type, 50)
                .expect("every image kind supported by macOS paste-back must work on Windows");
            assert_eq!(
                prepared
                    .encoded
                    .iter()
                    .map(|(kind, _)| *kind)
                    .collect::<Vec<_>>(),
                offered
            );
            for (_, representation) in &prepared.encoded {
                let decoded = image::load_from_memory(representation).unwrap();
                assert_eq!((decoded.width(), decoded.height()), (3, 2));
            }
            let fallback = image::load_from_memory(&prepared.bitmap).unwrap();
            assert_eq!((fallback.width(), fallback.height()), (3, 2));
        }
    }

    #[test]
    fn truncated_v5_headers_are_rejected_without_panicking() {
        let mut dib = [0; 124];
        dib[..4].copy_from_slice(&124u32.to_le_bytes());
        dib[16..20].copy_from_slice(&3u32.to_le_bytes());
        for end in 0..dib.len() {
            assert!(matches!(
                png_from_dib(dib[..end].to_vec(), 50, 1024),
                CapturedImage::Invalid
            ));
        }
    }

    #[test]
    fn virtual_bitmap_prefix_preserves_read_and_seek_boundaries() {
        let dib = [17, 34, 51, 63];
        let mut reader = DibWithFileHeader::new(&dib, 124);
        let mut bytes = Vec::new();
        reader.read_to_end(&mut bytes).unwrap();
        assert_eq!(&bytes[..2], b"BM");
        assert_eq!(&bytes[10..14], &138u32.to_le_bytes());
        assert_eq!(&bytes[14..], &dib);
        assert_eq!(reader.seek(SeekFrom::End(-4)).unwrap(), 14);
        let mut pixel = [0; 4];
        reader.read_exact(&mut pixel).unwrap();
        assert_eq!(pixel, dib);
        assert_eq!(reader.seek(SeekFrom::Start(13)).unwrap(), 13);
        let mut boundary = [0; 2];
        reader.read_exact(&mut boundary).unwrap();
        assert_eq!(boundary, [0, 17]);
        assert!(reader.seek(SeekFrom::Current(-16)).is_err());
        assert_eq!(reader.stream_position().unwrap(), 15);
        reader.seek(SeekFrom::Start(u64::MAX)).unwrap();
        assert_eq!(reader.read(&mut pixel).unwrap(), 0);
        assert!(reader.seek(SeekFrom::Current(1)).is_err());
    }

    #[test]
    fn a_native_dib_becomes_a_png() {
        let bitmap = to_bitmap(&png(8, 8), 50).unwrap();
        let CapturedImage::Image(png) = png_from_dib(bitmap[14..].to_vec(), 50, 4 * 1024 * 1024)
        else {
            panic!("a DIB made by the maintained bitmap codec must decode");
        };
        assert!(png.starts_with(b"\x89PNG"));
    }

    #[test]
    fn a_native_dib_over_the_decoded_budget_is_refused() {
        let bitmap = to_bitmap(&png(1024, 1024), 50).unwrap();
        assert!(matches!(
            png_from_dib(bitmap[14..].to_vec(), 1, 4 * 1024 * 1024),
            CapturedImage::DecodedTooLarge
        ));
    }

    #[test]
    fn a_registered_png_over_the_decoded_budget_is_refused() {
        assert!(matches!(
            checked_image(png(1024, 1024), ImageFormat::Png, 1),
            CapturedImage::DecodedTooLarge
        ));
    }

    #[test]
    fn a_truncated_dib_does_not_reach_the_decoder() {
        assert!(matches!(
            png_from_dib(vec![40, 0, 0, 0], 50, 4 * 1024 * 1024),
            CapturedImage::Invalid
        ));
    }
}
