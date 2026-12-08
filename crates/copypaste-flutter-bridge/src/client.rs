//! One private daemon IPC request for the Flutter bridge.
//!
//! This uses the existing typed `copypaste-ipc` request/response framing. It
//! never opens a network listener and intentionally collapses transport details
//! to pathless errors before a Flutter caller can see them.

#[cfg(not(target_os = "android"))]
use std::sync::atomic::{AtomicU64, Ordering};
#[cfg(not(target_os = "android"))]
use std::time::Duration;

#[cfg(not(target_os = "android"))]
use copypaste_ipc::{transport, Request, MAX_FRAME_BYTES, PROTOCOL_VERSION};
use copypaste_ipc::{Method, Response, ResponseData};
#[cfg(not(target_os = "android"))]
use futures_util::{SinkExt, StreamExt};
#[cfg(not(target_os = "android"))]
use tokio::time::timeout;
#[cfg(not(target_os = "android"))]
use tokio_util::codec::{AnyDelimiterCodec, Framed};

use crate::api::runtime::{RuntimeEvent, RuntimeEventKind};
use crate::api::RuntimeError;
use crate::frb_generated::StreamSink;

#[cfg(not(target_os = "android"))]
const REQUEST_TIMEOUT: Duration = Duration::from_secs(5);
#[cfg(not(target_os = "android"))]
const TRANSFER_TIMEOUT: Duration = Duration::from_secs(180);
#[cfg(not(target_os = "android"))]
static NEXT_ID: AtomicU64 = AtomicU64::new(1);

#[cfg(target_os = "android")]
pub(crate) async fn request(method: Method) -> Result<Response, RuntimeError> {
    crate::runtime_android::request(method)
        .await
        .and_then(response_to_result)
}

#[cfg(not(target_os = "android"))]
pub(crate) async fn request(method: Method) -> Result<Response, RuntimeError> {
    let timeout_budget = if method.is_long_running() {
        TRANSFER_TIMEOUT
    } else {
        REQUEST_TIMEOUT
    };
    timeout(timeout_budget, request_once(method))
        .await
        .map_err(|_| {
            tracing::warn!("runtime request timed out");
            RuntimeError::timeout()
        })?
}

#[cfg(not(target_os = "android"))]
pub(crate) async fn request_at(
    path: &std::path::Path,
    method: Method,
) -> Result<Response, RuntimeError> {
    let timeout_budget = if method.is_long_running() {
        TRANSFER_TIMEOUT
    } else {
        REQUEST_TIMEOUT
    };
    timeout(timeout_budget, request_once_at(path, method))
        .await
        .map_err(|_| RuntimeError::timeout())?
}

#[cfg(not(target_os = "android"))]
async fn request_once(method: Method) -> Result<Response, RuntimeError> {
    exchange(connect_runtime().await?, method).await
}

#[cfg(not(target_os = "android"))]
async fn request_once_at(path: &std::path::Path, method: Method) -> Result<Response, RuntimeError> {
    let stream = transport::connect(path)
        .await
        .map_err(|_| RuntimeError::daemon_unreachable())?;
    exchange(stream, method).await
}

/// This app's runtime. When the app started the daemon, only that process
/// may answer, so another program of this account cannot stand in for it
/// and receive what the app sends, cloud credentials included.
#[cfg(not(target_os = "android"))]
async fn connect_runtime() -> Result<transport::Stream, RuntimeError> {
    let (path, daemon) = crate::runtime::endpoint()?;
    match daemon {
        Some(pid) => transport::connect_served_by(&path, pid).await,
        None => transport::connect(&path).await,
    }
    .map_err(|_| RuntimeError::daemon_unreachable())
}

#[cfg(not(target_os = "android"))]
async fn exchange(stream: transport::Stream, method: Method) -> Result<Response, RuntimeError> {
    let mut framed = line_framed(stream);
    let id = NEXT_ID.fetch_add(1, Ordering::Relaxed);
    let request = Request {
        id,
        protocol_version: PROTOCOL_VERSION,
        method,
    };
    let line = serde_json::to_string(&request).map_err(|_| RuntimeError::internal())?;
    framed
        .send(line)
        .await
        .map_err(|_| RuntimeError::daemon_unreachable())?;
    let reply = framed
        .next()
        .await
        .ok_or_else(RuntimeError::daemon_unreachable)?
        .map_err(|_| RuntimeError::daemon_unreachable())?;
    // The read buffer and then the reply bytes go before the response is mapped.
    drop(framed);
    let response = parse_reply(&reply)?;
    drop(reply);
    if response.id != id {
        return Err(RuntimeError::internal());
    }
    response_to_result(response)
}

/// One streamed request: interim frames go to `on_frame` in order, and the
/// final reply is returned. An `on_frame` error closes the stream, which
/// abandons the operation.
#[cfg(target_os = "android")]
pub(crate) async fn stream(
    method: Method,
    on_frame: impl FnMut(ResponseData) -> Result<(), RuntimeError>,
) -> Result<Response, RuntimeError> {
    crate::runtime_android::stream(method, on_frame)
        .await
        .and_then(response_to_result)
}

/// One streamed request over its own connection, with the long budget
/// applied to each frame rather than to the whole operation.
#[cfg(not(target_os = "android"))]
pub(crate) async fn stream(
    method: Method,
    mut on_frame: impl FnMut(ResponseData) -> Result<(), RuntimeError>,
) -> Result<Response, RuntimeError> {
    let mut framed = line_framed(connect_runtime().await?);
    let id = NEXT_ID.fetch_add(1, Ordering::Relaxed);
    let request = Request {
        id,
        protocol_version: PROTOCOL_VERSION,
        method,
    };
    let line = serde_json::to_string(&request).map_err(|_| RuntimeError::internal())?;
    framed
        .send(line)
        .await
        .map_err(|_| RuntimeError::daemon_unreachable())?;
    loop {
        let mut response = timeout(TRANSFER_TIMEOUT, next_response(&mut framed, id))
            .await
            .map_err(|_| RuntimeError::timeout())??;
        match response.data.take() {
            Some(frame @ (ResponseData::ExportChunk(_) | ResponseData::Progress(_))) => {
                on_frame(frame)?;
            }
            data => {
                response.data = data;
                return Ok(response);
            }
        }
    }
}

pub(crate) fn response_to_result(response: Response) -> Result<Response, RuntimeError> {
    if response.ok {
        return Ok(response);
    }
    let code = response.error_code.map_or_else(
        || {
            response
                .raw_error_code
                .unwrap_or_else(|| "unknown".to_string())
        },
        |code| code.as_str().to_string(),
    );
    let message = response
        .error
        .unwrap_or_else(|| "The runtime refused the request.".to_string());
    Err(RuntimeError::from_daemon(code, message))
}

#[cfg(target_os = "android")]
pub(crate) async fn watch(
    watch_id: u64,
    sink: StreamSink<RuntimeEvent>,
) -> Result<(), RuntimeError> {
    crate::runtime_android::watch(watch_id, sink).await
}

/// Keeps a dedicated daemon watch connection open until Flutter cancels its
/// generated stream. Events hold no clip content; callers reload through the
/// ordinary typed methods after a signal.
#[cfg(not(target_os = "android"))]
pub(crate) async fn watch(
    watch_id: u64,
    sink: StreamSink<RuntimeEvent>,
) -> Result<(), RuntimeError> {
    let mut framed = line_framed(connect_runtime().await?);
    let id = NEXT_ID.fetch_add(1, Ordering::Relaxed);
    let request = Request {
        id,
        protocol_version: PROTOCOL_VERSION,
        method: Method::WatchRuntime,
    };
    let line = serde_json::to_string(&request).map_err(|_| RuntimeError::internal())?;
    framed
        .send(line)
        .await
        .map_err(|_| RuntimeError::daemon_unreachable())?;
    let ack = next_response(&mut framed, id).await?;
    if !matches!(ack.data, Some(copypaste_ipc::ResponseData::Empty {})) {
        return Err(RuntimeError::internal());
    }
    if sink.add(runtime_ready()).is_err() {
        return Ok(());
    }
    let mut cancelled = crate::runtime::watch_stop_rx(watch_id)?;
    loop {
        let line = tokio::select! {
            changed = cancelled.changed() => {
                changed.map_err(|_| RuntimeError::internal())?;
                return Ok(());
            }
            line = framed.next() => line,
        };
        let Some(line) = line else {
            return Ok(());
        };
        let line = line.map_err(|_| RuntimeError::daemon_unreachable())?;
        let response = parse_reply(&line)?;
        if response.id != id {
            return Err(RuntimeError::internal());
        }
        let response = response_to_result(response)?;
        let Some(copypaste_ipc::ResponseData::RuntimeEvent(event)) = response.data else {
            return Err(RuntimeError::internal());
        };
        let event = typed_runtime_event(*event);
        if sink.add(event).is_err() {
            return Ok(());
        }
    }
}

fn runtime_event(event: copypaste_ipc::EventData) -> RuntimeEvent {
    RuntimeEvent {
        sync_status: event
            .sync_status
            .map(crate::api::devices::runtime_sync_status),
        kind: event.event.into(),
        item_count: event.item_count,
        captured: event.captured,
        captured_item_id: event.captured_item_id,
        file_operation: None,
        progress: None,
        capture: None,
        runtime_watch: false,
        library_kinds: event.library.map(|kinds| kinds.0),
        paste_queue_revision: event.paste_queue_revision,
        operation: event.operation.map(crate::api::rules::operation_progress),
    }
}

pub(crate) fn runtime_ready() -> RuntimeEvent {
    RuntimeEvent {
        sync_status: None,
        kind: RuntimeEventKind::Ready,
        item_count: 0,
        captured: false,
        captured_item_id: None,
        file_operation: None,
        progress: None,
        capture: None,
        runtime_watch: true,
        library_kinds: None,
        paste_queue_revision: None,
        operation: None,
    }
}

pub(crate) fn typed_runtime_event(event: copypaste_ipc::RuntimeEventData) -> RuntimeEvent {
    let mut mapped = event
        .change
        .map(runtime_event)
        .unwrap_or_else(|| RuntimeEvent {
            sync_status: None,
            kind: RuntimeEventKind::Progress,
            item_count: 0,
            captured: false,
            captured_item_id: None,
            file_operation: None,
            progress: None,
            capture: None,
            runtime_watch: true,
            library_kinds: None,
            paste_queue_revision: None,
            operation: None,
        });
    mapped.capture = event
        .capture
        .map(crate::api::runtime::runtime_capture_state);
    if mapped.capture.is_some() && mapped.kind == RuntimeEventKind::Progress {
        mapped.kind = RuntimeEventKind::Capture;
    }
    mapped.progress = event.progress.map(|p| crate::api::files::FileProgress {
        token: p.token,
        written: p.written,
        total: p.total,
    });
    mapped.file_operation =
        event
            .file_operation
            .map(|value| crate::api::files::FileOperationUpdate {
                id: value.id,
                written: value.written,
                total: value.total,
                phase: value.phase.map(Into::into),
            });
    if mapped.file_operation.is_some() {
        mapped.kind = RuntimeEventKind::FileOperations;
    }
    mapped.runtime_watch = true;
    mapped
}

#[cfg(not(target_os = "android"))]
async fn next_response(
    framed: &mut Framed<transport::Stream, AnyDelimiterCodec>,
    expected_id: u64,
) -> Result<Response, RuntimeError> {
    let line = framed
        .next()
        .await
        .ok_or_else(RuntimeError::daemon_unreachable)?
        .map_err(|_| RuntimeError::daemon_unreachable())?;
    let response = parse_reply(&line)?;
    (response.id == expected_id)
        .then_some(response)
        .ok_or_else(RuntimeError::internal)
        .and_then(response_to_result)
}

/// Newline-delimited JSON frames, read as bytes so a reply is parsed in
/// place instead of through a copied `String`.
#[cfg(not(target_os = "android"))]
fn line_framed(stream: transport::Stream) -> Framed<transport::Stream, AnyDelimiterCodec> {
    let codec =
        AnyDelimiterCodec::new_with_max_length(b"\n".to_vec(), b"\n".to_vec(), MAX_FRAME_BYTES);
    Framed::new(stream, codec)
}

/// Invalid UTF-8 is a broken connection, as it was for a line codec.
#[cfg(not(target_os = "android"))]
fn parse_reply(line: &[u8]) -> Result<Response, RuntimeError> {
    let line = std::str::from_utf8(line).map_err(|_| RuntimeError::daemon_unreachable())?;
    serde_json::from_str(line).map_err(|_| RuntimeError::internal())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::api::files::FileOperationPhase;

    #[test]
    fn progress_does_not_look_like_a_history_change() {
        let mapped = typed_runtime_event(copypaste_ipc::RuntimeEventData {
            file_operation: None,
            change: None,
            capture: None,
            progress: Some(copypaste_ipc::FileProgress {
                token: "opaque".into(),
                written: 2,
                total: 4,
            }),
        });
        assert_eq!(mapped.kind, RuntimeEventKind::Progress);
        let progress = mapped.progress.unwrap();
        assert_eq!(
            (progress.token.as_str(), progress.written, progress.total),
            ("opaque", 2, 4)
        );
        assert!(!mapped.captured);
    }

    #[test]
    fn a_transfer_record_change_carries_its_typed_phase() {
        for (phase, expected) in [
            (
                copypaste_ipc::FileOperationPhase::Running,
                FileOperationPhase::Running,
            ),
            (
                copypaste_ipc::FileOperationPhase::Completed,
                FileOperationPhase::Completed,
            ),
            (
                copypaste_ipc::FileOperationPhase::Failed,
                FileOperationPhase::Failed,
            ),
            (
                copypaste_ipc::FileOperationPhase::Cancelled,
                FileOperationPhase::Cancelled,
            ),
            (
                copypaste_ipc::FileOperationPhase::Interrupted,
                FileOperationPhase::Interrupted,
            ),
        ] {
            let mapped = typed_runtime_event(copypaste_ipc::RuntimeEventData {
                file_operation: Some(copypaste_ipc::FileOperationUpdate {
                    id: Some("transfer".into()),
                    phase: Some(phase),
                    written: 3,
                    total: 9,
                }),
                change: None,
                capture: None,
                progress: None,
            });
            assert_eq!(mapped.kind, RuntimeEventKind::FileOperations);
            let update = mapped.file_operation.unwrap();
            assert_eq!(update.phase, Some(expected));
            assert_eq!((update.written, update.total), (3, 9));
        }
    }

    #[test]
    fn every_change_kind_keeps_a_distinct_runtime_event_kind() {
        for (event, kind) in [
            (copypaste_ipc::EventKind::Items, RuntimeEventKind::Items),
            (copypaste_ipc::EventKind::Peers, RuntimeEventKind::Peers),
            (
                copypaste_ipc::EventKind::PasteQueue,
                RuntimeEventKind::PasteQueue,
            ),
            (
                copypaste_ipc::EventKind::Library,
                RuntimeEventKind::LibraryRecords,
            ),
            (
                copypaste_ipc::EventKind::Progress,
                RuntimeEventKind::OperationProgress,
            ),
            (
                copypaste_ipc::EventKind::ModulePrompt,
                RuntimeEventKind::ModulePrompt,
            ),
        ] {
            let mapped = runtime_event(copypaste_ipc::EventData {
                sync_status: Some(copypaste_ipc::SyncStatus {
                    revision: 7,
                    phase: copypaste_ipc::SyncPhase::Syncing,
                    peers: Vec::new(),
                    log: Vec::new(),
                    diagnostics_available: true,
                    relay: copypaste_ipc::RelayState::Off,
                    relay_offer: None,
                }),
                captured: true,
                captured_item_id: Some("captured-item".into()),
                library: Some(copypaste_ipc::LibraryKinds::SET_MEMBERS),
                ..copypaste_ipc::EventData::change(event, 3)
            });
            assert_eq!(mapped.library_kinds, Some(32));
            assert_eq!(mapped.kind, kind);
            assert_eq!(mapped.item_count, 3);
            assert!(mapped.captured);
            assert_eq!(mapped.captured_item_id.as_deref(), Some("captured-item"));
            let sync_status = mapped.sync_status.unwrap();
            assert_eq!(sync_status.revision, 7);
            assert!(matches!(
                sync_status.phase,
                crate::api::devices::SyncPhase::Syncing
            ));
        }
    }

    #[cfg(all(unix, not(target_os = "android")))]
    #[tokio::test]
    async fn a_large_reply_is_parsed_from_its_frame() {
        use tokio::io::{AsyncBufReadExt, AsyncWriteExt, BufReader};

        let directory = tempfile::tempdir().unwrap();
        let endpoint = directory.path().join("runtime.sock");
        let listener = tokio::net::UnixListener::bind(&endpoint).unwrap();
        let png_base64 = "A".repeat(8 * 1024 * 1024);
        let sent = png_base64.clone();
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.unwrap();
            let (reader, mut writer) = stream.into_split();
            let mut line = String::new();
            BufReader::new(reader).read_line(&mut line).await.unwrap();
            let request: Request = serde_json::from_str(&line).unwrap();
            let preview = copypaste_ipc::ImagePreview {
                png_base64: sent,
                width: 2,
                height: 1,
            };
            let reply = Response::ok(request.id, ResponseData::ImagePreview(preview));
            let mut reply = serde_json::to_vec(&reply).unwrap();
            reply.extend_from_slice(b"\r\n");
            writer.write_all(&reply).await.unwrap();
        });
        let method = Method::ImagePreview {
            id: "clip".into(),
            max_edge: None,
            bounds: None,
        };
        let response = request_once_at(&endpoint, method).await.unwrap();
        server.await.unwrap();
        match response.data {
            Some(ResponseData::ImagePreview(preview)) => {
                assert_eq!(preview.png_base64, png_base64);
                assert_eq!((preview.width, preview.height), (2, 1));
            }
            other => panic!("unexpected {other:?}"),
        }
    }
}
