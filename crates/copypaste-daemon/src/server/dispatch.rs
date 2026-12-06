//! Parsing, the gates, and routing one request to a handler.
//!
//! Dispatch is typed on `copypaste_ipc::Method`, with no string matching. The
//! gates read `Method::policy`, whose exhaustive `match` fails to build until a
//! new method is classified. String dispatch cannot prove stringly-typed verbs
//! through a chain of fall-through `match` arms spread over 21 files, and a
//! typo produced `unknown method` at runtime.

use std::io::Read;
use std::sync::{Arc, OnceLock};
use tokio::sync::{OwnedSemaphorePermit, Semaphore};

use serde::Deserialize;
use serde_json::value::RawValue;

use copypaste_ipc::{ErrorCode, Method, Request, Response, PROTOCOL_VERSION};
use tracing::{debug, error};

use super::listener::WireLease;
use super::messages::{MSG_FORBIDDEN, MSG_INTERNAL, MSG_MALFORMED, MSG_NOT_READY};
use super::peer_identity::PeerIdentity;
use crate::AppState;
use copypaste_runtime::Route;

/// What the daemon knows about a connected peer, settled once per connection.
///
/// `is_app` is true only for a peer verified as the CopyPaste app
/// (`peer_identity`); every other peer is refused privileged operations.
#[derive(Debug, Clone, Copy, Default)]
pub(crate) struct CallerIdentity {
    pub(crate) is_app: bool,
}

/// Whether a request turns its connection into a subscription.
pub(super) fn is_watch(method: &Method) -> bool {
    matches!(
        method,
        Method::Watch | Method::WatchRuntime | Method::WatchEvents { .. }
    )
}

/// A pre-handler rejection and whether the rejected request was a subscription.
pub(super) struct GateRejection {
    pub(super) response: Box<Response>,
    pub(super) was_watch: bool,
}

/// One line to a `Request`, or the reply that says why not.
///
/// Split from [`gate`] so that the caller's `Shutdown` fast path can branch on
/// the parsed value instead of parsing the line a second time to find the
/// method. The rejection is boxed: a `Response` carries a whole payload
/// variant, and an error type that large would be paid for on the success path
/// too.
#[derive(Deserialize)]
struct RequestEnvelope<'a> {
    id: u64,
    protocol_version: u32,
    #[serde(borrow)]
    method: &'a RawValue,
    #[serde(default, borrow)]
    params: Option<&'a RawValue>,
}

fn decode_request(line: &str) -> Result<Request, serde_json::Error> {
    let envelope: RequestEnvelope<'_> = serde_json::from_str(line)?;
    // Put the tag before its content regardless of the client's field order.
    // Reader chains borrow the input; they do not copy the potentially large
    // params into a temporary JSON tree or another complete wire buffer.
    let prefix = b"{\"method\":".as_slice();
    let separator = b",\"params\":".as_slice();
    let suffix = b"}".as_slice();
    let params = envelope.params.map(RawValue::get).unwrap_or("null");
    let reader = prefix
        .chain(envelope.method.get().as_bytes())
        .chain(separator)
        .chain(params.as_bytes())
        .chain(suffix);
    let method = serde_json::from_reader(reader)?;
    Ok(Request {
        id: envelope.id,
        protocol_version: envelope.protocol_version,
        method,
    })
}

pub(super) fn parse(line: &str) -> Result<Request, GateRejection> {
    decode_request(line).map_err(|e| {
        debug!(error = %e, "could not parse a request");
        GateRejection {
            response: Box::new(Response::err(
                recover_id(line),
                ErrorCode::InvalidRequest,
                MSG_MALFORMED,
            )),
            was_watch: false,
        }
    })
}

/// Everything that can reject a parsed request before a handler sees it.
pub(super) fn gate(
    state: &AppState,
    request: &Request,
    caller: CallerIdentity,
) -> Option<GateRejection> {
    let reject = |response| {
        Some(GateRejection {
            response: Box::new(response),
            was_watch: is_watch(&request.method),
        })
    };
    if let Some(rejection) = protocol_gate(request) {
        return reject(rejection);
    }
    if state.is_draining() && !matches!(request.method, Method::Status) {
        return reject(Response::err(
            request.id,
            ErrorCode::NotReady,
            MSG_NOT_READY,
        ));
    }
    if let Some(rejection) = privileged_gate(request, caller) {
        return reject(rejection);
    }
    if request.method.policy().requires_ready && !state.is_ready() {
        return reject(Response::err(
            request.id,
            ErrorCode::NotReady,
            MSG_NOT_READY,
        ));
    }
    None
}

/// Privileged operations such as un-hiding are served only to the CopyPaste
/// app, so another local client cannot widen what integrations may see.
fn privileged_gate(request: &Request, caller: CallerIdentity) -> Option<Response> {
    (request.method.privileged() && !caller.is_app)
        .then(|| Response::err(request.id, ErrorCode::Forbidden, MSG_FORBIDDEN))
}

/// Best-effort id recovery for a request that did not deserialise.
///
/// A client matches replies by id, so an unechoed id looks like a lost request
/// rather than a rejected one. If the line is not JSON at all there is nothing
/// to recover and `0` is used.
fn recover_id(line: &str) -> u64 {
    // Ignore all other values without materializing them; only the last id
    // matters, matching JSON object handling in the previous Value parser.
    struct IdVisitor;
    impl<'de> serde::de::Visitor<'de> for IdVisitor {
        type Value = u64;
        fn expecting(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
            f.write_str("a request object")
        }
        fn visit_map<M: serde::de::MapAccess<'de>>(self, mut map: M) -> Result<u64, M::Error> {
            let mut id = 0;
            while let Some(key) = map.next_key::<std::borrow::Cow<'de, str>>()? {
                if key == "id" {
                    let raw = map.next_value::<&RawValue>()?;
                    id = serde_json::from_str(raw.get()).unwrap_or(0);
                } else {
                    map.next_value::<serde::de::IgnoredAny>()?;
                }
            }
            Ok(id)
        }
    }
    use serde::de::Deserializer;
    let mut deserializer = serde_json::Deserializer::from_str(line);
    deserializer
        .deserialize_map(IdVisitor)
        .and_then(|id| {
            deserializer.end()?;
            Ok(id)
        })
        .unwrap_or(0)
}

/// v2 speaks exactly one protocol version, so anything else is a hard mismatch:
/// clients must surface an upgrade prompt, not retry (manifest 04 §6.2).
fn protocol_gate(request: &Request) -> Option<Response> {
    if request.protocol_version == PROTOCOL_VERSION {
        return None;
    }
    Some(Response::err(
        request.id,
        ErrorCode::ProtocolMismatch,
        format!(
            "unsupported protocol version {} (daemon speaks {})",
            request.protocol_version, PROTOCOL_VERSION
        ),
    ))
}

// Admission weights are work-class estimates based on the page,
// content and frame limits, not measurements or a bound on all process memory.
// One unit is MiB. The separate pool leaves control/status requests responsive.
const BULK_PAYLOAD_UNITS: usize = 96;
const INTERACTIVE_PAYLOAD_UNITS: usize = 32;

fn payload_pool(interactive: bool) -> Arc<Semaphore> {
    static BULK: OnceLock<Arc<Semaphore>> = OnceLock::new();
    static INTERACTIVE: OnceLock<Arc<Semaphore>> = OnceLock::new();
    if interactive {
        Arc::clone(INTERACTIVE.get_or_init(|| Arc::new(Semaphore::new(INTERACTIVE_PAYLOAD_UNITS))))
    } else {
        Arc::clone(BULK.get_or_init(|| Arc::new(Semaphore::new(BULK_PAYLOAD_UNITS))))
    }
}

pub(super) struct AdmittedResponse {
    response: Response,
    _lease: Option<OwnedSemaphorePermit>,
    _wire_lease: Option<WireLease>,
}
impl std::ops::Deref for AdmittedResponse {
    type Target = Response;
    fn deref(&self) -> &Response {
        &self.response
    }
}

/// `peer` is lent to `work`, which may settle it, and handed back with the
/// reply; a panicked worker loses it, and the peer is then not the app.
async fn blocking_work<F>(
    pool: Arc<Semaphore>,
    units: u32,
    wire_lease: Option<WireLease>,
    peer: &mut PeerIdentity,
    work: F,
) -> Result<AdmittedResponse, tokio::task::JoinError>
where
    F: FnOnce(&mut PeerIdentity) -> Response + Send + 'static,
{
    let mut lent = peer.lend();
    let lease = if units == 0 {
        None
    } else {
        Some(
            pool.acquire_many_owned(units)
                .await
                .expect("payload admission is never closed"),
        )
    };
    // The closure owns the lease even if the awaiting connection is cancelled.
    // It returns the lease with the response, retaining it through the write.
    let (admitted, lent) = tokio::task::spawn_blocking(move || {
        let response = work(&mut lent);
        let admitted = AdmittedResponse {
            response,
            _lease: lease,
            _wire_lease: wire_lease,
        };
        (admitted, lent)
    })
    .await?;
    peer.take_back(lent);
    Ok(admitted)
}

/// Route one request to the shared runtime.
///
/// The runtime's [`Route`] decides the thread. Reactor work (peer, cloud,
/// module and file-offer operations) is awaited here. Everything else is
/// blocking (SQLite, AEAD, the pasteboard) and takes one admitted
/// `spawn_blocking` hop.
pub(super) async fn dispatch_request(
    state: &Arc<AppState>,
    request: Request,
    peer: &mut PeerIdentity,
    wire_lease: Option<WireLease>,
) -> AdmittedResponse {
    let id = request.id;
    let method = request.method;
    let admission = match state.runtime.route(&method).await {
        Route::Reactor => {
            let caller = if peer.settled_caller().is_app {
                copypaste_modules::ModuleCaller::App
            } else {
                copypaste_modules::ModuleCaller::Client
            };
            return AdmittedResponse {
                response: state.runtime.request_from(id, method, caller).await,
                _lease: None,
                _wire_lease: wire_lease,
            };
        }
        Route::Blocking(admission) => admission,
    };
    let policy = method.policy();
    let units = policy.blocking_weight;
    let pool = payload_pool(policy.interactive);
    let state = Arc::clone(state);
    match blocking_work(pool, units, wire_lease, peer, move |peer| {
        let _admission = admission;
        state
            .runtime
            .request_blocking_as(id, method, &mut || peer.settle_blocking())
    })
    .await
    {
        Ok(response) => response,
        Err(e) => {
            error!(error = %e, "request handler did not complete");
            AdmittedResponse {
                response: Response::err(id, ErrorCode::Internal, MSG_INTERNAL),
                _lease: None,
                _wire_lease: None,
            }
        }
    }
}

/// [`dispatch_request`] for a streamed method: interim frames go to `frames`
/// in order, and the final reply is returned. A closed `frames` abandons the
/// operation.
pub(super) async fn dispatch_stream(
    state: &Arc<AppState>,
    request: Request,
    peer: &mut PeerIdentity,
    wire_lease: Option<WireLease>,
    frames: tokio::sync::mpsc::Sender<Response>,
) -> AdmittedResponse {
    let id = request.id;
    let method = request.method;
    let units = method.policy().blocking_weight;
    let state = Arc::clone(state);
    match blocking_work(payload_pool(false), units, wire_lease, peer, move |peer| {
        let mut emit = |frame| frames.blocking_send(frame).is_ok();
        state
            .runtime
            .request_stream_as(id, method, &mut emit, &mut || peer.settle_blocking())
    })
    .await
    {
        Ok(response) => response,
        Err(e) => {
            error!(error = %e, "streamed request handler did not complete");
            AdmittedResponse {
                response: Response::err(id, ErrorCode::Internal, MSG_INTERNAL),
                _lease: None,
                _wire_lease: None,
            }
        }
    }
}

/// The blocking half of [`dispatch_request`], on behalf of the app.
#[cfg(test)]
pub(crate) fn dispatch_store(state: &AppState, id: u64, method: Method) -> Response {
    state.request_blocking(id, method)
}

#[cfg(test)]
mod tests {
    use super::*;

    const MIB: usize = 1024 * 1024;

    fn requires_ready(method: &Method) -> bool {
        method.policy().requires_ready
    }

    fn interactive(method: &Method) -> bool {
        method.policy().interactive
    }

    fn blocking_weight(method: &Method) -> u32 {
        method.policy().blocking_weight
    }

    #[test]
    fn request_decoder_preserves_wire_formats_and_field_order() {
        for line in [
            r#"{"id":1,"protocol_version":7,"method":"status"}"#,
            r#"{"params":{"content":"hello"},"method":"add","protocol_version":7,"id":2}"#,
            r#"{"method":"list","id":3,"unknown":[1,2,{"x":[4]}],"params":{"limit":5},"protocol_version":7}"#,
            r#"{"id":4,"protocol_version":7,"method":"watch","params":null}"#,
        ] {
            let expected: Request = serde_json::from_str(line).unwrap();
            let actual = decode_request(line).unwrap();
            assert_eq!(
                serde_json::to_value(actual).unwrap(),
                serde_json::to_value(expected).unwrap(),
                "{line}"
            );
        }
    }

    #[test]
    fn malformed_id_recovery_skips_nested_values_without_materializing_them() {
        let line = r#"{"id":1,"ignored":[{"a":[1,2,3]}],"id":42,"method":"missing"}"#;
        assert_eq!(recover_id(line), 42);
        assert_eq!(recover_id(r#"{"id":"bad"}"#), 0);
    }

    #[test]
    fn privileged_operations_are_refused_unless_the_caller_is_the_app() {
        let request = |method| Request {
            id: 9,
            protocol_version: PROTOCOL_VERSION,
            method,
        };
        let hidden = |hidden| {
            request(Method::Clips {
                op: copypaste_ipc::clips::ClipOp::SetHiddenFromIntegrations {
                    ids: vec!["a".into()],
                    hidden,
                },
            })
        };
        let unhide = hidden(false);
        let refused = privileged_gate(&unhide, CallerIdentity::default()).expect("refused");
        assert_eq!(refused.id, 9);
        assert_eq!(refused.error_code, Some(ErrorCode::Forbidden));
        assert!(privileged_gate(&unhide, CallerIdentity { is_app: true }).is_none());
        assert!(privileged_gate(&hidden(true), CallerIdentity::default()).is_none());

        // Choosing the sync account is the app's alone.
        let sign_in = request(Method::CloudSignIn {
            email: "a@example.com".into(),
            password: "pw".into(),
            passphrase: "a long passphrase".into(),
        });
        let refused = privileged_gate(&sign_in, CallerIdentity::default()).expect("refused");
        assert_eq!(refused.error_code, Some(ErrorCode::Forbidden));
        assert!(privileged_gate(&sign_in, CallerIdentity { is_app: true }).is_none());
        let status = request(Method::CloudStatus);
        assert!(privileged_gate(&status, CallerIdentity::default()).is_none());
    }

    #[test]
    fn feature_operations_take_their_own_gate_answers() {
        let deliver = Method::PasteQueue {
            op: copypaste_ipc::paste_queue::PasteQueueOp::Deliver {
                target: copypaste_ipc::paste_queue::QueueTarget::Next,
                plain_text: None,
                mode: copypaste_ipc::paste_queue::QueueDeliveryMode::Clipboard,
            },
        };
        assert!(interactive(&deliver));
        assert!(blocking_weight(&deliver) as usize <= INTERACTIVE_PAYLOAD_UNITS);
        let catalogue = Method::Transforms {
            op: copypaste_ipc::transforms::TransformOp::Catalogue {
                locale: "en".into(),
            },
        };
        assert!(!requires_ready(&catalogue));
        assert!(requires_ready(&Method::WatchEvents { kinds: Vec::new() }));
    }

    #[test]
    fn control_requests_do_not_enter_payload_pool() {
        assert_eq!(blocking_weight(&Method::Status), 0);
        assert_eq!(blocking_weight(&Method::GetConfig), 0);
        assert_eq!(
            blocking_weight(&Method::CancelFileDownload { id: "x".into() }),
            0
        );
        assert!(blocking_weight(&Method::Get { id: "x".into() }) > 0);
        assert!(
            blocking_weight(&Method::List {
                limit: 10,
                cursor: None
            }) > 0
        );
    }

    #[tokio::test]
    async fn control_work_runs_while_payload_pool_is_full() {
        let pool = Arc::new(Semaphore::new(1));
        let occupied = Arc::clone(&pool).acquire_owned().await.unwrap();
        let response = tokio::time::timeout(
            std::time::Duration::from_secs(2),
            blocking_work(Arc::clone(&pool), 0, None, &mut PeerIdentity::app(), |_| {
                Response::ok(1, copypaste_ipc::ResponseData::Empty {})
            }),
        )
        .await
        .unwrap()
        .unwrap();
        assert!(response.ok);
        drop(occupied);
    }

    #[cfg(unix)]
    #[tokio::test]
    async fn stalled_export_does_not_block_copy_or_status() {
        use std::time::Duration;
        let (state, _dir) = crate::testutil::test_state("ipc-bulk-interactive");
        let copy_id = crate::testutil::add(&state, "copy me");
        crate::testutil::add(&state, &"x".repeat(copypaste_ipc::MAX_CONTENT_BYTES));
        let export_method = Method::Export { limit: 0 };
        let copy_method = Method::Copy { id: copy_id };
        assert!(!interactive(&export_method));
        assert!(interactive(&copy_method));
        let bulk = Arc::new(Semaphore::new(blocking_weight(&export_method) as usize));
        let actions = Arc::new(Semaphore::new(INTERACTIVE_PAYLOAD_UNITS));
        let export_state = Arc::clone(&state);
        let export = blocking_work(
            Arc::clone(&bulk),
            blocking_weight(&export_method),
            None,
            &mut PeerIdentity::app(),
            move |_| dispatch_store(&export_state, 1, export_method),
        )
        .await
        .unwrap();
        assert!(export.ok);
        let (server, client) = copypaste_ipc::transport::Stream::pair().unwrap();
        let (_, mut writer) = server.into_split();
        let mut stalled =
            tokio::spawn(async move { super::super::listener::send(&mut writer, &export).await });
        assert!(
            tokio::time::timeout(Duration::from_millis(100), &mut stalled)
                .await
                .is_err()
        );
        assert_eq!(bulk.available_permits(), 0);
        let copy_state = Arc::clone(&state);
        let copy_units = blocking_weight(&copy_method);
        let copy = tokio::time::timeout(
            Duration::from_secs(2),
            blocking_work(
                Arc::clone(&actions),
                copy_units,
                None,
                &mut PeerIdentity::app(),
                move |_| dispatch_store(&copy_state, 2, copy_method),
            ),
        )
        .await
        .unwrap()
        .unwrap();
        assert!(copy.ok, "{:?}", copy.error);
        let status_state = Arc::clone(&state);
        let status = tokio::time::timeout(
            Duration::from_secs(2),
            blocking_work(
                Arc::clone(&bulk),
                0,
                None,
                &mut PeerIdentity::app(),
                move |_| dispatch_store(&status_state, 3, Method::Status),
            ),
        )
        .await
        .unwrap()
        .unwrap();
        assert!(status.ok);
        stalled.abort();
        let _ = stalled.await;
        drop(client);
        assert_eq!(
            bulk.available_permits(),
            2 * copypaste_ipc::MAX_FRAME_BYTES / MIB
        );
    }

    #[tokio::test]
    async fn blocking_payload_permit_survives_connection_cancellation() {
        let pool = Arc::new(Semaphore::new(1));
        let (started_tx, started_rx) = tokio::sync::oneshot::channel();
        let (release_tx, release_rx) = std::sync::mpsc::channel();
        let worker_pool = Arc::clone(&pool);
        static WIRE_USED: std::sync::atomic::AtomicUsize = std::sync::atomic::AtomicUsize::new(0);
        let wire = WireLease::reserve(&WIRE_USED, 100, 80).unwrap();
        let running_pool = Arc::clone(&pool);
        let task = tokio::spawn(async move {
            let mut peer = PeerIdentity::app();
            blocking_work(running_pool, 1, Some(wire), &mut peer, move |_| {
                let payload = "x".repeat(MIB);
                assert_eq!(worker_pool.available_permits(), 0);
                let _ = started_tx.send(());
                release_rx.recv().unwrap();
                Response::ok(1, copypaste_ipc::ResponseData::Modules { json: payload })
            })
            .await
        });
        started_rx.await.unwrap();
        task.abort();
        let _ = task.await;
        assert_eq!(
            pool.available_permits(),
            0,
            "running closure must retain the lease"
        );
        assert_eq!(WIRE_USED.load(std::sync::atomic::Ordering::Acquire), 80);
        let queued_pool = Arc::clone(&pool);
        let queued = tokio::spawn(async move {
            let mut peer = PeerIdentity::app();
            blocking_work(queued_pool, 1, None, &mut peer, |_| {
                Response::ok(2, copypaste_ipc::ResponseData::Empty {})
            })
            .await
        });
        tokio::task::yield_now().await;
        queued.abort();
        let _ = queued.await;
        assert_eq!(
            pool.available_permits(),
            0,
            "cancelled waiter must not release the running closure's lease"
        );
        release_tx.send(()).unwrap();
        let deadline = tokio::time::Instant::now() + std::time::Duration::from_secs(2);
        let permit = tokio::time::timeout_at(deadline, Arc::clone(&pool).acquire_owned())
            .await
            .unwrap()
            .unwrap();
        drop(permit);
        assert_eq!(pool.available_permits(), 1);
        // Response fields drop separately. The semaphore wakes this task
        // before the blocking thread necessarily drops the following wire lease.
        tokio::time::timeout_at(deadline, async {
            while WIRE_USED.load(std::sync::atomic::Ordering::Acquire) != 0 {
                tokio::task::yield_now().await;
            }
        })
        .await
        .expect("completed response must release its wire lease");
        assert_eq!(WIRE_USED.load(std::sync::atomic::Ordering::Acquire), 0);
    }

    #[tokio::test]
    async fn blocking_response_retains_its_permit_until_dropped() {
        let pool = Arc::new(Semaphore::new(1));
        let result = blocking_work(Arc::clone(&pool), 1, None, &mut PeerIdentity::app(), |_| {
            Response::ok(1, copypaste_ipc::ResponseData::Empty {})
        })
        .await
        .unwrap();
        assert_eq!(pool.available_permits(), 0);
        drop(result);
        assert_eq!(pool.available_permits(), 1);
    }

    #[test]
    fn mismatched_protocol_version_is_rejected() {
        let request = Request {
            id: 7,
            protocol_version: PROTOCOL_VERSION + 1,
            method: Method::Status,
        };
        let response = protocol_gate(&request).expect("a mismatched version must be rejected");
        assert_eq!(response.id, 7);
        assert!(!response.ok);
        assert_eq!(response.error_code, Some(ErrorCode::ProtocolMismatch));
    }

    #[tokio::test]
    async fn queued_image_preview_leaves_status_responsive_and_cancels_cleanly() {
        use std::time::Duration;

        let (state, _dir) = crate::testutil::test_state("preview-admission-status");
        let permit = copypaste_core::image_preview::acquire_preview_source().await;
        let request = Request {
            id: 1,
            protocol_version: PROTOCOL_VERSION,
            method: Method::ImagePreview {
                id: "missing".into(),
                max_edge: None,
                bounds: None,
            },
        };
        let (mut first, mut second) = (PeerIdentity::unknown(), PeerIdentity::unknown());
        let mut preview = Box::pin(dispatch_request(&state, request, &mut first, None));
        assert!(
            tokio::time::timeout(Duration::from_millis(50), &mut preview)
                .await
                .is_err()
        );
        let status = Request {
            id: 2,
            protocol_version: PROTOCOL_VERSION,
            method: Method::Status,
        };
        let response = tokio::time::timeout(
            Duration::from_secs(2),
            dispatch_request(&state, status, &mut second, None),
        )
        .await
        .expect("queued preview must not block status");
        assert!(response.ok);
        drop(preview);
        drop(permit);
        let permit = tokio::time::timeout(
            Duration::from_secs(2),
            copypaste_core::image_preview::acquire_preview_source(),
        )
        .await
        .expect("cancelled preview must not consume a permit");
        drop(permit);
    }

    #[test]
    fn matching_protocol_version_passes_the_gate() {
        assert!(protocol_gate(&Request {
            id: 1,
            protocol_version: PROTOCOL_VERSION,
            method: Method::Status,
        })
        .is_none());
    }

    #[test]
    fn only_status_answers_before_readiness() {
        assert!(!requires_ready(&Method::Status));
        assert!(requires_ready(&Method::PairCreateInvite));
        assert!(requires_ready(&Method::PairJoin {
            code: "x".into(),
            addr: "127.0.0.1:1".into()
        }));
        assert!(requires_ready(&Method::PairProgress));
        assert!(requires_ready(&Method::PairConfirm { accept: true }));
        assert!(requires_ready(&Method::PairCancel));
        assert!(requires_ready(&Method::Unpair {
            pairing_id: "x".into()
        }));
        assert!(requires_ready(&Method::Revoke {
            pairing_id: "x".into(),
            keep: Vec::new(),
        }));
        assert!(requires_ready(&Method::Peers));
        assert!(requires_ready(&Method::SyncNow { pairing_id: None }));
        assert!(!requires_ready(&Method::CloudStatus));
        assert!(requires_ready(&Method::CloudSyncNow));
        assert!(requires_ready(&Method::CloudSignOut));
        assert!(requires_ready(&Method::CloudSignIn {
            email: "a@example.com".into(),
            password: "pw".into(),
            passphrase: "a long passphrase".into(),
        }));
        assert!(requires_ready(&Method::CloudSignUp {
            email: "a@example.com".into(),
            password: "pw".into(),
            passphrase: "a long passphrase".into(),
        }));
        assert!(requires_ready(&Method::List {
            limit: 10,
            cursor: None
        }));
        assert!(requires_ready(&Method::Search {
            query: "x".into(),
            limit: 10
        }));
        assert!(requires_ready(&Method::Copy { id: "x".into() }));
        assert!(requires_ready(&Method::CopyPlainText { id: "x".into() }));
        assert!(requires_ready(&Method::Get { id: "x".into() }));
        assert!(requires_ready(&Method::ImagePreview {
            id: "x".into(),
            max_edge: None,
            bounds: None,
        }));
        assert!(requires_ready(&Method::Add {
            content: "x".into()
        }));
        assert!(requires_ready(&Method::Delete { id: "x".into() }));
        assert!(requires_ready(&Method::DeleteAll { through: None }));
        assert!(requires_ready(&Method::Pin {
            id: "x".into(),
            pinned: true
        }));
        assert!(requires_ready(&Method::ReorderPinned { ids: Vec::new() }));
        // The one a user reaches for when nothing else answers.
        assert!(!requires_ready(&Method::Shutdown));
        assert!(requires_ready(&Method::Watch));
        assert!(requires_ready(&Method::Export { limit: 0 }));
        assert!(requires_ready(&Method::Import { items: Vec::new() }));
        assert!(requires_ready(&Method::Backup {
            dest_path: "x".into()
        }));
        assert!(requires_ready(&Method::Restore {
            src_path: "x".into(),
            confirm: true
        }));
        assert!(!requires_ready(&Method::Discovered));
        assert!(!requires_ready(&Method::Rescan));
        assert!(!requires_ready(&Method::GetConfig));
        assert!(!requires_ready(&Method::SetConfig {
            patch: copypaste_ipc::ConfigPatch::default()
        }));
        assert!(!requires_ready(&Method::GetPrivateMode));
        assert!(!requires_ready(&Method::SetPrivateMode { enabled: true }));
    }

    #[test]
    fn a_parse_failure_still_echoes_the_request_id() {
        // Valid JSON, unknown method: the id is recoverable.
        assert_eq!(recover_id(r#"{"id":42,"method":"nope"}"#), 42);
        // Not JSON at all: nothing to recover.
        assert_eq!(recover_id("{\"id\":42,"), 0);
        assert_eq!(recover_id("garbage"), 0);
    }
}
