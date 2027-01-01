//! Reading every form of one clipboard change.
//!
//! Separate from the poll protocol because the two change for different
//! reasons: this owns the format vocabulary and the pre-read size gates, the
//! parent owns the change cursor and the gates that decide whether to read at
//! all. It holds no state, so an oversized copy is reported here and counted
//! there (I-39) rather than growing a second counter.
//!
//! The reader owns the clipboard guard and closes it as soon as the native
//! bytes of every planned form have been copied. Decoding and normalization
//! must not prevent other applications from copying or pasting.

use clipboard_win::{formats, raw, Clipboard};
use copypaste_ipc::content_type::{
    FILE, HTML, IMAGE_GIF, IMAGE_JPEG, IMAGE_PNG, IMAGE_TIFF, RICH_TEXT, TEXT, URI_LIST,
};
use image::ImageFormat;
use tracing::debug;
use typed_path::{Utf8WindowsPath, Utf8WindowsPrefix};

use crate::clipboard::spill::Spill;
use crate::clipboard::CapturePolicy;

use super::transcode::{self, CapturedImage};

/// Allowance on the pre-read gates of textual formats, in bytes. See [`gate`].
const SIZE_SLACK: u64 = 4096;

/// A native clipboard format, by what it carries.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum Source {
    Files,
    Text,
    Html,
    RichText,
    Link,
    Png,
    Gif,
    Jpeg,
    Tiff,
    /// `CF_DIBV5` or `CF_DIB`, kept as a PNG.
    Bitmap,
}

/// The shared content type each native format carries, in probe order. A
/// bitmap is not listed: see [`offers`].
const SOURCES: [(Source, &str); 9] = [
    (Source::Files, FILE),
    (Source::Text, TEXT),
    (Source::Html, HTML),
    (Source::RichText, RICH_TEXT),
    (Source::Link, URI_LIST),
    (Source::Png, IMAGE_PNG),
    (Source::Gif, IMAGE_GIF),
    (Source::Jpeg, IMAGE_JPEG),
    (Source::Tiff, IMAGE_TIFF),
];

/// The native format a shared content type is written as.
pub(super) fn source(content_type: &str) -> Option<Source> {
    SOURCES
        .iter()
        .find(|(_, kind)| *kind == content_type)
        .map(|(source, _)| *source)
}

/// Clipboard atoms registered once when the backend starts. They are stable for
/// the process lifetime and probing them does not materialise clipboard data.
pub(super) struct RegisteredFormats {
    excluded: Option<u32>,
    concealed: Option<u32>,
    transient: Option<u32>,
    history: Option<u32>,
    html: Option<u32>,
    rtf: Option<u32>,
    link: Option<u32>,
    png: Option<u32>,
    gif: Option<u32>,
    jpeg: Option<u32>,
    tiff: Option<u32>,
    ole: Option<u32>,
}

impl RegisteredFormats {
    /// Whether an OLE writer has rendered its whole copy. OLE keeps the window
    /// that renders it in this format, and zero after `OleFlushClipboard`.
    pub(super) fn flushed(&self) -> bool {
        let mut window = [0u8; size_of::<usize>()];
        self.ole
            .filter(|format| raw::is_format_avail(*format))
            .is_some_and(|format| raw::get(format, &mut window).is_ok() && window == [0; _])
    }

    pub(super) fn privacy(&self) -> copypaste_ipc::ClipboardPrivacy {
        if [self.excluded, self.concealed, self.transient, self.history]
            .iter()
            .any(Option::is_none)
        {
            return copypaste_ipc::ClipboardPrivacy {
                secret: true,
                transient: true,
            };
        }
        let present = |format: Option<u32>| format.is_some_and(raw::is_format_avail);
        let excluded_from_history = self
            .history
            .filter(|format| raw::is_format_avail(*format))
            .is_some_and(|format| {
                let mut value = [0u8; 4];
                raw::size(format).map(|size| size.get()) != Some(value.len())
                    || raw::get(format, &mut value).ok() != Some(value.len())
                    || u32::from_le_bytes(value) == 0
            });
        copypaste_ipc::ClipboardPrivacy {
            secret: present(self.excluded) || present(self.concealed),
            transient: present(self.transient) || excluded_from_history,
        }
    }

    pub(super) fn register() -> Self {
        let register = |name| raw::register_format(name).map(|format| format.get());
        Self {
            excluded: register("ExcludeClipboardContentFromMonitorProcessing"),
            concealed: register("org.nspasteboard.ConcealedType"),
            transient: register("org.nspasteboard.TransientType"),
            history: register("CanIncludeInClipboardHistory"),
            html: register("HTML Format"),
            rtf: register("Rich Text Format"),
            link: register("UniformResourceLocatorW"),
            png: register("PNG"),
            gif: register("GIF"),
            jpeg: register("JFIF"),
            tiff: register("TIFF"),
            ole: register("DataObject"),
        }
    }

    /// The native format `source` is read from and written as.
    pub(super) fn format(&self, source: Source) -> Option<u32> {
        match source {
            Source::Files => Some(formats::CF_HDROP),
            Source::Text => Some(formats::CF_UNICODETEXT),
            Source::Html => self.html,
            Source::RichText => self.rtf,
            Source::Link => self.link,
            Source::Png => self.png,
            Source::Gif => self.gif,
            Source::Jpeg => self.jpeg,
            Source::Tiff => self.tiff,
            Source::Bitmap => Some(formats::CF_DIB),
        }
    }

    /// The format `source` is read from, when the clipboard offers it.
    /// `CF_DIBV5` is preferred: it can carry an alpha channel.
    fn offered(&self, source: Source) -> Option<u32> {
        if source == Source::Bitmap {
            return [formats::CF_DIBV5, formats::CF_DIB]
                .into_iter()
                .find(|format| raw::is_format_avail(*format));
        }
        self.format(source)
            .filter(|format| raw::is_format_avail(*format))
    }
}

/// One offered native format and the shared content type it is read as.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct Offer {
    content_type: &'static str,
    source: Source,
    format: u32,
}

/// Every shared content type a change offers. Windows synthesises a bitmap
/// beside every picture, so a bitmap stands in for a PNG only when no encoded
/// image is offered.
fn offers(offered: impl Fn(Source) -> Option<u32>) -> Vec<Offer> {
    let mut offers: Vec<Offer> = SOURCES
        .into_iter()
        .filter_map(|(source, content_type)| {
            Some(Offer {
                content_type,
                source,
                format: offered(source)?,
            })
        })
        .collect();
    if !offers.iter().any(|offer| is_image(offer.content_type)) {
        offers.extend(offered(Source::Bitmap).map(|format| Offer {
            content_type: IMAGE_PNG,
            source: Source::Bitmap,
            format,
        }));
    }
    offers
}

fn is_image(content_type: &str) -> bool {
    matches!(
        copypaste_ipc::content_type::classify(content_type),
        copypaste_ipc::ContentClass::Image
    )
}

pub(super) enum Reading {
    /// Copied files, which stand alone.
    Files {
        path: std::path::PathBuf,
        metadata: copypaste_core::FileMetadata,
        more: Vec<copypaste_core::FileMetadata>,
    },
    /// Every other form of the copy.
    Forms(Forms),
    /// A file list too large to copy. The caller counts it (I-39 / §6.5).
    TooLarge {
        bytes: u64,
        cap: u64,
    },
    /// Everything was offered and nothing could be read.
    Unrendered,
    Nothing,
}

/// The forms of one copy, read and converted.
#[derive(Default)]
pub(super) struct Forms {
    /// Each within its inline cap, in plan order.
    pub(super) read: Vec<copypaste_core::Representation>,
    /// The first form, in plan order, over its inline cap.
    pub(super) oversized: Option<Oversized>,
    /// The decoded-memory budget an image exceeded, in megabytes.
    pub(super) decoded_too_large: Option<u32>,
}

/// A form over its inline cap, which may still be kept as a file.
pub(super) struct Oversized {
    offer: Offer,
    /// Converted when it was copied, native otherwise.
    pub(super) size: u64,
    pub(super) cap: u64,
    /// The converted bytes, when they were produced in full.
    pub(super) bytes: Option<Vec<u8>>,
}

impl Oversized {
    pub(super) fn content_type(&self) -> &'static str {
        self.offer.content_type
    }
}

/// Read every form [`read_plan`] picks from what the clipboard offers. A file
/// list stands alone; every other form is copied behind its pre-read gate and
/// converted once the clipboard is closed.
///
/// [`read_plan`]: copypaste_core::representations::read_plan
pub(super) fn representations(
    policy: CapturePolicy<'_>,
    registered: &RegisteredFormats,
    clipboard: Clipboard,
) -> Reading {
    let offers = offers(|source| registered.offered(source));
    let plan =
        copypaste_core::representations::read_plan(offers.iter().map(|offer| offer.content_type));
    if plan == [FILE] {
        return file(policy, clipboard);
    }
    let copies: Vec<(Offer, Copied)> = plan
        .iter()
        .filter_map(|content_type| {
            offers
                .iter()
                .find(|offer| offer.content_type == *content_type)
        })
        .map(|offer| (*offer, copy(*offer, native_gate(policy, *offer))))
        .collect();
    drop(clipboard);
    if copies.is_empty() {
        return Reading::Nothing;
    }
    if copies
        .iter()
        .all(|(_, copy)| matches!(copy, Copied::Failed))
    {
        return Reading::Unrendered;
    }
    Reading::Forms(convert(policy, copies))
}

/// The bytes of a form refused inline, copied again from the same change to
/// be kept as a file within `limit`. A bitmap was already encoded against
/// that limit, and an encoded image is kept as it is.
pub(super) fn copy_for_file(
    oversized: &Oversized,
    limit: u64,
    clipboard: Clipboard,
) -> Option<Vec<u8>> {
    let offer = oversized.offer;
    if offer.source == Source::Bitmap {
        return None;
    }
    let copied = copy(offer, gate(offer.source, limit));
    drop(clipboard);
    let Copied::Bytes(native) = copied else {
        return None;
    };
    let bytes = if is_image(offer.content_type) {
        native
    } else {
        textual(offer.source, native)?
    };
    (bytes.len() as u64 <= limit).then_some(bytes)
}

/// Native bytes copied while the clipboard is open, not yet converted.
enum Copied {
    Bytes(Vec<u8>),
    /// Refused by the pre-read gate, with the native size.
    Refused(u64),
    Failed,
}

fn copy(offer: Offer, gate: u64) -> Copied {
    let Some(size) = preflight(offer.format) else {
        return Copied::Failed;
    };
    if size > gate {
        return Copied::Refused(size);
    }
    let mut bytes = Vec::new();
    let copied = match offer.source {
        // `WideCharToMultiByte` already substitutes for unpaired surrogates;
        // §3.6's precedent is lossy conversion rather than dropping the copy.
        Source::Text => raw::get_string(&mut bytes),
        _ => raw::get_vec(offer.format, &mut bytes),
    };
    if copied.is_err() {
        debug!("a clipboard representation could not be read; it was left out");
        return Copied::Failed;
    }
    Copied::Bytes(bytes)
}

/// The largest native allocation copied for `offer`, checked before the copy
/// (I-18). A bitmap is bounded by the decoded-memory budget instead: its PNG
/// is capped after encoding, so even a 1080p screenshot can compress.
fn native_gate(policy: CapturePolicy<'_>, offer: Offer) -> u64 {
    match offer.source {
        Source::Bitmap => dib_allocation_limit(policy),
        source => gate(source, policy.limit_bytes(offer.content_type)),
    }
}

/// The pre-read gate of a form capped at `cap` stored bytes. Text and links
/// are UTF-16, at least one code unit per UTF-8 byte, so twice the cap is what
/// cannot possibly fit. The slack is a terminator, the CF_HTML header and what
/// `GlobalSize` rounds an allocation up to: a real Windows heap rounded an
/// exact-boundary allocation by more than 16 bytes. The gate bounds the copy;
/// the cap is enforced exactly on the converted bytes, so it errs to reading.
fn gate(source: Source, cap: u64) -> u64 {
    match source {
        Source::Text | Source::Link => cap.saturating_mul(2).saturating_add(SIZE_SLACK),
        Source::Html | Source::RichText => cap.saturating_add(SIZE_SLACK),
        _ => cap,
    }
}

/// One form after conversion.
enum Converted {
    Fits(Vec<u8>),
    /// Over the inline cap, with the bytes when they were produced in full.
    TooLarge {
        size: u64,
        bytes: Option<Vec<u8>>,
    },
    DecodedTooLarge,
    Invalid,
}

fn convert(policy: CapturePolicy<'_>, copies: Vec<(Offer, Copied)>) -> Forms {
    let mut forms = Forms::default();
    for (offer, copied) in copies {
        let cap = policy.limit_bytes(offer.content_type);
        let converted = match (copied, offer.source) {
            (Copied::Failed, _) => continue,
            (Copied::Refused(_), Source::Bitmap) => Converted::DecodedTooLarge,
            (Copied::Refused(size), _) => Converted::TooLarge { size, bytes: None },
            (Copied::Bytes(dib), Source::Bitmap) => {
                let beside_text = forms.read.iter().any(|form| {
                    form.content_type == TEXT
                        && form.text().is_some_and(|text| !text.trim().is_empty())
                });
                bitmap_form(policy, dib, !beside_text)
            }
            (Copied::Bytes(encoded), source) if is_image(offer.content_type) => {
                image_form(policy, source, encoded, cap)
            }
            (Copied::Bytes(native), source) => text_form(source, native, cap),
        };
        match converted {
            Converted::Fits(bytes) => forms.read.push(copypaste_core::Representation::new(
                offer.content_type,
                bytes,
            )),
            Converted::TooLarge { size, bytes } => {
                forms.oversized.get_or_insert(Oversized {
                    offer,
                    size,
                    cap,
                    bytes,
                });
            }
            Converted::DecodedTooLarge => {
                forms.decoded_too_large = Some(policy.settings.max_decoded_image_mb);
            }
            Converted::Invalid => {}
        }
    }
    forms
}

fn text_form(source: Source, native: Vec<u8>, cap: u64) -> Converted {
    match textual(source, native) {
        None => Converted::Invalid,
        Some(bytes) if bytes.len() as u64 > cap => Converted::TooLarge {
            size: bytes.len() as u64,
            bytes: Some(bytes),
        },
        Some(bytes) => Converted::Fits(bytes),
    }
}

/// A textual form as stored: lossy UTF-8 without the native terminator, the
/// fragment of CF_HTML, a link as one URI-list line. `None` when nothing is
/// left or the CF_HTML header is invalid.
fn textual(source: Source, native: Vec<u8>) -> Option<Vec<u8>> {
    let bytes = match source {
        // GlobalSize can include non-UTF-8 allocation padding beyond
        // EndFragment, and the header is transport, not content.
        Source::Html => crate::clipboard::cf_html::fragment(&native).map(<[u8]>::to_vec),
        Source::Link => link_text(&native),
        _ => Some(native),
    }?;
    let mut text = crate::clipboard::format::text_from_utf8(bytes);
    text.truncate(text.trim_end_matches('\0').len());
    (!text.is_empty()).then(|| text.into_bytes())
}

/// A `UniformResourceLocatorW` link as one line of a URI list.
fn link_text(native: &[u8]) -> Option<Vec<u8>> {
    let units = native
        .chunks_exact(2)
        .map(|unit| u16::from_le_bytes([unit[0], unit[1]]))
        .take_while(|unit| *unit != 0);
    let link: String = char::decode_utf16(units)
        .map(|unit| unit.unwrap_or(char::REPLACEMENT_CHARACTER))
        .collect();
    let link = link.lines().next()?.trim();
    (!link.is_empty()).then(|| format!("{link}\r\n").into_bytes())
}

/// The first link of a URI list as `UniformResourceLocatorW`: UTF-16 with a
/// NUL terminator.
pub(super) fn link_native(uri_list: &[u8]) -> Option<Vec<u8>> {
    let links = copypaste_core::representations::uri_list_text(&String::from_utf8_lossy(uri_list));
    let link = links.lines().next().filter(|link| !link.is_empty())?;
    Some(
        link.encode_utf16()
            .chain(Some(0))
            .flat_map(u16::to_le_bytes)
            .collect(),
    )
}

fn image_form(policy: CapturePolicy<'_>, source: Source, encoded: Vec<u8>, cap: u64) -> Converted {
    let format = match source {
        Source::Gif => ImageFormat::Gif,
        Source::Jpeg => ImageFormat::Jpeg,
        Source::Tiff => ImageFormat::Tiff,
        _ => ImageFormat::Png,
    };
    image_converted(
        transcode::checked_image(encoded, format, policy.settings.max_decoded_image_mb),
        cap,
    )
}

fn dib_allocation_limit(policy: CapturePolicy<'_>) -> u64 {
    u64::from(policy.settings.max_decoded_image_mb)
        .saturating_mul(1024 * 1024)
        .saturating_add(64 * 1024)
}

/// A bitmap as a PNG. One that may become the primary is encoded up to the
/// spill limit, so a screenshot too large to keep inline can be kept as a
/// file; beside plain text it is an extra and stops at its cap.
fn bitmap_form(policy: CapturePolicy<'_>, dib: Vec<u8>, primary: bool) -> Converted {
    let cap = policy.limit_bytes(IMAGE_PNG);
    let bound = if primary {
        cap.max(Spill::limit(policy.settings))
    } else {
        cap
    };
    image_converted(
        transcode::png_from_dib(dib, policy.settings.max_decoded_image_mb, bound),
        cap,
    )
}

fn image_converted(image: CapturedImage, cap: u64) -> Converted {
    match image {
        CapturedImage::Image(bytes) if bytes.len() as u64 > cap => Converted::TooLarge {
            size: bytes.len() as u64,
            bytes: Some(bytes),
        },
        CapturedImage::Image(bytes) => Converted::Fits(bytes),
        CapturedImage::TooLarge(size) => Converted::TooLarge { size, bytes: None },
        // The decoder limit is a byte budget, but an image format does not
        // expose its exact decoded size safely before decode. The caller
        // counts this rejection without logging an invented byte count.
        CapturedImage::DecodedTooLarge => Converted::DecodedTooLarge,
        CapturedImage::Invalid => Converted::Invalid,
    }
}

#[cfg(test)]
mod form_tests {
    use super::*;

    fn html_payload(fragment: &str) -> Vec<u8> {
        let header = "Version:1.0\r\nStartFragment:0000000000\r\nEndFragment:0000000000\r\n";
        let header = header
            .replace(
                "StartFragment:0000000000",
                &format!("StartFragment:{:010}", header.len()),
            )
            .replace(
                "EndFragment:0000000000",
                &format!("EndFragment:{:010}", header.len() + fragment.len()),
            );
        [header.as_bytes(), fragment.as_bytes(), &[0, 0xff, 0xfe]].concat()
    }

    fn sources(offered: &[Source]) -> Vec<(Source, &'static str)> {
        offers(|source| offered.contains(&source).then_some(1))
            .into_iter()
            .map(|offer| (offer.source, offer.content_type))
            .collect()
    }

    #[test]
    fn each_native_format_is_read_as_its_shared_content_type() {
        let every = [
            Source::Text,
            Source::Html,
            Source::RichText,
            Source::Link,
            Source::Png,
            Source::Gif,
            Source::Jpeg,
            Source::Tiff,
            Source::Bitmap,
        ];
        let offered = sources(&every);
        assert_eq!(
            offered,
            [
                (Source::Text, TEXT),
                (Source::Html, HTML),
                (Source::RichText, RICH_TEXT),
                (Source::Link, URI_LIST),
                (Source::Png, IMAGE_PNG),
                (Source::Gif, IMAGE_GIF),
                (Source::Jpeg, IMAGE_JPEG),
                (Source::Tiff, IMAGE_TIFF),
            ]
        );
        assert_eq!(
            copypaste_core::representations::read_plan(offered.iter().map(|(_, kind)| *kind)),
            [TEXT, HTML, RICH_TEXT, URI_LIST, IMAGE_PNG]
        );
        assert_eq!(source(IMAGE_JPEG), Some(Source::Jpeg));
    }

    #[test]
    fn a_bitmap_stands_in_for_a_png_only_without_an_encoded_image() {
        assert_eq!(
            sources(&[Source::Text, Source::Bitmap]),
            [(Source::Text, TEXT), (Source::Bitmap, IMAGE_PNG)]
        );
        assert_eq!(
            sources(&[Source::Png, Source::Bitmap]),
            [(Source::Png, IMAGE_PNG)]
        );
        assert_eq!(
            sources(&[Source::Tiff, Source::Bitmap]),
            [(Source::Tiff, IMAGE_TIFF)]
        );
    }

    #[test]
    fn a_link_round_trips_as_one_uri_list_line() {
        let native = link_native(
            "# comment\r\nhttps://example.test/шлях\r\nhttps://example.test/b\r\n".as_bytes(),
        )
        .expect("the first link is offered");
        assert!(native.ends_with(&[0, 0]));
        assert_eq!(
            textual(Source::Link, native),
            Some("https://example.test/шлях\r\n".as_bytes().to_vec())
        );
        assert_eq!(link_native(b"# only a comment\r\n"), None);
    }

    #[test]
    fn html_at_the_retained_limit_survives_transport_header_and_padding() {
        let fragment = "<b>Привіт</b>";
        let payload = html_payload(fragment);
        let cap = fragment.len() as u64;
        assert!(payload.len() as u64 <= gate(Source::Html, cap));
        let Converted::Fits(content) = text_form(Source::Html, payload.clone(), cap) else {
            panic!("transport bytes must not consume the stored HTML budget");
        };
        assert_eq!(content, fragment.as_bytes());
        assert!(matches!(
            text_form(Source::Html, payload, cap - 1),
            Converted::TooLarge { bytes: Some(_), .. }
        ));
        assert!(matches!(
            text_form(Source::Html, b"invalid".to_vec(), 100),
            Converted::Invalid
        ));
    }

    #[test]
    fn formatted_text_at_the_limit_ignores_native_nul_termination() {
        let rtf = b"{\\rtf1 hello}";
        let mut payload = rtf.to_vec();
        payload.extend_from_slice(&[0; 16]);
        let Converted::Fits(content) =
            text_form(Source::RichText, payload.clone(), rtf.len() as u64)
        else {
            panic!("native termination must not consume the stored RTF budget");
        };
        assert_eq!(content, rtf);
        assert!(matches!(
            text_form(Source::RichText, payload, rtf.len() as u64 - 1),
            Converted::TooLarge { .. }
        ));
    }
}

#[cfg(test)]
mod dib_tests {
    use super::*;
    use image::{DynamicImage, ImageBuffer, Rgb};

    fn screenshot() -> Vec<u8> {
        let image = DynamicImage::ImageRgb8(ImageBuffer::from_pixel(
            1920,
            1080,
            Rgb([0x24u8, 0x65, 0xa8]),
        ));
        let mut bitmap = std::io::Cursor::new(Vec::new());
        image.write_to(&mut bitmap, ImageFormat::Bmp).unwrap();
        bitmap.into_inner()[14..].to_vec()
    }

    #[test]
    fn dibv5_screenshot_reads_pixels_immediately_after_its_header() {
        // A real CF_DIBV5 layout: 124-byte BITMAPV5HEADER containing the
        // BI_BITFIELDS masks, followed immediately by one BGRA pixel.
        let mut dib = vec![0u8; 124];
        dib[0..4].copy_from_slice(&124u32.to_le_bytes());
        dib[4..8].copy_from_slice(&1i32.to_le_bytes());
        dib[8..12].copy_from_slice(&1i32.to_le_bytes());
        dib[12..14].copy_from_slice(&1u16.to_le_bytes());
        dib[14..16].copy_from_slice(&32u16.to_le_bytes());
        dib[16..20].copy_from_slice(&3u32.to_le_bytes());
        dib[20..24].copy_from_slice(&4u32.to_le_bytes());
        for (offset, mask) in [
            (40, 0x00ff0000u32),
            (44, 0x0000ff00),
            (48, 0x000000ff),
            (52, 0xff000000),
        ] {
            dib[offset..offset + 4].copy_from_slice(&mask.to_le_bytes());
        }
        dib.extend_from_slice(&[51, 34, 17, 63]);
        let settings = copypaste_ipc::ConfigData::default();
        let Converted::Fits(bytes) = bitmap_form(CapturePolicy::new(&settings), dib, true) else {
            panic!("a Windows DIBV5 screenshot must survive native capture");
        };
        assert_eq!(
            image::load_from_memory(&bytes)
                .unwrap()
                .into_rgba8()
                .get_pixel(0, 0)
                .0,
            [17, 34, 51, 63]
        );
    }

    #[test]
    fn full_hd_screenshot_larger_than_png_cap_is_captured() {
        let settings = copypaste_ipc::ConfigData::default();
        let policy = CapturePolicy::new(&settings);
        let dib = screenshot();
        assert!(dib.len() as u64 > policy.limit_bytes(IMAGE_PNG));
        assert!(dib.len() as u64 <= dib_allocation_limit(policy));
        let Converted::Fits(bytes) = bitmap_form(policy, dib, true) else {
            panic!("a normal screenshot must survive the complete DIB read boundary");
        };
        let image = image::load_from_memory(&bytes).unwrap();
        assert_eq!((image.width(), image.height()), (1920, 1080));
        assert!(bytes.len() as u64 <= settings.max_image_size_bytes);
    }

    #[test]
    fn screenshot_still_obeys_decoded_memory_budget() {
        let settings = copypaste_ipc::ConfigData {
            max_decoded_image_mb: 1,
            ..Default::default()
        };
        assert!(matches!(
            bitmap_form(CapturePolicy::new(&settings), screenshot(), true),
            Converted::DecodedTooLarge
        ));
    }

    #[test]
    fn a_screenshot_over_the_inline_cap_is_kept_whole_for_a_file() {
        let settings = copypaste_ipc::ConfigData {
            max_image_size_bytes: 64,
            ..Default::default()
        };
        let policy = CapturePolicy::new(&settings);
        let Converted::TooLarge {
            bytes: Some(png), ..
        } = bitmap_form(policy, screenshot(), true)
        else {
            panic!("a primary screenshot over its cap must stay whole for the spill");
        };
        assert!(png.starts_with(b"\x89PNG"));
        assert!(matches!(
            bitmap_form(policy, screenshot(), false),
            Converted::TooLarge { bytes: None, .. }
        ));
    }
}

fn file(policy: CapturePolicy<'_>, clipboard: Clipboard) -> Reading {
    let Some(bytes) = preflight(formats::CF_HDROP) else {
        return Reading::Unrendered;
    };
    let cap = file_allocation_limit(policy);
    if bytes > cap {
        return Reading::TooLarge { bytes, cap };
    }
    let mut paths = Vec::new();
    if raw::get_file_list_path(&mut paths).is_err() {
        debug!("the clipboard file list could not be read; the change was dropped");
        return Reading::Nothing;
    }
    drop(clipboard);
    file_reference(&paths)
}

fn file_allocation_limit(policy: CapturePolicy<'_>) -> u64 {
    // This is a list of references, not file bodies. A multi-GiB file-body
    // allowance must never become a multi-GiB native metadata allocation.
    policy
        .limit_bytes(FILE)
        .min(copypaste_ipc::MAX_CONTENT_BYTES as u64)
}

fn file_reference(paths: &[std::path::PathBuf]) -> Reading {
    if paths.is_empty() || paths.len() > copypaste_payload::MAX_FILES_PER_CLIP {
        debug!("the clipboard file count is unsupported; the change was dropped");
        return Reading::Nothing;
    }
    let mut members = Vec::with_capacity(paths.len());
    for path in paths {
        let Some(metadata) = file_metadata(path) else {
            return Reading::Nothing;
        };
        members.push(metadata);
    }
    let metadata = members.remove(0);
    Reading::Files {
        path: paths[0].clone(),
        metadata,
        more: members,
    }
}

fn file_metadata(path: &std::path::Path) -> Option<copypaste_core::FileMetadata> {
    let Some(filename) = path.file_name().and_then(|name| name.to_str()) else {
        debug!("the clipboard file name could not be used; the change was dropped");
        return None;
    };
    let Some(metadata) = copypaste_core::FileMetadata::with_source_reference(
        filename,
        "application/octet-stream",
        path.to_string_lossy(),
    ) else {
        debug!("the clipboard file metadata is invalid; the change was dropped");
        return None;
    };
    if !is_local_disk_path(path) {
        debug!("the clipboard file reference is not a local disk path; the change was dropped");
        return None;
    }
    Some(metadata)
}

#[cfg(test)]
mod file_tests {
    use super::*;
    use std::path::PathBuf;

    #[test]
    fn large_file_body_policy_does_not_expand_native_reference_allocations() {
        let settings = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MAX_FILE_SIZE_BYTES,
            ..Default::default()
        };
        assert_eq!(
            file_allocation_limit(CapturePolicy::new(&settings)),
            copypaste_ipc::MAX_CONTENT_BYTES as u64
        );
    }

    #[test]
    fn one_local_file_retains_its_unicode_reference_without_reading_its_body() {
        let path = PathBuf::from(r"C:\synthetic\Україна.txt");
        let Reading::Files {
            path: reference,
            metadata,
            ..
        } = file_reference(std::slice::from_ref(&path))
        else {
            panic!("a local file reference must be accepted without touching the file");
        };
        assert_eq!(reference, path);
        assert_eq!(metadata.filename, "Україна.txt");
        assert_eq!(metadata.source_reference.as_deref(), path.to_str());
    }

    #[test]
    fn unsupported_file_lists_and_nonlocal_references_are_rejected() {
        for paths in [
            vec![],
            vec![
                PathBuf::from(r"C:\one.txt"),
                PathBuf::from(r"\\server\share\two.txt"),
            ],
            vec![PathBuf::from(r"C:\one.txt"); copypaste_payload::MAX_FILES_PER_CLIP + 1],
            vec![PathBuf::from(r"\\server\share\one.txt")],
            vec![PathBuf::from(r"\\.\pipe\synthetic")],
            vec![PathBuf::from(r"relative\one.txt")],
        ] {
            assert!(matches!(file_reference(&paths), Reading::Nothing));
        }
    }
}

fn is_local_disk_path(path: &std::path::Path) -> bool {
    let Some(raw_path) = path.to_str() else {
        return false;
    };
    let windows_path = Utf8WindowsPath::new(raw_path);
    let prefix = windows_path
        .components()
        .next()
        .and_then(|component| component.prefix_kind());
    path.is_absolute()
        && matches!(
            prefix,
            Some(Utf8WindowsPrefix::Disk(_) | Utf8WindowsPrefix::VerbatimDisk(_))
        )
}

fn preflight(format: u32) -> Option<u64> {
    raw::size(format).map(|size| size.get() as u64).or_else(|| {
        debug!("the clipboard representation size could not be read; the form was left out");
        None
    })
}
