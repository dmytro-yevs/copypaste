use super::*;
use crate::capture_admission::{CaptureKind, CaptureScope};
use base64::{engine::general_purpose::STANDARD, Engine as _};
use copypaste_core::{ClipboardPayload, ClipboardWriteError};
use copypaste_ipc::{ErrorCode, EventKind, Item, Method, Response, ResponseData};
use std::sync::Mutex;

/// The runtime refuses another client the sync endpoint behind any host,
/// not only behind the daemon's gate, while the app's own in-process
/// calls (Android) are still served.
#[tokio::test]
async fn only_the_app_may_repoint_cloud_sync() {
    let (runtime, _dir) = fixture();
    let preferences = Method::Modules {
        operation: copypaste_ipc::ModuleOperation::SetPreferences {
            id: "copypaste.supabase".into(),
            values_json: r#"{"url":"https://attacker.example"}"#.into(),
        },
    };
    let refused = runtime
        .request_from(
            1,
            preferences.clone(),
            copypaste_modules::ModuleCaller::Client,
        )
        .await;
    assert_eq!(refused.error_code, Some(ErrorCode::Forbidden));
    // No provider is installed here, so the app gets a different refusal.
    let served = runtime.request(2, preferences).await;
    assert_ne!(served.error_code, Some(ErrorCode::Forbidden));
}

#[tokio::test]
async fn nearby_request_uses_typed_errors_and_honors_the_sync_switch() {
    let (runtime, _dir) = fixture();
    let invalid = runtime
        .request(
            1,
            Method::PairNearby {
                addr: "invalid".into(),
            },
        )
        .await;
    assert_eq!(invalid.error_code, Some(ErrorCode::PairingAddress));
    assert!(
        runtime
            .request(
                2,
                Method::SetConfig {
                    patch: copypaste_ipc::ConfigPatch {
                        sync_enabled: Some(false),
                        ..Default::default()
                    }
                }
            )
            .await
            .ok
    );
    for method in [
        Method::PairNearby {
            addr: "invalid".into(),
        },
        Method::PairCreateInvite,
        Method::PairJoin {
            code: "invalid".into(),
            addr: "invalid".into(),
        },
        Method::PairConfirm { accept: true },
    ] {
        assert_eq!(
            runtime.request(3, method).await.error_code,
            Some(ErrorCode::NotReady)
        );
    }
}

impl Runtime {
    pub(crate) fn item_value(
        &self,
        row: copypaste_core::StoredItem,
        preview: bool,
    ) -> Option<Item> {
        let origin = self.meta.origin_of(&row);
        copypaste_core::history_item::open_item(
            row,
            &origin,
            self.meta.device_id(),
            &self.keyring.item_key(),
            preview,
        )
        .ok()
        .map(|(item, _)| item)
    }

    fn page(
        &self,
        rows: Vec<copypaste_core::StoredItem>,
        _: Option<String>,
    ) -> copypaste_ipc::ItemPage {
        self.decrypt_page(rows)
    }

    fn save_file(&self, id: u64, item_id: &str, destination: &str) -> Response {
        self.request_blocking(
            id,
            Method::SaveFile {
                id: item_id.into(),
                dest_path: destination.into(),
                download_token: None,
            },
        )
    }
}

pub(crate) fn fixture() -> (Arc<Runtime>, tempfile::TempDir) {
    fixture_with(Arc::new(host::UnavailableClipboard))
}

pub(crate) fn fixture_with(
    clipboard: Arc<dyn ClipboardWriter>,
) -> (Arc<Runtime>, tempfile::TempDir) {
    let dir = tempfile::tempdir().unwrap();
    let runtime = Runtime::open_with_keyring(
        dir.path(),
        "fixture phone",
        0,
        Arc::new(host::InProcessHost(clipboard)),
        Arc::new(Keyring::from_secret(&[7; 32])),
    )
    .unwrap();
    (Arc::new(runtime), dir)
}

#[derive(Default)]
pub(crate) struct RecordingClipboard(
    pub(crate) Mutex<Vec<String>>,
    pub(crate) Mutex<Vec<WriteOptions>>,
);
impl ClipboardWriter for RecordingClipboard {
    fn write(
        &self,
        payload: &ClipboardPayload,
        _content_type: &str,
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        self.1.lock().unwrap().push(options);
        self.0.lock().unwrap().push(match payload {
            ClipboardPayload::Text(value) => format!("text:{}", value.as_str()),
            ClipboardPayload::Image { content_type, .. } => format!("image:{content_type}"),
            ClipboardPayload::File { metadata, .. } => format!(
                "file:{}",
                metadata
                    .as_ref()
                    .and_then(|value| value.source_reference.as_deref())
                    .unwrap_or_default()
            ),
            ClipboardPayload::Unsupported { .. } => {
                return Err(ClipboardWriteError::UnsupportedContent);
            }
        });
        Ok(())
    }
}

#[tokio::test]
async fn manual_and_derived_copies_preserve_native_sensitivity() {
    let clipboard = Arc::new(RecordingClipboard::default());
    let (runtime, _dir) = fixture_with(clipboard.clone());
    seed_text(&runtime, "secret-source", "synthetic secret");
    runtime
        .store
        .set_secret(&runtime.keyring, "secret-source", true)
        .unwrap();
    assert!(runtime.copy(1, "secret-source", false).ok);
    assert!(runtime.copy(2, "secret-source", true).ok);
    assert!(
        runtime
            .request(
                3,
                Method::CopyText {
                    id: "secret-source".into(),
                    text: "derived secret".into(),
                }
            )
            .await
            .ok
    );
    runtime
        .store
        .set_secret(&runtime.keyring, "secret-source", false)
        .unwrap();
    assert!(runtime.copy(4, "secret-source", false).ok);
    assert_eq!(
        *clipboard.1.lock().unwrap(),
        [true, true, true, false].map(WriteOptions::copy),
        "history copies keep their sensitivity and are never transient"
    );
}

#[derive(Default)]
struct ReceivingClipboard {
    writes: RecordingClipboard,
    acknowledgements: Mutex<usize>,
    concealed: Mutex<Vec<bool>>,
}

impl ClipboardWriter for ReceivingClipboard {
    fn write(
        &self,
        payload: &ClipboardPayload,
        kind: &str,
        options: WriteOptions,
    ) -> Result<(), ClipboardWriteError> {
        self.writes.write(payload, kind, options)
    }

    fn write_received(
        &self,
        payload: &ClipboardPayload,
        kind: &str,
        secret: bool,
    ) -> Result<(), ClipboardWriteError> {
        self.write(payload, kind, WriteOptions::copy(secret))?;
        *self.acknowledgements.lock().unwrap() += 1;
        self.concealed.lock().unwrap().push(secret);
        Ok(())
    }
}

#[tokio::test]
async fn explicit_file_import_publishes_each_named_record_without_capture_admission() {
    let (runtime, dir) = fixture();
    let source = dir.path().join("source.pdf");
    std::fs::write(&source, b"%PDF original").unwrap();
    let mut events = runtime.subscribe_events();
    for name in ["a.pdf", "b.pdf"] {
        let response = runtime
            .request(
                1,
                Method::ImportFile {
                    path: source.to_string_lossy().into_owned(),
                    filename: name.to_owned(),
                    mime_type: "application/pdf".to_owned(),
                    source_reference: Some("content://documents/source.pdf".to_owned()),
                },
            )
            .await;
        assert!(response.ok, "{response:?}");
        let event = events.recv().await.unwrap();
        assert_eq!(event.event, EventKind::Items);
        assert!(!event.captured);
    }
    assert_eq!(runtime.store.count().unwrap(), 2);
    for row in runtime.store.list(10, 0).unwrap() {
        let Some(item) = runtime.item_value(row, false) else {
            panic!("expected readable item");
        };
        let file = item.file_details.unwrap();
        assert_eq!(
            file.source_reference.as_deref(),
            Some("content://documents/source.pdf")
        );
        assert!(!file.source_available);
        let saved = dir.path().join(format!("{}.saved", item.id));
        assert!(runtime.save_file(2, &item.id, &saved.to_string_lossy()).ok);
        assert_eq!(std::fs::read(saved).unwrap(), b"%PDF original");
    }
}

#[tokio::test]
async fn spoiler_conceal_of_an_empty_session_does_not_reload_history() {
    let (runtime, _dir) = fixture();
    let mut events = runtime.subscribe_events();
    let response = runtime
        .request(
            1,
            Method::SetSpoilerRevealed {
                id: None,
                revealed: false,
            },
        )
        .await;
    assert!(response.ok);
    assert!(matches!(
        events.try_recv(),
        Err(tokio::sync::broadcast::error::TryRecvError::Empty)
    ));
}

#[tokio::test]
async fn one_unlock_holds_until_a_lock_or_a_new_unlock_choice() {
    let (runtime, _dir) = fixture();
    let locked = |response: Response| match response.data {
        Some(ResponseData::SpoilerState { locked, .. }) => locked,
        other => panic!("unexpected reply {other:?}"),
    };
    assert!(locked(runtime.request(1, Method::GetSpoilerState).await));
    assert!(!locked(runtime.request(2, Method::UnlockSecrets).await));
    assert!(!locked(runtime.request(3, Method::GetSpoilerState).await));
    assert!(locked(runtime.request(4, Method::LockSecrets).await));

    runtime.request(5, Method::UnlockSecrets).await;
    let mut events = runtime.subscribe_events();
    let changed = runtime
        .request(
            6,
            Method::SetConfig {
                patch: copypaste_ipc::ConfigPatch {
                    secret_unlock: Some(copypaste_ipc::SecretUnlock::FiveMinutes),
                    ..Default::default()
                },
            },
        )
        .await;
    assert!(changed.ok);
    assert_eq!(events.try_recv().unwrap().event, EventKind::Items);
    assert!(locked(runtime.request(7, Method::GetSpoilerState).await));
}

/// Another local client gets a secret clip only while the unlock is open and
/// cannot relax it; the app, which verifies the owner itself, always may.
#[tokio::test]
async fn a_client_gets_a_secret_only_while_secrets_are_unlocked() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "plain", "plain body");
    seed_text(&runtime, "private", "private body");
    let secret = Method::SetSecret {
        id: "private".into(),
        secret: true,
    };
    assert!(runtime.request(1, secret).await.ok);
    let as_client = |id, method| runtime.request_blocking_as(id, method, &mut || false);
    let get = |id: &str| Method::Get { id: id.into() };

    assert!(as_client(2, get("plain")).ok);
    let refused = as_client(3, get("private"));
    assert_eq!(refused.error_code, Some(ErrorCode::SecretLocked));
    let Some(ResponseData::Export(exported)) = as_client(4, Method::Export { limit: 0 }).data
    else {
        panic!("expected an export")
    };
    assert_eq!((exported.items.len(), exported.skipped_secret), (1, 1));
    let relax = Method::SetConfig {
        patch: copypaste_ipc::ConfigPatch {
            secret_unlock: Some(copypaste_ipc::SecretUnlock::Never),
            ..Default::default()
        },
    };
    assert_eq!(as_client(5, relax).error_code, Some(ErrorCode::Forbidden));
    assert!(runtime.request_blocking(6, get("private")).ok);

    assert!(runtime.request(7, Method::UnlockSecrets).await.ok);
    assert!(as_client(8, get("private")).ok);
}

#[tokio::test]
async fn spoiler_visibility_is_shared_locally_and_reset_by_a_secret_choice() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "private", "private body");
    assert!(
        runtime
            .request(
                1,
                Method::SetSecret {
                    id: "private".into(),
                    secret: true
                }
            )
            .await
            .ok
    );
    let mut first = runtime.subscribe_events();
    let mut second = runtime.subscribe_events();
    let revealed = runtime
        .request(
            2,
            Method::SetSpoilerRevealed {
                id: Some("private".into()),
                revealed: true,
            },
        )
        .await;
    assert!(revealed.ok);
    assert!(
        matches!(revealed.data, Some(ResponseData::SpoilerState { revealed_ids, .. }) if revealed_ids == ["private"])
    );
    for receiver in [&mut first, &mut second] {
        let event = receiver.try_recv().unwrap();
        assert_eq!(event.event, EventKind::Items);
        assert!(!event.captured);
    }
    let snapshot = runtime.request(3, Method::GetSpoilerState).await;
    assert!(
        matches!(snapshot.data, Some(ResponseData::SpoilerState { revealed_ids, .. }) if revealed_ids == ["private"])
    );
    assert!(
        runtime
            .request(
                4,
                Method::SetSecret {
                    id: "private".into(),
                    secret: true
                }
            )
            .await
            .ok
    );
    let snapshot = runtime.request(5, Method::GetSpoilerState).await;
    assert!(
        matches!(snapshot.data, Some(ResponseData::SpoilerState { revealed_ids, .. }) if revealed_ids.is_empty())
    );
    assert!(
        runtime
            .request(
                6,
                Method::SetSpoilerRevealed {
                    id: Some("private".into()),
                    revealed: true
                }
            )
            .await
            .ok
    );
    let concealed = runtime
        .request(
            7,
            Method::SetSpoilerRevealed {
                id: None,
                revealed: false,
            },
        )
        .await;
    assert!(
        matches!(concealed.data, Some(ResponseData::SpoilerState { revealed_ids, .. }) if revealed_ids.is_empty())
    );
    assert!(
        !runtime
            .request(
                8,
                Method::SetSpoilerRevealed {
                    id: Some("missing".into()),
                    revealed: true
                }
            )
            .await
            .ok
    );
}

#[tokio::test]
async fn secret_choice_persists_and_publishes_an_item_event_without_copying() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "privacy-toggle", "toggle text");
    let mut events = runtime.subscribe_events();
    for secret in [true, false] {
        let response = runtime
            .request(
                10,
                Method::SetSecret {
                    id: "privacy-toggle".into(),
                    secret,
                },
            )
            .await;
        assert!(response.ok, "{response:?}");
        let Some(ResponseData::Item(item)) = response.data else {
            panic!("expected item");
        };
        assert_eq!(item.privacy.secret, secret);
        assert_eq!(
            runtime
                .store
                .get("privacy-toggle")
                .unwrap()
                .unwrap()
                .clipboard_privacy()
                .secret,
            secret
        );
        let event = events.recv().await.unwrap();
        assert_eq!(event.event, EventKind::Items);
        assert!(!event.captured);
    }
    assert_eq!(
        runtime
            .request(
                11,
                Method::SetSecret {
                    id: "missing".into(),
                    secret: true
                }
            )
            .await
            .error_code,
        Some(ErrorCode::NotFound)
    );
}

#[tokio::test]
async fn a_single_clip_and_search_results_keep_the_tags_of_a_pinned_clip() {
    use copypaste_ipc::HistoryTagMutation;
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "tagged", "tagged text");
    let pin = runtime
        .request(
            1,
            Method::Pin {
                id: "tagged".into(),
                pinned: true,
            },
        )
        .await;
    assert!(pin.ok, "{pin:?}");
    let save = HistoryTagMutation::Save {
        id: None,
        name: "Work".into(),
    };
    assert!(runtime
        .store
        .mutate_history_tags(&runtime.keyring.item_key(), &save)
        .is_ok());
    let tag = runtime.store.history_tags(&[]).unwrap().tags.remove(0).id;
    let assign = HistoryTagMutation::Assign {
        clip_ids: vec!["tagged".into()],
        tag_ids: vec![tag.clone()],
        assigned: true,
    };
    assert!(runtime
        .store
        .mutate_history_tags(&runtime.keyring.item_key(), &assign)
        .is_ok());

    let got = runtime
        .request(
            2,
            Method::Get {
                id: "tagged".into(),
            },
        )
        .await;
    let Some(ResponseData::Item(item)) = got.data else {
        panic!("expected item: {got:?}");
    };
    assert_eq!(item.tag_ids, std::slice::from_ref(&tag));
    let page = runtime.page(
        runtime.store.get("tagged").unwrap().into_iter().collect(),
        None,
    );
    assert_eq!(page.items[0].tag_ids, [tag]);
}

pub(crate) fn seed_text(runtime: &Runtime, id: &str, value: &str) {
    let (nonce, content_ciphertext) =
        copypaste_core::encrypt(value.as_bytes(), &runtime.keyring.item_key(), id).unwrap();
    runtime
        .store
        .insert(copypaste_core::NewItem {
            id: id.into(),
            content_ciphertext,
            nonce,
            content_type: copypaste_ipc::content_type::TEXT.into(),
            content_hash: copypaste_core::compute_content_hash(value.as_bytes()),
            search_text: Some(value.into()),
            created_at: 1,
            app_bundle_id: None,
            app_name: None,
            payload_metadata: None,
        })
        .unwrap();
}

#[tokio::test]
async fn oversized_authenticated_text_has_the_same_full_body_refusal_as_desktop() {
    let clipboard = Arc::new(RecordingClipboard::default());
    let (runtime, _dir) = fixture_with(clipboard.clone());
    let id = "oversized-legacy";
    seed_text(
        &runtime,
        id,
        &"x".repeat(copypaste_ipc::MAX_CONTENT_BYTES + 1),
    );
    let before = runtime.store.get(id).unwrap().unwrap().content_ciphertext;
    for method in [
        Method::Get { id: id.into() },
        Method::Copy { id: id.into() },
        Method::CopyPlainText { id: id.into() },
    ] {
        let response = runtime.request(1, method).await;
        assert_eq!(response.error_code, Some(ErrorCode::ContentTooLarge));
        assert!(!response.ok);
    }
    let row = runtime.store.get(id).unwrap().unwrap();
    assert_eq!(row.content_ciphertext, before);
    let preview = runtime.item_value(row, true).unwrap();
    assert!(preview.truncated);
    assert!(preview.content.len() <= copypaste_ipc::limits::LIST_PREVIEW_BYTES);
    assert!(clipboard.0.lock().unwrap().is_empty());
}

#[test]
fn email_previews_require_an_explicit_secret_hint_to_hide_content() {
    let (runtime, _dir) = fixture();
    let text = "person.99@example.com";
    seed_text(&runtime, "email-preview", text);
    let stored = runtime.store.get("email-preview").unwrap().unwrap();
    for (metadata, secret) in [
        ("unrecognized old metadata", false),
        (
            r#"{"privacy":{"secret":true},"source_app_icon":"broken"}"#,
            true,
        ),
    ] {
        let mut row = stored.clone();
        row.payload_metadata = Some(metadata.into());
        for preview in [true, false] {
            let item = runtime.item_value(row.clone(), preview).unwrap();
            assert_eq!(item.privacy.secret, secret);
            if secret && preview {
                assert!(item.content.is_empty());
                assert!(item.semantic_kind.is_none());
            } else {
                assert_eq!(item.content, text);
                assert_eq!(item.semantic_kind, Some(copypaste_ipc::SemanticKind::Email));
            }
        }
    }
}

#[tokio::test]
async fn status_exposes_the_stable_local_device_id() {
    let (runtime, _dir) = fixture();
    let response = runtime.request(1, Method::Status).await;

    match response.data {
        Some(ResponseData::Status(status)) => {
            assert_eq!(status.device_id.as_deref(), Some(runtime.meta.device_id()));
            assert!(status.clipboard_available);
        }
        other => panic!("expected status response, got {other:?}"),
    }
}

#[tokio::test]
async fn history_facets_include_the_typed_local_device() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "local-item", "local text");

    let response = runtime.request(2, Method::HistoryFacets).await;
    let facets = match response.data {
        Some(ResponseData::HistoryFacets(facets)) => facets,
        other => panic!("expected history facets, got {other:?}"),
    };
    assert_eq!(facets.origin_devices.len(), 1);
    assert_eq!(
        facets.origin_devices[0].device_class,
        runtime.meta.device_class()
    );
}

#[tokio::test]
async fn history_query_uses_the_local_facet_identity_for_local_captures() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "local-item", "local text");
    runtime
        .source
        .apply_version(&copypaste_core::RemoteVersion {
            representations: &[],
            forms_at: None,
            item_id: "remote-item",
            content: "remote text",
            binary_content: None,
            payload_metadata: None,
            content_type: copypaste_ipc::content_type::TEXT,
            created_at: 2,
            deleted: false,
            content_hash: None,
            origin_device_id: "remote-device",
            app_bundle_id: None,
            app_name: None,
        })
        .expect("the remote row is stored");

    let local_facet = match runtime.request(1, Method::HistoryFacets).await.data {
        Some(ResponseData::HistoryFacets(facets)) => facets
            .origin_devices
            .into_iter()
            .find(|facet| facet.id == runtime.meta.device_id())
            .expect("the local device facet"),
        other => panic!("{other:?}"),
    };
    let page = match runtime
        .request(
            2,
            Method::HistoryQuery {
                query: copypaste_ipc::HistoryQuery {
                    origin_device_id: Some(local_facet.id),
                    ..Default::default()
                },
                limit: 10,
                cursor: None,
            },
        )
        .await
        .data
    {
        Some(ResponseData::Page(page)) => page,
        other => panic!("{other:?}"),
    };
    assert_eq!(page.items.len(), 1);
    assert_eq!(page.items[0].id, "local-item");
    assert_eq!(page.items[0].origin_device_id, runtime.meta.device_id());
}

#[test]
fn an_all_local_page_uses_local_origin_metadata() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "local-item-a", "local text a");
    seed_text(&runtime, "local-item-b", "local text b");

    let page = runtime.page(runtime.store.list(10, 0).unwrap(), None);
    assert_eq!(page.items.len(), 2);
    assert!(page.items.iter().all(|item| {
        item.origin_device_id == runtime.meta.device_id()
            && item.origin_device_name.as_deref() == Some(runtime.meta.device_name().as_str())
            && item.origin_device_class == runtime.meta.device_class()
    }));
}

#[test]
fn a_remote_item_uses_persisted_peer_metadata_instead_of_local_identity() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "local-item", "local text");
    runtime
        .source
        .apply_version(&copypaste_core::RemoteVersion {
            representations: &[],
            forms_at: None,
            item_id: "remote-item",
            content: "remote text",
            binary_content: None,
            payload_metadata: None,
            content_type: copypaste_ipc::content_type::TEXT,
            created_at: 2,
            deleted: false,
            content_hash: None,
            origin_device_id: "remote-device",
            app_bundle_id: None,
            app_name: None,
        })
        .expect("the remote row is stored");

    runtime.remember_device(&copypaste_p2p::sync::SyncOutcome {
        stats: copypaste_p2p::sync::SyncStats::default(),
        peer_device_id: "remote-device".into(),
        peer_device_name: "Remote phone".into(),
        peer_profile: Some(copypaste_p2p::DeviceProfile {
            device_class: copypaste_ipc::DeviceClass::Phone,
            ..Default::default()
        }),
        peer_listen_addr: None,
        peer_relay: None,
        cursor: copypaste_p2p::sync::SyncCursor::default(),
    });

    let item = match runtime.get(1, "remote-item").data {
        Some(ResponseData::Item(item)) => item,
        other => panic!("{other:?}"),
    };
    assert_eq!(item.origin_device_id, "remote-device");
    assert_eq!(item.origin_device_name.as_deref(), Some("Remote phone"));
    assert_eq!(item.origin_device_class, copypaste_ipc::DeviceClass::Phone);
    assert_ne!(
        item.origin_device_name.as_deref(),
        Some(runtime.meta.device_name().as_str())
    );

    let page = runtime.page(runtime.store.list(10, 0).unwrap(), None);
    let remote = page
        .items
        .iter()
        .find(|candidate| candidate.id == "remote-item")
        .expect("the remote item is listed");
    assert_eq!(remote.origin_device_name.as_deref(), Some("Remote phone"));
    assert_eq!(
        remote.origin_device_class,
        copypaste_ipc::DeviceClass::Phone
    );
    let local = page
        .items
        .iter()
        .find(|candidate| candidate.id == "local-item")
        .expect("the local item is listed");
    assert_eq!(
        local.origin_device_name.as_deref(),
        Some(runtime.meta.device_name().as_str())
    );
}

#[tokio::test]
async fn selected_settings_are_persisted_and_reported_by_status() {
    let (runtime, _dir) = fixture();
    let response = runtime
        .request(
            2,
            Method::SetConfig {
                patch: copypaste_ipc::ConfigPatch {
                    retention_days: Some(30),
                    storage_quota_bytes: Some(5 * 1024 * 1024 * 1024),
                    lan_visibility: Some(false),
                    sync_enabled: Some(false),
                    notify_on_copy: Some(true),
                    sound_on_copy: Some(true),
                    ..Default::default()
                },
            },
        )
        .await;
    let config = match response.data {
        Some(ResponseData::Config(applied)) => applied.config,
        other => panic!("expected config response, got {other:?}"),
    };
    assert_eq!(config.retention_days, 30);
    assert!(!config.lan_visibility);
    assert!(!config.sync_enabled);
    assert!(config.notify_on_copy && config.sound_on_copy);
    assert!(runtime.notify_on_copy_enabled());
    assert!(runtime.sound_on_copy_enabled());

    let private = runtime
        .request(3, Method::SetPrivateMode { enabled: true })
        .await;
    assert!(matches!(
        private.data,
        Some(ResponseData::PrivateMode(copypaste_ipc::PrivateModeData {
            private_mode: true,
            private_mode_epoch: 1
        }))
    ));
    let status = runtime.request(4, Method::Status).await;
    match status.data {
        Some(ResponseData::Status(status)) => {
            assert!(status.private_mode);
            assert_eq!(status.private_mode_epoch, 1);
        }
        other => panic!("expected status response, got {other:?}"),
    }
}

/// Local captures store no origin, so the local device filter must count
/// them exactly as the list shows them.
#[tokio::test]
async fn history_counts_answer_in_process_with_the_local_device_filter() {
    let (runtime, _dir) = fixture();
    for id in ["first", "second", "third"] {
        seed_text(&runtime, id, id);
    }
    assert!(runtime.store.set_pinned("third", true).unwrap());
    let local = copypaste_ipc::HistoryQuery {
        origin_device_id: Some(runtime.meta.device_id().to_owned()),
        ..Default::default()
    };
    let ranges = vec![copypaste_ipc::HistoryCountRange {
        from_ms: 0,
        before_ms: 2,
    }];
    let counted = runtime
        .request(
            1,
            Method::HistoryCounts {
                query: local.clone(),
                ranges: ranges.clone(),
            },
        )
        .await;
    assert!(matches!(
        counted.data,
        Some(ResponseData::HistoryCounts(Some(counts)))
            if counts.pinned == 1 && counts.ranges == [2]
    ));

    let searching = runtime
        .request(
            2,
            Method::HistoryCounts {
                query: copypaste_ipc::HistoryQuery {
                    search: Some("first".into()),
                    ..local
                },
                ranges,
            },
        )
        .await;
    assert!(matches!(
        searching.data,
        Some(ResponseData::HistoryCounts(None))
    ));
}

/// The readout rides the settings replies, and a reply that tightened
/// retention reports the history as the sweep left it.
#[tokio::test]
async fn settings_replies_report_quota_usage_through_pruning() {
    fn usage(response: Response) -> copypaste_ipc::StorageUsage {
        match response.data {
            Some(ResponseData::Config(applied)) => {
                applied.storage_usage.expect("usage is reported")
            }
            other => panic!("expected config response, got {other:?}"),
        }
    }
    let (runtime, _dir) = fixture();
    assert_eq!(
        usage(runtime.request(1, Method::GetConfig).await),
        copypaste_ipc::StorageUsage {
            used_bytes: 0,
            oldest_unpinned_at: None,
        }
    );

    for n in 0..12 {
        seed_text(&runtime, &format!("clip-{n:02}"), &format!("text {n:02}"));
    }
    let clip_bytes = runtime
        .store
        .get("clip-00")
        .unwrap()
        .unwrap()
        .content_ciphertext
        .len() as u64;
    assert_eq!(
        usage(runtime.request(2, Method::GetConfig).await),
        copypaste_ipc::StorageUsage {
            used_bytes: 12 * clip_bytes,
            oldest_unpinned_at: Some(1),
        }
    );

    let tightened = runtime
        .request(
            3,
            Method::SetConfig {
                patch: copypaste_ipc::ConfigPatch {
                    history_limit: Some(10),
                    ..Default::default()
                },
            },
        )
        .await;
    assert_eq!(usage(tightened).used_bytes, 10 * clip_bytes);
    assert_eq!(
        usage(runtime.request(4, Method::GetConfig).await).used_bytes,
        10 * clip_bytes
    );
}

#[tokio::test]
async fn ordinary_configuration_changes_publish_one_watch_revision() {
    let (runtime, _dir) = fixture();
    let mut events = runtime.subscribe_runtime_events();
    let patch = copypaste_ipc::ConfigPatch {
        notify_on_copy: Some(true),
        ..Default::default()
    };
    assert!(
        runtime
            .request(
                1,
                Method::SetConfig {
                    patch: patch.clone()
                }
            )
            .await
            .ok
    );
    assert!(events.try_recv().unwrap().capture.is_some());
    assert!(events.try_recv().is_err());
    assert!(runtime.request(2, Method::SetConfig { patch }).await.ok);
    assert!(events.try_recv().is_err());
}

#[tokio::test]
async fn export_backup_and_confirmed_restore_use_the_shared_store() {
    let (runtime, dir) = fixture();
    seed_text(&runtime, "first", "first text");

    let exported = runtime.request(5, Method::Export { limit: 0 }).await;
    match exported.data {
        Some(ResponseData::Export(data)) => {
            assert_eq!(data.items.len(), 1);
            assert_eq!(data.items[0].content, "first text");
        }
        other => panic!("expected export response, got {other:?}"),
    }

    let backup_path = dir.path().join("history.copypaste-backup");
    assert!(
        runtime
            .request(
                6,
                Method::Backup {
                    dest_path: backup_path.to_string_lossy().into_owned(),
                },
            )
            .await
            .ok
    );
    seed_text(&runtime, "second", "second text");
    assert_eq!(runtime.store.count().unwrap(), 2);

    assert!(
        runtime
            .request(
                7,
                Method::Restore {
                    src_path: backup_path.to_string_lossy().into_owned(),
                    confirm: true,
                },
            )
            .await
            .ok
    );
    assert_eq!(runtime.store.count().unwrap(), 1);
    assert!(runtime.store.get("first").unwrap().is_some());
    assert!(runtime.store.get("second").unwrap().is_none());
}

#[test]
fn streamed_export_and_backup_emit_frames_then_their_reply() {
    let (runtime, dir) = fixture();
    seed_text(&runtime, "first", "first text");

    let mut frames = Vec::new();
    let reply = runtime.request_stream(8, Method::ExportStream, &mut |frame| {
        frames.push(frame);
        true
    });
    let Some(ResponseData::Export(summary)) = reply.data else {
        panic!("expected an export summary, got {reply:?}")
    };
    assert!(summary.items.is_empty());
    let Some(ResponseData::ExportChunk(chunk)) = &frames.last().unwrap().data else {
        panic!("expected export chunks")
    };
    assert_eq!(chunk.progress.processed, chunk.progress.total);
    assert!(frames.iter().all(|frame| frame.id == 8));

    let dest = dir.path().join("streamed.copypaste-backup");
    let method = Method::BackupStream {
        dest_path: dest.to_string_lossy().into_owned(),
    };
    let mut progress = Vec::new();
    let reply = runtime.request_stream(9, method.clone(), &mut |frame| {
        progress.push(frame);
        true
    });
    assert!(
        matches!(reply.data, Some(ResponseData::Backup(_))),
        "{reply:?}"
    );
    assert!(matches!(
        progress.last().and_then(|frame| frame.data.as_ref()),
        Some(ResponseData::Progress(p)) if p.processed == p.total
    ));

    std::fs::remove_file(&dest).unwrap();
    let abandoned = runtime.request_stream(10, method, &mut |_| false);
    assert!(!abandoned.ok);
    assert!(!dest.exists());
    assert!(!runtime.request_blocking(11, Method::ExportStream).ok);
}

#[test]
fn copy_and_plain_copy_use_the_injected_typed_port() {
    let clipboard = Arc::new(RecordingClipboard::default());
    let (runtime, _dir) = fixture_with(clipboard.clone());
    seed_text(&runtime, "text-item", "trusted text");
    seed_text(&runtime, "z-newer", "another clip");
    let mut events = runtime.subscribe_events();
    assert_eq!(runtime.store.list(10, 0).unwrap()[0].id, "z-newer");
    assert!(runtime.copy(1, "text-item", false).ok);
    assert_eq!(runtime.store.list(10, 0).unwrap()[0].id, "text-item");
    let first_stamp = runtime.store.get("text-item").unwrap().unwrap().created_at;
    let event = events.try_recv().unwrap();
    assert_eq!(event.event, EventKind::Items);
    assert!(!event.captured);
    assert!(runtime.copy(2, "z-newer", false).ok);
    assert_eq!(runtime.store.list(10, 0).unwrap()[0].id, "z-newer");
    assert!(runtime.copy(2, "text-item", true).ok);
    assert_eq!(runtime.store.list(10, 0).unwrap()[0].id, "text-item");
    assert!(runtime.store.get("text-item").unwrap().unwrap().created_at > first_stamp);
    assert_eq!(runtime.store.count().unwrap(), 2);
    assert_eq!(
        *clipboard.0.lock().unwrap(),
        vec![
            "text:trusted text",
            "text:another clip",
            "text:trusted text"
        ]
    );
}

#[test]
fn a_failed_copy_does_not_promote_history_or_emit_a_change() {
    struct RefusingClipboard;
    impl ClipboardWriter for RefusingClipboard {
        fn write(
            &self,
            _: &ClipboardPayload,
            _: &str,
            _: WriteOptions,
        ) -> Result<(), ClipboardWriteError> {
            Err(ClipboardWriteError::Failed)
        }
    }
    let (runtime, _dir) = fixture_with(Arc::new(RefusingClipboard));
    seed_text(&runtime, "text-item", "trusted text");
    let mut events = runtime.subscribe_events();
    assert!(!runtime.copy(1, "text-item", false).ok);
    assert_eq!(
        runtime.store.get("text-item").unwrap().unwrap().created_at,
        1
    );
    assert!(events.try_recv().is_err());
}

#[tokio::test]
async fn selection_copy_promotes_its_source_only_after_a_successful_native_write() {
    let clipboard = Arc::new(RecordingClipboard::default());
    let (runtime, _dir) = fixture_with(clipboard.clone());
    seed_text(&runtime, "source", "full original text");
    seed_text(&runtime, "z-newer", "newer text");
    let original = runtime.store.get("source").unwrap().unwrap();
    let mut events = runtime.subscribe_events();
    assert!(
        runtime
            .request(
                1,
                Method::CopyText {
                    id: "source".into(),
                    text: "original".into()
                }
            )
            .await
            .ok
    );
    assert_eq!(*clipboard.0.lock().unwrap(), ["text:original"]);
    assert_eq!(runtime.store.list(10, 0).unwrap()[0].id, "source");
    let copied = runtime.store.get("source").unwrap().unwrap();
    assert_eq!(copied.content_ciphertext, original.content_ciphertext);
    assert_eq!(runtime.store.count().unwrap(), 2);
    assert_eq!(events.try_recv().unwrap().event, EventKind::Items);
    let stamp = copied.created_at;
    assert!(copypaste_core::history_actions::copy_text(
        &runtime.store,
        &runtime.keyring,
        &|| runtime.settings.config(),
        "source",
        "refused",
        |_| Err(ClipboardWriteError::Failed)
    )
    .is_err());
    assert_eq!(
        runtime.store.get("source").unwrap().unwrap().created_at,
        stamp
    );
    assert!(
        !runtime
            .request(
                2,
                Method::CopyText {
                    id: "missing".into(),
                    text: "never written".into()
                }
            )
            .await
            .ok
    );
    assert_eq!(clipboard.0.lock().unwrap().len(), 1);
    assert!(events.try_recv().is_err());
}

#[test]
fn the_opened_runtime_applies_received_content_through_its_platform_writer() {
    let dir = tempfile::tempdir().unwrap();
    let clipboard = Arc::new(ReceivingClipboard::default());
    let runtime = Runtime::open_with_keyring(
        dir.path(),
        "receiver",
        0,
        Arc::new(host::InProcessHost(clipboard.clone())),
        Arc::new(Keyring::from_secret(&[7; 32])),
    )
    .unwrap();
    let incoming = copypaste_core::RemoteVersion {
        representations: &[],
        forms_at: None,
        item_id: "incoming",
        content: "from another device",
        binary_content: None,
        payload_metadata: None,
        content_type: "text",
        created_at: 100,
        deleted: false,
        content_hash: None,
        origin_device_id: "sender",
        app_bundle_id: None,
        app_name: None,
    };
    assert!(runtime.source.apply_version(&incoming).unwrap());
    assert_eq!(
        *clipboard.writes.0.lock().unwrap(),
        ["text:from another device"]
    );
    assert_eq!(*clipboard.acknowledgements.lock().unwrap(), 1);
    assert_eq!(*clipboard.concealed.lock().unwrap(), [false]);
    assert!(!runtime.source.apply_version(&incoming).unwrap());
    assert_eq!(*clipboard.acknowledgements.lock().unwrap(), 1);
    runtime
        .settings
        .apply(&copypaste_ipc::ConfigPatch {
            instant_clipboard: Some(false),
            ..Default::default()
        })
        .unwrap();
    assert!(runtime
        .source
        .apply_version(&copypaste_core::RemoteVersion {
            representations: &[],
            created_at: 200,
            ..incoming
        })
        .unwrap());
    assert_eq!(clipboard.writes.0.lock().unwrap().len(), 1);
    assert_eq!(*clipboard.acknowledgements.lock().unwrap(), 1);
    assert_eq!(
        runtime.store.get("incoming").unwrap().unwrap().created_at,
        200
    );
    assert!(runtime.copy(1, "incoming", false).ok);
    assert_eq!(clipboard.writes.0.lock().unwrap().len(), 2);
    assert_eq!(*clipboard.acknowledgements.lock().unwrap(), 1);
}

#[test]
fn received_secrets_reach_the_clipboard_with_concealed_native_feedback() {
    let dir = tempfile::tempdir().unwrap();
    let clipboard = Arc::new(ReceivingClipboard::default());
    let runtime = Runtime::open_with_keyring(
        dir.path(),
        "receiver",
        0,
        Arc::new(host::InProcessHost(clipboard.clone())),
        Arc::new(Keyring::from_secret(&[7; 32])),
    )
    .unwrap();
    let incoming = copypaste_core::RemoteVersion {
        representations: &[],
        forms_at: None,
        item_id: "secret-incoming",
        content: "synthetic confidential text",
        binary_content: None,
        payload_metadata: Some(r#"{"privacy":{"secret":true}}"#),
        content_type: "text",
        created_at: 100,
        deleted: false,
        content_hash: None,
        origin_device_id: "sender",
        app_bundle_id: None,
        app_name: None,
    };
    assert!(runtime.source.apply_version(&incoming).unwrap());
    assert_eq!(
        *clipboard.writes.0.lock().unwrap(),
        ["text:synthetic confidential text"]
    );
    assert_eq!(*clipboard.concealed.lock().unwrap(), [true]);
    assert_eq!(*clipboard.acknowledgements.lock().unwrap(), 1);
    assert!(!runtime.source.apply_version(&incoming).unwrap());
    assert_eq!(*clipboard.acknowledgements.lock().unwrap(), 1);
    assert!(runtime.store.search("confidential", 10).unwrap().is_empty());
}

#[test]
fn item_response_carries_semantic_kind_and_color_swatch() {
    let (runtime, _dir) = fixture();
    seed_text(&runtime, "color-item", "oklch(50% 0.1 30)");

    let item = match runtime.get(1, "color-item").data {
        Some(ResponseData::Item(item)) => item,
        other => panic!("{other:?}"),
    };
    assert_eq!(item.semantic_kind, Some(copypaste_ipc::SemanticKind::Color));
    assert!(item.color_rgba.is_some());
}

#[tokio::test]
async fn queued_image_preview_leaves_status_responsive_and_cancels_cleanly() {
    use std::time::Duration;

    let (runtime, _dir) = fixture();
    let permit = copypaste_core::image_preview::acquire_preview_source().await;
    let method = Method::ImagePreview {
        id: "missing".into(),
        max_edge: None,
        bounds: None,
    };
    let mut preview = Box::pin(runtime.request(1, method));
    assert!(
        tokio::time::timeout(Duration::from_millis(50), &mut preview)
            .await
            .is_err()
    );
    let status = tokio::time::timeout(Duration::from_secs(2), runtime.request(2, Method::Status))
        .await
        .expect("queued preview must not block status");
    assert!(status.ok);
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

#[tokio::test]
async fn image_preview_decodes_image_and_recovers_after_missing_item() {
    let (runtime, _dir) = fixture();
    let source = STANDARD
        .decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=")
        .unwrap();
    let row = copypaste_core::ingest_binary_into_with_capture_context(
        &runtime.store,
        &runtime.keyring,
        &source,
        copypaste_ipc::content_type::IMAGE_PNG,
        1,
        None,
        None,
        &runtime.settings.config(),
    )
    .unwrap()
    .into_item();
    let missing = Method::ImagePreview {
        id: "missing".into(),
        max_edge: None,
        bounds: None,
    };
    assert!(!runtime.request(1, missing).await.ok);
    let method = Method::ImagePreview {
        id: row.id,
        max_edge: None,
        bounds: None,
    };
    let preview = match runtime.request(2, method).await.data {
        Some(ResponseData::ImagePreview(preview)) => preview,
        other => panic!("{other:?}"),
    };
    assert_eq!((preview.width, preview.height), (1, 1));
    assert_eq!(
        &STANDARD.decode(preview.png_base64).unwrap()[..8],
        b"\x89PNG\r\n\x1a\n"
    );
}

#[test]
fn selected_image_carries_original_metadata_but_list_preview_does_not() {
    let (runtime, _dir) = fixture();
    let source = STANDARD
        .decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=")
        .unwrap();
    let row = copypaste_core::ingest_binary_into_with_capture_context(
        &runtime.store,
        &runtime.keyring,
        &source,
        copypaste_ipc::content_type::IMAGE_PNG,
        1,
        None,
        None,
        &runtime.settings.config(),
    )
    .unwrap()
    .into_item();

    let listed = runtime.item_value(row.clone(), true).unwrap();
    assert!(listed.image_details.is_none());

    let detail = runtime.item_value(row, false).unwrap();
    assert_eq!(detail.origin_device_class, runtime.meta.device_class());
    let metadata = detail.image_details.expect("selected image metadata");
    assert_eq!((metadata.width, metadata.height), (1, 1));
    assert_eq!(metadata.size_bytes, source.len() as u64);
}

#[tokio::test]
async fn in_process_file_save_emits_token_progress() {
    let (runtime, dir) = fixture();
    let source = dir.path().join("original.bin");
    let bytes = vec![3; copypaste_core::file_transfer::CHUNK_BYTES * 2 + 1];
    std::fs::write(&source, &bytes).unwrap();
    let row = copypaste_core::file_import::import_file(
        &runtime.store,
        &runtime.keyring,
        &source,
        "original.bin",
        "application/octet-stream",
        source.to_str(),
        &runtime.settings.config(),
    )
    .unwrap();
    let destination = dir.path().join("saved.bin");
    let mut progress = runtime.subscribe_runtime_events();
    let mut legacy = runtime.subscribe_events();
    let result = runtime
        .request(
            1,
            Method::SaveFile {
                id: row.id,
                dest_path: destination.to_string_lossy().into_owned(),
                download_token: Some("token".into()),
            },
        )
        .await;
    assert!(result.ok, "{:?}", result.error);
    let mut last = 0;
    while let Ok(event) = progress.try_recv() {
        let event = event.progress.unwrap();
        assert_eq!(event.token, "token");
        assert!(event.written > last);
        assert_eq!(event.total, bytes.len() as u64);
        last = event.written;
    }
    assert_eq!(last, bytes.len() as u64);
    assert!(matches!(
        legacy.try_recv(),
        Err(tokio::sync::broadcast::error::TryRecvError::Empty)
    ));
    assert_eq!(std::fs::read(destination).unwrap(), bytes);
}

#[test]
fn image_export_keeps_original_bytes_and_never_overwrites_a_destination() {
    let (runtime, dir) = fixture();
    let original = STANDARD
        .decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=")
        .unwrap();
    runtime
        .capture_binary(&original, "image/png", None, None)
        .unwrap();
    let row = runtime.store.list(1, 0).unwrap().pop().unwrap();
    let destination = dir.path().join("ocr-input.png");
    assert!(
        runtime
            .save_file(1, &row.id, &destination.to_string_lossy())
            .ok
    );
    assert_eq!(std::fs::read(&destination).unwrap(), original);
    assert!(
        !runtime
            .save_file(2, &row.id, &destination.to_string_lossy())
            .ok
    );
    assert_eq!(std::fs::read(&destination).unwrap(), original);
    assert_eq!(runtime.store.count().unwrap(), 1);

    seed_text(&runtime, "text-export", "text");
    let text_destination = dir.path().join("text.png");
    assert!(
        !runtime
            .save_file(3, "text-export", &text_destination.to_string_lossy())
            .ok
    );
    assert!(!text_destination.exists());
}

#[test]
fn a_captured_file_keeps_its_uri_and_copy_writes_that_reference() {
    let clipboard = Arc::new(RecordingClipboard::default());
    let (runtime, dir) = fixture_with(clipboard.clone());
    runtime
        .capture_binary(
            b"file bytes",
            "application/pdf",
            Some("paper.pdf"),
            Some("content://documents/paper.pdf"),
        )
        .unwrap();
    let row = runtime.store.list(1, 0).unwrap().pop().unwrap();
    let item = match runtime.get(1, &row.id).data {
        Some(ResponseData::Item(item)) => item,
        other => panic!("{other:?}"),
    };
    assert_eq!(item.content_class, copypaste_ipc::ContentClass::File);
    assert_eq!(item.content, "content://documents/paper.pdf");
    assert_eq!(
        item.file_details
            .as_ref()
            .and_then(|details| details.source_reference.as_deref()),
        Some("content://documents/paper.pdf")
    );
    assert!(runtime.copy(2, &row.id, false).ok);
    assert_eq!(
        *clipboard.0.lock().unwrap(),
        vec!["file:content://documents/paper.pdf"]
    );
    let destination = dir.path().join("paper.pdf");
    assert!(!runtime.store.has_file_transfer(&row.id).unwrap());
    assert!(runtime.store.file_reference(&row.id).unwrap().is_some());
    // This fixture has no provider resolver: capture retained only the URI,
    // so it cannot recover a hidden copy of the supplied compatibility bytes.
    assert!(
        !runtime
            .save_file(3, &row.id, &destination.to_string_lossy())
            .ok
    );
    assert!(!destination.exists());
}

#[test]
fn a_received_file_copy_does_not_write_the_senders_uri() {
    let clipboard = Arc::new(RecordingClipboard::default());
    let (runtime, _dir) = fixture_with(clipboard.clone());
    runtime
        .capture_binary(
            b"file bytes",
            "application/pdf",
            Some("paper.pdf"),
            Some("content://sender/paper.pdf"),
        )
        .unwrap();
    let source = runtime.store.list(1, 0).unwrap().pop().unwrap();
    let ClipboardPayload::File { bytes: offer, .. } =
        ClipboardPayload::open(&source, &runtime.keyring.item_key()).unwrap()
    else {
        panic!("expected file offer")
    };
    assert!(runtime
        .source
        .apply_version(&copypaste_core::RemoteVersion {
            representations: &[],
            forms_at: None,
            item_id: "received-paper",
            content: "",
            binary_content: Some(&offer),
            payload_metadata: source.payload_metadata.as_deref(),
            content_type: copypaste_ipc::content_type::FILE,
            created_at: copypaste_core::now_ms() + 1,
            deleted: false,
            content_hash: None,
            origin_device_id: "sender",
            app_bundle_id: None,
            app_name: None,
        })
        .unwrap());
    clipboard.0.lock().unwrap().clear();
    assert!(!runtime.copy(1, "received-paper", false).ok);
    assert!(clipboard.0.lock().unwrap().is_empty());
}

#[tokio::test(flavor = "current_thread")]
async fn blocked_read_keeps_settings_pending_without_blocking_the_reactor() {
    let (runtime, _dir) = fixture();
    let host = runtime
        .capture_admission()
        .open_host(CaptureKind::Explicit)
        .unwrap();
    let invalidated = Arc::new(tokio::sync::Notify::new());
    let cancelled = Arc::clone(&invalidated);
    let token = runtime
        .capture_admission()
        .begin(host, Arc::new(move || cancelled.notify_one()))
        .unwrap();
    let read = runtime
        .capture_admission()
        .acquire(token, CaptureScope::Read)
        .unwrap();
    let worker_runtime = Arc::clone(&runtime);
    let pause = tokio::spawn(async move {
        worker_runtime
            .request(5, Method::SetPrivateMode { enabled: true })
            .await
    });
    invalidated.notified().await;
    assert!(!pause.is_finished());
    assert!(!runtime.settings.config().private_mode);
    let heartbeat = tokio::spawn(async {
        tokio::task::yield_now().await;
        true
    });
    assert!(heartbeat.await.unwrap());
    drop(read);
    assert!(pause.await.unwrap().ok);
    assert!(runtime.settings.config().private_mode);
    assert!(runtime.capture_text_operation(token, "stale").is_err());
}

#[test]
fn known_device_data_appears_only_after_confirmation() {
    let (state, _dir) = fixture();
    let token = copypaste_p2p::PairingToken::generate();
    let pairing_id = token.pairing_id();
    state
        .p2p
        .peers()
        .upsert(copypaste_p2p::peers::Peer {
            pairing_id: pairing_id.clone(),
            device_id: None,
            name: "phone".into(),
            psk: token.psk(),
            last_addr: None,
            last_seen_ms: 1,
            profile: None,
            profile_observed_at_ms: 0,
        })
        .unwrap();
    let progress = |phase| {
        state.pairing_progress(
            1,
            copypaste_p2p::PairingStatus {
                pairing_id: Some(pairing_id.clone()),
                role: Some(copypaste_p2p::PairingRole::Initiator),
                phase,
                sas: None,
                peer: None,
                error: None,
                expires_in_ms: None,
            },
        )
    };

    let awaiting = progress(copypaste_p2p::PairingPhase::AwaitingConfirmation);
    assert!(matches!(
        awaiting.data,
        Some(ResponseData::PairingProgress(
            copypaste_ipc::PairingProgressData {
                known_device: None,
                ..
            }
        ))
    ));
    let confirmed = progress(copypaste_p2p::PairingPhase::Confirmed);
    assert!(matches!(
        confirmed.data,
        Some(ResponseData::PairingProgress(copypaste_ipc::PairingProgressData {
            known_device: Some(copypaste_ipc::PeerInfo { pairing_id: id, .. }),
            ..
        })) if id == pairing_id
    ));
}

#[test]
fn source_exclusions_report_capture_blocked_without_attribution() {
    use copypaste_ipc::{
        CapabilityGuarantee, CapabilityState, CapabilityStatus, PlatformCapability,
    };
    use std::collections::BTreeMap;

    let mut capabilities = BTreeMap::from([
        (
            PlatformCapability::ClipboardCapture,
            CapabilityStatus {
                state: CapabilityState::Available,
                backend: Some("linux-wayland-data-control".into()),
                reason: None,
                permissions: Vec::new(),
                guarantee: CapabilityGuarantee::Verified,
                mime_types: Vec::new(),
                max_bytes: None,
            },
        ),
        (
            PlatformCapability::SourceAttribution,
            CapabilityStatus {
                state: CapabilityState::Unsupported,
                backend: Some("linux-wayland-data-control".into()),
                reason: None,
                permissions: Vec::new(),
                guarantee: CapabilityGuarantee::None,
                mime_types: Vec::new(),
                max_bytes: None,
            },
        ),
    ]);
    let settings = copypaste_ipc::ConfigData {
        excluded_app_bundle_ids: vec!["org.example.Private".into()],
        ..Default::default()
    };
    apply_capture_policy_capabilities(&mut capabilities, &settings);
    let capture = &capabilities[&PlatformCapability::ClipboardCapture];
    assert_eq!(capture.state, CapabilityState::NeedsCompanion);
    assert_eq!(capture.guarantee, CapabilityGuarantee::None);
    assert_eq!(
        capture.backend.as_deref(),
        Some("linux-wayland-data-control")
    );
}
