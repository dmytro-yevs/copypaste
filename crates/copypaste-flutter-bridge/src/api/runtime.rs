//! The runtime process and its watch: desktop daemon ownership, status,
//! capture state and the content-free invalidation stream.

use copypaste_ipc::{Method, ResponseData};

use super::devices::{runtime_sync_status, this_device, RuntimeSyncStatus, ThisDevice};
use super::files::{FileOperationUpdate, FileProgress};
use super::rules;
use super::settings::{runtime_settings_health, RuntimeSettingsHealth};
use super::RuntimeError;
use crate::client;

#[derive(Debug, Clone)]
pub struct RuntimeEvent {
    pub sync_status: Option<RuntimeSyncStatus>,
    pub kind: RuntimeEventKind,
    pub item_count: u64,
    pub captured: bool,
    pub captured_item_id: Option<String>,
    pub progress: Option<FileProgress>,
    pub file_operation: Option<FileOperationUpdate>,
    pub capture: Option<CaptureState>,
    pub runtime_watch: bool,
    /// Bitset of the library record kinds a `LibraryRecords` event covers.
    pub library_kinds: Option<u32>,
    pub paste_queue_revision: Option<u64>,
    /// Counts of a long operation, on `OperationProgress` events.
    pub operation: Option<rules::OperationProgressView>,
}

/// What a [`RuntimeEvent`] tells readers to re-read. The event names a change,
/// never its content.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RuntimeEventKind {
    /// The watch is subscribed; readers re-read all state after it.
    Ready,
    Items,
    Peers,
    PasteQueue,
    /// Synced library records of the kinds in `library_kinds`.
    LibraryRecords,
    /// Counts of a long operation, in `operation`.
    OperationProgress,
    /// The pending prompts are read with `module_prompts`.
    ModulePrompt,
    /// File-transfer bytes, in `progress`.
    Progress,
    /// Capture and sync state, in `capture`.
    Capture,
    /// A transfer record, in `file_operation`.
    FileOperations,
}

impl From<copypaste_ipc::EventKind> for RuntimeEventKind {
    fn from(kind: copypaste_ipc::EventKind) -> Self {
        match kind {
            copypaste_ipc::EventKind::Items => Self::Items,
            copypaste_ipc::EventKind::Peers => Self::Peers,
            copypaste_ipc::EventKind::PasteQueue => Self::PasteQueue,
            copypaste_ipc::EventKind::Library => Self::LibraryRecords,
            // `Progress` already names file-transfer byte progress.
            copypaste_ipc::EventKind::Progress => Self::OperationProgress,
            copypaste_ipc::EventKind::ModulePrompt => Self::ModulePrompt,
        }
    }
}

#[derive(Debug, Clone)]
pub struct CaptureState {
    pub capture_watch: bool,
    pub capture_revision: u64,
    pub runtime_watch: bool,
    pub sync_status: RuntimeSyncStatus,
    pub running: bool,
    /// The loop runs, but no copy is kept, as `StatusData::held_capture` says.
    pub held: bool,
    pub paused: bool,
    pub private_mode_epoch: u64,
    pub settings_health: Option<RuntimeSettingsHealth>,
    /// Copies refused for their size since the runtime started.
    pub rejected_too_large: u64,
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
    let held = status.held_capture().is_some();
    CaptureState {
        capture_watch: status.capture_watch,
        capture_revision: status.capture_revision,
        runtime_watch: status.runtime_watch,
        sync_status: runtime_sync_status(status.sync_status),
        running: status.capture_running,
        held,
        paused: status.private_mode,
        private_mode_epoch: status.private_mode_epoch,
        settings_health: status.settings_health.map(runtime_settings_health),
        rejected_too_large: status.counters.rejected_too_large,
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
        held: false,
        paused: applied.private_mode,
        private_mode_epoch: applied.private_mode_epoch,
        settings_health: None,
        rejected_too_large: 0,
    }))
}

/// Allocates one independently cancellable runtime watch subscription.
pub fn allocate_runtime_watch() -> u64 {
    crate::runtime::allocate_watch()
}

/// Emits content-free backend invalidation signals until the matching Dart
/// subscription is cancelled. A `kind` of `Items` or `Peers` tells the
/// repository what to reload; it never carries a clipboard body.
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
