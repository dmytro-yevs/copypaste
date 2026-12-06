use std::path::Path;
use std::sync::Arc;
use std::time::Duration;

use copypaste_ipc::transport::{self, OwnedReadHalf, OwnedWriteHalf, Stream};
use copypaste_ipc::{ErrorCode, Method, Request, Response, ResponseData, PROTOCOL_VERSION};
use futures_util::StreamExt;
use serde_json::json;
use tokio::io::AsyncWriteExt;
use tokio_util::codec::{FramedRead, LinesCodec};

use super::{bind, run};
use crate::testutil::test_state;

enum Expected {
    Data(fn(&ResponseData) -> bool),
    Error(ErrorCode),
}

fn expected(method: &Method) -> Expected {
    // A connection that is not the verified app may never run these.
    if method.privileged() {
        return Expected::Error(ErrorCode::Forbidden);
    }
    match method {
        Method::Modules { .. } => {
            if copypaste_modules::ModuleTarget::current().is_some() {
                Expected::Data(
                    |data| matches!(data, ResponseData::Modules { json } if json == "[]"),
                )
            } else {
                Expected::Error(ErrorCode::InvalidRequest)
            }
        }
        Method::Status => Expected::Data(|data| matches!(data, ResponseData::Status(_))),
        Method::FileOperations { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::FileOperations(_)))
        }
        Method::DownloadedFile { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::DownloadedFile(_)))
        }
        Method::StartFileDownload { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Empty { .. }))
        }
        Method::ImportFileReference { .. } => Expected::Error(ErrorCode::InvalidRequest),
        Method::SetDeviceName { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Empty { .. }))
        }
        Method::List { .. } | Method::Search { .. } | Method::HistoryQuery { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Page(_)))
        }
        Method::HistoryTags { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::HistoryTags(_)))
        }
        Method::MutateHistoryTags { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Empty { .. }))
        }
        Method::HistoryFacets => {
            Expected::Data(|data| matches!(data, ResponseData::HistoryFacets(_)))
        }
        Method::HistoryCounts { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::HistoryCounts(Some(_))))
        }
        Method::GetSpoilerState
        | Method::SetSpoilerRevealed { .. }
        | Method::UnlockSecrets
        | Method::LockSecrets
        | Method::AppLock { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::SpoilerState { .. }))
        }
        Method::BackupSchedule { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::BackupSchedule(_)))
        }
        Method::PortableRestoreStream { .. } => Expected::Error(ErrorCode::NotFound),
        Method::Add { .. } => Expected::Data(|data| matches!(data, ResponseData::Item(_))),
        Method::DeleteAll { .. } | Method::ReorderPinned { .. } | Method::HistoryCeiling => {
            Expected::Data(|data| matches!(data, ResponseData::Count(_)))
        }
        Method::PairCreateInvite => {
            Expected::Data(|data| matches!(data, ResponseData::PairingInvite(_)))
        }
        Method::PairProgress | Method::PairCancel => {
            Expected::Data(|data| matches!(data, ResponseData::PairingProgress(_)))
        }
        Method::Revoke { .. }
        | Method::SourceAppIcon { .. }
        | Method::CancelFileDownload { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Empty { .. }))
        }
        Method::Peers => Expected::Data(|data| matches!(data, ResponseData::Peers(_))),
        Method::Space | Method::SpaceLeave => {
            Expected::Data(|data| matches!(data, ResponseData::Space(_)))
        }
        Method::SyncNow { .. } => Expected::Data(|data| matches!(data, ResponseData::Sync(_))),
        Method::SendClips { .. } => Expected::Error(ErrorCode::PeerNotFound),
        Method::Discovered | Method::Rescan => {
            Expected::Data(|data| matches!(data, ResponseData::Discovered(_)))
        }
        Method::Export { .. } | Method::ExportStream => {
            Expected::Data(|data| matches!(data, ResponseData::Export(_)))
        }
        Method::Backup { .. } | Method::BackupStream { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Backup(_)))
        }
        Method::CloudSignOut | Method::CloudSignOutOthers | Method::CloudStatus => {
            Expected::Data(|data| matches!(data, ResponseData::CloudStatus(_)))
        }
        Method::GetConfig | Method::SetConfig { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::Config(_)))
        }
        Method::GetPrivateMode | Method::SetPrivateMode { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::PrivateMode(_)))
        }
        Method::Watch | Method::WatchRuntime | Method::WatchEvents { .. } | Method::Shutdown => {
            Expected::Data(|data| matches!(data, ResponseData::Empty { .. }))
        }
        Method::Transforms { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::TransformCatalogue(_)))
        }
        Method::PasteQueue { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::PasteQueue(_)))
        }
        Method::Rules { .. } => Expected::Data(|data| matches!(data, ResponseData::RuleList(_))),
        Method::Storage { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::StorageFootprint(_)))
        }
        Method::ImportSources { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::ImportSources(_)))
        }
        Method::Clips { .. } => {
            Expected::Data(|data| matches!(data, ResponseData::ClipAnnotations(_)))
        }
        Method::Copy { .. }
        | Method::CopyPlainText { .. }
        | Method::CopyText { .. }
        | Method::SaveFile { .. }
        | Method::Get { .. }
        | Method::ImagePreview { .. }
        | Method::Delete { .. }
        | Method::SetSecret { .. }
        | Method::Pin { .. } => Expected::Error(ErrorCode::NotFound),
        Method::PairConfirm { .. } => Expected::Error(ErrorCode::NotReady),
        Method::PairJoin { .. } => Expected::Error(ErrorCode::PairingCode),
        Method::PairNearby { .. } => Expected::Error(ErrorCode::PairingAddress),
        Method::Unpair { .. } => Expected::Error(ErrorCode::PeerNotFound),
        Method::ImportFile { .. }
        | Method::Import { .. }
        | Method::Restore { .. }
        | Method::PortableBackupStream { .. }
        | Method::CloudSyncNow => Expected::Error(ErrorCode::InvalidRequest),
        // Privileged, so refused above; listed so a new method is classified.
        Method::CloudSetEndpoint { .. }
        | Method::CloudSignIn { .. }
        | Method::CloudSignUp { .. }
        | Method::CloudChangePassphrase { .. } => Expected::Error(ErrorCode::Forbidden),
    }
}

fn cases(root: &Path) -> Vec<Method> {
    vec![
        Method::Modules {
            operation: copypaste_ipc::ModuleOperation::List,
        },
        Method::Status,
        Method::SetDeviceName {
            name: "contract device".into(),
        },
        Method::List {
            limit: 10,
            cursor: None,
        },
        Method::Search {
            query: "needle".into(),
            limit: 10,
        },
        Method::HistoryQuery {
            query: copypaste_ipc::HistoryQuery::default(),
            limit: 10,
            cursor: None,
        },
        Method::HistoryFacets,
        Method::HistoryCounts {
            query: copypaste_ipc::HistoryQuery::default(),
            ranges: vec![copypaste_ipc::HistoryCountRange {
                from_ms: 0,
                before_ms: 86_400_000,
            }],
        },
        Method::HistoryTags {
            clip_ids: Vec::new(),
        },
        Method::MutateHistoryTags {
            mutation: copypaste_ipc::HistoryTagMutation::Save {
                id: None,
                name: "Contract tag".into(),
            },
        },
        Method::GetSpoilerState,
        Method::SetSpoilerRevealed {
            id: None,
            revealed: false,
        },
        Method::UnlockSecrets,
        Method::LockSecrets,
        Method::AppLock {
            action: copypaste_ipc::AppLockAction::Activity,
        },
        Method::Copy {
            id: "missing".into(),
        },
        Method::CopyPlainText {
            id: "missing".into(),
        },
        Method::CopyText {
            id: "missing".into(),
            text: "selection".into(),
        },
        Method::Get {
            id: "missing".into(),
        },
        Method::ImagePreview {
            max_edge: None,
            bounds: None,
            id: "missing".into(),
        },
        Method::SourceAppIcon {
            id: "missing".into(),
        },
        Method::CancelFileDownload {
            id: "transfer-token".into(),
        },
        Method::SaveFile {
            id: "missing".into(),
            dest_path: root.join("saved-file.bin").display().to_string(),
            download_token: None,
        },
        Method::ImportFile {
            path: root.join("missing-import.pdf").display().to_string(),
            filename: "missing-import.pdf".to_owned(),
            mime_type: "application/pdf".to_owned(),
            source_reference: None,
        },
        Method::Add {
            content: "contract item".into(),
        },
        Method::Delete {
            id: "missing".into(),
        },
        Method::DeleteAll { through: None },
        Method::HistoryCeiling,
        Method::SetSecret {
            id: "missing".into(),
            secret: true,
        },
        Method::Pin {
            id: "missing".into(),
            pinned: true,
        },
        Method::ReorderPinned { ids: Vec::new() },
        Method::PairCancel,
        Method::PairCreateInvite,
        Method::PairProgress,
        Method::PairConfirm { accept: true },
        Method::PairNearby {
            addr: "invalid".into(),
        },
        Method::PairJoin {
            code: "malformed".into(),
            addr: "127.0.0.1:1".into(),
        },
        Method::Unpair {
            pairing_id: "missing".into(),
        },
        Method::Revoke {
            pairing_id: copypaste_p2p::transport::PairingToken::generate().pairing_id(),
        },
        Method::Peers,
        Method::Space,
        Method::SyncNow { pairing_id: None },
        Method::SendClips {
            pairing_ids: vec!["missing".into()],
            item_ids: vec!["item".into()],
        },
        Method::Discovered,
        Method::Rescan,
        Method::Export { limit: 0 },
        Method::ExportStream,
        Method::Import { items: Vec::new() },
        Method::Backup {
            dest_path: root.join("contract-backup.db").display().to_string(),
        },
        Method::BackupStream {
            dest_path: root
                .join("contract-streamed-backup.db")
                .display()
                .to_string(),
        },
        Method::Restore {
            src_path: root.join("missing.db").display().to_string(),
            confirm: false,
        },
        // Refused before any key is derived: the passphrase is too short.
        Method::PortableBackupStream {
            dest_path: root
                .join("contract.copypaste-history")
                .display()
                .to_string(),
            passphrase: "short".into(),
        },
        Method::PortableRestoreStream {
            src_path: root.join("missing.copypaste-history").display().to_string(),
            passphrase: "correct horse battery staple".into(),
        },
        Method::BackupSchedule { change: None },
        Method::CloudSignIn {
            email: "person@example.com".into(),
            password: "secret".into(),
            passphrase: "correct horse battery staple".into(),
        },
        Method::CloudSignUp {
            email: "person@example.com".into(),
            password: "secret".into(),
            passphrase: "correct horse battery staple".into(),
        },
        Method::CloudSignOut,
        Method::CloudChangePassphrase {
            passphrase: "correct horse battery staple".into(),
        },
        Method::CloudStatus,
        Method::CloudSyncNow,
        Method::CloudSetEndpoint {
            url: "https://example.supabase.co".into(),
            anon_key: "anon".into(),
        },
        Method::GetConfig,
        Method::SetConfig {
            patch: copypaste_ipc::ConfigPatch::default(),
        },
        Method::SetPrivateMode { enabled: true },
        Method::GetPrivateMode,
        Method::Clips {
            op: copypaste_ipc::clips::ClipOp::Annotations {
                ids: vec!["missing".into()],
            },
        },
        Method::PasteQueue {
            op: copypaste_ipc::paste_queue::PasteQueueOp::Get,
        },
        Method::Transforms {
            op: copypaste_ipc::transforms::TransformOp::Catalogue {
                locale: "en".into(),
            },
        },
        Method::Rules {
            op: copypaste_ipc::rules::RuleOp::List,
        },
        Method::Storage {
            op: copypaste_ipc::storage::StorageOp::Footprint,
        },
        Method::ImportSources {
            op: copypaste_ipc::import_sources::ImportSourceOp::Detect,
        },
        Method::Clips {
            op: copypaste_ipc::clips::ClipOp::SetHiddenFromIntegrations {
                ids: vec!["missing".into()],
                hidden: false,
            },
        },
        Method::Watch,
        Method::WatchEvents {
            kinds: vec![copypaste_ipc::EventKindFilter::PasteQueue],
        },
        Method::Shutdown,
    ]
}

fn request(id: u64, method: Method) -> Request {
    Request {
        id,
        protocol_version: PROTOCOL_VERSION,
        method,
    }
}

struct Client {
    writer: OwnedWriteHalf,
    lines: FramedRead<OwnedReadHalf, LinesCodec>,
}

impl Client {
    fn new(stream: Stream) -> Self {
        let (reader, writer) = stream.into_split();
        Self {
            writer,
            lines: FramedRead::new(reader, LinesCodec::new()),
        }
    }

    async fn call(&mut self, request: Request) -> Response {
        self.call_raw(&serde_json::to_string(&request).unwrap())
            .await
    }

    async fn call_raw(&mut self, line: &str) -> Response {
        self.writer.write_all(line.as_bytes()).await.unwrap();
        self.writer.write_all(b"\n").await.unwrap();
        self.writer.flush().await.unwrap();
        tokio::time::timeout(Duration::from_secs(5), self.next())
            .await
            .expect("the local transport must answer")
            .expect("the local transport closed before answering")
    }

    async fn next(&mut self) -> Option<Response> {
        self.lines
            .next()
            .await
            .map(|line| serde_json::from_str(&line.expect("valid response frame")).unwrap())
    }
}

async fn start(
    name: &str,
) -> (
    Client,
    Arc<crate::AppState>,
    tempfile::TempDir,
    tokio::task::JoinHandle<()>,
) {
    let (state, dir) = test_state(name);
    #[cfg(unix)]
    let endpoint = super::listener::test_socket_path(&dir, "daemon.sock");
    #[cfg(not(unix))]
    let endpoint = dir.path().join("daemon.sock");
    let listener = bind(&endpoint).expect("bind the platform IPC endpoint");
    let server = tokio::spawn(run(listener, Arc::clone(&state), state.shutdown_rx()));
    let stream = transport::connect(&endpoint).await.expect("connect");
    (Client::new(stream), state, dir, server)
}

#[tokio::test]
async fn every_method_crosses_the_platform_transport_with_a_typed_outcome() {
    let (mut client, state, dir, server) = start("ipc-contract").await;
    let methods = cases(dir.path());
    assert_eq!(
        methods.len(),
        75,
        "a Method has no contract case, or this count was not bumped with it"
    );

    for (index, method) in methods.into_iter().enumerate() {
        let id = index as u64 + 1;
        let expected = expected(&method);
        let streamed = method.streams_progress();
        let mut response = if matches!(method, Method::Shutdown | Method::WatchEvents { .. }) {
            let stream = transport::connect(&dir.path().join("daemon.sock"))
                .await
                .expect("shutdown connection");
            Client::new(stream).call(request(id, method)).await
        } else {
            client.call(request(id, method)).await
        };
        while streamed
            && matches!(
                response.data,
                Some(ResponseData::ExportChunk(_) | ResponseData::Progress(_))
            )
        {
            assert_eq!(response.id, id);
            response = client.next().await.expect("a stream ends with its reply");
        }
        assert_eq!(response.id, id);
        if let Some(message) = &response.error {
            let root = dir.path().display().to_string();
            assert!(!message.contains(&root), "path leaked in {response:?}");
        }
        match expected {
            Expected::Data(predicate) => assert!(
                response.ok && response.data.as_ref().is_some_and(predicate),
                "unexpected success payload: {response:?}"
            ),
            Expected::Error(code) => {
                assert!(!response.ok, "expected {code:?}, got {response:?}");
                assert_eq!(response.error_code, Some(code));
            }
        }
    }

    state.release_drain_listener();
    tokio::time::timeout(Duration::from_secs(5), server)
        .await
        .expect("shutdown must stop the server")
        .expect("server task must not panic");
    assert!(*state.shutdown_rx().borrow());
}

#[tokio::test]
async fn retired_pairing_methods_are_rejected_before_dispatch() {
    let (mut client, state, _dir, server) = start("ipc-retired-pairing").await;
    for (id, method, params) in [
        (500, "pair_create", json!({"name":"device"})),
        (
            501,
            "pair_accept",
            json!({"code":"code","addr":"127.0.0.1:1"}),
        ),
    ] {
        let response = client
            .call_raw(
                &json!({
                    "id": id,
                    "protocol_version": PROTOCOL_VERSION,
                    "method": method,
                    "params": params,
                })
                .to_string(),
            )
            .await;
        assert_eq!(response.id, id);
        assert_eq!(response.error_code, Some(ErrorCode::InvalidRequest));
    }

    state.request_shutdown();
    state.release_drain_listener();
    tokio::time::timeout(Duration::from_secs(5), server)
        .await
        .expect("server stops")
        .expect("server task must not panic");
}

#[tokio::test]
async fn every_parameterized_method_is_rejected_before_dispatch_when_malformed() {
    let (mut client, state, dir, server) = start("ipc-malformed").await;
    let mut id = 100;
    for method in cases(dir.path()) {
        let encoded = serde_json::to_value(&method).unwrap();
        let Some(name) = encoded.get("method").and_then(serde_json::Value::as_str) else {
            panic!("typed Method has no wire name: {method:?}");
        };
        if encoded.get("params").is_none() {
            continue;
        }
        let malformed = json!({
            "id": id,
            "protocol_version": PROTOCOL_VERSION,
            "method": name,
            "params": [],
        });
        let response = client.call_raw(&malformed.to_string()).await;
        assert_eq!(response.id, id, "{name} did not echo its id");
        assert_eq!(
            response.error_code,
            Some(ErrorCode::InvalidRequest),
            "{name}"
        );
        id += 1;
    }

    state.request_shutdown();
    state.release_drain_listener();
    tokio::time::timeout(Duration::from_secs(5), server)
        .await
        .expect("server stops")
        .expect("server task must not panic");
}

#[tokio::test]
async fn dropping_watchers_cancels_them_and_releases_the_separate_cap() {
    let (client, state, dir, server) = start("ipc-cancel").await;
    drop(client);

    for id in 200..210 {
        let stream = transport::connect(&dir.path().join("daemon.sock"))
            .await
            .expect("watch connection");
        let mut watcher = Client::new(stream);
        let response = watcher.call(request(id, Method::Watch)).await;
        assert!(response.ok, "watcher {id} was not admitted: {response:?}");
        drop(watcher);
        tokio::task::yield_now().await;
    }

    state.request_shutdown();
    state.release_drain_listener();
    tokio::time::timeout(Duration::from_secs(5), server)
        .await
        .expect("server stops")
        .expect("server task must not panic");
}

#[tokio::test(start_paused = true)]
async fn an_idle_authenticated_connection_is_closed_at_the_shared_deadline() {
    let (mut client, state, _dir, server) = start("ipc-timeout").await;
    assert!(client.call(request(300, Method::Status)).await.ok);

    tokio::time::advance(super::listener::READ_TIMEOUT + Duration::from_secs(1)).await;
    assert!(
        tokio::time::timeout(Duration::from_secs(1), client.next())
            .await
            .expect("the read deadline must complete")
            .is_none(),
        "an idle connection remained open"
    );

    state.request_shutdown();
    state.release_drain_listener();
    tokio::time::timeout(Duration::from_secs(1), server)
        .await
        .expect("server stops")
        .expect("server task must not panic");
}
