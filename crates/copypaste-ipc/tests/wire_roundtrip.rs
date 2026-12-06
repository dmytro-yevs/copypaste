mod support;

use copypaste_ipc::{
    BackupData, CloudStatusData, CloudSyncData, ConfigApplied, ConfigData, ContentClass,
    DiagnosticCounters, DiscoveredData, DiscoveredDevice, ErrorCode, EventData, EventKind,
    ExportChunk, ExportData, ExportItem, FileDetails, HistoryDeviceFacet, HistoryFacets,
    HistorySourceAppFacet, ImageDetails, ImagePreview, ImportData, Item, ItemPage, Method,
    PairingInviteData, PairingProgressData, PairingRole, PairingState, PrivateModeData, Request,
    Response, ResponseData, StatusData, SyncResult, TransferProgress, PROTOCOL_VERSION,
};
use serde_json::{json, Value};

fn item() -> Item {
    Item {
        privacy: Default::default(),
        id: "item-1".into(),
        content: "hello".into(),
        content_type: "text/plain".into(),
        content_class: ContentClass::Text,
        semantic_kind: Some(copypaste_ipc::SemanticKind::PlainText),
        color_rgba: None,
        created_at: 1,
        pinned: false,
        tag_ids: vec!["tag-1".into()],
        file_details: Some(FileDetails {
            filename: Some("report.pdf".into()),
            mime_type: Some("application/pdf".into()),
            source_reference: Some("/Users/person/Documents/report.pdf".into()),
            source_available: true,
            size_bytes: 42,
            file_count: 1,
            files: Vec::new(),
        }),
        image_details: Some(ImageDetails {
            width: 1_920,
            height: 1_080,
            size_bytes: 4_096,
        }),
        origin_device_id: "device-1".into(),
        origin_device_name: Some("Laptop".into()),
        origin_device_class: copypaste_ipc::DeviceClass::Laptop,
        source_app_bundle_id: None,
        source_app_name: None,
        source_app_icon_id: None,
        too_large_to_sync: false,
        truncated: false,
        line_count: None,
        annotations: Some(copypaste_ipc::ItemAnnotations {
            expires_at: Some(2),
            hidden_from_integrations: true,
            provenance: Some(copypaste_ipc::ClipProvenance {
                kind: copypaste_ipc::payload::ProvenanceKind::Module,
                from_clip_id: None,
                transform_snapshot: Vec::new(),
                pipeline_name: None,
                module_id: Some("copypaste.ai-tools".into()),
                label: Some("Claude".into()),
            }),
            ..Default::default()
        }),
        formats: Vec::new(),
        rich_preview: None,
    }
}

fn export_item() -> ExportItem {
    ExportItem {
        privacy: Default::default(),
        content: "hello".into(),
        content_type: "text/plain".into(),
        created_at: 1,
        pinned: false,
    }
}

fn sync_result() -> SyncResult {
    SyncResult {
        pairing_id: "peer-1".into(),
        name: "Phone".into(),
        sent: 1,
        received: 2,
        skipped_too_large: Some(0),
        skipped_unavailable: Some(0),
        duration_ms: Some(42),
        error: None,
        error_code: None,
    }
}

fn variant_tag(data: &ResponseData) -> &'static str {
    match data {
        ResponseData::Modules { .. } => "modules",
        ResponseData::Status(_) => "status",
        ResponseData::RuntimeEvent(_) => "runtime_event",
        ResponseData::FileOperations(_) => "file_operations",
        ResponseData::DownloadedFile(_) => "downloaded_file",
        ResponseData::Export(_) => "export",
        ResponseData::ExportChunk(_) => "export_chunk",
        ResponseData::Import(_) => "import",
        ResponseData::Backup(_) => "backup",
        ResponseData::Progress(_) => "progress",
        ResponseData::Discovered(_) => "discovered",
        ResponseData::Config(_) => "config",
        ResponseData::Event(_) => "event",
        ResponseData::Page(_) => "page",
        ResponseData::HistoryFacets(_) => "history_facets",
        ResponseData::HistoryCounts(_) => "history_counts",
        ResponseData::HistoryTags(_) => "history_tags",
        ResponseData::SpoilerState { .. } => "spoiler_state",
        ResponseData::Item(_) => "item",
        ResponseData::ImagePreview(_) => "image_preview",
        ResponseData::SourceAppIcon(_) => "source_app_icon",
        ResponseData::Count(_) => "count",
        ResponseData::PairingInvite(_) => "pairing_invite",
        ResponseData::PairingProgress(_) => "pairing_progress",
        ResponseData::Peers(_) => "peers",
        ResponseData::Space(_) => "space",
        ResponseData::Sync(_) => "sync",
        ResponseData::CloudStatus(_) => "cloud_status",
        ResponseData::CloudSync(_) => "cloud_sync",
        ResponseData::PrivateMode(_) => "private_mode",
        ResponseData::Delivered(_) => "delivered",
        ResponseData::ClipAnnotations(_) => "clip_annotations",
        ResponseData::RuleTrace(_) => "rule_trace",
        ResponseData::MaybeItem(_) => "maybe_item",
        ResponseData::PasteQueue(_) => "paste_queue",
        ResponseData::QueueDelivery(_) => "queue_delivery",
        ResponseData::TransformCatalogue(_) => "transform_catalogue",
        ResponseData::TransformPreview(_) => "transform_preview",
        ResponseData::TransformSuggestions(_) => "transform_suggestions",
        ResponseData::Pipelines(_) => "pipelines",
        ResponseData::Pipeline(_) => "pipeline",
        ResponseData::TransformPreferences(_) => "transform_preferences",
        ResponseData::PipelineDefault(_) => "pipeline_default",
        ResponseData::RuleList(_) => "rule_list",
        ResponseData::Rule(_) => "rule",
        ResponseData::RuleErrors(_) => "rule_errors",
        ResponseData::RulePreview(_) => "rule_preview",
        ResponseData::RuleApplyReport(_) => "rule_apply_report",
        ResponseData::OperationProgress(_) => "operation_progress",
        ResponseData::SkipLog(_) => "skip_log",
        ResponseData::StorageFootprint(_) => "storage_footprint",
        ResponseData::UpgradeBackups(_) => "upgrade_backups",
        ResponseData::BackupSchedule(_) => "backup_schedule",
        ResponseData::ImportSources(_) => "import_sources",
        ResponseData::ImportPreview(_) => "import_preview",
        ResponseData::Empty {} => "empty",
    }
}

fn assert_tagged_round_trip(data: ResponseData) {
    let expected_tag = variant_tag(&data);
    let encoded = serde_json::to_value(&data).expect("response data serialises");
    let object = encoded
        .as_object()
        .expect("response data is a wrapper object");
    assert_eq!(object.len(), 1, "{encoded}");
    assert!(object.contains_key(expected_tag), "{encoded}");

    let decoded: ResponseData =
        serde_json::from_value(encoded.clone()).expect("response data deserialises");
    assert_eq!(variant_tag(&decoded), expected_tag);
    assert_eq!(serde_json::to_value(decoded).unwrap(), encoded);
}

#[test]
fn every_response_data_variant_has_a_distinct_round_trip() {
    let variants = vec![
        ResponseData::Modules { json: "[]".into() },
        ResponseData::FileOperations(vec![]),
        ResponseData::DownloadedFile(Some("/saved/file.bin".into())),
        ResponseData::RuntimeEvent(Box::new(copypaste_ipc::RuntimeEventData {
            file_operation: Some(copypaste_ipc::FileOperationUpdate {
                id: Some("transfer".into()),
                phase: Some(copypaste_ipc::FileOperationPhase::Running),
                written: 1,
                total: 2,
            }),
            change: None,
            progress: None,
            capture: None,
        })),
        ResponseData::HistoryTags(Default::default()),
        ResponseData::HistoryCounts(Some(copypaste_ipc::HistoryGroupCounts {
            pinned: 2,
            ranges: vec![14, 0],
        })),
        ResponseData::Status(StatusData {
            runtime_watch: false,
            capture_watch: false,
            capture_revision: 0,
            platform_capabilities: Default::default(),
            sync_status: Default::default(),
            device_name: "Laptop".into(),
            device_id: Some("device-1".into()),
            version: "2.0.0".into(),
            protocol_version: PROTOCOL_VERSION,
            listen_addr: Some("192.0.2.1:47654".into()),
            device_details: None,
            item_count: 1,
            capture_running: true,
            clipboard_available: true,
            clipboard_backend: "fake".into(),
            private_mode: false,
            private_mode_epoch: 0,
            counters: DiagnosticCounters::default(),
            settings_health: None,
        }),
        ResponseData::Export(ExportData {
            items: vec![export_item()],
            skipped_non_text: 1,
            skipped_undecryptable: 3,
            skipped_secret: 2,
        }),
        ResponseData::ExportChunk(ExportChunk {
            items: vec![export_item()],
            progress: TransferProgress {
                processed: 2,
                total: 5,
            },
        }),
        ResponseData::Import(ImportData {
            inserted: 1,
            skipped: 2,
            skipped_duplicate: 1,
            skipped_empty: 1,
            skipped_too_large: 0,
            skipped_by_rule: 0,
            skipped_unreadable: 0,
            pins_failed: 1,
        }),
        ResponseData::Backup(BackupData { size_bytes: 3 }),
        ResponseData::Progress(TransferProgress {
            processed: 1,
            total: 4,
        }),
        ResponseData::Discovered(DiscoveredData {
            devices: vec![DiscoveredDevice {
                discovery_id: "peer-1".into(),
                name: "Phone".into(),
                addr: "192.0.2.1:47654".into(),
                last_seen_ms: 1,
                paired: true,
                details: None,
            }],
        }),
        ResponseData::Config(ConfigApplied {
            config: ConfigData::default(),
            restart_required: vec!["lan_visibility".into()],
            storage_usage: Some(copypaste_ipc::StorageUsage {
                used_bytes: 4_096,
                oldest_unpinned_at: Some(1),
            }),
        }),
        ResponseData::Event(EventData {
            captured: true,
            captured_item_id: Some("captured-item".into()),
            ..EventData::change(EventKind::Items, 1)
        }),
        ResponseData::Event(EventData {
            library: Some(copypaste_ipc::LibraryKinds::RULES),
            ..EventData::change(EventKind::Library, 1)
        }),
        ResponseData::MaybeItem(None),
        ResponseData::OperationProgress(Some(copypaste_ipc::OperationProgress {
            request_id: "r".into(),
            done: 1,
            total: 2,
        })),
        ResponseData::Page(ItemPage {
            items: vec![item()],
            skipped_undecryptable: 1,
            next_cursor: Some("cursor".into()),
        }),
        ResponseData::HistoryFacets(HistoryFacets {
            tags: vec![copypaste_ipc::HistoryTag {
                id: "work".into(),
                name: "Work".into(),
            }],
            origin_devices: vec![HistoryDeviceFacet {
                id: "device-1".into(),
                label: "Laptop".into(),
                device_class: copypaste_ipc::DeviceClass::Laptop,
            }],
            source_apps: vec![HistorySourceAppFacet {
                id: "com.example.app".into(),
                label: "Example".into(),
                icon_id: Some("item-1".into()),
            }],
        }),
        ResponseData::Item(item()),
        ResponseData::SpoilerState {
            revision: 7,
            revealed_ids: vec!["item-1".into()],
            locked: false,
            app_locked: false,
        },
        ResponseData::ImagePreview(ImagePreview {
            png_base64: "iVBORw0KGgo=".into(),
            width: 1,
            height: 1,
        }),
        ResponseData::SourceAppIcon(ImagePreview {
            png_base64: "iVBORw0KGgo=".into(),
            width: 32,
            height: 32,
        }),
        ResponseData::Count(1),
        ResponseData::PairingInvite(PairingInviteData {
            code: "ABCD-EFGH".into(),
            pairing_id: "peer-1".into(),
            listen_addr: Some("192.0.2.1:47654".into()),
            expires_in_secs: 120,
        }),
        ResponseData::PairingProgress(PairingProgressData {
            pairing_id: Some("peer-1".into()),
            role: Some(PairingRole::Initiator),
            state: PairingState::AwaitingConfirmation,
            expires_in_ms: Some(60_000),
            sas: Some("123456".into()),
            peer_device_id: Some("device-1".into()),
            peer_name: Some("Phone".into()),
            peer_addr: Some("192.0.2.1:47654".into()),
            replaces_pairing: true,
            known_device: None,
            error_code: None,
        }),
        ResponseData::Peers(vec![support::populated_peer()]),
        ResponseData::Space(copypaste_ipc::SpaceData {
            member: true,
            key_epoch: Some(2),
            passphrase_recovery: false,
            waiting_pairing_ids: vec!["group-ABC".into()],
        }),
        ResponseData::Sync(vec![sync_result()]),
        ResponseData::CloudStatus(CloudStatusData {
            configured: true,
            signed_in: true,
            key_ready: true,
            email: Some("user@example.com".into()),
            last_sync_ms: Some(1),
            last_error: None,
            poll_interval_secs: 30,
            unreadable_uploads: 2,
        }),
        ResponseData::CloudSync(CloudSyncData {
            uploaded: 1,
            tombstoned: 2,
            downloaded: 3,
            applied: 4,
            skipped_undecryptable: 6,
            skipped_forged: 7,
            skipped_future: 8,
            skipped_too_large: 9,
        }),
        ResponseData::PrivateMode(PrivateModeData {
            private_mode: true,
            private_mode_epoch: 7,
        }),
        ResponseData::StorageFootprint(Default::default()),
        ResponseData::UpgradeBackups(vec![]),
        ResponseData::BackupSchedule(copypaste_ipc::BackupScheduleState::default()),
        ResponseData::ImportSources(vec![]),
        ResponseData::ImportPreview(copypaste_ipc::import_sources::ImportPreview {
            source: copypaste_ipc::import_sources::ImportSource::Maccy,
            count: 2,
            oldest_ms: Some(1),
            newest_ms: None,
        }),
        ResponseData::Empty {},
    ];

    assert_eq!(variants.len(), 39);
    for variant in variants {
        assert_tagged_round_trip(variant);
    }
}

#[test]
fn status_without_a_device_id_remains_compatible_with_older_backends() {
    let status: StatusData = serde_json::from_value(json!({
        "device_name": "Laptop",
        "version": "2.0.0",
        "protocol_version": PROTOCOL_VERSION,
        "item_count": 1,
        "capture_running": true,
        "clipboard_backend": "fake",
        "private_mode": false,
        "private_mode_epoch": 0
    }))
    .expect("older status payload deserialises");

    assert_eq!(status.device_id, None);
    assert!(!status.clipboard_available);
    assert!(!status.runtime_watch);
}

#[test]
fn an_item_without_annotations_still_decodes_and_omits_them() {
    let mut value = serde_json::to_value(item()).unwrap();
    value.as_object_mut().unwrap().remove("annotations");
    let decoded: Item = serde_json::from_value(value).expect("an annotation-free item decodes");
    assert_eq!(decoded.annotations, None);
    let encoded = serde_json::to_value(Item {
        annotations: None,
        ..item()
    })
    .unwrap();
    assert!(encoded.get("annotations").is_none());
}

#[test]
fn retired_pairing_response_shape_is_not_part_of_the_wire_contract() {
    let retired = json!({
        "pairing": {
            "code": "ABCD-EFGH",
            "pairing_id": "peer-1",
            "listen_addr": "192.0.2.1:47654"
        }
    });
    assert!(serde_json::from_value::<ResponseData>(retired).is_err());
}

#[test]
fn collection_variants_round_trip_when_empty() {
    for variant in [
        ResponseData::Export(ExportData {
            items: Vec::new(),
            skipped_non_text: 0,
            skipped_undecryptable: 0,
            skipped_secret: 0,
        }),
        ResponseData::Discovered(DiscoveredData {
            devices: Vec::new(),
        }),
        ResponseData::Config(ConfigApplied {
            config: ConfigData::default(),
            restart_required: Vec::new(),
            storage_usage: None,
        }),
        ResponseData::Page(ItemPage {
            items: Vec::new(),
            skipped_undecryptable: 0,
            next_cursor: None,
        }),
        ResponseData::Peers(Vec::new()),
        ResponseData::Sync(Vec::new()),
        ResponseData::SpoilerState {
            revision: 8,
            revealed_ids: Vec::new(),
            locked: true,
            app_locked: true,
        },
    ] {
        assert_tagged_round_trip(variant);
    }
}

#[test]
fn empty_sync_and_peer_lists_decode_as_their_own_variants() {
    let sync: ResponseData = serde_json::from_value(json!({"sync": []})).unwrap();
    let peers: ResponseData = serde_json::from_value(json!({"peers": []})).unwrap();
    assert!(matches!(sync, ResponseData::Sync(results) if results.is_empty()));
    assert!(matches!(peers, ResponseData::Peers(results) if results.is_empty()));
}

#[test]
fn unknown_error_code_does_not_invalidate_the_response() {
    let wire = json!({
        "id": 7,
        "ok": false,
        "error": "a newer daemon refused the request",
        "error_code": "future_daemon_state"
    });
    let response: Response = serde_json::from_value(wire.clone()).unwrap();
    assert_eq!(response.error_code, None);
    assert_eq!(
        response.raw_error_code.as_deref(),
        Some("future_daemon_state")
    );
    assert_eq!(serde_json::to_value(response).unwrap(), wire);
}

#[test]
fn known_error_code_still_maps_to_the_stable_enum() {
    let response: Response = serde_json::from_value(json!({
        "id": 7,
        "ok": false,
        "error": "no such item",
        "error_code": "not_found"
    }))
    .unwrap();
    assert_eq!(response.error_code, Some(ErrorCode::NotFound));
    assert_eq!(response.raw_error_code, None);
}

#[test]
fn unsupported_content_is_a_non_retryable_wire_error() {
    let response = Response::err(
        8,
        ErrorCode::UnsupportedContent,
        "that representation is unavailable",
    );
    let wire = serde_json::to_value(&response).unwrap();
    assert_eq!(wire["error_code"], "unsupported_content");

    let decoded: Response = serde_json::from_value(wire).unwrap();
    assert_eq!(decoded.error_code, Some(ErrorCode::UnsupportedContent));
    assert!(!decoded.error_code.unwrap().retryable());
}

#[test]
fn sync_error_code_is_additive_and_omitted_when_absent() {
    let old_wire = json!({
        "pairing_id": "peer-1",
        "name": "Phone",
        "sent": 0,
        "received": 0,
        "error": "the peer stopped responding"
    });
    let old: SyncResult = serde_json::from_value(old_wire.clone()).unwrap();
    assert_eq!(old.error_code, None);
    assert_eq!(old.skipped_too_large, None);
    assert_eq!(old.skipped_unavailable, None);
    assert_eq!(serde_json::to_value(old).unwrap(), old_wire);

    let current = SyncResult {
        error_code: Some(ErrorCode::PeerUnreachable),
        ..sync_result()
    };
    assert_eq!(
        serde_json::to_value(current).unwrap()["error_code"],
        "peer_unreachable"
    );
}

#[test]
fn pending_sync_count_distinguishes_partial_progress_from_a_failed_session() {
    let current = SyncResult {
        skipped_unavailable: Some(5),
        ..sync_result()
    };
    let wire = serde_json::to_value(current).unwrap();
    assert_eq!(wire["skipped_unavailable"], 5);
    assert!(wire["error"].is_null());
    for invalid in [json!(-1), json!(1.5), json!(null), json!("5")] {
        let mut invalid_wire = wire.clone();
        invalid_wire["skipped_unavailable"] = invalid;
        assert!(serde_json::from_value::<SyncResult>(invalid_wire).is_err());
    }
}

#[test]
fn sync_size_refusal_count_is_additive_and_strict_when_present() {
    let current = SyncResult {
        skipped_too_large: Some(3),
        ..sync_result()
    };
    assert_eq!(
        serde_json::to_value(current).unwrap()["skipped_too_large"],
        3
    );

    for value in [
        json!(null),
        json!(-1),
        json!(1.5),
        json!("3"),
        json!(4_294_967_296u64),
    ] {
        let invalid = json!({
            "pairing_id": "peer-1",
            "name": "Phone",
            "sent": 0,
            "received": 0,
            "error": null,
            "skipped_too_large": value,
        });
        assert!(serde_json::from_value::<SyncResult>(invalid).is_err());
    }
}

#[test]
fn export_request_fields_default_to_safe_values() {
    let request: Request = serde_json::from_value(json!({
        "id": 1,
        "protocol_version": PROTOCOL_VERSION,
        "method": "export",
        "params": {}
    }))
    .unwrap();
    assert_eq!(request.protocol_version, PROTOCOL_VERSION);
    assert!(matches!(request.method, Method::Export { limit: 0 }));
}

#[test]
fn streamed_frames_carry_their_progress_and_only_streamed_methods_stream() {
    let frame: Response = serde_json::from_value(json!({"id":7,"ok":true,"data":{
        "export_chunk":{"items":[],"progress":{"processed":3,"total":9}}}}))
    .unwrap();
    let Some(ResponseData::ExportChunk(chunk)) = frame.data else {
        panic!("an export chunk decoded as the wrong payload")
    };
    assert_eq!(
        chunk.progress,
        TransferProgress {
            processed: 3,
            total: 9
        }
    );
    assert!(Method::ExportStream.streams_progress());
    assert!(Method::BackupStream {
        dest_path: "b".into()
    }
    .streams_progress());
    assert!(!Method::Export { limit: 0 }.streams_progress());
    assert!(!Method::Backup {
        dest_path: "b".into()
    }
    .streams_progress());
    use copypaste_ipc::import_sources::{ImportSource, ImportSourceOp};
    assert!(Method::ImportSources {
        op: ImportSourceOp::Run {
            source: ImportSource::Ditto,
            path: None
        }
    }
    .streams_progress());
    assert!(!Method::ImportSources {
        op: ImportSourceOp::Detect
    }
    .streams_progress());
}

#[test]
fn device_name_request_is_typed_and_round_trips() {
    let request = Request {
        id: 9,
        protocol_version: PROTOCOL_VERSION,
        method: Method::SetDeviceName {
            name: "Kitchen Mac".into(),
        },
    };
    let wire = serde_json::to_value(&request).unwrap();
    assert_eq!(wire["method"], "set_device_name");
    assert_eq!(wire["params"]["name"], "Kitchen Mac");

    let decoded: Request = serde_json::from_value(wire).unwrap();
    assert!(matches!(
        decoded.method,
        Method::SetDeviceName { name } if name == "Kitchen Mac"
    ));
}

#[test]
fn export_item_uses_its_textual_fields_only() {
    let wire: Value = json!({
        "content": "hello",
        "content_type": "text/plain",
        "created_at": 1,
        "pinned": false
    });
    let item: ExportItem = serde_json::from_value(wire).unwrap();
    assert_eq!(item.content, "hello");
}

#[test]
fn an_item_with_no_truncated_flag_reads_as_a_whole_body() {
    let wire: Value = json!({
        "id": "item-1",
        "content": "hello",
        "content_type": "text/plain",
        "created_at": 1,
        "pinned": false
    });
    let item: Item = serde_json::from_value(wire).unwrap();
    assert!(!item.truncated);
    assert!(item.image_details.is_none());
    assert_eq!(
        item.origin_device_class,
        copypaste_ipc::DeviceClass::Unknown
    );
}

#[test]
fn a_bounded_list_body_says_so_on_the_wire() {
    let mut content = "x".repeat(copypaste_ipc::limits::LIST_PREVIEW_BYTES * 2);
    assert!(copypaste_ipc::limits::bound_preview(&mut content));

    let mut cut = item();
    cut.content = content;
    cut.truncated = true;
    let wire = serde_json::to_value(&cut).unwrap();
    assert_eq!(wire["truncated"], json!(true));
    assert_eq!(
        wire["content"].as_str().unwrap().len(),
        copypaste_ipc::limits::LIST_PREVIEW_BYTES
    );

    let back: Item = serde_json::from_value(wire).unwrap();
    assert!(back.truncated);
}

#[test]
fn a_line_count_round_trips_and_is_absent_when_unknown() {
    let mut counted = item();
    counted.line_count = Some(5_000);
    let wire = serde_json::to_value(&counted).unwrap();
    assert_eq!(wire["line_count"], json!(5_000));
    let back: Item = serde_json::from_value(wire).unwrap();
    assert_eq!(back.line_count, Some(5_000));

    let wire = serde_json::to_value(item()).unwrap();
    assert!(wire.get("line_count").is_none());
    let back: Item = serde_json::from_value(wire).unwrap();
    assert_eq!(back.line_count, None);
}
