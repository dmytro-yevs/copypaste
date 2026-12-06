//! One clip: its display DTO, reads and copies, pin and secret state, image
//! previews, edits, annotations, keep, rule traces and transient deliveries.

use base64::{engine::general_purpose::STANDARD, Engine as _};
use copypaste_ipc::clips::{ClipOp, Delivery};
use copypaste_ipc::{Method, ResponseData};

use super::devices::{device_class, DeviceClass};
use super::rules::{rule_trace, RuleTraceView};
use super::{empty_response, expect_data, item_response, RuntimeError};
use crate::client;

/// How produced text leaves the runtime.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum TextDelivery {
    Paste,
    Copy,
    Return,
}

impl From<TextDelivery> for Delivery {
    fn from(value: TextDelivery) -> Self {
        match value {
            TextDelivery::Paste => Self::Paste,
            TextDelivery::Copy => Self::Copy,
            TextDelivery::Return => Self::Return,
        }
    }
}

/// A delivery result; `text` is present only for [`TextDelivery::Return`].
#[derive(Debug, Clone)]
pub struct DeliveredText {
    pub token: Option<String>,
    pub text: Option<String>,
    pub cursor_graphemes_from_end: Option<u32>,
}

impl From<copypaste_ipc::clips::Delivered> for DeliveredText {
    fn from(value: copypaste_ipc::clips::Delivered) -> Self {
        Self {
            token: value.token,
            text: value.text,
            cursor_graphemes_from_end: value.cursor_graphemes_from_end,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClipProvenanceKind {
    Manual,
    Edited,
    Transformed,
    Module,
}

#[derive(Debug, Clone)]
pub struct ClipTransformStamp {
    pub transform_id: String,
    pub version: u32,
}

#[derive(Debug, Clone)]
pub struct ClipProvenance {
    pub kind: ClipProvenanceKind,
    pub from_clip_id: Option<String>,
    pub transform_snapshot: Vec<ClipTransformStamp>,
    pub pipeline_name: Option<String>,
    /// The module that wrote the clip, for `Module`.
    pub module_id: Option<String>,
    /// What the module says the write was.
    pub label: Option<String>,
}

/// Rule, expiry and provenance state of one clip.
#[derive(Debug, Clone)]
pub struct ClipAnnotationState {
    pub expires_at_ms: Option<i64>,
    /// Hidden by the user or a content rule from modules that read history.
    pub hidden_from_integrations: bool,
    pub rule_secret: bool,
    pub provenance: Option<ClipProvenance>,
    pub rule_tag_ids: Vec<String>,
    pub keep: bool,
}

impl From<copypaste_ipc::ItemAnnotations> for ClipAnnotationState {
    fn from(value: copypaste_ipc::ItemAnnotations) -> Self {
        use copypaste_ipc::payload::ProvenanceKind;
        Self {
            expires_at_ms: value.expires_at,
            hidden_from_integrations: value.hidden_from_integrations,
            rule_secret: value.rule_secret,
            provenance: value.provenance.map(|provenance| ClipProvenance {
                kind: match provenance.kind {
                    ProvenanceKind::Manual => ClipProvenanceKind::Manual,
                    ProvenanceKind::Edited => ClipProvenanceKind::Edited,
                    ProvenanceKind::Transformed => ClipProvenanceKind::Transformed,
                    ProvenanceKind::Module => ClipProvenanceKind::Module,
                },
                from_clip_id: provenance.from_clip_id,
                transform_snapshot: provenance
                    .transform_snapshot
                    .into_iter()
                    .map(|stamp| ClipTransformStamp {
                        transform_id: stamp.transform_id,
                        version: stamp.version,
                    })
                    .collect(),
                pipeline_name: provenance.pipeline_name,
                module_id: provenance.module_id,
                label: provenance.label,
            }),
            rule_tag_ids: value.rule_tag_ids,
            keep: value.keep,
        }
    }
}

#[derive(Debug, Clone)]
pub struct ClipAnnotationEntry {
    pub id: String,
    pub annotations: ClipAnnotationState,
}

fn clip_op(op: ClipOp) -> Method {
    Method::Clips { op }
}

/// A new text clip attributed to CopyPaste with a manual marker.
pub async fn create_manual_clip(text: String) -> Result<Clip, RuntimeError> {
    item_response(clip_op(ClipOp::CreateManual { text })).await
}

/// Save an edited copy as a new clip; optionally delete the original.
pub async fn save_clip_edit(
    id: String,
    text: String,
    replace_original: bool,
) -> Result<Clip, RuntimeError> {
    item_response(clip_op(ClipOp::SaveEdit {
        id,
        text,
        replace_original,
    }))
    .await
}

pub async fn clip_annotations(ids: Vec<String>) -> Result<Vec<ClipAnnotationEntry>, RuntimeError> {
    let entries = expect_data!(
        clip_op(ClipOp::Annotations { ids }),
        ResponseData::ClipAnnotations
    );
    Ok(entries
        .into_iter()
        .map(|entry| ClipAnnotationEntry {
            id: entry.id,
            annotations: entry.annotations.into(),
        })
        .collect())
}

/// Hides a clip from modules that read history, or shows it to them again,
/// and answers its annotations after the change.
pub async fn set_clip_hidden_from_integrations(
    id: String,
    hidden: bool,
) -> Result<ClipAnnotationState, RuntimeError> {
    empty_response(clip_op(ClipOp::SetHiddenFromIntegrations {
        ids: vec![id.clone()],
        hidden,
    }))
    .await?;
    let entries = expect_data!(
        clip_op(ClipOp::Annotations { ids: vec![id] }),
        ResponseData::ClipAnnotations
    );
    Ok(entries
        .into_iter()
        .next()
        .map(|entry| entry.annotations)
        .unwrap_or_default()
        .into())
}

/// One clip as a History row: a bounded preview, never the full body.
pub async fn clip_preview(id: String) -> Result<Clip, RuntimeError> {
    item_response(clip_op(ClipOp::Preview { id })).await
}

/// Clear any expiry and keep the clip.
pub async fn keep_clip(id: String) -> Result<Clip, RuntimeError> {
    item_response(clip_op(ClipOp::Keep { id })).await
}

pub async fn clip_rule_trace(id: String) -> Result<RuleTraceView, RuntimeError> {
    let trace = expect_data!(clip_op(ClipOp::Trace { id }), ResponseData::RuleTrace);
    Ok(rule_trace(trace))
}

pub async fn latest_clip_from_other_device(copy: bool) -> Result<Option<Clip>, RuntimeError> {
    let item = expect_data!(
        clip_op(ClipOp::LatestFromOtherDevice { copy }),
        ResponseData::MaybeItem
    );
    Ok(item.map(clip))
}

/// Restore the clipboard held before `token`'s write, if it is still ours.
pub async fn restore_clipboard(token: String, after_ms: u32) -> Result<(), RuntimeError> {
    empty_response(clip_op(ClipOp::RestoreClipboard { token, after_ms })).await
}

/// Deliver text that is not a stored clip. With `record_module_id`,
/// non-secret text is recorded in history with that module's `record_label`.
pub async fn deliver_text(
    text: String,
    secret: bool,
    delivery: TextDelivery,
    record_module_id: Option<String>,
    record_label: Option<String>,
    cursor_graphemes_from_end: Option<u32>,
) -> Result<DeliveredText, RuntimeError> {
    let record = record_module_id.map(|module_id| copypaste_ipc::clips::DeliveryRecord {
        module_id,
        label: record_label.unwrap_or_default(),
    });
    let delivered = expect_data!(
        clip_op(ClipOp::DeliverText {
            text,
            secret,
            delivery: delivery.into(),
            record,
            cursor_graphemes_from_end,
        }),
        ResponseData::Delivered
    );
    Ok(delivered.into())
}

#[derive(Debug, Clone)]
pub struct Clip {
    pub secret: bool,
    pub transient: bool,
    pub id: String,
    pub content: String,
    pub content_type: String,
    pub content_class: ClipContentClass,
    pub semantic_kind: Option<ClipSemanticKind>,
    /// Packed as `0xRRGGBBAA` for color clips.
    pub color_rgba: Option<u32>,
    pub created_at_ms: i64,
    pub pinned: bool,
    pub tag_ids: Vec<String>,
    pub origin_device_name: Option<String>,
    pub origin_device_class: DeviceClass,
    pub source_app_name: Option<String>,
    pub source_app_icon_id: Option<String>,
    pub truncated: bool,
    /// Lines of the whole text when the runtime counted them.
    pub line_count: Option<u32>,
    pub too_large_to_sync: bool,
    pub file_details: Option<ClipFileDetails>,
    pub image_details: Option<ClipImageDetails>,
    pub annotations: Option<ClipAnnotationState>,
    /// Content types of the other forms the clip keeps, in offer order.
    pub formats: Vec<String>,
    /// The formatted form as styled text, on a full clip only.
    pub rich_preview: Option<Vec<ClipRichRun>>,
}

/// Text in one style; a link keeps its text and never its target.
#[derive(Debug, Clone)]
pub struct ClipRichRun {
    pub text: String,
    pub bold: bool,
    pub italic: bool,
    pub underline: bool,
    pub strike: bool,
    pub code: bool,
    pub link: bool,
    /// Level 1 to 6 on a heading line, 0 elsewhere.
    pub heading: u8,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClipContentClass {
    Text,
    Image,
    File,
    Other,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ClipSemanticKind {
    PlainText,
    Link,
    Email,
    Color,
    Phone,
    Code,
    Json,
    Path,
    Credentials,
}

#[derive(Debug, Clone)]
pub struct ClipFileDetails {
    pub filename: Option<String>,
    pub mime_type: Option<String>,
    pub source_reference: Option<String>,
    pub source_available: bool,
    pub size_bytes: u64,
    pub file_count: u32,
    /// Members of a multi-file clip; empty for one file.
    pub files: Vec<ClipFileMember>,
}

#[derive(Debug, Clone)]
pub struct ClipFileMember {
    pub filename: String,
    pub size_bytes: u64,
    pub source_reference: Option<String>,
}

#[derive(Debug, Clone)]
pub struct ClipImageDetails {
    pub width: u32,
    pub height: u32,
    pub size_bytes: u64,
}

#[derive(Debug, Clone)]
pub struct ClipImagePreview {
    pub png_bytes: Vec<u8>,
    pub width: u32,
    pub height: u32,
}

#[derive(Debug, Clone)]
pub struct ClipImagePreviewBounds {
    pub width: u32,
    pub height: u32,
}

pub async fn get_clip(id: String) -> Result<Clip, RuntimeError> {
    item_response(Method::Get { id }).await
}

pub async fn copy_clip(id: String) -> Result<Clip, RuntimeError> {
    item_response(Method::Copy { id }).await
}

pub async fn copy_clip_as_plain_text(id: String) -> Result<Clip, RuntimeError> {
    item_response(Method::CopyPlainText { id }).await
}

pub async fn copy_clip_text(id: String, text: String) -> Result<(), RuntimeError> {
    empty_response(Method::CopyText { id, text }).await
}

pub async fn delete_clip(id: String) -> Result<(), RuntimeError> {
    empty_response(Method::Delete { id }).await
}

pub async fn set_clip_pinned(id: String, pinned: bool) -> Result<Clip, RuntimeError> {
    item_response(Method::Pin { id, pinned }).await
}

pub async fn set_clip_secret(id: String, secret: bool) -> Result<Clip, RuntimeError> {
    item_response(Method::SetSecret { id, secret }).await
}

pub async fn clip_image_preview(
    id: String,
    max_edge: Option<u32>,
    bounds: Option<ClipImagePreviewBounds>,
) -> Result<ClipImagePreview, RuntimeError> {
    let bounds = bounds.map(|bounds| copypaste_ipc::ImagePreviewBounds {
        width: bounds.width,
        height: bounds.height,
    });
    #[cfg(target_os = "android")]
    return crate::runtime_android::image_preview(id, max_edge, bounds).await;
    #[cfg(not(target_os = "android"))]
    {
        let response = client::request(Method::ImagePreview {
            id,
            max_edge,
            bounds,
        })
        .await?;
        image_preview_response(response.data)
    }
}

#[cfg(any(not(target_os = "android"), test))]
fn image_preview_response(data: Option<ResponseData>) -> Result<ClipImagePreview, RuntimeError> {
    match data {
        Some(ResponseData::ImagePreview(preview)) => image_preview(preview),
        _ => Err(RuntimeError::internal()),
    }
}

/// Lazily returns the persisted source-application icon when the backend has
/// authenticated icon metadata for this clip.
pub async fn source_app_icon(id: String) -> Result<Option<ClipImagePreview>, RuntimeError> {
    let response = client::request(Method::SourceAppIcon { id }).await?;
    source_app_icon_response(response.data)
}

fn source_app_icon_response(
    data: Option<ResponseData>,
) -> Result<Option<ClipImagePreview>, RuntimeError> {
    match data {
        Some(ResponseData::SourceAppIcon(preview)) => image_preview(preview).map(Some),
        Some(ResponseData::Empty {}) => Ok(None),
        _ => Err(RuntimeError::internal()),
    }
}

fn image_preview(preview: copypaste_ipc::ImagePreview) -> Result<ClipImagePreview, RuntimeError> {
    let png_bytes = STANDARD
        .decode(preview.png_base64)
        .map_err(|_| RuntimeError::internal())?;
    Ok(ClipImagePreview {
        png_bytes,
        width: preview.width,
        height: preview.height,
    })
}

pub(crate) fn clip(item: copypaste_ipc::Item) -> Clip {
    Clip {
        secret: item.privacy.secret,
        transient: item.privacy.transient,
        id: item.id,
        content: item.content,
        content_type: item.content_type,
        content_class: content_class(item.content_class),
        semantic_kind: item.semantic_kind.map(semantic_kind),
        color_rgba: item.color_rgba,
        created_at_ms: item.created_at,
        pinned: item.pinned,
        tag_ids: item.tag_ids,
        origin_device_name: item.origin_device_name,
        origin_device_class: device_class(item.origin_device_class),
        source_app_name: item.source_app_name,
        source_app_icon_id: item.source_app_icon_id,
        truncated: item.truncated,
        line_count: item.line_count,
        too_large_to_sync: item.too_large_to_sync,
        file_details: item.file_details.map(|details| ClipFileDetails {
            filename: details.filename,
            mime_type: details.mime_type,
            source_reference: details.source_reference,
            source_available: details.source_available,
            size_bytes: details.size_bytes,
            file_count: details.file_count,
            files: details
                .files
                .into_iter()
                .map(|member| ClipFileMember {
                    filename: member.filename,
                    size_bytes: member.size_bytes,
                    source_reference: member.source_reference,
                })
                .collect(),
        }),
        image_details: item.image_details.map(|details| ClipImageDetails {
            width: details.width,
            height: details.height,
            size_bytes: details.size_bytes,
        }),
        annotations: item.annotations.map(ClipAnnotationState::from),
        formats: item.formats,
        rich_preview: item.rich_preview.map(|runs| {
            runs.into_iter()
                .map(|run| ClipRichRun {
                    text: run.text,
                    bold: run.style.bold,
                    italic: run.style.italic,
                    underline: run.style.underline,
                    strike: run.style.strike,
                    code: run.style.code,
                    link: run.style.link,
                    heading: run.style.heading,
                })
                .collect()
        }),
    }
}

fn semantic_kind(value: copypaste_ipc::SemanticKind) -> ClipSemanticKind {
    match value {
        copypaste_ipc::SemanticKind::PlainText => ClipSemanticKind::PlainText,
        copypaste_ipc::SemanticKind::Link => ClipSemanticKind::Link,
        copypaste_ipc::SemanticKind::Email => ClipSemanticKind::Email,
        copypaste_ipc::SemanticKind::Color => ClipSemanticKind::Color,
        copypaste_ipc::SemanticKind::Phone => ClipSemanticKind::Phone,
        copypaste_ipc::SemanticKind::Code => ClipSemanticKind::Code,
        copypaste_ipc::SemanticKind::Json => ClipSemanticKind::Json,
        copypaste_ipc::SemanticKind::Path => ClipSemanticKind::Path,
        copypaste_ipc::SemanticKind::Credentials => ClipSemanticKind::Credentials,
    }
}

fn content_class(value: copypaste_ipc::ContentClass) -> ClipContentClass {
    match value {
        copypaste_ipc::ContentClass::Text => ClipContentClass::Text,
        copypaste_ipc::ContentClass::Image => ClipContentClass::Image,
        copypaste_ipc::ContentClass::File => ClipContentClass::File,
        copypaste_ipc::ContentClass::Other => ClipContentClass::Other,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn image_preview_preserves_bytes_and_dimensions() {
        let bytes = [0, 1, 2, 127, 128, 255];
        let preview = image_preview(copypaste_ipc::ImagePreview {
            png_base64: STANDARD.encode(bytes),
            width: 123,
            height: 456,
        })
        .unwrap();
        assert_eq!(preview.png_bytes, bytes);
        assert_eq!((preview.width, preview.height), (123, 456));
    }

    #[test]
    fn image_preview_rejects_invalid_base64_without_panicking() {
        let error = image_preview(copypaste_ipc::ImagePreview {
            png_base64: "invalid!".into(),
            width: 1,
            height: 1,
        })
        .unwrap_err();
        assert_eq!(error.code, "runtime_internal");
    }

    #[test]
    fn image_and_source_icon_responses_preserve_bytes_and_missing_icon() {
        let input = copypaste_ipc::ImagePreview {
            png_base64: STANDARD.encode([137, 80, 78, 71]),
            width: 8,
            height: 6,
        };
        let image =
            image_preview_response(Some(ResponseData::ImagePreview(input.clone()))).unwrap();
        let icon = source_app_icon_response(Some(ResponseData::SourceAppIcon(input)))
            .unwrap()
            .unwrap();
        assert_eq!(image.png_bytes, [137, 80, 78, 71]);
        assert_eq!(icon.png_bytes, image.png_bytes);
        assert_eq!((icon.width, icon.height), (8, 6));
        assert!(source_app_icon_response(Some(ResponseData::Empty {}))
            .unwrap()
            .is_none());
        assert_eq!(
            source_app_icon_response(None).unwrap_err().code,
            "runtime_internal"
        );
    }

    #[test]
    fn clip_maps_original_image_metadata_and_sync_warning() {
        let mapped = clip(copypaste_ipc::Item {
            privacy: Default::default(),
            id: "image-1".into(),
            content: "[image]".into(),
            content_type: copypaste_ipc::content_type::IMAGE_PNG.into(),
            content_class: copypaste_ipc::ContentClass::Image,
            semantic_kind: None,
            color_rgba: None,
            created_at: 1,
            pinned: true,
            tag_ids: vec!["work".into()],
            file_details: None,
            image_details: Some(copypaste_ipc::ImageDetails {
                width: 1_920,
                height: 1_080,
                size_bytes: 4_096,
            }),
            origin_device_id: "device-1".into(),
            origin_device_name: Some("Phone".into()),
            origin_device_class: copypaste_ipc::DeviceClass::Phone,
            source_app_bundle_id: None,
            source_app_name: Some("Camera".into()),
            source_app_icon_id: None,
            too_large_to_sync: true,
            line_count: None,
            ..copypaste_ipc::Item::default()
        });

        let metadata = mapped.image_details.expect("image metadata");
        assert_eq!((metadata.width, metadata.height), (1_920, 1_080));
        assert_eq!(metadata.size_bytes, 4_096);
        assert!(mapped.too_large_to_sync);
        assert_eq!(mapped.origin_device_class, DeviceClass::Phone);
        assert_eq!(mapped.tag_ids, ["work"]);
    }
}
