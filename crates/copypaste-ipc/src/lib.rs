//! The typed daemon wire contract and local transport.

#![cfg_attr(not(windows), forbid(unsafe_code))]
#![cfg_attr(windows, deny(unsafe_code))]

pub mod backup;
mod clipboard_privacy;
pub mod clips;
pub mod config;
pub use clipboard_privacy::ClipboardPrivacy;
pub mod content_type;
pub mod device_sync;
pub use content_type::ContentClass;
pub mod semantic_kind;
pub mod sync_issue;
pub mod sync_status;
pub use semantic_kind::SemanticKind;
pub use sync_status::{PeerSyncStatus, RelayState, SyncPhase, SyncStatus};
pub mod error;
mod file_operations;
pub mod health;
pub mod import_sources;
pub mod limits;
mod organization;
pub mod paste_queue;
pub mod paths;
pub mod payload;
mod policy;
pub use policy::{ClientApproval, MethodPolicy};
pub mod redact;
mod response;
pub mod rules;
pub mod space;
pub use space::SpaceData;
pub mod storage;
pub mod transforms;
pub use file_operations::{
    FileOperation, FileOperationKind, FileOperationPhase, FileOperationUpdate,
};
pub use organization::*;
pub mod transport;

pub use paths::{data_dir, database_path, socket_path};

pub use backup::{
    AppLockAction, BackupInterval, BackupSchedule, BackupScheduleChange, BackupScheduleState,
};

pub use config::{
    AppLock, ConfigData, ConfigError, ConfigPatch, FileStorageMode, Liveness, LogVerbosity,
    SecretUnlock, DEFAULT_STORAGE_QUOTA_BYTES, LEGACY_DEFAULT_HISTORY_LIMIT, MAX_DECODED_IMAGE_MB,
    MAX_FILE_SIZE_BYTES, MAX_IMAGE_SIZE_BYTES, MAX_TEXT_SIZE_BYTES, MIN_DECODED_IMAGE_MB,
    MIN_FILE_SIZE_BYTES, MIN_IMAGE_SIZE_BYTES, MIN_STORAGE_QUOTA_BYTES, MIN_TEXT_SIZE_BYTES,
    NO_HISTORY_LIMIT, POLL_INTERVAL_MAX_MS, POLL_INTERVAL_MIN_MS,
};
pub use copypaste_module_sdk::{
    EndpointConnected, EndpointFrame, ModuleOperation, MAX_DELIVERY_BYTES, MAX_ENDPOINT_FRAME_BYTES,
};
pub use error::ErrorCode;
pub use health::SettingsHealth;
pub use limits::{
    clamp_page, DEFAULT_LIST_PAGE, DEFAULT_SEARCH_PAGE, MAX_CLOUD_METADATA_BYTES,
    MAX_CONTENT_BYTES, MAX_FRAME_BYTES, MAX_P2P_METADATA_BYTES, MAX_PAGE, MAX_PAGE_CONTENT_BYTES,
    MAX_REPRESENTATIONS, MAX_REPRESENTATION_BYTES, MAX_SOURCE_APP_ICON_BYTES,
    MAX_SYNC_METADATA_BYTES, SOURCE_APP_ICON_EDGE,
};
pub use payload::{
    BackupData, CapabilityGuarantee, CapabilityState, CapabilityStatus, ClipProvenance,
    CloudStatusData, CloudSyncData, DeviceClass, DeviceDetails, DeviceEndpointObservation,
    DeviceLatencyObservation, DeviceObservationProvenance, DeviceObservationTrust, DevicePlatform,
    DevicePresence, DevicePresenceObservation, DeviceProfileObservation, DiagnosticCounters,
    DiscoveredData, DiscoveredDevice, ExportChunk, ExportData, ExportItem,
    ExternalNetworkObservation, FileDetails, FileMember, HistoryCountRange, HistoryDeviceFacet,
    HistoryFacets, HistoryGroupCounts, HistoryQuery, HistorySort, HistorySourceAppFacet,
    ImageDetails, ImagePreview, ImagePreviewBounds, ImportData, Item, ItemAnnotations, ItemPage,
    PairingInviteData, PairingProgressData, PairingRole, PairingState, PeerAdmission, PeerInfo,
    PlatformCapability, PrivateModeData, StatusData, SyncResult, TransferProgress,
    MAX_HISTORY_COUNT_RANGES,
};
pub use response::{
    ConfigApplied, EventData, EventKind, EventKindFilter, FileProgress, LibraryKinds,
    OperationProgress, Response, ResponseData, RuntimeEventData, StorageUsage, MAX_EVENT_FILTERS,
};

use serde::{Deserialize, Serialize};

/// Bumped on any breaking change to the request or response shape.
pub const PROTOCOL_VERSION: u32 = 7;

/// The one stdout line an `--app-parent` daemon writes once it is listening.
pub const APP_PARENT_READY_LINE: &str = "copypaste-daemon-listening";

/// The byte an app parent writes to its daemon's stdin before exiting so the
/// daemon keeps running without it. EOF without it still stops the daemon.
pub const APP_PARENT_RELEASE_BYTE: u8 = b'r';

/// One-shot daemon mode: `--erase-device-secret <DIR>` removes the device
/// secret of a history the app has already deleted from `<DIR>`.
pub const ERASE_DEVICE_SECRET_ARGUMENT: &str = "--erase-device-secret";

/// One request. `id` is echoed back so a client can match replies.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Request {
    pub id: u64,
    pub protocol_version: u32,
    #[serde(flatten)]
    pub method: Method,
}

/// Every operation the daemon supports.
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(tag = "method", content = "params", rename_all = "snake_case")]
pub enum Method {
    /// Optional module management and command execution.
    Modules {
        operation: ModuleOperation,
    },
    /// Liveness plus daemon state.
    Status,
    FileOperations {
        clear: bool,
        #[serde(default)]
        before: Option<String>,
        #[serde(default)]
        id: Option<String>,
    },
    StartFileDownload {
        id: String,
        dest_path: String,
        token: String,
    },
    DownloadedFile {
        id: String,
    },
    ImportFileReference {
        reference: String,
        filename: String,
        mime_type: String,
        #[serde(default)]
        size_hint: Option<u64>,
    },
    /// Persist this device's peer-visible display name.
    SetDeviceName {
        name: String,
    },
    /// Most recent items, newest first. Pinned items sort ahead of unpinned.
    ///
    /// Paged by cursor, never by offset. A clipboard manager inserts above the
    /// window every time the user copies anything, so an offset taken for page
    /// 1 no longer names the same boundary by the time page 2 is asked for: the
    /// second page repeats a row or skips one, and a row the user never saw is
    /// indistinguishable from one that was never captured
    /// (`CopyPaste-8ebg.57`, the privacy contract).
    ///
    /// `cursor` is [`ItemPage::next_cursor`] from the previous page, and
    /// `None`/absent asks for the first. It is opaque — a position in the list
    /// order, not an id — and a client must pass it back unread. One this
    /// daemon did not write is refused with [`ErrorCode::InvalidRequest`]
    /// rather than being treated as "start from the top", which would make a
    /// load-more silently repeat the whole history.
    List {
        limit: u32,
        #[serde(default)]
        cursor: Option<String>,
    },
    /// Full-text search across stored history.
    ///
    /// **Not paged, and deliberately so.** It runs against the whole database
    /// and returns the best `limit` matches, so a hit at row 800 is found
    /// without reading 800 rows first (AT-73 / `CopyPaste-crh3.106`). Cursors
    /// need a total order to seek on and FTS5 `rank` is not one — it is a
    /// score that every write can change — so a cursor over it would promise a
    /// stability nothing upholds. [`ItemPage::next_cursor`] is therefore always
    /// `None` here.
    Search {
        query: String,
        limit: u32,
    },
    /// Query the complete retained history with server-side filters and an
    /// opaque cursor tied to those exact filters.
    HistoryQuery {
        query: HistoryQuery,
        limit: u32,
        #[serde(default)]
        cursor: Option<String>,
    },
    /// Filter labels available across the complete retained history.
    HistoryFacets,
    /// Exact sizes of the groups a History list shows for `query`: its pinned
    /// clips, and its unpinned clips in each of `ranges`.
    ///
    /// Answered from indexes without reading a payload. A query whose filter
    /// no index can answer (text search, content class, semantic kind) gets
    /// `None` rather than an estimate. `query.sort` does not affect a count.
    HistoryCounts {
        query: HistoryQuery,
        ranges: Vec<HistoryCountRange>,
    },
    HistoryTags {
        clip_ids: Vec<String>,
    },
    MutateHistoryTags {
        mutation: HistoryTagMutation,
    },
    /// Put an item's content back on the system clipboard.
    Copy {
        id: String,
    },
    /// Put an item's textual representation on the system clipboard.
    ///
    /// This is intentionally distinct from [`Method::Copy`]. `Copy` preserves
    /// the item's native representation as capture grows beyond text, whereas
    /// this verb is the explicit Quick Paste ⌥Enter request for plain text.
    /// It writes the authenticated string for `text` and `text/*` rows exactly;
    /// image, file, and unknown rows are refused rather than writing a display
    /// label such as `[image]`.
    CopyPlainText {
        id: String,
    },
    /// Copy selected or OCR-derived text and promote its originating history row.
    CopyText {
        id: String,
        text: String,
    },
    /// One item by id, with its content, and **no side effects**.
    ///
    /// The read-only twin of [`Method::Copy`]. It lets a detail pane read the
    /// item without publishing it to the system pasteboard.
    Get {
        id: String,
    },
    /// A decoded, bounded PNG thumbnail for an image item.
    ///
    /// Kept separate from `List` so a long history never decrypts or transfers
    /// image bytes until a row actually becomes visible.
    ImagePreview {
        id: String,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_edge: Option<u32>,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        bounds: Option<ImagePreviewBounds>,
    },
    /// Return one shared source-application icon by asset id.
    SourceAppIcon {
        /// Identity of a shared application-icon asset.
        id: String,
    },
    /// Save the authenticated bytes of one image or file clip to a destination.
    /// The destination must not already exist; for a file clip, an existing
    /// folder or Android tree URI saves the file inside it under its name.
    SaveFile {
        id: String,
        dest_path: String,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        download_token: Option<String>,
    },
    CancelFileDownload {
        id: String,
    },
    /// Add an item directly, bypassing clipboard capture. Used by tests, by
    /// `copypaste add`, and by the fake clipboard source.
    Add {
        content: String,
    },
    /// Import one selected regular file into encrypted History.
    ImportFile {
        path: String,
        filename: String,
        mime_type: String,
        source_reference: Option<String>,
    },
    Delete {
        id: String,
    },
    /// Tombstone every live, unpinned item stored at or before `through`.
    ///
    /// `through` is a [`Method::HistoryCeiling`] value, and `None` means "no
    /// bound". A client that defers this behind an undo window takes the
    /// ceiling when the user asks and passes it here, so a clip captured
    /// during the window is not destroyed by an action that predates it.
    DeleteAll {
        through: Option<i64>,
    },
    /// An opaque marker for "everything stored up to now", for a client that
    /// has to name that set later. Insert order, so it does not move when a
    /// clock does.
    HistoryCeiling,
    Pin {
        id: String,
        pinned: bool,
    },
    /// Read temporary spoiler visibility shared by local windows.
    GetSpoilerState,
    /// Reveal/conceal one clip, or conceal all when id is absent.
    SetSpoilerRevealed {
        id: Option<String>,
        revealed: bool,
    },
    /// The device owner just verified: open secret clips as the configured
    /// [`SecretUnlock`] allows.
    UnlockSecrets,
    /// Close the secret unlock and conceal every clip, for example when the
    /// device locks or sleeps. The app lock closes with it.
    LockSecrets,
    /// Report the app lock: the owner verified, the app was used, or lock
    /// now. Answers [`ResponseData::SpoilerState`].
    AppLock {
        action: AppLockAction,
    },
    /// Persist an explicit, synchronized secrecy choice for a live clip.
    SetSecret {
        id: String,
        secret: bool,
    },
    /// Rewrite the order of the pinned section.
    ///
    /// `ids` is the **complete** pinned ordering, first to last — not a
    /// move-one-item instruction. A partial move ("put b after d") is ambiguous
    /// the moment a peer pins something between the two, because the two
    /// devices no longer agree on what is in between; a full ordering is the
    /// only shape that survives a concurrent pin, and it is what the drag
    /// gesture produces anyway.
    ///
    /// Ids that are not pinned, or no longer exist, are ignored rather than
    /// refused: the list a client is holding was read a moment ago, and a peer
    /// may have deleted one since. Pinned items the list does not name keep
    /// their relative order and sort after the ones it does.
    ///
    /// Pin state and ordering also publish encrypted organization versions to
    /// P2P and cloud without changing the clip's capture timestamp.
    ReorderPinned {
        ids: Vec<String>,
    },

    // ---- peer-to-peer sync -------------------------------------------------
    /// Create one in-memory invitation. Nothing is persisted until both peers
    /// explicitly confirm the handshake-bound SAS.
    PairCreateInvite,
    /// Start the initiating half of a pairing ceremony.
    PairJoin {
        code: String,
        addr: String,
    },
    /// Request a Nearby ceremony; both devices must compare and confirm SAS.
    PairNearby {
        addr: String,
    },
    /// Current ceremony state, including SAS or confirmed known-device data.
    PairProgress,
    /// Record the local SAS decision. Persistence still waits for the peer's
    /// matching decision.
    PairConfirm {
        accept: bool,
    },
    /// Idempotently cancel the current ceremony or invitation.
    PairCancel,
    /// Forget a peer. Its half of the pairing keeps working until it also
    /// unpairs — this is a local decision, not a negotiated one.
    Unpair {
        pairing_id: String,
    },
    /// Cut a device off for good: drop its key **and** bar the pairing id.
    ///
    /// Distinct from [`Method::Unpair`] in exactly one respect, and it is the
    /// one that matters after a device is lost. The code that made a pairing is
    /// the long-term Noise pre-shared key, so it keeps working: after `Unpair`,
    /// re-entering a code someone kept restores the pairing. `Revoke` records
    /// the pairing id as refused — permanently, across restarts and across a
    /// stale copy of the peer file — so nothing can enrol it again
    /// (`CopyPaste-gbo`, `PeerStore::revoke`).
    ///
    /// Irreversible from this side and not negotiated: the other device is told
    /// nothing and keeps its own half. Pairing the two devices again means a
    /// new code, by hand, on both.
    ///
    /// Answers `Empty` whether or not a peer was there to remove. Revoking an
    /// id this device has not seen is meaningful — it refuses one that has not
    /// dialled in yet — so a `not_found` would deny work that was done.
    Revoke {
        pairing_id: String,
        /// Device ids among those that would leave with it (a peer's
        /// `removes_with`) that this device confirms itself, so they stay.
        #[serde(default, skip_serializing_if = "Vec::is_empty")]
        keep: Vec<String>,
    },
    /// Known peers and when each was last reachable.
    Peers,
    /// Sync now with one peer, or with every known peer when `pairing_id` is
    /// absent. Returns per-peer counts.
    SyncNow {
        pairing_id: Option<String>,
    },
    /// Send these clips to these paired devices now, even while automatic
    /// sync is paused. Returns per-device counts.
    SendClips {
        pairing_ids: Vec<String>,
        item_ids: Vec<String>,
    },

    /// LAN devices discovery has heard from, paired or not.
    Discovered,
    /// Re-advertise and re-browse, then answer as [`Method::Discovered`] does.
    Rescan,
    /// This device's space: membership, cloud key epoch and recovery state.
    Space,
    /// Leave the space. Other members remove this device when they learn it;
    /// joining another space then needs a new confirmed pairing.
    SpaceLeave,

    // ---- transfer and database administration -------------------------------
    /// Read history out of the daemon. `limit` of 0 means everything.
    ///
    Export {
        #[serde(default)]
        limit: u32,
    },
    /// The whole text history as [`ResponseData::ExportChunk`] frames of
    /// bounded size, then one [`ResponseData::Export`] summary whose `items`
    /// is empty. An error frame ends the stream early.
    ExportStream,
    /// Put items back through the normal ingest path.
    Import {
        items: Vec<ExportItem>,
    },
    /// Copy the encrypted database to `dest_path`, which must not exist.
    Backup {
        dest_path: String,
    },
    /// [`Method::Backup`], preceded by throttled [`ResponseData::Progress`]
    /// frames.
    BackupStream {
        dest_path: String,
    },
    /// Replace history with the contents of the backup at `src_path`.
    ///
    /// `confirm` must be true. The backup is opened and checked with this
    /// device's real key before anything is replaced — see the daemon's
    /// `server::dbadmin` for what "validate then swap" means here.
    Restore {
        src_path: String,
        confirm: bool,
    },
    /// Write a backup any device opens with `passphrase` to `dest_path`,
    /// which must not exist, after throttled [`ResponseData::Progress`]
    /// frames. Answers [`ResponseData::Backup`].
    PortableBackupStream {
        dest_path: String,
        passphrase: String,
    },
    /// Merge the portable backup at `src_path` into this history after
    /// [`ResponseData::Progress`] frames. Answers [`ResponseData::Count`],
    /// the records added; nothing on this device is removed.
    PortableRestoreStream {
        src_path: String,
        passphrase: String,
    },
    /// Read the scheduled portable backups, or replace them with `change`.
    /// Answers [`ResponseData::BackupSchedule`].
    BackupSchedule {
        #[serde(default, skip_serializing_if = "Option::is_none")]
        change: Option<BackupScheduleChange>,
    },

    // ---- cloud sync --------------------------------------------------------
    /// Sign into the sync account and unlock the sync key.
    ///
    /// Three secrets in one call because they are one gesture: the account
    /// credentials authenticate to the backend, and the passphrase derives the
    /// key the backend must never be able to derive. All three cross a `0600`
    /// socket and none is logged or echoed back.
    CloudSignIn {
        email: String,
        password: String,
        passphrase: String,
    },
    /// Create an account, then unlock the sync key the same way as sign-in.
    CloudSignUp {
        email: String,
        password: String,
        passphrase: String,
    },
    /// Forget the account, the tokens and the sync key on this device.
    ///
    /// Persistent, and it keeps the deployment's URL and anon key — those are
    /// configuration, not credentials (manifest 04, `CopyPaste-crh3.100`).
    CloudSignOut,
    /// Set a new sync passphrase. Used after removing a device, so passphrase
    /// recovery of the current key no longer works with the old one.
    CloudChangePassphrase {
        passphrase: String,
    },
    /// End the account session on every other device.
    CloudSignOutOthers,
    /// Whether cloud sync is configured, signed in, and when it last ran.
    CloudStatus,
    /// Run one push-then-pull round now instead of waiting for the poll.
    CloudSyncNow,

    // ---- settings ----------------------------------------------------------
    /// The daemon's effective settings.
    GetConfig,
    /// Change some settings. Rejected whole if any value is out of range, and a
    /// rejection leaves the daemon on the configuration it already had.
    SetConfig {
        patch: ConfigPatch,
    },
    /// Set the persisted capture gate without requiring a client to merge the
    /// whole settings object.
    SetPrivateMode {
        enabled: bool,
    },
    /// Read the persisted capture gate.
    GetPrivateMode,

    /// Turn this connection into a change stream.
    ///
    /// The daemon answers once with [`ResponseData::Empty`] to acknowledge, then
    /// writes an [`ResponseData::Event`] frame — same `id`, same envelope, no
    /// second framing to implement — every time history or the peer list
    /// changes, until the client hangs up.
    ///
    /// Events carry no clipboard content, only what changed and how many items
    /// there now are: a subscriber re-reads through the ordinary methods, which
    /// keeps one set of rules about what a client may see.
    ///
    /// A subscriber is exempt from the daemon's idle read deadline — being
    /// silent is the point — and is counted against a separate, smaller cap so
    /// that watchers cannot consume every connection slot.
    Watch,

    /// Opt in to typed runtime events, including transfer progress.
    WatchRuntime,

    /// Like [`Method::WatchRuntime`], but only the listed kinds are delivered.
    WatchEvents {
        kinds: Vec<EventKindFilter>,
    },

    // ---- feature groups (protocol v7) ---------------------------------------
    Clips {
        op: clips::ClipOp,
    },
    PasteQueue {
        op: paste_queue::PasteQueueOp,
    },
    Transforms {
        op: transforms::TransformOp,
    },
    Rules {
        op: rules::RuleOp,
    },
    Storage {
        op: storage::StorageOp,
    },
    ImportSources {
        op: import_sources::ImportSourceOp,
    },

    /// Stop the daemon.
    ///
    /// Acknowledged first and acted on second, so a client learns the request
    /// was accepted rather than inferring it from a closed socket.
    ///
    /// **It confers no authority.** The socket is `0600`, so anyone who can
    /// send this could already read every item, add one, or delete the lot —
    /// and could signal the process besides. What it adds is doing it
    /// *portably and politely*: the daemon unwinds through the same path
    /// SIGTERM takes, finishing the capture it is in and removing its socket,
    /// rather than being aborted and leaving a stale file behind.
    ///
    /// It exists because an app cannot stop a daemon it did not start. Without
    /// it, ADR-0004's protocol-mismatch state can explain that the service is
    /// the wrong version and then offer the user nothing: the app can start a
    /// daemon, and it can restart one it launched itself, but the one already
    /// running is somebody else's process.
    ///
    /// Answerable before readiness, deliberately — a daemon whose database will
    /// not open is exactly the one a user needs to be able to stop.
    Shutdown,
}

impl Method {
    /// Whether this verb needs the long client budget rather than the ordinary
    /// one (`CopyPaste-8ebg.4`).
    #[must_use]
    pub fn is_long_running(&self) -> bool {
        self.policy().long_running
    }

    /// Whether the reply is a sequence of interim frames ending in one final
    /// reply or error, all carrying the request id.
    #[must_use]
    pub fn streams_progress(&self) -> bool {
        self.policy().streams_progress
    }

    /// Served by the daemon only to the CopyPaste app (never to the CLI).
    #[must_use]
    pub fn privileged(&self) -> bool {
        self.policy().privileged
    }

    /// Whether the daemon must settle if the caller is the app.
    #[must_use]
    pub fn needs_caller_identity(&self) -> bool {
        self.policy().needs_caller_identity
    }

    /// The operation of a feature-group method, for delegated gate answers.
    #[must_use]
    pub fn feature_op(&self) -> Option<&dyn OpGates> {
        match self {
            Self::Clips { op } => Some(op),
            Self::PasteQueue { op } => Some(op),
            Self::Transforms { op } => Some(op),
            Self::Rules { op } => Some(op),
            Self::Storage { op } => Some(op),
            Self::ImportSources { op } => Some(op),
            _ => None,
        }
    }
}

/// Gate answers each feature-group operation enum gives about itself, so the
/// daemon delegates instead of enumerating every operation.
pub trait OpGates {
    /// Needs an open database.
    fn requires_ready(&self) -> bool;
    /// Runs in the small admission pool kept for user-facing actions.
    fn interactive(&self) -> bool;
    /// Admission units in MiB; interactive work stays within its pool.
    fn blocking_weight(&self) -> u32;
    /// Needs the long client budget.
    fn is_long_running(&self) -> bool;
    /// Served by the daemon only to the CopyPaste app.
    fn privileged(&self) -> bool;
    /// Replies with interim frames before its final reply.
    fn streams_progress(&self) -> bool {
        false
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_status_without_optional_fields_decodes_with_defaults() {
        let minimal = r#"{"version":"2.0.0-alpha.1","protocol_version":1,"item_count":3,
                        "capture_running":true,"clipboard_backend":"fake",
                        "private_mode_epoch":0}"#;
        let status: StatusData = serde_json::from_str(minimal).unwrap();
        assert!(status.device_name.is_empty());
        assert!(status.listen_addr.is_none());
        assert!(!status.clipboard_available);
        assert_eq!(status.capture_revision, 0);
        assert!(!status.capture_watch);
        assert!(!status.private_mode);
        assert_eq!(status.private_mode_epoch, 0);
        assert_eq!(status.counters, DiagnosticCounters::default());
        assert!(status.platform_capabilities.is_empty());
        assert!(status.settings_health.is_none());
    }

    #[test]
    fn a_status_skips_capability_kinds_this_build_does_not_know() {
        let unprobed = r#"{"state":"error","backend":null,"reason":null,"guarantee":"none"}"#;
        let status: StatusData = serde_json::from_str(&format!(
            r#"{{"version":"2.0.0","protocol_version":7,"item_count":0,
                "capture_running":true,"clipboard_backend":"fake","private_mode_epoch":0,
                "platform_capabilities":{{"quick_paste":{unprobed},"updates":{unprobed}}}}}"#
        ))
        .unwrap();
        assert_eq!(
            status.platform_capabilities.keys().collect::<Vec<_>>(),
            [&PlatformCapability::QuickPaste]
        );
    }

    #[test]
    fn capability_states_have_stable_snake_case_wire_names() {
        let status = CapabilityStatus {
            state: CapabilityState::NeedsPermission,
            backend: Some("xdg_portal".into()),
            reason: Some("Permission is required.".into()),
            permissions: vec!["remote_desktop".into()],
            guarantee: CapabilityGuarantee::BestEffort,
            mime_types: Vec::new(),
            max_bytes: None,
        };
        let mut reports = std::collections::BTreeMap::new();
        reports.insert(PlatformCapability::QuickPaste, status.clone());
        let wire = serde_json::to_value(&reports).unwrap();
        assert_eq!(wire["quick_paste"]["state"], "needs_permission");
        assert_eq!(wire["quick_paste"]["guarantee"], "best_effort");
        assert_eq!(
            serde_json::from_value::<
                std::collections::BTreeMap<PlatformCapability, CapabilityStatus>,
            >(wire)
            .unwrap(),
            reports
        );
    }

    /// The classification both clients share. `Status` is the one that matters
    /// most for the ordinary budget: it is what quit and restart poll, so a
    /// long budget there is a hung app.
    #[test]
    fn only_the_verbs_that_outlast_a_request_get_the_long_budget() {
        for long in [
            Method::Import { items: Vec::new() },
            Method::Backup {
                dest_path: "d".into(),
            },
            Method::Restore {
                src_path: "s".into(),
                confirm: true,
            },
            Method::SaveFile {
                id: "i".into(),
                dest_path: "d".into(),
                download_token: None,
            },
            Method::Copy { id: "i".into() },
            Method::SyncNow { pairing_id: None },
            Method::CloudSyncNow,
            Method::CloudSignIn {
                email: "a@b.c".into(),
                password: "p".into(),
                passphrase: "s".into(),
            },
            Method::CloudSignUp {
                email: "a@b.c".into(),
                password: "p".into(),
                passphrase: "s".into(),
            },
            Method::PairJoin {
                code: "c".into(),
                addr: "a".into(),
            },
            Method::PairConfirm { accept: true },
        ] {
            assert!(long.is_long_running(), "{long:?}");
        }
        for ordinary in [
            Method::Status,
            Method::Shutdown,
            Method::List {
                limit: 1,
                cursor: None,
            },
            Method::GetConfig,
            Method::GetPrivateMode,
            Method::Peers,
            Method::Discovered,
            // `rescan` republishes an mDNS record and returns the cache it
            // already holds; it blocks on nothing. The long budget here left
            // the Refresh button — `disabled={rescan.isPending}` — dead for
            // three minutes whenever a reply went missing.
            Method::Rescan,
            Method::Space,
            Method::CloudStatus,
            Method::Watch,
        ] {
            assert!(!ordinary.is_long_running(), "{ordinary:?}");
        }
    }

    #[test]
    fn module_privilege_follows_the_module_contract() {
        let modules = |operation| Method::Modules { operation };
        assert!(!modules(ModuleOperation::List).privileged());
        assert!(modules(ModuleOperation::Prompts).privileged());
        let connect = modules(ModuleOperation::Connect {
            id: "copypaste.ai-tools".into(),
            endpoint: "mcp".into(),
        });
        assert!(!connect.privileged());
        assert!(connect.needs_caller_identity());
        assert!(!modules(ModuleOperation::List).needs_caller_identity());
    }

    /// Another local client cannot pair this device or reach a path with the
    /// app's file access, and erasing or replacing history waits for the user.
    #[test]
    fn local_clients_need_the_app_to_pair_touch_files_or_erase_history() {
        for app_only in [
            Method::PairCreateInvite,
            Method::PairJoin {
                code: "c".into(),
                addr: "a".into(),
            },
            Method::PairConfirm { accept: true },
            Method::SaveFile {
                id: "i".into(),
                dest_path: "/d".into(),
                download_token: None,
            },
            Method::StartFileDownload {
                id: "i".into(),
                dest_path: "/d".into(),
                token: "t".into(),
            },
        ] {
            assert!(app_only.privileged(), "{app_only:?}");
        }
        let approved = Method::Backup {
            dest_path: "/Users/someone/backup.db".into(),
        };
        assert!(approved.policy().app_confirms && !approved.privileged());
        assert_eq!(
            approved.client_approval(),
            Some((ClientApproval::Backup, "backup.db".into()))
        );
        assert!(Method::DeleteAll { through: None }.policy().app_confirms);
        let restore = Method::PortableRestoreStream {
            src_path: "/Users/someone/history.copypaste-history".into(),
            passphrase: "phrase".into(),
        };
        assert_eq!(
            restore.client_approval(),
            Some((
                ClientApproval::RestoreAdd,
                "history.copypaste-history".into()
            ))
        );
        let import = Method::ImportSources {
            op: import_sources::ImportSourceOp::Run {
                source: import_sources::ImportSource::Maccy,
                path: None,
            },
        };
        assert_eq!(
            import.client_approval(),
            Some((ClientApproval::ImportHistory, "Maccy".into()))
        );
        let list = Method::List {
            limit: 1,
            cursor: None,
        };
        assert!(!list.policy().app_confirms && list.client_approval().is_none());
    }

    /// Absent means healthy, and it has to stay distinguishable from a health
    /// record that reports nothing wrong — a client renders one silently and
    /// must never render the other that way.
    #[test]
    fn an_absent_settings_health_is_not_the_same_as_an_empty_one() {
        assert!(!SettingsHealth::default().is_degraded());
        assert!(SettingsHealth {
            record_unreadable: true,
            unreadable_fields: Vec::new(),
        }
        .is_degraded());
        assert!(SettingsHealth {
            record_unreadable: false,
            unreadable_fields: vec!["private_mode".into()],
        }
        .is_degraded());
    }

    #[test]
    fn private_mode_epoch_is_required_for_convergence() {
        assert!(serde_json::from_str::<PrivateModeData>(r#"{"private_mode":true}"#).is_err());
    }

    #[test]
    fn request_protocol_version_is_required_but_any_numeric_version_decodes() {
        assert!(serde_json::from_str::<Request>(r#"{"id":1,"method":"status"}"#).is_err());

        for version in [
            0,
            PROTOCOL_VERSION - 1,
            PROTOCOL_VERSION,
            PROTOCOL_VERSION + 1,
        ] {
            let request: Request = serde_json::from_str(&format!(
                r#"{{"id":1,"protocol_version":{version},"method":"status"}}"#
            ))
            .unwrap();
            assert_eq!(request.protocol_version, version);
        }
    }

    #[test]
    fn an_import_reply_without_reason_fields_keeps_its_total() {
        let minimal = r#"{"id":1,"ok":true,"data":{"import":{"inserted":7,"skipped":2}}}"#;
        let response: Response = serde_json::from_str(minimal).unwrap();
        let Some(ResponseData::Import(imported)) = response.data else {
            panic!("the import reply decoded as the wrong payload")
        };

        assert_eq!(imported.inserted, 7);
        assert_eq!(imported.skipped, 2);
        assert_eq!(imported.skipped_duplicate, 0);
        assert_eq!(imported.skipped_empty, 0);
        assert_eq!(imported.skipped_too_large, 0);
    }

    #[test]
    fn an_import_reply_serialises_every_skip_reason() {
        let response = Response::ok(
            1,
            ResponseData::Import(ImportData {
                inserted: 4,
                skipped: 6,
                skipped_duplicate: 1,
                skipped_empty: 2,
                skipped_too_large: 3,
                skipped_by_rule: 0,
                skipped_unreadable: 0,
                pins_failed: 1,
            }),
        );
        let json = serde_json::to_value(response).unwrap();

        assert_eq!(json["data"]["import"]["inserted"], 4);
        assert_eq!(json["data"]["import"]["skipped"], 6);
        assert_eq!(json["data"]["import"]["skipped_duplicate"], 1);
        assert_eq!(json["data"]["import"]["skipped_empty"], 2);
        assert_eq!(json["data"]["import"]["skipped_too_large"], 3);
        assert_eq!(json["data"]["import"]["pins_failed"], 1);
    }
}
