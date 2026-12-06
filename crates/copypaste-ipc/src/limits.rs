//! What one item, one page and one frame may weigh.
//!
//! The text response framing and page budget live together so a maximal page
//! cannot overrun the decoder's line cap and fail every item beside it.

pub mod export;
pub use export::{ExportFrameBudget, ExportFrameBudgetExceeded};

/// Largest inline plaintext content one History message item may carry.
/// File offers fit here; their bodies use the separate on-demand file limit.
///
/// Shared with Settings and UI payload ceilings in `copypaste_ipc::config`.
/// Matches `copypaste_p2p::protocol::MAX_CONTENT_BYTES`, so anything storable
/// is also transportable to a peer.
pub const MAX_CONTENT_BYTES: usize = 4 * 1024 * 1024;

/// The other forms one copy carries beside its primary payload (formatted
/// text, an image, links), summed. Each also stays within
/// [`MAX_CONTENT_BYTES`], and a clip never carries more than
/// [`MAX_REPRESENTATIONS`] of them.
pub const MAX_REPRESENTATION_BYTES: usize = MAX_CONTENT_BYTES;
pub const MAX_REPRESENTATIONS: usize = 4;

/// A normalized source-app PNG is identity metadata, never clipboard content.
pub const MAX_SOURCE_APP_ICON_BYTES: usize = 32 * 1024;
pub const SOURCE_APP_ICON_EDGE: u32 = 128;
/// One envelope budget for every sync transport. It covers a 32 KiB PNG after
/// base64 and JSON expansion, while keeping page and message retention bounded.
pub const MAX_SYNC_METADATA_BYTES: usize = 48 * 1024;
/// Compatibility names for transport callers; neither transport gets a larger
/// metadata capacity than the other.
pub const MAX_P2P_METADATA_BYTES: usize = MAX_SYNC_METADATA_BYTES;
pub const MAX_CLOUD_METADATA_BYTES: usize = MAX_SYNC_METADATA_BYTES;

/// Worst-case JSON expansion of one content byte: a control character below
/// U+0020 with no short escape encodes as `\u00XX`.
const JSON_ESCAPE_WORST_CASE: usize = 6;

/// Room for the envelope around one item — ids, timestamps, flags, field names
/// and up to [`crate::MAX_ITEM_TAG_IDS`] tag ids.
const ITEM_ENVELOPE_BYTES: usize = 4 * 1024;

/// Room for one item's serialized [`crate::payload::ItemAnnotations`] at
/// their bounds: tag ids, provenance strings and a 16-step snapshot.
pub const MAX_ITEM_ANNOTATIONS_BYTES: usize = 4 * 1024;

/// Frames larger than this are rejected before allocation.
///
/// Derived rather than chosen, and the assertion below is what keeps it
/// derived. The cost is the bound on what one connection may buffer.
pub const MAX_FRAME_BYTES: usize = 32 * 1024 * 1024;

/// Content one `Page` reply may carry, across all of its items.
///
/// [`MAX_PAGE`] bounds a page's item *count*, which bounds nothing about its
/// size: a thousand maximal items is four gigabytes against a frame measured in
/// megabytes. A server fills a page until this is reached and stops early,
/// resuming from `next_cursor`. Equal to [`MAX_CONTENT_BYTES`] so one maximal
/// item is a whole page rather than a page that can never be filled — a smaller
/// budget would stall the list on such an item for good.
pub const MAX_PAGE_CONTENT_BYTES: usize = MAX_CONTENT_BYTES;

const _: () = assert!(
    MAX_FRAME_BYTES
        >= MAX_PAGE_CONTENT_BYTES * JSON_ESCAPE_WORST_CASE
            + MAX_PAGE as usize * (ITEM_ENVELOPE_BYTES + MAX_ITEM_ANNOTATIONS_BYTES),
    "a full page must fit a frame with every content byte escaped"
);

const MIB: usize = 1024 * 1024;

/// Admission units (MiB) for work holding `multiple` maximal items.
#[must_use]
pub const fn content_weight_units(multiple: usize) -> u32 {
    (multiple * MAX_CONTENT_BYTES / MIB) as u32
}

/// Admission units (MiB) for work holding `multiple` maximal frames.
#[must_use]
pub const fn frame_weight_units(multiple: usize) -> u32 {
    (multiple * MAX_FRAME_BYTES / MIB) as u32
}

/// What one item counts against [`MAX_PAGE_CONTENT_BYTES`]: its content plus
/// its serialized annotations, so annotated rows cannot overfill a page.
#[must_use]
pub fn page_item_bytes(
    content_bytes: usize,
    annotations: Option<&crate::payload::ItemAnnotations>,
) -> usize {
    let annotation_bytes = annotations
        .and_then(|annotations| serde_json::to_vec(annotations).ok())
        .map_or(0, |encoded| encoded.len().min(MAX_ITEM_ANNOTATIONS_BYTES));
    content_bytes.saturating_add(annotation_bytes)
}

/// How many leading items fit one page: the first always does, so a caller
/// can advance past an oversized row; each later one only within `budget`.
#[must_use]
pub fn page_len(item_bytes: impl IntoIterator<Item = usize>, budget: usize) -> usize {
    let mut used = 0usize;
    let mut count = 0;
    for bytes in item_bytes {
        used = used.saturating_add(bytes);
        if count > 0 && used > budget {
            break;
        }
        count += 1;
    }
    count
}

/// Server-side clamp on any caller-supplied page size (manifest 04 §3.3).
///
/// Here rather than in either server because both answer the same frontend —
/// the daemon over the socket, the embedded Android backend in process — and a
/// client asking for ten million rows must get the same answer from both.
pub const MAX_PAGE: u32 = 1_000;

/// Applied when `list` is called with `limit = 0`.
pub const DEFAULT_LIST_PAGE: u32 = 50;

/// Applied when `search` is called with `limit = 0`.
pub const DEFAULT_SEARCH_PAGE: u32 = 20;

pub fn clamp_page(limit: u32, default: u32) -> u32 {
    if limit == 0 {
        default
    } else {
        limit.min(MAX_PAGE)
    }
}

pub const LIST_PREVIEW_BYTES: usize = 1024;

/// Borrow the preview so callers can copy only the displayed prefix.
///
/// Surrounding whitespace is never displayed, so it does not consume the
/// preview budget and dropping it alone does not mark the preview truncated.
pub fn preview_text(content: &str) -> (&str, bool) {
    let content = content.trim_start();
    if content.len() > MAX_CONTENT_BYTES {
        let first = unicode_segmentation::UnicodeSegmentation::graphemes(content, true)
            .next()
            .map_or(0, str::len);
        if first > MAX_CONTENT_BYTES {
            return ("", true);
        }
    }
    if content.len() <= LIST_PREVIEW_BYTES {
        return (content.trim_end(), false);
    }
    let mut cut = 0;
    for (at, cluster) in unicode_segmentation::UnicodeSegmentation::grapheme_indices(content, true)
    {
        if at + cluster.len() > LIST_PREVIEW_BYTES && cut > 0 {
            break;
        }
        cut = at + cluster.len();
    }
    (content[..cut].trim_end(), true)
}

pub fn bound_preview(content: &mut String) -> bool {
    let (preview, truncated) = preview_text(content);
    if preview.len() < content.len() {
        // Truncation alone keeps the full clipboard body's allocation alive
        // until the response is sent, even when the wire preview is tiny.
        *content = preview.to_owned();
    }
    truncated
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{content_type, Item, Response, ResponseData};

    #[test]
    fn content_within_the_preview_bound_is_untouched() {
        let mut content = "a".repeat(LIST_PREVIEW_BYTES);
        assert!(!bound_preview(&mut content));
        assert_eq!(content.len(), LIST_PREVIEW_BYTES);
    }

    #[test]
    fn content_over_the_preview_bound_is_cut_to_it() {
        let mut content = "a".repeat(LIST_PREVIEW_BYTES + 1);
        assert!(bound_preview(&mut content));
        assert_eq!(content.len(), LIST_PREVIEW_BYTES);
    }

    #[test]
    fn surrounding_whitespace_neither_hides_nor_truncates_the_text() {
        let mut content = format!("{}word\n \n", "\n".repeat(LIST_PREVIEW_BYTES * 2));
        assert!(!bound_preview(&mut content));
        assert_eq!(content, "word");
    }

    #[test]
    fn a_short_preview_releases_the_full_body_capacity() {
        let mut content = "a".repeat(1024 * 1024);
        assert!(bound_preview(&mut content));
        assert_eq!(content.len(), LIST_PREVIEW_BYTES);
        assert_eq!(content.capacity(), LIST_PREVIEW_BYTES);
    }

    #[test]
    fn the_cut_never_splits_a_grapheme_cluster() {
        let family = "\u{1f468}\u{200d}\u{1f469}\u{200d}\u{1f467}";
        let flag = "\u{1f1fa}\u{1f1e6}";
        for cluster in [family, flag] {
            let repeats = LIST_PREVIEW_BYTES / cluster.len() + 2;
            let mut content = cluster.repeat(repeats);
            assert!(bound_preview(&mut content));
            assert!(content.len() <= LIST_PREVIEW_BYTES, "{}", content.len());
            assert_eq!(
                content.len() % cluster.len(),
                0,
                "cut mid-cluster at {}",
                content.len()
            );
        }
    }

    #[test]
    fn a_single_cluster_over_the_bound_survives_whole() {
        let cluster: String = std::iter::once("\u{1f468}".to_string())
            .chain(std::iter::repeat_n("\u{200d}\u{1f466}".to_string(), 400))
            .collect();
        assert!(cluster.len() > LIST_PREVIEW_BYTES);
        let mut content = cluster.clone();
        assert!(bound_preview(&mut content));
        assert_eq!(content, cluster);
    }

    #[test]
    fn a_maximal_grapheme_survives_but_an_oversized_one_is_not_split() {
        let maximal = format!("\u{e9}{}", "\u{301}".repeat((MAX_CONTENT_BYTES - 2) / 2));
        assert_eq!(maximal.len(), MAX_CONTENT_BYTES);
        let mut content = maximal.clone();
        assert!(bound_preview(&mut content));
        assert_eq!(content, maximal);

        let mut oversized = format!("a{}", "\u{301}".repeat(MAX_CONTENT_BYTES / 2));
        assert_eq!(oversized.len(), MAX_CONTENT_BYTES + 1);
        assert!(bound_preview(&mut oversized));
        assert!(oversized.is_empty());
    }

    #[test]
    fn ordinary_oversized_text_keeps_its_soft_preview() {
        let mut content = "\u{1}".repeat(MAX_CONTENT_BYTES + 1);
        content.replace_range(..1, "a");
        assert!(bound_preview(&mut content));
        assert_eq!(content.len(), LIST_PREVIEW_BYTES);
    }

    #[test]
    fn page_sizes_are_clamped() {
        assert_eq!(clamp_page(0, DEFAULT_LIST_PAGE), DEFAULT_LIST_PAGE);
        assert_eq!(clamp_page(0, DEFAULT_SEARCH_PAGE), DEFAULT_SEARCH_PAGE);
        assert_eq!(clamp_page(10, DEFAULT_LIST_PAGE), 10);
        assert_eq!(clamp_page(u32::MAX, DEFAULT_LIST_PAGE), MAX_PAGE);
    }

    #[test]
    fn annotations_count_against_the_page_budget_and_split_the_page() {
        let annotations = crate::payload::ItemAnnotations {
            rule_tag_ids: vec!["t".repeat(128); crate::MAX_ITEM_TAG_IDS],
            ..Default::default()
        }
        .bounded();
        let half = MAX_PAGE_CONTENT_BYTES / 2;
        assert_eq!(page_len([half, half], MAX_PAGE_CONTENT_BYTES), 2);
        let annotated = page_item_bytes(half, Some(&annotations));
        assert!(annotated > half && annotated <= half + MAX_ITEM_ANNOTATIONS_BYTES);
        assert_eq!(
            page_len([annotated, annotated], MAX_PAGE_CONTENT_BYTES),
            1,
            "annotations pushed the page over its budget, so it must split"
        );
        assert_eq!(page_len([MAX_PAGE_CONTENT_BYTES * 2], 1), 1);
    }

    fn item_of(content: String) -> Item {
        Item {
            privacy: Default::default(),
            id: "8f14e45f-ceea-467a-9f6a-1a2b3c4d5e6f".into(),
            content,
            content_type: content_type::TEXT.to_string(),
            content_class: crate::ContentClass::Text,
            semantic_kind: Some(crate::SemanticKind::PlainText),
            color_rgba: None,
            created_at: 1_767_225_600_000,
            pinned: false,
            // The longest replicated record id the store accepts.
            tag_ids: vec!["t".repeat(128); crate::MAX_ITEM_TAG_IDS],
            file_details: None,
            image_details: None,
            origin_device_id: "3c6e0b8a-9c15-424f-b8b8-1a2b3c4d5e6f".into(),
            origin_device_name: Some("a device with a fairly long display name".into()),
            origin_device_class: crate::DeviceClass::Laptop,
            source_app_bundle_id: None,
            source_app_name: None,
            source_app_icon_id: None,
            line_count: Some(u32::MAX),
            ..Item::default()
        }
    }

    /// **The assertion whose absence is why this survived.**
    ///
    /// The capture and frame limits once disagreed, so the daemon stored items whose reply
    /// overran the client's decoder — an EOF or a decode error rather than a
    /// typed refusal, and on `List` it took the whole page down with it.
    #[test]
    fn one_maximal_item_fits_a_frame_with_every_byte_escaped() {
        // U+0001 has no short escape, so serde_json emits the escaped
        // six-byte form for one input byte - the worst a string can expand.
        let content = "\u{1}".repeat(MAX_CONTENT_BYTES);
        assert_eq!(content.len(), MAX_CONTENT_BYTES);

        let line = serde_json::to_string(&Response::ok(1, ResponseData::Item(item_of(content))))
            .expect("a response serialises");

        assert!(
            line.len() > MAX_CONTENT_BYTES * 5,
            "the escaping this test exists to measure did not happen: {}",
            line.len()
        );
        assert!(
            line.len() <= MAX_FRAME_BYTES,
            "a storable item produced a {} byte frame, over the {MAX_FRAME_BYTES} byte cap",
            line.len()
        );
    }

    /// The ordinary case has room to spare, so the cap above is not one a real
    /// item can creep up on.
    #[test]
    fn an_unescaped_maximal_item_leaves_the_frame_mostly_empty() {
        let line = serde_json::to_string(&Response::ok(
            1,
            ResponseData::Item(item_of("a".repeat(MAX_CONTENT_BYTES))),
        ))
        .expect("a response serialises");
        assert!(
            line.len() < MAX_CONTENT_BYTES + ITEM_ENVELOPE_BYTES,
            "{}",
            line.len()
        );
    }
}
