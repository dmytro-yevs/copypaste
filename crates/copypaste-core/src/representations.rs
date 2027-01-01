//! Every form one copy offers, decided once for every platform.
//!
//! A copy usually offers the same content several ways: a browser publishes
//! plain text and HTML, an office suite adds RTF and a picture of the
//! selection, a link copy adds a URI list. Capture adapters, desktop and
//! Android alike, map their native types onto the shared vocabulary, read what
//! [`read_plan`] lists, and hand the bytes to [`assemble`]. It picks the
//! primary payload, the one that is searched, deduplicated and synchronized to
//! every device, and keeps the rest as extras written back together on paste.
//! Extras are sealed with the item id and their content type as associated
//! data, so none can move to another clip or pose as another format.

use copypaste_ipc::content_type::{
    self, FILE, HTML, IMAGE_BMP, IMAGE_GIF, IMAGE_JPEG, IMAGE_PNG, IMAGE_TIFF, IMAGE_WEBP,
    RICH_TEXT, TEXT, URI_LIST,
};
use zeroize::Zeroizing;

use crate::storage::{SealedRepresentation, Store};
use crate::{CryptoError, ItemKey};

/// Image types in preference order. One image per copy is kept: the formats an
/// application offers for one picture are conversions of each other.
pub const IMAGE_TYPES: [&str; 6] = [
    IMAGE_PNG, IMAGE_GIF, IMAGE_JPEG, IMAGE_WEBP, IMAGE_TIFF, IMAGE_BMP,
];

/// Textual extras in the order they are kept and offered back.
const TEXT_EXTRAS: [&str; 3] = [HTML, RICH_TEXT, URI_LIST];

pub use copypaste_payload::Representation;

/// The content types to read, in order, from the ones a clipboard offers.
///
/// A file list stands alone: the names and icons a file manager publishes
/// beside it are stand-ins for the files themselves. Otherwise plain text,
/// HTML, RTF and links are read, plus the most faithful image.
#[must_use]
pub fn read_plan<'a>(offered: impl IntoIterator<Item = &'a str>) -> Vec<&'static str> {
    let offered: Vec<&str> = offered.into_iter().collect();
    let has = |content_type: &&str| offered.contains(content_type);
    if has(&FILE) {
        return vec![FILE];
    }
    let mut plan: Vec<&'static str> = std::iter::once(TEXT)
        .chain(TEXT_EXTRAS)
        .filter(has)
        .collect();
    plan.extend(IMAGE_TYPES.into_iter().find(has));
    plan
}

/// Per-representation byte caps for one capture, from the user's limits.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Limits {
    pub text: u64,
    pub image: u64,
}

impl Limits {
    #[must_use]
    pub fn new(settings: &copypaste_ipc::ConfigData) -> Self {
        Self {
            text: settings.capture_limit_bytes(TEXT),
            image: settings.capture_limit_bytes(IMAGE_PNG),
        }
    }

    #[must_use]
    pub fn of(self, content_type: &str) -> u64 {
        match content_type::classify(content_type) {
            copypaste_ipc::ContentClass::Text => self.text,
            copypaste_ipc::ContentClass::Image => self.image,
            copypaste_ipc::ContentClass::File | copypaste_ipc::ContentClass::Other => 0,
        }
    }
}

/// One copy, decided.
#[derive(Debug, PartialEq, Eq)]
pub struct Assembled {
    /// Searched, deduplicated and synchronized: the plain text, else the
    /// image (browsers publish one beside HTML that only references it), else
    /// plain text derived from the HTML, RTF or links.
    pub primary: Representation,
    /// Written back with the primary, in the order they are offered.
    pub extras: Vec<Representation>,
    /// Extras left out because they exceeded their own cap or the clip budget.
    pub dropped: usize,
}

/// Choose the primary and the extras of one copy from what was read.
///
/// The primary is not size-checked here: an oversized primary is the capture
/// path's decision, which may store it through file storage instead.
#[must_use]
pub fn assemble(read: Vec<Representation>, limits: Limits) -> Option<Assembled> {
    let mut reps: Vec<Representation> = Vec::with_capacity(read.len());
    for mut rep in read {
        if reps
            .iter()
            .any(|kept| kept.content_type == rep.content_type)
        {
            continue;
        }
        if content_type::is_text(&rep.content_type) {
            normalise_text(&mut rep.bytes);
            if rep.text().is_none_or(|text| text.trim().is_empty()) {
                continue;
            }
        }
        if !rep.bytes.is_empty() {
            reps.push(rep);
        }
    }
    let primary = take(&mut reps, FILE)
        .inspect(|_| reps.clear())
        .or_else(|| take(&mut reps, TEXT))
        .or_else(|| IMAGE_TYPES.iter().find_map(|kind| take(&mut reps, kind)))
        .or_else(|| derived_text(&reps))
        .or_else(|| TEXT_EXTRAS.iter().find_map(|kind| take(&mut reps, kind)))?;

    let mut ordered: Vec<Representation> = TEXT_EXTRAS
        .iter()
        .filter_map(|kind| take(&mut reps, kind))
        .collect();
    ordered.extend(IMAGE_TYPES.iter().find_map(|kind| take(&mut reps, kind)));

    let mut budget = copypaste_ipc::MAX_REPRESENTATION_BYTES as u64;
    let mut extras = Vec::with_capacity(ordered.len());
    let mut dropped = 0;
    for rep in ordered {
        let len = rep.bytes.len() as u64;
        if len > limits.of(&rep.content_type)
            || len > budget
            || extras.len() == copypaste_ipc::MAX_REPRESENTATIONS
        {
            dropped += 1;
            continue;
        }
        budget -= len;
        extras.push(rep);
    }
    Some(Assembled {
        primary,
        extras,
        dropped,
    })
}

/// Whether a copy whose primary is `content_type` keeps extras beside it.
#[must_use]
pub fn beside(content_type: &str) -> bool {
    matches!(
        content_type::classify(content_type),
        copypaste_ipc::ContentClass::Text | copypaste_ipc::ContentClass::Image
    )
}

/// Leaves only the extras `allows` admits. A set that lost one can no longer
/// say which forms its copy did not have, so its `forms_at` goes too.
pub fn retain_allowed(
    extras: &mut Vec<Representation>,
    forms_at: &mut Option<i64>,
    allows: impl Fn(&str) -> bool,
) {
    let known = extras.len();
    extras.retain(|rep| allows(&rep.content_type));
    if extras.len() != known {
        *forms_at = None;
    }
}

/// Whether a copy's extras include formatted text (HTML or RTF).
#[must_use]
pub fn carries_formatting(extras: &[Representation]) -> bool {
    extras
        .iter()
        .any(|rep| matches!(rep.content_type.as_str(), HTML | RICH_TEXT))
}

/// The rank a writer offers an extra at: formatted text first, the image last.
#[must_use]
pub fn rank(content_type: &str) -> usize {
    TEXT_EXTRAS
        .iter()
        .chain(&IMAGE_TYPES)
        .position(|kind| *kind == content_type)
        .unwrap_or(usize::MAX)
}

/// Clipboard text can be malformed UTF-8 and carry a native NUL terminator.
/// The lossy decode keeps the user's copy rather than dropping it.
fn normalise_text(bytes: &mut Zeroizing<Vec<u8>>) {
    if let Err(error) = std::str::from_utf8(bytes) {
        let valid = error.valid_up_to();
        let decoded = String::from_utf8_lossy(&bytes[valid..]).into_owned();
        bytes.truncate(valid);
        bytes.extend_from_slice(decoded.as_bytes());
    }
    let end = bytes
        .iter()
        .rposition(|byte| *byte != 0)
        .map_or(0, |at| at + 1);
    bytes.truncate(end);
}

fn take(reps: &mut Vec<Representation>, content_type: &str) -> Option<Representation> {
    let at = reps
        .iter()
        .position(|rep| rep.content_type == content_type)?;
    Some(reps.remove(at))
}

/// Plain text for a copy that offered only formatted text or links. The
/// source stays among the extras, so nothing the user copied is lost.
fn derived_text(reps: &[Representation]) -> Option<Representation> {
    TEXT_EXTRAS.iter().find_map(|kind| {
        let source = reps.iter().find(|rep| rep.content_type == *kind)?.text()?;
        let text = if *kind == URI_LIST {
            uri_list_text(source)
        } else {
            crate::rich_text::plain_text(kind, source).ok()?
        };
        (!text.trim().is_empty()).then(|| Representation::new(TEXT, text.into_bytes()))
    })
}

/// The URIs of a `text/uri-list` body, one per line, without its comments.
#[must_use]
pub fn uri_list_text(body: &str) -> String {
    body.lines()
        .map(str::trim)
        .filter(|line| !line.is_empty() && !line.starts_with('#'))
        .collect::<Vec<_>>()
        .join("\n")
}

/// The associated-data id of one extra: the item id and the content type. No
/// item id contains the separator, so the domain never meets a primary's.
fn sealing_id(item_id: &str, content_type: &str) -> String {
    format!("{item_id}\u{1f}{content_type}")
}

fn digest(bytes: &[u8]) -> u32 {
    let [a, b, c, d, ..] = crate::binary::content_digest(bytes);
    u32::from_be_bytes([a, b, c, d])
}

/// Seal extras for the row they will belong to.
pub fn seal(
    item_id: &str,
    extras: &[Representation],
    key: &ItemKey,
) -> Result<Vec<SealedRepresentation>, CryptoError> {
    extras
        .iter()
        .map(|rep| {
            Ok(SealedRepresentation {
                ciphertext: crate::binary::seal(
                    &rep.bytes,
                    key,
                    &sealing_id(item_id, &rep.content_type),
                )?,
                content_type: rep.content_type.clone(),
                captured_at: rep.captured_at,
                digest: digest(&rep.bytes),
            })
        })
        .collect()
}

/// Open one sealed extra of `item_id`.
pub fn open(
    item_id: &str,
    sealed: &SealedRepresentation,
    key: &ItemKey,
) -> Result<Representation, CryptoError> {
    let bytes = crate::binary::open(
        &sealed.ciphertext,
        key,
        &sealing_id(item_id, &sealed.content_type),
    )?;
    Ok(Representation {
        content_type: sealed.content_type.clone(),
        bytes,
        captured_at: sealed.captured_at,
    })
}

/// Every extra of a row, opened and in offer order. One that no longer opens
/// is left out rather than failing the paste of everything else.
pub fn open_all(
    store: &Store,
    key: &ItemKey,
    item_id: &str,
) -> Result<Vec<Representation>, crate::StoreError> {
    Ok(open_known(store, key, item_id)?.0)
}

/// [`open_all`] with the stamp of the newest copy whose extras are all here,
/// for a transport ([`copypaste_sync_model::protocol::SyncItem::forms_at`]).
pub(crate) fn open_known(
    store: &Store,
    key: &ItemKey,
    item_id: &str,
) -> Result<(Vec<Representation>, Option<i64>), crate::StoreError> {
    let sealed = store.forms(item_id)?;
    let mut extras: Vec<Representation> = sealed
        .forms
        .iter()
        .filter_map(|sealed| match open(item_id, sealed, key) {
            Ok(rep) => Some(rep),
            Err(error) => {
                tracing::warn!(?error, "an extra clip format could not be opened");
                None
            }
        })
        .collect();
    extras.sort_by_key(|rep| rank(&rep.content_type));
    let complete = extras.len() == sealed.forms.len();
    Ok((extras, sealed.captured_at.filter(|_| complete)))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rep(content_type: &str, bytes: &[u8]) -> Representation {
        Representation::new(content_type, bytes.to_vec())
    }

    fn limits() -> Limits {
        Limits::new(&copypaste_ipc::ConfigData::default())
    }

    fn types(reps: &[Representation]) -> Vec<&str> {
        reps.iter().map(|rep| rep.content_type.as_str()).collect()
    }

    #[test]
    fn a_file_list_is_read_alone() {
        assert_eq!(read_plan([TEXT, FILE, IMAGE_TIFF]), [FILE]);
    }

    #[test]
    fn every_text_form_is_read_with_the_most_faithful_image() {
        assert_eq!(
            read_plan([IMAGE_TIFF, HTML, IMAGE_PNG, TEXT, URI_LIST, RICH_TEXT, IMAGE_BMP]),
            [TEXT, HTML, RICH_TEXT, URI_LIST, IMAGE_PNG]
        );
        assert_eq!(read_plan([IMAGE_BMP, IMAGE_JPEG]), [IMAGE_JPEG]);
        assert!(read_plan(["application/x-unknown"]).is_empty());
    }

    #[test]
    fn plain_text_is_the_primary_and_the_formats_ride_along() {
        let set = assemble(
            vec![
                rep(IMAGE_PNG, b"png"),
                rep(TEXT, b"Hello"),
                rep(RICH_TEXT, br"{\rtf1 Hello}"),
                rep(HTML, b"<b>Hello</b>"),
            ],
            limits(),
        )
        .unwrap();
        assert_eq!(set.primary, rep(TEXT, b"Hello"));
        assert_eq!(types(&set.extras), [HTML, RICH_TEXT, IMAGE_PNG]);
        assert_eq!(set.dropped, 0);
    }

    #[test]
    fn formatted_text_alone_gets_a_derived_plain_text_primary() {
        let set = assemble(vec![rep(HTML, b"<p>Hello &amp; bye</p>")], limits()).unwrap();
        assert_eq!(set.primary, rep(TEXT, b"Hello & bye"));
        assert_eq!(types(&set.extras), [HTML]);
    }

    #[test]
    fn links_alone_become_their_plain_text() {
        let body = b"# comment\r\nhttps://example.test/a\r\nhttps://example.test/b\r\n";
        let set = assemble(vec![rep(URI_LIST, body)], limits()).unwrap();
        assert_eq!(
            set.primary,
            rep(TEXT, b"https://example.test/a\nhttps://example.test/b")
        );
        assert_eq!(types(&set.extras), [URI_LIST]);
    }

    #[test]
    fn an_image_without_text_is_the_primary_beside_its_html() {
        let set = assemble(
            vec![
                rep(HTML, b"<img src=\"https://example.test/a.png\">"),
                rep(IMAGE_GIF, b"gif"),
            ],
            limits(),
        )
        .unwrap();
        assert_eq!(set.primary, rep(IMAGE_GIF, b"gif"));
        assert_eq!(types(&set.extras), [HTML]);
    }

    #[test]
    fn a_file_copy_keeps_only_its_files() {
        let set = assemble(
            vec![
                rep(TEXT, b"a.txt"),
                rep(FILE, b"descriptor"),
                rep(IMAGE_TIFF, b"icon"),
            ],
            limits(),
        )
        .unwrap();
        assert_eq!(set.primary.content_type, FILE);
        assert!(set.extras.is_empty());
    }

    #[test]
    fn malformed_text_is_decoded_lossily_without_its_terminator() {
        let set = assemble(vec![rep(TEXT, b"a\xffb\0\0")], limits()).unwrap();
        assert_eq!(set.primary.text(), Some("a\u{fffd}b"));
        assert!(assemble(vec![rep(TEXT, b" \n\0")], limits()).is_none());
    }

    #[test]
    fn extras_past_their_cap_or_the_clip_budget_are_dropped_lowest_rank_first() {
        let tight = Limits { text: 8, image: 8 };
        let set = assemble(
            vec![
                rep(TEXT, b"text"),
                rep(HTML, b"<b>far too long</b>"),
                rep(RICH_TEXT, b"{\\rtf1}"),
                rep(IMAGE_PNG, b"png"),
            ],
            tight,
        )
        .unwrap();
        assert_eq!(types(&set.extras), [RICH_TEXT, IMAGE_PNG]);
        assert_eq!(set.dropped, 1);

        let half = copypaste_ipc::MAX_REPRESENTATION_BYTES / 2 + 1;
        let set = assemble(
            vec![
                rep(TEXT, b"text"),
                Representation::new(HTML, vec![b'a'; half]),
                Representation::new(IMAGE_PNG, vec![1; half]),
            ],
            limits(),
        )
        .unwrap();
        assert_eq!(types(&set.extras), [HTML]);
        assert_eq!(set.dropped, 1);
    }

    #[test]
    fn extras_are_bound_to_their_clip_and_their_type() {
        let key = crate::Keyring::from_secret(&[7; 32]).item_key();
        let sealed = seal("clip", &[rep(HTML, b"<b>x</b>")], &key).unwrap();
        assert_eq!(
            open("clip", &sealed[0], &key).unwrap(),
            rep(HTML, b"<b>x</b>")
        );
        assert!(open("other", &sealed[0], &key).is_err());
        let relabelled = SealedRepresentation {
            content_type: RICH_TEXT.into(),
            ..sealed[0].clone()
        };
        assert!(open("clip", &relabelled, &key).is_err());
    }
}
