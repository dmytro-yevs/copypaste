//! Flutter-facing runtime API.
//!
//! DTOs deliberately contain only safe display data. Generated pairing
//! credentials and SAS values remain in protected platform adapters. The sole
//! secret input is a user-entered join code submitted from protected UI.

use base64::{engine::general_purpose::STANDARD, Engine as _};
use copypaste_ipc::{Method, ResponseData};

use crate::client;

pub mod applications;
pub mod clips;
pub mod device_sync;
pub mod diagnostics;
pub mod handler;
pub mod paste_queue;
pub mod rules;
pub mod space;
pub mod storage;
pub mod transforms;

/// The payload of one successful reply.
pub(crate) async fn request_data(method: Method) -> Result<ResponseData, RuntimeError> {
    client::request(method)
        .await?
        .data
        .ok_or_else(RuntimeError::internal)
}

/// The `$variant` payload of a reply to `$method`, or an internal error.
macro_rules! expect_data {
    ($method:expr, $variant:path) => {
        match crate::api::request_data($method).await? {
            $variant(value) => value,
            _ => return Err(crate::api::RuntimeError::internal()),
        }
    };
}
pub(crate) use expect_data;

async fn module_request(operation: copypaste_ipc::ModuleOperation) -> Result<String, RuntimeError> {
    let response = client::request(Method::Modules { operation }).await?;
    match response.data {
        Some(ResponseData::Modules { json }) => Ok(json),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn modules_list() -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::List).await
}

pub async fn module_install(package_path: String) -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Install { package_path }).await
}

pub async fn module_stage_update(
    id: String,
    package_path: String,
    app_version: String,
) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::StageUpdate {
        id,
        package_path,
        app_version,
    })
    .await
    .map(|_| ())
}

/// Enabling echoes every declared capability the user confirmed, by its wire
/// name (`history_read`, …).
pub async fn module_set_enabled(
    id: String,
    enabled: bool,
    capabilities: Vec<String>,
) -> Result<(), RuntimeError> {
    let capabilities = capabilities
        .into_iter()
        .map(|name| serde_json::from_value(serde_json::Value::String(name)))
        .collect::<Result<_, _>>()
        .map_err(|_| RuntimeError::internal())?;
    module_request(copypaste_ipc::ModuleOperation::SetEnabled {
        id,
        enabled,
        capabilities,
    })
    .await
    .map(|_| ())
}

/// The app UI locale for module strings, such as `uk` or `en-US`.
pub async fn module_set_locale(locale: String) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::SetLocale { locale })
        .await
        .map(|_| ())
}

/// JSON list of the module prompts waiting for the user.
pub async fn module_prompts() -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Prompts).await
}

/// `None` dismisses the prompt.
pub async fn module_answer_prompt(
    prompt_id: String,
    choice: Option<String>,
) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::AnswerPrompt { prompt_id, choice })
        .await
        .map(|_| ())
}

pub async fn module_set_preferences(id: String, values_json: String) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::SetPreferences { id, values_json })
        .await
        .map(|_| ())
}

pub async fn module_remove(id: String) -> Result<(), RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Remove { id })
        .await
        .map(|_| ())
}

pub async fn module_invoke(
    id: String,
    command: String,
    arguments_json: String,
) -> Result<String, RuntimeError> {
    module_request(copypaste_ipc::ModuleOperation::Invoke {
        id,
        command,
        arguments_json,
    })
    .await
}

#[derive(Debug, Clone)]
pub struct RuntimeError {
    pub code: String,
    pub message: String,
}

impl RuntimeError {
    pub(crate) fn daemon_unreachable() -> Self {
        Self {
            code: "daemon_unreachable".into(),
            message: "CopyPaste is not running.".into(),
        }
    }

    #[cfg(not(target_os = "android"))]
    pub(crate) fn timeout() -> Self {
        Self {
            code: "runtime_timeout".into(),
            message: "CopyPaste did not respond in time.".into(),
        }
    }

    pub(crate) fn internal() -> Self {
        Self {
            code: "runtime_internal".into(),
            message: "CopyPaste could not complete the request.".into(),
        }
    }

    fn export_write_failed() -> Self {
        Self {
            code: "export_write_failed".into(),
            message: "The text history export could not be saved.".into(),
        }
    }

    pub(crate) fn not_initialized() -> Self {
        Self {
            code: "runtime_not_initialized".into(),
            message: "CopyPaste is starting.".into(),
        }
    }

    pub(crate) fn runtime_conflict() -> Self {
        Self {
            code: "runtime_conflict".into(),
            message: "CopyPaste runtime ownership is already configured.".into(),
        }
    }

    #[cfg_attr(not(target_os = "linux"), allow(dead_code))]
    pub(crate) fn runtime_endpoint_invalid() -> Self {
        Self {
            code: "runtime_endpoint_invalid".into(),
            message: "CopyPaste runtime endpoint is invalid.".into(),
        }
    }

    #[cfg_attr(target_os = "linux", allow(dead_code))]
    pub(crate) fn runtime_attachment_unsupported() -> Self {
        Self {
            code: "runtime_attachment_unsupported".into(),
            message: "CopyPaste runtime attachment is unavailable on this platform.".into(),
        }
    }

    pub(crate) fn unsafe_data_directory() -> Self {
        Self {
            code: "unsafe_data_directory".into(),
            message: "CopyPaste runtime data directory is invalid.".into(),
        }
    }

    pub(crate) fn daemon_start_failed() -> Self {
        Self {
            code: "daemon_start_failed".into(),
            message: "CopyPaste could not start its runtime.".into(),
        }
    }

    pub(crate) fn daemon_spawn_failed() -> Self {
        Self {
            code: "daemon_spawn_failed".into(),
            message: "CopyPaste could not launch its runtime helper.".into(),
        }
    }

    pub(crate) fn daemon_exited_early() -> Self {
        Self {
            code: "daemon_exited_early".into(),
            message: "CopyPaste runtime helper exited during startup.".into(),
        }
    }

    pub(crate) fn ceremony_not_found() -> Self {
        Self {
            code: "pairing_ceremony_not_found".into(),
            message: "That pairing ceremony is no longer active.".into(),
        }
    }

    pub(crate) fn watch_not_found() -> Self {
        Self {
            code: "runtime_watch_not_found".into(),
            message: "That runtime watch is no longer active.".into(),
        }
    }

    pub(crate) fn data_erase_failed() -> Self {
        Self {
            code: "data_erase_failed".into(),
            message: "CopyPaste could not delete all of its data.".into(),
        }
    }

    pub(crate) fn from_daemon(code: String, message: String) -> Self {
        Self { code, message }
    }
}

impl std::fmt::Display for RuntimeError {
    fn fmt(&self, formatter: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        formatter.write_str(&self.message)
    }
}

impl std::error::Error for RuntimeError {}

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
    pub annotations: Option<clips::ClipAnnotationState>,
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
pub struct ClipPage {
    pub clips: Vec<Clip>,
    pub next_cursor: Option<String>,
    pub skipped_undecryptable: u32,
}
#[derive(Debug, Clone)]
pub struct HistoryDeviceFacet {
    pub id: String,
    pub label: String,
    pub device_class: DeviceClass,
}

#[derive(Debug, Clone)]
pub struct HistorySourceAppFacet {
    pub id: String,
    pub label: String,
    pub icon_id: Option<String>,
}
#[derive(Debug, Clone)]
pub struct HistoryFacets {
    pub origin_devices: Vec<HistoryDeviceFacet>,
    pub source_apps: Vec<HistorySourceAppFacet>,
    pub tags: Vec<HistoryTag>,
}

#[derive(Debug, Clone)]
pub struct HistoryTag {
    pub id: String,
    pub name: String,
}
#[derive(Debug, Clone)]
pub struct ClipTags {
    pub clip_id: String,
    pub tag_ids: Vec<String>,
}
#[derive(Debug, Clone)]
pub struct HistoryTags {
    pub tags: Vec<HistoryTag>,
    pub assignments: Vec<ClipTags>,
}

pub async fn history_tags(clip_ids: Vec<String>) -> Result<HistoryTags, RuntimeError> {
    let response = client::request(Method::HistoryTags { clip_ids }).await?;
    let Some(ResponseData::HistoryTags(data)) = response.data else {
        return Err(RuntimeError::internal());
    };
    Ok(HistoryTags {
        tags: data
            .tags
            .into_iter()
            .map(|tag| HistoryTag {
                id: tag.id,
                name: tag.name,
            })
            .collect(),
        assignments: data
            .assignments
            .into_iter()
            .map(|(clip_id, tag_ids)| ClipTags { clip_id, tag_ids })
            .collect(),
    })
}

pub async fn save_history_tag(id: Option<String>, name: String) -> Result<(), RuntimeError> {
    client::request(Method::MutateHistoryTags {
        mutation: copypaste_ipc::HistoryTagMutation::Save { id, name },
    })
    .await?;
    Ok(())
}
pub async fn delete_history_tag(id: String) -> Result<(), RuntimeError> {
    client::request(Method::MutateHistoryTags {
        mutation: copypaste_ipc::HistoryTagMutation::Delete { id },
    })
    .await?;
    Ok(())
}
pub async fn change_clip_tags(
    clip_ids: Vec<String>,
    tag_ids: Vec<String>,
    assigned: bool,
) -> Result<(), RuntimeError> {
    client::request(Method::MutateHistoryTags {
        mutation: copypaste_ipc::HistoryTagMutation::Assign {
            clip_ids,
            tag_ids,
            assigned,
        },
    })
    .await?;
    Ok(())
}

/// Rust-owned query DTO for the generated Flutter API.
///
/// It maps one-for-one to `copypaste_ipc::HistoryQuery`; no Dart model
/// reimplements filtering, ordering or cursor semantics.
#[derive(Debug, Clone)]
pub struct ClipQuery {
    pub search: Option<String>,
    pub content_classes: Vec<ClipContentClass>,
    pub semantic_kinds: Vec<ClipSemanticKind>,
    pub pinned_only: bool,
    pub origin_device_id: Option<String>,
    pub source_app_bundle_id: Option<String>,
    pub sort: ClipSort,
    pub captured_from_ms: Option<i64>,
    pub captured_before_ms: Option<i64>,
    pub tag_ids: Vec<String>,
    pub untagged_only: bool,
}

/// One displayed group of unpinned clips: `[from_ms, before_ms)` in Unix
/// milliseconds, computed by the caller from its own calendar and time zone.
#[derive(Debug, Clone)]
pub struct ClipCountRange {
    pub from_ms: i64,
    pub before_ms: i64,
}

/// Exact sizes of the groups a History list shows; `ranges` follows the
/// order of the request.
#[derive(Debug, Clone)]
pub struct ClipGroupCounts {
    pub pinned: u64,
    pub ranges: Vec<u64>,
}

#[derive(Debug, Clone, Copy)]
pub enum ClipSort {
    Newest,
    Oldest,
    Relevance,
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

#[derive(Debug, Clone)]
pub struct Peer {
    pub pairing_id: String,
    pub device_id: Option<String>,
    pub name: String,
    pub last_seen_ms: i64,
    pub online: bool,
    pub details: Option<DeviceDetails>,
}

#[derive(Debug, Clone)]
pub struct DiscoveredDevice {
    pub discovery_id: String,
    pub name: String,
    pub address: String,
    pub paired: bool,
    pub last_seen_ms: i64,
    pub details: Option<DeviceDetails>,
}

#[derive(Debug, Clone)]
pub struct SyncOutcome {
    pub pairing_id: String,
    pub name: String,
    pub sent: u32,
    pub received: u32,
    pub error_code: Option<String>,
}

#[derive(Debug, Clone)]
pub struct ThisDevice {
    /// The stable local device identity, never a pairing id.
    pub device_id: Option<String>,
    pub name: String,
    pub app_version: String,
    pub protocol_version: u32,
    pub listen_address: Option<String>,
    pub details: Option<DeviceDetails>,
}

/// Display-safe observations of a device. This intentionally excludes pairing
/// material and any credential-derived values.
#[derive(Debug, Clone)]
pub struct DeviceDetails {
    pub profile: Option<DeviceProfile>,
    pub endpoint: Option<DeviceEndpoint>,
    pub latency: Option<DeviceLatency>,
    pub presence: Option<DevicePresence>,
}

#[derive(Debug, Clone)]
pub struct DeviceProfile {
    pub display_name: String,
    pub app_version: Option<String>,
    pub protocol_version: Option<u32>,
    pub platform: DevicePlatform,
    pub device_class: DeviceClass,
    pub os_name: Option<String>,
    pub os_version: Option<String>,
    pub model: Option<String>,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct DeviceEndpoint {
    pub lan_endpoint: String,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct DeviceLatency {
    /// Encrypted Probe-to-ProbeAck round-trip time after the Noise handshake.
    pub round_trip_latency_ms: u64,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct DevicePresence {
    pub state: DevicePresenceState,
    pub last_seen_ms: i64,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DevicePlatform {
    Macos,
    Windows,
    Android,
    Unknown,
    Linux,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeviceClass {
    Desktop,
    Laptop,
    Phone,
    Tablet,
    Unknown,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DevicePresenceState {
    Online,
    Offline,
    Unknown,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeviceObservationProvenance {
    SelfReported,
    Observed,
    Measured,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeviceObservationTrust {
    Local,
    Unverified,
    Authenticated,
}

#[derive(Debug, Clone)]
pub struct RuntimeEvent {
    pub sync_status: Option<RuntimeSyncStatus>,
    pub kind: String,
    pub item_count: u64,
    pub captured: bool,
    pub captured_item_id: Option<String>,
    pub progress: Option<FileProgress>,
    pub file_operation: Option<FileOperationUpdate>,
    pub capture: Option<CaptureState>,
    pub runtime_watch: bool,
    /// Bitset of the library record kinds a `library` event covers.
    pub library_kinds: Option<u32>,
    pub paste_queue_revision: Option<u64>,
    /// Counts of a long operation, on `operation_progress` events.
    pub operation: Option<rules::OperationProgressView>,
}

#[derive(Debug, Clone)]
pub struct FileProgress {
    pub token: String,
    pub written: u64,
    pub total: u64,
}

/// Safe pairing state for ordinary Flutter UI. It deliberately has no invite
/// code, QR payload, SAS, network address, or peer identity value.
#[derive(Debug, Clone)]
pub struct PairingCeremony {
    pub ceremony_id: String,
    pub state: String,
    pub expires_in_ms: Option<u64>,
    pub peer_name: Option<String>,
    pub failure_message: Option<String>,
    /// Confirming replaces an earlier pairing with this device that only
    /// this side still holds.
    pub replaces_pairing: bool,
}

/// Invitation material for immediate display in the active pairing inspector.
pub struct PairingInvitation {
    pub qr_png: Vec<u8>,
    pub code: String,
    pub address: Option<String>,
}

#[derive(Debug, Clone)]
pub enum SyncPhase {
    Unavailable,
    Disabled,
    Waiting,
    Syncing,
    Synced,
    Failed,
}

#[derive(Debug, Clone)]
pub struct RuntimePeerSyncStatus {
    pub pairing_id: String,
    pub name: String,
    pub phase: SyncPhase,
    pub started_at_ms: Option<i64>,
    pub last_success_ms: Option<i64>,
    pub sent: u64,
    pub received: u64,
    pub skipped_too_large: u64,
    pub error: Option<String>,
    pub connection: DevicePresenceState,
    pub checking: bool,
    pub address_known: bool,
    pub issues: Vec<RuntimeSyncIssue>,
}

#[derive(Debug, Clone)]
pub struct RuntimeSyncIssue {
    pub code: String,
    pub scope: String,
    pub title: String,
    pub message: String,
    pub severity: String,
    pub blocking: bool,
    pub pending: bool,
    pub since_ms: i64,
    pub count: u64,
}

#[derive(Debug, Clone)]
pub struct RuntimeSyncStatus {
    pub revision: u64,
    pub phase: SyncPhase,
    pub peers: Vec<RuntimePeerSyncStatus>,
    pub log: Vec<RuntimeSyncLogEntry>,
    pub diagnostics_available: bool,
    pub relay: RelayConnectionState,
}

/// The relay presence connection, for the sync settings.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RelayConnectionState {
    Off,
    Connecting,
    Connected,
    Unauthorized,
    Unreachable,
}

#[derive(Debug, Clone)]
pub struct RuntimeSyncLogEntry {
    pub pairing_id: String,
    pub timestamp_ms: i64,
    pub kind: String,
    pub error: Option<String>,
    pub sent: u64,
    pub received: u64,
    pub issue_title: Option<String>,
    pub issue_severity: Option<String>,
    /// When the problem cleared; absent while it is still active.
    pub resolved_ms: Option<i64>,
}

fn issue_severity(value: copypaste_ipc::sync_issue::SyncIssueSeverity) -> &'static str {
    match value {
        copypaste_ipc::sync_issue::SyncIssueSeverity::Info => "info",
        copypaste_ipc::sync_issue::SyncIssueSeverity::Warning => "warning",
        copypaste_ipc::sync_issue::SyncIssueSeverity::Error => "error",
    }
}
fn device_presence_state(value: copypaste_ipc::DevicePresence) -> DevicePresenceState {
    match value {
        copypaste_ipc::DevicePresence::Online => DevicePresenceState::Online,
        copypaste_ipc::DevicePresence::Offline => DevicePresenceState::Offline,
        copypaste_ipc::DevicePresence::Unknown => DevicePresenceState::Unknown,
    }
}

pub(crate) fn runtime_sync_status(status: copypaste_ipc::SyncStatus) -> RuntimeSyncStatus {
    fn phase(value: copypaste_ipc::SyncPhase) -> SyncPhase {
        match value {
            copypaste_ipc::SyncPhase::Unavailable => SyncPhase::Unavailable,
            copypaste_ipc::SyncPhase::Disabled => SyncPhase::Disabled,
            copypaste_ipc::SyncPhase::Waiting => SyncPhase::Waiting,
            copypaste_ipc::SyncPhase::Syncing => SyncPhase::Syncing,
            copypaste_ipc::SyncPhase::Synced => SyncPhase::Synced,
            copypaste_ipc::SyncPhase::Failed => SyncPhase::Failed,
        }
    }
    RuntimeSyncStatus {
        relay: match status.relay {
            copypaste_ipc::RelayState::Off => RelayConnectionState::Off,
            copypaste_ipc::RelayState::Connecting => RelayConnectionState::Connecting,
            copypaste_ipc::RelayState::Connected => RelayConnectionState::Connected,
            copypaste_ipc::RelayState::Unauthorized => RelayConnectionState::Unauthorized,
            copypaste_ipc::RelayState::Unreachable => RelayConnectionState::Unreachable,
        },
        diagnostics_available: status.diagnostics_available,
        log: status
            .log
            .into_iter()
            .map(|entry| RuntimeSyncLogEntry {
                pairing_id: entry.pairing_id,
                timestamp_ms: entry.timestamp_ms,
                kind: match entry.kind {
                    copypaste_ipc::sync_status::SyncLogKind::Offline => "offline",
                    copypaste_ipc::sync_status::SyncLogKind::Online => "online",
                    copypaste_ipc::sync_status::SyncLogKind::Failed => "failed",
                    copypaste_ipc::sync_status::SyncLogKind::Recovered => "recovered",
                    copypaste_ipc::sync_status::SyncLogKind::Transferred => "transferred",
                    copypaste_ipc::sync_status::SyncLogKind::ProblemDetected => "problem_detected",
                    copypaste_ipc::sync_status::SyncLogKind::ProblemResolved => "problem_resolved",
                }
                .into(),
                issue_title: entry.issue_code.map(|code| code.title().into()),
                issue_severity: entry
                    .issue_code
                    .map(|code| issue_severity(code.severity()).into()),
                error: entry.error,
                sent: entry.sent,
                received: entry.received,
                resolved_ms: entry.resolved_ms,
            })
            .collect(),
        revision: status.revision,
        phase: phase(status.phase),
        peers: status
            .peers
            .into_iter()
            .map(|peer| RuntimePeerSyncStatus {
                connection: device_presence_state(peer.connection),
                checking: peer.checking,
                address_known: peer.address_known,
                issues: peer
                    .issues
                    .into_iter()
                    .map(|issue| RuntimeSyncIssue {
                        code: issue.code.as_str().into(),
                        scope: issue.code.scope().into(),
                        title: issue.code.title().into(),
                        message: issue.code.message().into(),
                        severity: issue_severity(issue.code.severity()).into(),
                        blocking: issue.code.blocking(),
                        pending: issue.code.pending(),
                        since_ms: issue.since_ms,
                        count: issue.count,
                    })
                    .collect(),
                pairing_id: peer.pairing_id,
                name: peer.name,
                phase: phase(peer.phase),
                started_at_ms: peer.started_at_ms,
                last_success_ms: peer.last_success_ms,
                sent: peer.sent,
                received: peer.received,
                skipped_too_large: peer.skipped_too_large,
                error: peer.error,
            })
            .collect(),
    }
}

#[derive(Debug, Clone)]
pub struct CaptureState {
    pub capture_watch: bool,
    pub capture_revision: u64,
    pub runtime_watch: bool,
    pub sync_status: RuntimeSyncStatus,
    pub running: bool,
    pub paused: bool,
    pub private_mode_epoch: u64,
    pub settings_health: Option<RuntimeSettingsHealth>,
}

/// Safe diagnostic context for settings that were recovered with protective
/// fallback values after their persisted record could not be decoded.
#[derive(Debug, Clone)]
pub struct RuntimeSettingsHealth {
    pub record_unreadable: bool,
    pub unreadable_fields: Vec<String>,
}

#[derive(Debug, Clone)]
pub struct RuntimeSettingsData {
    pub max_file_size_bytes: u64,
    pub skip_secret: bool,
    pub skip_transient: bool,
    pub retention_days: u32,
    pub storage_quota_bytes: u64,
    pub excluded_app_ids: Vec<String>,
    pub lan_visibility: bool,
    pub sync_enabled: bool,
    /// Empty when the relay is off.
    pub relay_url: String,
    pub port_mapping: bool,
    pub instant_clipboard: bool,
    pub notify_on_copy: bool,
    pub notification_preview: bool,
    pub sound_on_copy: bool,
    pub file_storage: RuntimeFileStorage,
    /// Empty asks for a destination every time.
    pub file_save_folder: String,
    pub auto_download_files: bool,
    pub restore_clipboard_on_start: bool,
    pub log_level: RuntimeLogLevel,
    /// Absent when the runtime did not report it; never an estimate.
    pub storage_usage: Option<RuntimeStorageUsage>,
}

/// Link to captured files, or keep an encrypted copy that outlives them.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RuntimeFileStorage {
    Link,
    Copy,
}

impl From<copypaste_ipc::FileStorageMode> for RuntimeFileStorage {
    fn from(mode: copypaste_ipc::FileStorageMode) -> Self {
        match mode {
            copypaste_ipc::FileStorageMode::Link => Self::Link,
            copypaste_ipc::FileStorageMode::Copy => Self::Copy,
        }
    }
}

impl From<RuntimeFileStorage> for copypaste_ipc::FileStorageMode {
    fn from(mode: RuntimeFileStorage) -> Self {
        match mode {
            RuntimeFileStorage::Link => Self::Link,
            RuntimeFileStorage::Copy => Self::Copy,
        }
    }
}

/// How much the runtime log records on this device.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RuntimeLogLevel {
    Error,
    Warning,
    Info,
    Debug,
}

impl From<copypaste_ipc::LogVerbosity> for RuntimeLogLevel {
    fn from(level: copypaste_ipc::LogVerbosity) -> Self {
        match level {
            copypaste_ipc::LogVerbosity::Error => Self::Error,
            copypaste_ipc::LogVerbosity::Warning => Self::Warning,
            copypaste_ipc::LogVerbosity::Info => Self::Info,
            copypaste_ipc::LogVerbosity::Debug => Self::Debug,
        }
    }
}

impl From<RuntimeLogLevel> for copypaste_ipc::LogVerbosity {
    fn from(level: RuntimeLogLevel) -> Self {
        match level {
            RuntimeLogLevel::Error => Self::Error,
            RuntimeLogLevel::Warning => Self::Warning,
            RuntimeLogLevel::Info => Self::Info,
            RuntimeLogLevel::Debug => Self::Debug,
        }
    }
}

/// History weighed against the storage quota, from one settings reply.
/// Pinned clips are outside the quota and outside these values.
#[derive(Debug, Clone)]
pub struct RuntimeStorageUsage {
    pub used_bytes: u64,
    pub quota_bytes: u64,
    pub oldest_unpinned_at_ms: Option<i64>,
}

#[derive(Debug, Clone, Default)]
pub struct RuntimeSettingsPatch {
    pub max_file_size_bytes: Option<u64>,
    pub skip_secret: Option<bool>,
    pub skip_transient: Option<bool>,
    pub retention_days: Option<u32>,
    pub storage_quota_bytes: Option<u64>,
    pub excluded_app_ids: Option<Vec<String>>,
    pub lan_visibility: Option<bool>,
    pub sync_enabled: Option<bool>,
    pub relay_url: Option<String>,
    pub port_mapping: Option<bool>,
    pub instant_clipboard: Option<bool>,
    pub notify_on_copy: Option<bool>,
    pub notification_preview: Option<bool>,
    pub sound_on_copy: Option<bool>,
    pub file_storage: Option<RuntimeFileStorage>,
    /// An empty string asks for a destination every time.
    pub file_save_folder: Option<String>,
    pub auto_download_files: Option<bool>,
    pub restore_clipboard_on_start: Option<bool>,
    pub log_level: Option<RuntimeLogLevel>,
}

#[derive(Debug, Clone)]
pub struct CloudAccountStatus {
    pub configured: bool,
    pub signed_in: bool,
    pub key_ready: bool,
    pub email: Option<String>,
    pub last_sync_ms: Option<i64>,
    pub last_error: Option<String>,
    pub unreadable_uploads: u32,
}

#[derive(Debug, Clone)]
pub struct CloudSyncSummary {
    pub uploaded: u32,
    pub tombstoned: u32,
    pub downloaded: u32,
    pub applied: u32,
    pub skipped_undecryptable: u32,
    pub skipped_forged: u32,
    pub skipped_future: u32,
    pub skipped_too_large: u32,
}

#[derive(Debug, Clone)]
pub struct TextExportSummary {
    pub exported: u32,
    pub skipped_non_text: u32,
    pub skipped_undecryptable: u32,
}

#[derive(Debug, Clone)]
pub struct BackupSummary {
    pub size_bytes: u64,
}

/// One update of a running text export: rows read of `total`. The last update
/// carries the summary or the error, and the stream then ends.
#[derive(Debug, Clone)]
pub struct TextExportUpdate {
    pub processed: u64,
    pub total: u64,
    pub summary: Option<TextExportSummary>,
    pub error: Option<RuntimeError>,
}

/// One update of a running backup: database pages copied of `total`. The last
/// update carries the summary or the error, and the stream then ends.
#[derive(Debug, Clone)]
pub struct BackupUpdate {
    pub processed: u64,
    pub total: u64,
    pub summary: Option<BackupSummary>,
    pub error: Option<RuntimeError>,
}

/// Starts an app-owned desktop daemon in an explicit application data directory.
///
/// The application packaging layer supplies the bundled daemon executable. The
/// child receives no cloud configuration and exits when this bridge releases
/// its parent pipe. The data directory is isolated from the standalone CLI
/// daemon so each process has one unambiguous storage and lifetime owner.
pub async fn start_desktop_runtime(
    daemon_executable: String,
    data_dir: String,
) -> Result<(), RuntimeError> {
    crate::runtime::start(daemon_executable, data_dir).await
}

/// Returns the explicit endpoint of this bridge's owned Linux desktop runtime.
pub fn desktop_runtime_endpoint() -> Result<String, RuntimeError> {
    crate::runtime::desktop_endpoint()
}

/// Attaches this bridge to an explicitly supplied Linux desktop runtime endpoint.
pub async fn attach_desktop_runtime(endpoint: String) -> Result<(), RuntimeError> {
    crate::runtime::attach(endpoint).await
}

/// Releases the private app-parent pipe and lets the desktop daemon shut down.
pub fn stop_desktop_runtime() {
    crate::runtime::stop();
}

/// Keeps the owned desktop daemon capturing and syncing after this app exits.
/// The next [`start_desktop_runtime`] stops it and starts an owned one.
pub fn release_desktop_runtime() -> Result<(), RuntimeError> {
    crate::runtime::release()
}

/// Stops the owned desktop daemon, deletes its data directory and then the
/// device secret kept outside it. The runtime cannot be used afterwards.
pub async fn erase_desktop_runtime_data(daemon_executable: String) -> Result<(), RuntimeError> {
    crate::runtime::erase(daemon_executable).await
}

/// Returns runtime status only; it does not start or discover a
/// daemon. Startup remains owned by the application lifecycle integration.
pub async fn runtime_status() -> Result<ThisDevice, RuntimeError> {
    let response = client::request(Method::Status).await?;
    match response.data {
        Some(ResponseData::Status(status)) => Ok(this_device(status)),
        _ => Err(RuntimeError::internal()),
    }
}

/// Returns whether the daemon's clipboard transport is currently available.
pub async fn clipboard_available() -> Result<bool, RuntimeError> {
    let response = client::request(Method::Status).await?;
    match response.data {
        Some(ResponseData::Status(status)) => Ok(status.clipboard_available),
        _ => Err(RuntimeError::internal()),
    }
}

/// Return only the daemon's clipboard readiness and typed capabilities. The
/// status response also contains device identity and counters, which stay
/// behind this narrow boundary.
pub async fn platform_capabilities_json() -> Result<String, RuntimeError> {
    let response = client::request(Method::Status).await?;
    match response.data {
        Some(ResponseData::Status(status)) => serde_json::to_string(&serde_json::json!({
            "clipboard_available": status.clipboard_available,
            "capabilities": status.platform_capabilities,
        }))
        .map_err(|_| RuntimeError::internal()),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn capture_state() -> Result<CaptureState, RuntimeError> {
    let response = client::request(Method::Status).await?;
    match response.data {
        Some(ResponseData::Status(status)) => Ok(runtime_capture_state(status)),
        _ => Err(RuntimeError::internal()),
    }
}

pub(crate) fn runtime_capture_state(status: copypaste_ipc::StatusData) -> CaptureState {
    CaptureState {
        capture_watch: status.capture_watch,
        capture_revision: status.capture_revision,
        runtime_watch: status.runtime_watch,
        sync_status: runtime_sync_status(status.sync_status),
        running: status.capture_running,
        paused: status.private_mode,
        private_mode_epoch: status.private_mode_epoch,
        settings_health: status.settings_health.map(runtime_settings_health),
    }
}

pub async fn set_capture_paused(paused: bool) -> Result<CaptureState, RuntimeError> {
    let response = client::request(Method::SetPrivateMode { enabled: paused }).await?;
    let Some(ResponseData::PrivateMode(applied)) = response.data else {
        return Err(RuntimeError::internal());
    };
    // The change is already applied. A failed follow-up read must not report
    // it as failed: answer with the confirmed private mode only. Revision 0
    // is never newer than a capture state the client already holds.
    Ok(capture_state().await.unwrap_or_else(|_| CaptureState {
        capture_watch: false,
        capture_revision: 0,
        runtime_watch: false,
        sync_status: runtime_sync_status(copypaste_ipc::SyncStatus::default()),
        running: false,
        paused: applied.private_mode,
        private_mode_epoch: applied.private_mode_epoch,
        settings_health: None,
    }))
}

pub async fn get_runtime_settings() -> Result<RuntimeSettingsData, RuntimeError> {
    let response = client::request(Method::GetConfig).await?;
    match response.data {
        Some(ResponseData::Config(applied)) => Ok(runtime_settings(applied)),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn update_runtime_settings(
    patch: RuntimeSettingsPatch,
) -> Result<RuntimeSettingsData, RuntimeError> {
    let response = client::request(Method::SetConfig {
        patch: copypaste_ipc::ConfigPatch {
            retention_days: patch.retention_days,
            storage_quota_bytes: patch.storage_quota_bytes,
            max_file_size_bytes: patch.max_file_size_bytes,
            skip_secret: patch.skip_secret,
            skip_transient: patch.skip_transient,
            excluded_app_bundle_ids: patch.excluded_app_ids,
            lan_visibility: patch.lan_visibility,
            sync_enabled: patch.sync_enabled,
            relay_url: patch.relay_url,
            port_mapping: patch.port_mapping,
            instant_clipboard: patch.instant_clipboard,
            notify_on_copy: patch.notify_on_copy,
            notification_preview: patch.notification_preview,
            sound_on_copy: patch.sound_on_copy,
            file_storage: patch.file_storage.map(Into::into),
            file_save_folder: patch.file_save_folder,
            auto_download_files: patch.auto_download_files,
            restore_clipboard_on_start: patch.restore_clipboard_on_start,
            log_level: patch.log_level.map(Into::into),
            ..Default::default()
        },
    })
    .await?;
    match response.data {
        Some(ResponseData::Config(applied)) => Ok(runtime_settings(applied)),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn cloud_account_status() -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudStatus).await
}

pub async fn cloud_sign_in(
    email: String,
    password: String,
    passphrase: String,
) -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudSignIn {
        email,
        password,
        passphrase,
    })
    .await
}

pub async fn cloud_sign_up(
    email: String,
    password: String,
    passphrase: String,
) -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudSignUp {
        email,
        password,
        passphrase,
    })
    .await
}

pub async fn cloud_sign_out() -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudSignOut).await
}

pub async fn cloud_sync_now() -> Result<CloudSyncSummary, RuntimeError> {
    let response = client::request(Method::CloudSyncNow).await?;
    match response.data {
        Some(ResponseData::CloudSync(summary)) => Ok(CloudSyncSummary {
            uploaded: summary.uploaded,
            tombstoned: summary.tombstoned,
            downloaded: summary.downloaded,
            applied: summary.applied,
            skipped_undecryptable: summary.skipped_undecryptable,
            skipped_forged: summary.skipped_forged,
            skipped_future: summary.skipped_future,
            skipped_too_large: summary.skipped_too_large,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

/// Writes the text history to `file_path`, which must not exist, in this
/// process, reporting progress at most every 250 ms.
pub async fn export_text_history(
    file_path: String,
    sink: crate::frb_generated::StreamSink<TextExportUpdate>,
) {
    let mut progress = crate::update_throttle::UpdateThrottle::default();
    let result = export_text(&file_path, |processed, total| {
        if progress.observe(processed, total) {
            let _ = sink.add(TextExportUpdate {
                processed,
                total,
                summary: None,
                error: None,
            });
        }
    })
    .await;
    let (processed, total) = progress.last;
    let (summary, error) = match result {
        Ok(summary) => (Some(summary), None),
        Err(error) => (None, Some(error)),
    };
    let _ = sink.add(TextExportUpdate {
        processed,
        total,
        summary,
        error,
    });
}

async fn export_text(
    file_path: &str,
    mut on_progress: impl FnMut(u64, u64),
) -> Result<TextExportSummary, RuntimeError> {
    let mut file = crate::export_file::ExportFile::create(std::path::Path::new(file_path))
        .map_err(|_| RuntimeError::export_write_failed())?;
    let response = client::stream(Method::ExportStream, |frame| {
        let ResponseData::ExportChunk(chunk) = frame else {
            return Err(RuntimeError::internal());
        };
        file.write_items(&chunk.items)
            .map_err(|_| RuntimeError::export_write_failed())?;
        on_progress(chunk.progress.processed, chunk.progress.total);
        Ok(())
    })
    .await?;
    let Some(ResponseData::Export(summary)) = response.data else {
        return Err(RuntimeError::internal());
    };
    let exported = file
        .finish(&summary)
        .map_err(|_| RuntimeError::export_write_failed())?;
    Ok(TextExportSummary {
        exported: u32::try_from(exported).unwrap_or(u32::MAX),
        skipped_non_text: summary.skipped_non_text,
        skipped_undecryptable: summary.skipped_undecryptable,
    })
}

/// Writes an encrypted backup to `file_path`, which must not exist, reporting
/// progress at most every 250 ms.
pub async fn backup_history(
    file_path: String,
    sink: crate::frb_generated::StreamSink<BackupUpdate>,
) {
    let mut progress = crate::update_throttle::UpdateThrottle::default();
    let response = client::stream(
        Method::BackupStream {
            dest_path: file_path,
        },
        |frame| {
            let ResponseData::Progress(copied) = frame else {
                return Err(RuntimeError::internal());
            };
            if progress.observe(copied.processed, copied.total) {
                let _ = sink.add(BackupUpdate {
                    processed: copied.processed,
                    total: copied.total,
                    summary: None,
                    error: None,
                });
            }
            Ok(())
        },
    )
    .await;
    let (processed, total) = progress.last;
    let (summary, error) = match response.map(|response| response.data) {
        Ok(Some(ResponseData::Backup(summary))) => (
            Some(BackupSummary {
                size_bytes: summary.size_bytes,
            }),
            None,
        ),
        Ok(_) => (None, Some(RuntimeError::internal())),
        Err(error) => (None, Some(error)),
    };
    let _ = sink.add(BackupUpdate {
        processed,
        total,
        summary,
        error,
    });
}

pub async fn restore_history(file_path: String) -> Result<(), RuntimeError> {
    empty_response(Method::Restore {
        src_path: file_path,
        confirm: true,
    })
    .await
}

pub async fn list_clips(limit: u32, cursor: Option<String>) -> Result<ClipPage, RuntimeError> {
    let response = client::request(Method::List { limit, cursor }).await?;
    match response.data {
        Some(ResponseData::Page(page)) => Ok(ClipPage {
            clips: page.items.into_iter().map(clip).collect(),
            next_cursor: page.next_cursor,
            skipped_undecryptable: page.skipped_undecryptable,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn search_clips(query: String, limit: u32) -> Result<ClipPage, RuntimeError> {
    let response = client::request(Method::Search { query, limit }).await?;
    match response.data {
        Some(ResponseData::Page(page)) => Ok(ClipPage {
            clips: page.items.into_iter().map(clip).collect(),
            next_cursor: page.next_cursor,
            skipped_undecryptable: page.skipped_undecryptable,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

/// Lazily queries the complete retained history through the daemon's unified
/// filter/sort/cursor contract.
pub async fn query_clips(
    query: ClipQuery,
    limit: u32,
    cursor: Option<String>,
) -> Result<ClipPage, RuntimeError> {
    let response = client::request(Method::HistoryQuery {
        query: history_query(query),
        limit,
        cursor,
    })
    .await?;
    match response.data {
        Some(ResponseData::Page(page)) => Ok(ClipPage {
            clips: page.items.into_iter().map(clip).collect(),
            next_cursor: page.next_cursor,
            skipped_undecryptable: page.skipped_undecryptable,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

/// Counts the pinned clips `query` lists and its unpinned clips in each
/// range, from indexes only. `None` means the query has a filter that cannot
/// be counted exactly (text search or a kind filter); it is never an estimate.
pub async fn count_clip_groups(
    query: ClipQuery,
    ranges: Vec<ClipCountRange>,
) -> Result<Option<ClipGroupCounts>, RuntimeError> {
    let response = client::request(Method::HistoryCounts {
        query: history_query(query),
        ranges: ranges
            .into_iter()
            .map(|range| copypaste_ipc::HistoryCountRange {
                from_ms: range.from_ms,
                before_ms: range.before_ms,
            })
            .collect(),
    })
    .await?;
    match response.data {
        Some(ResponseData::HistoryCounts(counts)) => Ok(counts.map(|counts| ClipGroupCounts {
            pinned: counts.pinned,
            ranges: counts.ranges,
        })),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn history_facets() -> Result<HistoryFacets, RuntimeError> {
    let response = client::request(Method::HistoryFacets).await?;
    let Some(ResponseData::HistoryFacets(facets)) = response.data else {
        return Err(RuntimeError::internal());
    };
    let origin_devices = facets
        .origin_devices
        .into_iter()
        .map(|row| HistoryDeviceFacet {
            id: row.id,
            label: row.label,
            device_class: device_class(row.device_class),
        })
        .collect();
    let source_apps = facets
        .source_apps
        .into_iter()
        .map(|row| HistorySourceAppFacet {
            id: row.id,
            label: row.label,
            icon_id: row.icon_id,
        })
        .collect();
    Ok(HistoryFacets {
        origin_devices,
        source_apps,
        tags: facets
            .tags
            .into_iter()
            .map(|tag| HistoryTag {
                id: tag.id,
                name: tag.name,
            })
            .collect(),
    })
}

/// Allocates one independently cancellable runtime watch subscription.
pub fn allocate_runtime_watch() -> u64 {
    crate::runtime::allocate_watch()
}

/// Emits content-free backend invalidation signals until the matching Dart
/// subscription is cancelled. A `kind` of `items` or `peers` tells the
/// repository what to reload; it never carries a clip id or clipboard body.
pub async fn watch_runtime(
    watch_id: u64,
    sink: crate::frb_generated::StreamSink<RuntimeEvent>,
) -> Result<(), RuntimeError> {
    let result = crate::client::watch(watch_id, sink).await;
    crate::runtime::cancel_watch(watch_id);
    result
}

/// Cancels active generated runtime watch streams without waiting for a daemon
/// event. Repositories call this from their disposal path; runtime shutdown
/// also invokes it before releasing the daemon parent pipe.
pub fn cancel_runtime_watch(watch_id: u64) {
    crate::runtime::cancel_watch(watch_id);
}

/// Starts a Rust-held invitation ceremony and returns safe progress only.
pub async fn create_pairing_ceremony() -> Result<PairingCeremony, RuntimeError> {
    crate::protected::create().await
}

/// Sends a Nearby request without a manual invitation code.
pub async fn request_nearby_pairing(address: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::nearby(address).await
}

/// Adopts an inbound request once; returns only non-secret progress.
pub async fn incoming_pairing_ceremony() -> Result<Option<PairingCeremony>, RuntimeError> {
    crate::protected::incoming().await
}

/// Starts the backend `PairJoin { code, addr }` flow and returns safe progress.
pub async fn join_pairing_ceremony(
    code: String,
    address: String,
) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::join(code, address).await
}

/// Starts pairing from the one versioned `copypaste://pair` invite contract.
pub async fn join_pairing_uri(uri: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::join_uri(uri).await
}

/// Reads Rust-owned ceremony state without exposing SAS or invite material.
pub async fn pairing_ceremony_status(ceremony_id: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::status(&ceremony_id).await
}

/// Renders the Rust-held invitation only inside capture-protected Flutter UI.
pub async fn reveal_pairing_invitation(
    ceremony_id: String,
) -> Result<PairingInvitation, RuntimeError> {
    crate::protected::reveal_invitation_for_flutter(&ceremony_id).await
}

/// Returns the bound SAS only for immediate display in capture-protected UI.
pub async fn reveal_pairing_sas(ceremony_id: String) -> Result<String, RuntimeError> {
    crate::protected::reveal_sas_for_flutter(&ceremony_id).await
}

/// Records a decision only when it carries the freshly revealed bound SAS.
pub async fn confirm_pairing_ceremony(
    ceremony_id: String,
    verification_code: String,
    accept: bool,
) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::confirm(&ceremony_id, &verification_code, accept).await
}

pub async fn cancel_pairing_ceremony(ceremony_id: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::cancel(&ceremony_id).await
}

pub async fn dispose_pairing_ceremony(ceremony_id: String) -> Result<(), RuntimeError> {
    crate::protected::dispose(&ceremony_id).await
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

pub async fn save_clip_file(
    id: String,
    dest_path: String,
    download_token: Option<String>,
) -> Result<(), RuntimeError> {
    empty_response(Method::SaveFile {
        id,
        dest_path,
        download_token,
    })
    .await
}

pub async fn cancel_clip_file_download(id: String) -> Result<(), RuntimeError> {
    empty_response(Method::CancelFileDownload { id }).await
}

pub async fn history_file_import_max_bytes() -> Result<u64, RuntimeError> {
    let response = client::request(Method::GetConfig).await?;
    match response.data {
        Some(ResponseData::Config(config)) => Ok(config.config.max_file_size_bytes),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn import_clip_file(
    path: String,
    filename: String,
    mime_type: String,
    source_reference: Option<String>,
) -> Result<(), RuntimeError> {
    empty_response(Method::ImportFile {
        path,
        filename,
        mime_type,
        source_reference,
    })
    .await
}

pub async fn delete_clip(id: String) -> Result<(), RuntimeError> {
    empty_response(Method::Delete { id }).await
}

pub async fn delete_clips_through(through: Option<i64>) -> Result<u64, RuntimeError> {
    let response = client::request(Method::DeleteAll { through }).await?;
    match response.data {
        Some(ResponseData::Count(count)) => Ok(count),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn history_ceiling() -> Result<u64, RuntimeError> {
    let response = client::request(Method::HistoryCeiling).await?;
    match response.data {
        Some(ResponseData::Count(count)) => Ok(count),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn set_clip_pinned(id: String, pinned: bool) -> Result<Clip, RuntimeError> {
    item_response(Method::Pin { id, pinned }).await
}

/// Revisioned, content-free local spoiler visibility. Never synchronized to peers.
pub struct SpoilerState {
    pub revision: u64,
    pub revealed_ids: Vec<String>,
}

fn spoiler_state(response: copypaste_ipc::Response) -> Result<SpoilerState, RuntimeError> {
    match response.data {
        Some(ResponseData::SpoilerState {
            revision,
            revealed_ids,
        }) => Ok(SpoilerState {
            revision,
            revealed_ids,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn get_spoiler_state() -> Result<SpoilerState, RuntimeError> {
    spoiler_state(crate::client::request(Method::GetSpoilerState).await?)
}

pub async fn set_spoiler_revealed(
    id: Option<String>,
    revealed: bool,
) -> Result<SpoilerState, RuntimeError> {
    spoiler_state(crate::client::request(Method::SetSpoilerRevealed { id, revealed }).await?)
}

pub async fn set_clip_secret(id: String, secret: bool) -> Result<Clip, RuntimeError> {
    item_response(Method::SetSecret { id, secret }).await
}

pub async fn reorder_pinned_clips(ids: Vec<String>) -> Result<u64, RuntimeError> {
    let response = client::request(Method::ReorderPinned { ids }).await?;
    match response.data {
        Some(ResponseData::Count(count)) => Ok(count),
        _ => Err(RuntimeError::internal()),
    }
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

pub async fn list_peers() -> Result<Vec<Peer>, RuntimeError> {
    let response = client::request(Method::Peers).await?;
    match response.data {
        Some(ResponseData::Peers(peers)) => Ok(peers
            .into_iter()
            .map(|peer| Peer {
                pairing_id: peer.pairing_id,
                device_id: peer.device_id,
                name: peer.name,
                last_seen_ms: peer.last_seen_ms,
                online: peer.online,
                details: peer.details.map(device_details),
            })
            .collect()),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn list_discovered_devices() -> Result<Vec<DiscoveredDevice>, RuntimeError> {
    discovered_response(Method::Discovered).await
}

pub async fn rescan_devices() -> Result<Vec<DiscoveredDevice>, RuntimeError> {
    discovered_response(Method::Rescan).await
}

pub async fn sync_devices(pairing_id: Option<String>) -> Result<Vec<SyncOutcome>, RuntimeError> {
    sync_outcomes(Method::SyncNow { pairing_id }).await
}

/// Send clips to paired devices now, even while automatic sync is paused.
/// A device that took nothing it lacked reports zero sent and no error.
pub async fn send_clips_to_devices(
    item_ids: Vec<String>,
    pairing_ids: Vec<String>,
) -> Result<Vec<SyncOutcome>, RuntimeError> {
    sync_outcomes(Method::SendClips {
        pairing_ids,
        item_ids,
    })
    .await
}

async fn sync_outcomes(method: Method) -> Result<Vec<SyncOutcome>, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Sync(outcomes)) => Ok(outcomes
            .into_iter()
            .map(|outcome| SyncOutcome {
                pairing_id: outcome.pairing_id,
                name: outcome.name,
                sent: outcome.sent,
                received: outcome.received,
                error_code: outcome.error_code.map(|code| code.as_str().to_string()),
            })
            .collect()),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn unpair_device(pairing_id: String) -> Result<(), RuntimeError> {
    empty_response(Method::Unpair { pairing_id }).await
}

pub async fn revoke_device(pairing_id: String) -> Result<(), RuntimeError> {
    empty_response(Method::Revoke { pairing_id }).await
}

pub async fn this_device_name() -> Result<ThisDevice, RuntimeError> {
    runtime_status().await
}

pub async fn set_this_device_name(name: String) -> Result<(), RuntimeError> {
    empty_response(Method::SetDeviceName { name }).await
}

pub(crate) async fn item_response(method: Method) -> Result<Clip, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Item(item)) => Ok(clip(item)),
        _ => Err(RuntimeError::internal()),
    }
}

pub(crate) async fn empty_response(method: Method) -> Result<(), RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Empty {}) => Ok(()),
        _ => Err(RuntimeError::internal()),
    }
}

async fn discovered_response(method: Method) -> Result<Vec<DiscoveredDevice>, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Discovered(discovered)) => Ok(discovered
            .devices
            .into_iter()
            .map(|device| DiscoveredDevice {
                discovery_id: device.discovery_id,
                name: device.name,
                address: device.addr,
                paired: device.paired,
                last_seen_ms: device.last_seen_ms,
                details: device.details.map(device_details),
            })
            .collect()),
        _ => Err(RuntimeError::internal()),
    }
}

pub(crate) async fn cloud_status_response(
    method: Method,
) -> Result<CloudAccountStatus, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::CloudStatus(status)) => Ok(CloudAccountStatus {
            configured: status.configured,
            signed_in: status.signed_in,
            key_ready: status.key_ready,
            email: status.email,
            last_sync_ms: status.last_sync_ms,
            last_error: status.last_error,
            unreadable_uploads: status.unreadable_uploads,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

fn runtime_settings(applied: copypaste_ipc::ConfigApplied) -> RuntimeSettingsData {
    let config = applied.config;
    // The app process logs beside the runtime and follows the same level.
    copypaste_runtime_log::set_level(config.log_level);
    RuntimeSettingsData {
        storage_usage: applied.storage_usage.map(|usage| RuntimeStorageUsage {
            used_bytes: usage.used_bytes,
            quota_bytes: config.storage_quota_bytes,
            oldest_unpinned_at_ms: usage.oldest_unpinned_at,
        }),
        max_file_size_bytes: config.max_file_size_bytes,
        skip_secret: config.skip_secret,
        skip_transient: config.skip_transient,
        retention_days: config.retention_days,
        storage_quota_bytes: config.storage_quota_bytes,
        excluded_app_ids: config.excluded_app_bundle_ids,
        lan_visibility: config.lan_visibility,
        sync_enabled: config.sync_enabled,
        relay_url: config.relay_url,
        port_mapping: config.port_mapping,
        instant_clipboard: config.instant_clipboard,
        notify_on_copy: config.notify_on_copy,
        notification_preview: config.notification_preview,
        sound_on_copy: config.sound_on_copy,
        file_storage: config.file_storage.into(),
        file_save_folder: config.file_save_folder,
        auto_download_files: config.auto_download_files,
        restore_clipboard_on_start: config.restore_clipboard_on_start,
        log_level: config.log_level.into(),
    }
}

fn runtime_settings_health(health: copypaste_ipc::SettingsHealth) -> RuntimeSettingsHealth {
    RuntimeSettingsHealth {
        record_unreadable: health.record_unreadable,
        unreadable_fields: health.unreadable_fields,
    }
}

fn device_details(details: copypaste_ipc::DeviceDetails) -> DeviceDetails {
    DeviceDetails {
        profile: details.profile.map(device_profile),
        endpoint: details.endpoint.map(device_endpoint),
        latency: details.latency.map(device_latency),
        presence: details.presence.map(device_presence),
    }
}

fn this_device(status: copypaste_ipc::StatusData) -> ThisDevice {
    ThisDevice {
        device_id: status.device_id,
        name: status.device_name,
        app_version: status.version,
        protocol_version: status.protocol_version,
        listen_address: status.listen_addr,
        details: status.device_details.map(device_details),
    }
}

fn device_profile(profile: copypaste_ipc::DeviceProfileObservation) -> DeviceProfile {
    DeviceProfile {
        display_name: profile.display_name,
        app_version: profile.app_version,
        protocol_version: profile.protocol_version,
        platform: device_platform(profile.platform),
        device_class: device_class(profile.device_class),
        os_name: profile.os_name,
        os_version: profile.os_version,
        model: profile.model,
        provenance: device_observation_provenance(profile.provenance),
        trust: device_observation_trust(profile.trust),
        observed_at_ms: profile.observed_at_ms,
        fresh_until_ms: profile.fresh_until_ms,
    }
}

fn device_endpoint(endpoint: copypaste_ipc::DeviceEndpointObservation) -> DeviceEndpoint {
    DeviceEndpoint {
        lan_endpoint: endpoint.lan_endpoint,
        provenance: device_observation_provenance(endpoint.provenance),
        trust: device_observation_trust(endpoint.trust),
        observed_at_ms: endpoint.observed_at_ms,
        fresh_until_ms: endpoint.fresh_until_ms,
    }
}

fn device_latency(latency: copypaste_ipc::DeviceLatencyObservation) -> DeviceLatency {
    DeviceLatency {
        round_trip_latency_ms: latency.round_trip_latency_ms,
        provenance: device_observation_provenance(latency.provenance),
        trust: device_observation_trust(latency.trust),
        observed_at_ms: latency.observed_at_ms,
        fresh_until_ms: latency.fresh_until_ms,
    }
}

fn device_presence(presence: copypaste_ipc::DevicePresenceObservation) -> DevicePresence {
    DevicePresence {
        state: match presence.state {
            copypaste_ipc::DevicePresence::Online => DevicePresenceState::Online,
            copypaste_ipc::DevicePresence::Offline => DevicePresenceState::Offline,
            copypaste_ipc::DevicePresence::Unknown => DevicePresenceState::Unknown,
        },
        last_seen_ms: presence.last_seen_ms,
        provenance: device_observation_provenance(presence.provenance),
        trust: device_observation_trust(presence.trust),
        observed_at_ms: presence.observed_at_ms,
        fresh_until_ms: presence.fresh_until_ms,
    }
}

fn device_platform(platform: copypaste_ipc::DevicePlatform) -> DevicePlatform {
    match platform {
        copypaste_ipc::DevicePlatform::Macos => DevicePlatform::Macos,
        copypaste_ipc::DevicePlatform::Windows => DevicePlatform::Windows,
        copypaste_ipc::DevicePlatform::Android => DevicePlatform::Android,
        copypaste_ipc::DevicePlatform::Unknown => DevicePlatform::Unknown,
        copypaste_ipc::DevicePlatform::Linux => DevicePlatform::Linux,
    }
}

fn device_class(device_class: copypaste_ipc::DeviceClass) -> DeviceClass {
    match device_class {
        copypaste_ipc::DeviceClass::Desktop => DeviceClass::Desktop,
        copypaste_ipc::DeviceClass::Laptop => DeviceClass::Laptop,
        copypaste_ipc::DeviceClass::Phone => DeviceClass::Phone,
        copypaste_ipc::DeviceClass::Tablet => DeviceClass::Tablet,
        copypaste_ipc::DeviceClass::Unknown => DeviceClass::Unknown,
    }
}

fn device_observation_provenance(
    provenance: copypaste_ipc::DeviceObservationProvenance,
) -> DeviceObservationProvenance {
    match provenance {
        copypaste_ipc::DeviceObservationProvenance::SelfReported => {
            DeviceObservationProvenance::SelfReported
        }
        copypaste_ipc::DeviceObservationProvenance::Observed => {
            DeviceObservationProvenance::Observed
        }
        copypaste_ipc::DeviceObservationProvenance::Measured => {
            DeviceObservationProvenance::Measured
        }
    }
}

fn device_observation_trust(
    trust: copypaste_ipc::DeviceObservationTrust,
) -> DeviceObservationTrust {
    match trust {
        copypaste_ipc::DeviceObservationTrust::Local => DeviceObservationTrust::Local,
        copypaste_ipc::DeviceObservationTrust::Unverified => DeviceObservationTrust::Unverified,
        copypaste_ipc::DeviceObservationTrust::Authenticated => {
            DeviceObservationTrust::Authenticated
        }
    }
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
        annotations: item.annotations.map(clips::ClipAnnotationState::from),
    }
}

fn history_query(query: ClipQuery) -> copypaste_ipc::HistoryQuery {
    copypaste_ipc::HistoryQuery {
        search: query.search,
        content_classes: query
            .content_classes
            .into_iter()
            .map(content_class_to_ipc)
            .collect(),
        semantic_kinds: query
            .semantic_kinds
            .into_iter()
            .map(semantic_kind_to_ipc)
            .collect(),
        pinned_only: query.pinned_only,
        origin_device_id: query.origin_device_id,
        source_app_bundle_id: query.source_app_bundle_id,
        captured_from_ms: query.captured_from_ms,
        captured_before_ms: query.captured_before_ms,
        tag_ids: query.tag_ids,
        untagged_only: query.untagged_only,
        sort: match query.sort {
            ClipSort::Newest => copypaste_ipc::HistorySort::Newest,
            ClipSort::Oldest => copypaste_ipc::HistorySort::Oldest,
            ClipSort::Relevance => copypaste_ipc::HistorySort::Relevance,
        },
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

fn semantic_kind_to_ipc(value: ClipSemanticKind) -> copypaste_ipc::SemanticKind {
    match value {
        ClipSemanticKind::PlainText => copypaste_ipc::SemanticKind::PlainText,
        ClipSemanticKind::Link => copypaste_ipc::SemanticKind::Link,
        ClipSemanticKind::Email => copypaste_ipc::SemanticKind::Email,
        ClipSemanticKind::Color => copypaste_ipc::SemanticKind::Color,
        ClipSemanticKind::Phone => copypaste_ipc::SemanticKind::Phone,
        ClipSemanticKind::Code => copypaste_ipc::SemanticKind::Code,
        ClipSemanticKind::Json => copypaste_ipc::SemanticKind::Json,
        ClipSemanticKind::Path => copypaste_ipc::SemanticKind::Path,
        ClipSemanticKind::Credentials => copypaste_ipc::SemanticKind::Credentials,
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

fn content_class_to_ipc(value: ClipContentClass) -> copypaste_ipc::ContentClass {
    match value {
        ClipContentClass::Text => copypaste_ipc::ContentClass::Text,
        ClipContentClass::Image => copypaste_ipc::ContentClass::Image,
        ClipContentClass::File => copypaste_ipc::ContentClass::File,
        ClipContentClass::Other => copypaste_ipc::ContentClass::Other,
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
    fn settings_pair_reported_usage_with_the_quota_of_the_same_reply() {
        let mut applied = copypaste_ipc::ConfigApplied {
            config: copypaste_ipc::ConfigData {
                storage_quota_bytes: 5 * 1024 * 1024 * 1024,
                ..Default::default()
            },
            restart_required: Vec::new(),
            storage_usage: Some(copypaste_ipc::StorageUsage {
                used_bytes: 2_048,
                oldest_unpinned_at: Some(1_700_000_000_000),
            }),
        };
        let usage = runtime_settings(applied.clone()).storage_usage.unwrap();
        assert_eq!(usage.used_bytes, 2_048);
        assert_eq!(usage.quota_bytes, 5 * 1024 * 1024 * 1024);
        assert_eq!(usage.oldest_unpinned_at_ms, Some(1_700_000_000_000));

        applied.storage_usage = None;
        assert!(runtime_settings(applied).storage_usage.is_none());
    }

    #[test]
    fn this_device_maps_the_explicit_local_identity() {
        let device = this_device(copypaste_ipc::StatusData {
            runtime_watch: false,
            capture_watch: false,
            capture_revision: 0,
            platform_capabilities: Default::default(),
            sync_status: Default::default(),
            device_name: "Desktop".into(),
            device_id: Some("local-device-id".into()),
            version: "1.2.3".into(),
            protocol_version: 7,
            listen_addr: Some("192.0.2.10:47654".into()),
            device_details: None,
            item_count: 0,
            capture_running: false,
            clipboard_available: true,
            clipboard_backend: "fake".into(),
            private_mode: false,
            private_mode_epoch: 0,
            counters: Default::default(),
            settings_health: None,
        });

        assert_eq!(device.device_id.as_deref(), Some("local-device-id"));
        assert_eq!(device.name, "Desktop");
    }

    #[test]
    fn settings_health_maps_for_the_flutter_status_surface() {
        let health = runtime_settings_health(copypaste_ipc::SettingsHealth {
            record_unreadable: false,
            unreadable_fields: vec!["skip_secret".into()],
        });

        assert!(!health.record_unreadable);
        assert_eq!(health.unreadable_fields, ["skip_secret"]);
    }

    #[test]
    fn device_details_maps_safe_observations_without_pairing_material() {
        let details = device_details(copypaste_ipc::DeviceDetails {
            profile: Some(copypaste_ipc::DeviceProfileObservation {
                display_name: "Pixel 9".into(),
                app_version: Some("1.2.3".into()),
                protocol_version: Some(7),
                platform: copypaste_ipc::DevicePlatform::Android,
                device_class: copypaste_ipc::DeviceClass::Phone,
                os_name: Some("Android".into()),
                os_version: Some("16".into()),
                model: Some("Pixel 9".into()),
                provenance: copypaste_ipc::DeviceObservationProvenance::SelfReported,
                trust: copypaste_ipc::DeviceObservationTrust::Authenticated,
                observed_at_ms: 10,
                fresh_until_ms: Some(20),
            }),
            endpoint: Some(copypaste_ipc::DeviceEndpointObservation {
                lan_endpoint: "192.0.2.10:47654".into(),
                provenance: copypaste_ipc::DeviceObservationProvenance::Observed,
                trust: copypaste_ipc::DeviceObservationTrust::Authenticated,
                observed_at_ms: 11,
                fresh_until_ms: Some(21),
            }),
            latency: Some(copypaste_ipc::DeviceLatencyObservation {
                round_trip_latency_ms: 24,
                provenance: copypaste_ipc::DeviceObservationProvenance::Measured,
                trust: copypaste_ipc::DeviceObservationTrust::Authenticated,
                observed_at_ms: 12,
                fresh_until_ms: Some(22),
            }),
            presence: Some(copypaste_ipc::DevicePresenceObservation {
                state: copypaste_ipc::DevicePresence::Online,
                last_seen_ms: 13,
                provenance: copypaste_ipc::DeviceObservationProvenance::Observed,
                trust: copypaste_ipc::DeviceObservationTrust::Local,
                observed_at_ms: 14,
                fresh_until_ms: Some(24),
            }),
            ..copypaste_ipc::DeviceDetails::default()
        });

        let profile = details.profile.expect("profile");
        assert_eq!(profile.platform, DevicePlatform::Android);
        assert_eq!(profile.device_class, DeviceClass::Phone);
        assert_eq!(profile.os_name.as_deref(), Some("Android"));
        assert_eq!(profile.model.as_deref(), Some("Pixel 9"));
        assert_eq!(profile.trust, DeviceObservationTrust::Authenticated);
        assert_eq!(
            details.endpoint.expect("endpoint").lan_endpoint,
            "192.0.2.10:47654"
        );
        assert_eq!(details.latency.expect("latency").round_trip_latency_ms, 24);
        assert_eq!(
            details.presence.expect("presence").state,
            DevicePresenceState::Online
        );
    }

    #[test]
    fn maps_linux_device_platform() {
        assert_eq!(
            device_platform(copypaste_ipc::DevicePlatform::Linux),
            DevicePlatform::Linux
        );
    }

    #[test]
    fn history_query_preserves_semantic_filters() {
        let query = history_query(ClipQuery {
            search: Some("needle".into()),
            content_classes: Vec::new(),
            semantic_kinds: vec![ClipSemanticKind::Link, ClipSemanticKind::Color],
            pinned_only: true,
            origin_device_id: None,
            source_app_bundle_id: None,
            sort: ClipSort::Newest,
            captured_from_ms: Some(100),
            captured_before_ms: Some(200),
            tag_ids: vec!["work".into()],
            untagged_only: false,
        });

        assert_eq!(
            query.semantic_kinds,
            vec![
                copypaste_ipc::SemanticKind::Link,
                copypaste_ipc::SemanticKind::Color
            ]
        );
        assert!(query.content_classes.is_empty());
        assert!(query.pinned_only);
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

/// Persistent local transfer records shared by every UI engine.
pub async fn file_operations(
    clear: bool,
    before: Option<String>,
    id: Option<String>,
) -> Result<String, RuntimeError> {
    match client::request(Method::FileOperations { clear, before, id })
        .await?
        .data
    {
        Some(ResponseData::FileOperations(records)) => {
            serde_json::to_string(&records).map_err(|_| RuntimeError::internal())
        }
        _ => Err(RuntimeError::internal()),
    }
}
pub async fn add_file_reference(
    reference: String,
    filename: String,
    mime_type: String,
    size_hint: Option<u64>,
) -> Result<(), RuntimeError> {
    empty_response(Method::ImportFileReference {
        reference,
        filename,
        mime_type,
        size_hint,
    })
    .await
}
pub async fn start_file_download(
    id: String,
    dest_path: String,
    token: String,
) -> Result<(), RuntimeError> {
    empty_response(Method::StartFileDownload {
        id,
        dest_path,
        token,
    })
    .await
}
pub async fn downloaded_clip_file(id: String) -> Result<Option<String>, RuntimeError> {
    match client::request(Method::DownloadedFile { id }).await?.data {
        Some(ResponseData::DownloadedFile(path)) => Ok(path),
        _ => Err(RuntimeError::internal()),
    }
}

#[derive(Debug, Clone)]
pub struct FileOperationUpdate {
    pub id: Option<String>,
    pub phase: Option<String>,
    pub written: u64,
    pub total: u64,
}
