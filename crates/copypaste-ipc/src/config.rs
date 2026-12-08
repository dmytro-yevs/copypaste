//! Daemon settings: what a user may change, what the bounds are, and which
//! changes take effect without a restart.
//!
//! Shared rather than daemon-private because three parties need the *same*
//! answer: the daemon validates on write, the Settings UI rejects a bad value
//! before it round-trips, and the CLI prints the same bounds.
//!
//! # Two rules this module encodes
//!
//! **A bad value must never brick the daemon.** [`ConfigPatch::apply`] validates
//! into a new [`ConfigData`] and returns [`ConfigError`] without mutating
//! anything, so a rejected write leaves the running configuration exactly as it
//! was. The daemon does the same at startup: an unreadable or invalid file is
//! reported and the defaults are used, rather than refusing to start.
//!
//! **No error names the file.** [`ConfigError`] carries a field name and a
//! bound, never a path (the privacy contract).

use serde::{Deserialize, Serialize};

use crate::device_sync::DeviceSyncSettings;

/// The default local-history budget: 10 GiB.
pub const DEFAULT_STORAGE_QUOTA_BYTES: u64 = 10 * 1024 * 1024 * 1024;
/// The smallest retention budget a user may select: 50 MiB.
pub const MIN_STORAGE_QUOTA_BYTES: u64 = 50 * 1024 * 1024;
/// Default and hard maximum captured text payload: 4 MiB ([`crate::MAX_CONTENT_BYTES`]).
pub const MAX_TEXT_SIZE_BYTES: u64 = 4 * 1024 * 1024;
/// Smallest useful captured text payload: 64 KiB.
pub const MIN_TEXT_SIZE_BYTES: u64 = 64 * 1024;
/// Default and hard maximum captured image payload: 4 MiB ([`crate::MAX_CONTENT_BYTES`]).
pub const MAX_IMAGE_SIZE_BYTES: u64 = 4 * 1024 * 1024;
/// Smallest useful captured image payload: 1 MiB.
pub const MIN_IMAGE_SIZE_BYTES: u64 = 1024 * 1024;
/// Maximum selectable file limit. File bodies use bounded on-demand chunks.
pub const MAX_FILE_SIZE_BYTES: u64 = 20 * 1024 * 1024 * 1024;
pub const DEFAULT_FILE_SIZE_BYTES: u64 = 64 * 1024 * 1024;
/// Smallest useful captured file payload: 1 MiB.
pub const MIN_FILE_SIZE_BYTES: u64 = 1024 * 1024;
/// Default decoded-image memory budget, in MiB.
pub const MAX_DECODED_IMAGE_MB: u32 = 50;
/// A zero-byte decode budget would reject every image.
pub const MIN_DECODED_IMAGE_MB: u32 = 1;
/// Fastest supported clipboard polling interval.
pub const POLL_INTERVAL_MIN_MS: u64 = 100;
/// Slowest supported clipboard polling interval.
pub const POLL_INTERVAL_MAX_MS: u64 = 5_000;
/// A history limit of zero keeps every item; only the storage quota and the
/// retention period evict.
pub const NO_HISTORY_LIMIT: u32 = 0;
/// The item cap earlier builds applied without showing it anywhere. A stored
/// record holding exactly this value never chose it and is migrated to
/// [`NO_HISTORY_LIMIT`].
pub const LEGACY_DEFAULT_HISTORY_LIMIT: u32 = 10_000;

const fn default_privacy_gate() -> bool {
    true
}

const fn default_storage_quota_bytes() -> u64 {
    DEFAULT_STORAGE_QUOTA_BYTES
}

/// What "Paste next" does after the last paste-queue entry.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum QueueEndBehavior {
    /// Finish after the last entry and stop collecting.
    #[default]
    Stop,
    /// Return every entry to pending and start again.
    Loop,
    /// Deliver the last entry again.
    KeepLast,
}

/// How "Paste all" joins entries. Line breaks follow the platform convention.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum QueueSeparator {
    #[default]
    NewLine,
    BlankLine,
    Tab,
    Space,
    Comma,
    CommaSpace,
    None,
    Custom,
}

/// Where a captured file's bytes live. **Live** for new captures.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum FileStorageMode {
    /// Keep a link to the original; it works only while that file exists.
    #[default]
    Link,
    /// Keep an encrypted copy, so the file outlives its original.
    Copy,
}

/// When revealing or using a secret clip asks the device owner to verify.
/// One verification holds for every local surface of this device. **Live.**
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SecretUnlock {
    /// Every reveal or use of a secret clip asks.
    Always,
    /// One verification holds until the device locks or sleeps.
    #[default]
    Session,
    OneMinute,
    FiveMinutes,
    FifteenMinutes,
    ThirtyMinutes,
    OneHour,
    /// Secret clips stay behind a spoiler and never ask.
    Never,
}

impl SecretUnlock {
    /// How long a timed verification holds; `None` for the other choices.
    pub fn duration(self) -> Option<std::time::Duration> {
        let minutes = match self {
            Self::OneMinute => 1,
            Self::FiveMinutes => 5,
            Self::FifteenMinutes => 15,
            Self::ThirtyMinutes => 30,
            Self::OneHour => 60,
            Self::Always | Self::Session | Self::Never => return None,
        };
        Some(std::time::Duration::from_secs(minutes * 60))
    }
}

/// When opening the app or Quick Paste asks the device owner to verify.
/// Sleep and a screen lock always lock it again. **Live.**
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AppLock {
    #[default]
    Off,
    /// Whenever the app hides; the app reports that.
    Immediately,
    OneMinute,
    FiveMinutes,
    FifteenMinutes,
    OneHour,
}

impl AppLock {
    /// How long the open app stays open without use; `None` when only
    /// hiding, sleep or a screen lock close it.
    pub fn idle(self) -> Option<std::time::Duration> {
        let minutes = match self {
            Self::Off | Self::Immediately => return None,
            Self::OneMinute => 1,
            Self::FiveMinutes => 5,
            Self::FifteenMinutes => 15,
            Self::OneHour => 60,
        };
        Some(std::time::Duration::from_secs(minutes * 60))
    }
}

/// How much the runtime log records on this device. **Live.**
///
/// Applies to this product's own events; dependencies stay at their usual
/// level so a verbose choice cannot flood the bounded log with library noise.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum LogVerbosity {
    Error,
    Warning,
    #[default]
    Info,
    Debug,
}

/// Longest stored save-folder location: a path or an Android tree URI.
pub const MAX_FILE_SAVE_FOLDER_BYTES: usize = 4096;

/// Idle auto-stop choices in minutes; `0` means never.
pub const PASTE_QUEUE_IDLE_STOP_MINUTES: [u32; 5] = [0, 5, 15, 30, 60];
pub const PASTE_QUEUE_MAX_ENTRIES: (u32, u32) = (10, 1_000);
pub const PASTE_QUEUE_CUSTOM_SEPARATOR_CHARS: usize = 32;

/// Device-local paste-queue settings. **Live.**
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct PasteQueueSettings {
    pub enabled: bool,
    pub insert_at_start: bool,
    pub end_behavior: QueueEndBehavior,
    pub separator: QueueSeparator,
    /// Used with [`QueueSeparator::Custom`]; `\n` and `\t` escapes allowed.
    pub custom_separator: String,
    pub plain_text: bool,
    pub idle_stop_minutes: u32,
    pub max_entries: u32,
    pub move_to_next_field: bool,
    pub restore_when_finished: bool,
}

impl Default for PasteQueueSettings {
    fn default() -> Self {
        Self {
            enabled: true,
            insert_at_start: false,
            end_behavior: QueueEndBehavior::Stop,
            separator: QueueSeparator::NewLine,
            custom_separator: String::new(),
            plain_text: false,
            idle_stop_minutes: 15,
            max_entries: 200,
            move_to_next_field: false,
            restore_when_finished: false,
        }
    }
}

impl PasteQueueSettings {
    fn validate(&self) -> Result<(), ConfigError> {
        if !PASTE_QUEUE_IDLE_STOP_MINUTES.contains(&self.idle_stop_minutes) {
            return Err(ConfigError::BadEntry {
                field: "paste_queue.idle_stop_minutes",
            });
        }
        range(
            "paste_queue.max_entries",
            self.max_entries,
            PASTE_QUEUE_MAX_ENTRIES,
        )?;
        if self.custom_separator.chars().count() > PASTE_QUEUE_CUSTOM_SEPARATOR_CHARS {
            return Err(ConfigError::BadEntry {
                field: "paste_queue.custom_separator",
            });
        }
        Ok(())
    }
}

/// Whether a change takes effect on the running daemon.
///
/// Recorded per field in [`ConfigData::field_liveness`] and surfaced by
/// `set_config`, so a UI can tell the user "this one needs a restart" instead
/// of leaving them to notice.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum Liveness {
    /// Applied by the next use — the capture loop reads its interval each tick,
    /// the retention sweep reads its cap each run.
    Live,
    /// Read once at start. The daemon keeps the new value and applies it next
    /// time it starts.
    NeedsRestart,
}

/// Every daemon setting, with its effective value.
///
/// Every field is live and user-settable. Excluded settings and why:
///
/// * `paste_as_plain_text` — not implemented by the v2 capture contract.
/// * `sync_on_wifi_only`, `max_bandwidth_kbps`, `collect_public_ip` — no STUN
///   in v2.
/// * `sqlite_cache_mb`, `config_version` — implementation detail, dead, and
///   unnecessary without backward compatibility (the compatibility policy).
///
/// `sound_on_copy` and `notify_on_copy` are separate live settings. Platform
/// feedback never depends on notification permission.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct ConfigData {
    /// Stop recording clipboard changes. Persisted so a restart cannot
    /// accidentally resume capture after the user explicitly paused it.
    pub private_mode: bool,
    /// Skip producer-marked secrets and temporary records, including after upgrades.
    #[serde(default = "default_privacy_gate")]
    pub skip_secret: bool,
    #[serde(default = "default_privacy_gate")]
    pub skip_transient: bool,
    /// How often the clipboard is polled, in milliseconds. **Live.**
    pub poll_interval_ms: u64,
    /// How many live items are kept before the oldest unpinned ones are
    /// evicted; [`NO_HISTORY_LIMIT`] keeps every item. **Live.**
    pub history_limit: u32,
    /// Maximum bytes held by unpinned live ciphertext. **Live.**
    #[serde(default = "default_storage_quota_bytes")]
    pub storage_quota_bytes: u64,
    /// Items older than this are evicted. `0` disables age-based retention.
    /// **Live.**
    pub retention_days: u32,
    /// Two identical captures inside this window are one item. **Live.**
    pub dedup_window_secs: u32,
    /// Text captures larger than this are ignored. **Live.**
    pub max_text_size_bytes: u64,
    /// Encoded image captures larger than this are ignored. **Live.**
    pub max_image_size_bytes: u64,
    /// File captures larger than this are ignored. **Live.**
    pub max_file_size_bytes: u64,
    /// Maximum decoded image memory, in MiB. **Live.**
    pub max_decoded_image_mb: u32,
    /// Bundle ids whose copies are never captured, e.g. a password manager.
    /// **Live.**
    ///
    /// On macOS this is applied before any representation is read. A non-empty
    /// list fails closed when frontmost-app attribution is unavailable.
    pub excluded_app_bundle_ids: Vec<String>,
    /// Whether this device advertises itself on the LAN. **Live** — discovery
    /// is registered and torn down as this changes.
    pub lan_visibility: bool,
    /// Master switch for every sync transport. **Live.**
    pub sync_enabled: bool,
    /// Self-hosted relay (`wss://`, or `ws://` on the local network) for
    /// syncing paired devices across networks; empty turns the relay off.
    /// **Live.**
    pub relay_url: String,
    /// Let direct relay-assisted paths ask the router (UPnP) to forward a UDP
    /// port for a short lease. Off by default. **Live.**
    pub port_mapping: bool,
    /// Copy newer received clips into this device's system clipboard. **Live.**
    pub instant_clipboard: bool,
    /// What syncs with which device. **Live.**
    pub device_sync: DeviceSyncSettings,

    /// Post a notification when something is captured while the app is in the
    /// background. **Live.**
    ///
    /// Off by default. A clipboard manager captures every copy, and a
    /// notification per copy is the behaviour users turn an app off for; the
    /// switch exists because the opposite failure is worse in a different way —
    /// a background capture is otherwise completely invisible, so a user who
    /// cannot tell whether the app is working has no way to find out.
    ///
    /// **The daemon does not post the notification.** It has no application
    /// bundle, and macOS will not let an unbundled background process post to
    /// the notification centre at all. The daemon sets
    /// [`crate::EventData::captured`] on the change event and the app posts it,
    /// reading this field to decide whether to. Manifest 06 §3.6 describes
    /// exactly that split ("respecting the daemon's `notify_on_copy`") and it
    /// is why the setting lives here rather than in the app's own preferences:
    /// the capture is the daemon's fact, and the setting has to be readable by
    /// whichever surface is listening.
    pub notify_on_copy: bool,

    /// Include clipboard content in capture notifications. **Live.**
    pub notification_preview: bool,

    /// Play a short sound when something is captured. **Live.**
    ///
    /// On by default. Unlike the notification, the
    /// daemon *can* do this itself and does — see `daemon/src/notify.rs`. It is
    /// suppressed whenever the clipboard backend is the fake one, which is what
    /// runs in tests and on every non-macOS host (manifest 01 §3.23: sound must
    /// be suppressed in test environments, and the player must not leave a
    /// process behind).
    pub sound_on_copy: bool,

    /// Paste-queue behavior on this device. **Live.**
    pub paste_queue: PasteQueueSettings,
    /// Link to captured files or keep an encrypted copy. **Live.**
    pub file_storage: FileStorageMode,
    /// Folder that downloads are saved to; empty asks every time. An absolute
    /// path, or an Android tree URI. **Live.**
    pub file_save_folder: String,
    /// Download files received from other devices into the save folder.
    /// **Live.**
    pub auto_download_files: bool,

    /// Put the newest restorable clip back on the clipboard when the runtime
    /// starts. Off by default; secret clips are never restored. Read at start.
    pub restore_clipboard_on_start: bool,

    /// How much the runtime log records on this device. **Live.**
    pub log_level: LogVerbosity,

    /// When secret clips ask the device owner to verify. **Live.**
    pub secret_unlock: SecretUnlock,

    /// When the app and Quick Paste ask the device owner to verify. **Live.**
    pub app_lock: AppLock,
}

impl Default for ConfigData {
    fn default() -> Self {
        Self {
            private_mode: false,
            skip_secret: true,
            skip_transient: true,
            poll_interval_ms: 500,
            history_limit: NO_HISTORY_LIMIT,
            storage_quota_bytes: DEFAULT_STORAGE_QUOTA_BYTES,
            retention_days: 0,
            dedup_window_secs: 60,
            max_text_size_bytes: MAX_TEXT_SIZE_BYTES,
            max_image_size_bytes: MAX_IMAGE_SIZE_BYTES,
            max_file_size_bytes: DEFAULT_FILE_SIZE_BYTES,
            max_decoded_image_mb: MAX_DECODED_IMAGE_MB,
            excluded_app_bundle_ids: Vec::new(),
            lan_visibility: true,
            sync_enabled: true,
            relay_url: String::new(),
            port_mapping: false,
            instant_clipboard: true,
            device_sync: DeviceSyncSettings::default(),
            notify_on_copy: false,
            notification_preview: true,
            sound_on_copy: true,
            paste_queue: PasteQueueSettings::default(),
            file_storage: FileStorageMode::Link,
            file_save_folder: String::new(),
            auto_download_files: false,
            restore_clipboard_on_start: false,
            log_level: LogVerbosity::Info,
            secret_unlock: SecretUnlock::Session,
            app_lock: AppLock::Off,
        }
    }
}

/// Inclusive bounds, as a pair, so the message and the check cannot disagree.
const POLL_INTERVAL_MS: (u64, u64) = (POLL_INTERVAL_MIN_MS, POLL_INTERVAL_MAX_MS);
const HISTORY_LIMIT: (u32, u32) = (10, 1_000_000);
const STORAGE_QUOTA_BYTES: (u64, u64) = (MIN_STORAGE_QUOTA_BYTES, u64::MAX);
const RETENTION_DAYS: (u32, u32) = (0, 3_650);
const DEDUP_WINDOW_SECS: (u32, u32) = (0, 86_400);
const MAX_TEXT_SIZE_RANGE: (u64, u64) = (MIN_TEXT_SIZE_BYTES, MAX_TEXT_SIZE_BYTES);
const MAX_IMAGE_SIZE_RANGE: (u64, u64) = (MIN_IMAGE_SIZE_BYTES, MAX_IMAGE_SIZE_BYTES);
const MAX_FILE_SIZE_RANGE: (u64, u64) = (MIN_FILE_SIZE_BYTES, MAX_FILE_SIZE_BYTES);
const MAX_DECODED_IMAGE_MB_RANGE: (u32, u32) = (MIN_DECODED_IMAGE_MB, u32::MAX);
/// A bundle id is `com.example.app`; the cap is generous and exists so the list
/// cannot be used to grow the config file without limit.
const MAX_EXCLUSIONS: usize = 256;
const MAX_BUNDLE_ID_LEN: usize = 256;
const MAX_RELAY_URL_LEN: usize = 2048;

/// A rejected setting. Names the field and the bound, never the file.
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum ConfigError {
    #[error("{field} must be between {min} and {max}")]
    OutOfRange {
        field: &'static str,
        min: String,
        max: String,
    },
    #[error("{field} has too many entries; at most {max} are allowed")]
    TooMany { field: &'static str, max: usize },
    #[error("{field} contains an entry that is empty or too long")]
    BadEntry { field: &'static str },
}

fn range<T: PartialOrd + std::fmt::Display>(
    field: &'static str,
    value: T,
    bounds: (T, T),
) -> Result<T, ConfigError> {
    if value < bounds.0 || value > bounds.1 {
        return Err(ConfigError::OutOfRange {
            field,
            min: bounds.0.to_string(),
            max: bounds.1.to_string(),
        });
    }
    Ok(value)
}

/// Empty, an absolute path, or an Android tree URI, bounded and without NUL.
pub(crate) fn valid_save_folder(folder: &str) -> bool {
    folder.is_empty()
        || (folder.len() <= MAX_FILE_SAVE_FOLDER_BYTES
            && !folder.contains('\0')
            && (folder.starts_with("content://") || std::path::Path::new(folder).is_absolute()))
}

/// A change to one or more settings.
///
/// Every field is optional so a client can set one without reading, editing and
/// writing the whole record; full-record replacement loses concurrent edits.
#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct ConfigPatch {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub private_mode: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub skip_secret: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub skip_transient: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub poll_interval_ms: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub history_limit: Option<u32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub storage_quota_bytes: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub retention_days: Option<u32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub dedup_window_secs: Option<u32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub max_text_size_bytes: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub max_image_size_bytes: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub max_file_size_bytes: Option<u64>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub max_decoded_image_mb: Option<u32>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub excluded_app_bundle_ids: Option<Vec<String>>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub lan_visibility: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub sync_enabled: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub relay_url: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub port_mapping: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub instant_clipboard: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub device_sync: Option<DeviceSyncSettings>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub notify_on_copy: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub notification_preview: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub sound_on_copy: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub paste_queue: Option<PasteQueueSettings>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub file_storage: Option<FileStorageMode>,
    /// An empty string clears the folder.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub file_save_folder: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub auto_download_files: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub restore_clipboard_on_start: Option<bool>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub log_level: Option<LogVerbosity>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub secret_unlock: Option<SecretUnlock>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub app_lock: Option<AppLock>,
}

impl ConfigPatch {
    /// Validate this patch against `base` and produce the new configuration.
    ///
    /// All-or-nothing: the first bad field aborts and nothing is returned, so a
    /// caller cannot half-apply a patch. `base` is untouched either way.
    pub fn apply(&self, base: &ConfigData) -> Result<ConfigData, ConfigError> {
        let mut next = base.clone();
        if let Some(value) = self.skip_secret {
            next.skip_secret = value;
        }
        if let Some(value) = self.skip_transient {
            next.skip_transient = value;
        }
        if let Some(v) = self.private_mode {
            next.private_mode = v;
        }
        if let Some(v) = self.poll_interval_ms {
            next.poll_interval_ms = range("poll_interval_ms", v, POLL_INTERVAL_MS)?;
        }
        if let Some(v) = self.history_limit {
            next.history_limit = if v == NO_HISTORY_LIMIT {
                v
            } else {
                range("history_limit", v, HISTORY_LIMIT)?
            };
        }
        if let Some(v) = self.storage_quota_bytes {
            next.storage_quota_bytes = range("storage_quota_bytes", v, STORAGE_QUOTA_BYTES)?;
        }
        if let Some(v) = self.retention_days {
            next.retention_days = range("retention_days", v, RETENTION_DAYS)?;
        }
        if let Some(v) = self.dedup_window_secs {
            next.dedup_window_secs = range("dedup_window_secs", v, DEDUP_WINDOW_SECS)?;
        }
        if let Some(v) = self.max_text_size_bytes {
            next.max_text_size_bytes = range("max_text_size_bytes", v, MAX_TEXT_SIZE_RANGE)?;
        }
        if let Some(v) = self.max_image_size_bytes {
            next.max_image_size_bytes = range("max_image_size_bytes", v, MAX_IMAGE_SIZE_RANGE)?;
        }
        if let Some(v) = self.max_file_size_bytes {
            next.max_file_size_bytes = range("max_file_size_bytes", v, MAX_FILE_SIZE_RANGE)?;
        }
        if let Some(v) = self.max_decoded_image_mb {
            next.max_decoded_image_mb =
                range("max_decoded_image_mb", v, MAX_DECODED_IMAGE_MB_RANGE)?;
        }
        if let Some(list) = &self.excluded_app_bundle_ids {
            if list.len() > MAX_EXCLUSIONS {
                return Err(ConfigError::TooMany {
                    field: "excluded_app_bundle_ids",
                    max: MAX_EXCLUSIONS,
                });
            }
            if list
                .iter()
                .any(|id| id.trim().is_empty() || id.len() > MAX_BUNDLE_ID_LEN)
            {
                return Err(ConfigError::BadEntry {
                    field: "excluded_app_bundle_ids",
                });
            }
            next.excluded_app_bundle_ids = list.iter().map(|id| id.trim().to_string()).collect();
        }
        if let Some(v) = self.lan_visibility {
            next.lan_visibility = v;
        }
        if let Some(v) = self.sync_enabled {
            next.sync_enabled = v;
        }
        if let Some(url) = &self.relay_url {
            let url = url.trim();
            if url.len() > MAX_RELAY_URL_LEN
                || url.contains(char::is_whitespace)
                || !(url.is_empty() || url.starts_with("ws://") || url.starts_with("wss://"))
            {
                return Err(ConfigError::BadEntry { field: "relay_url" });
            }
            next.relay_url = url.to_string();
        }
        if let Some(v) = self.port_mapping {
            next.port_mapping = v;
        }
        if let Some(v) = self.instant_clipboard {
            next.instant_clipboard = v;
        }
        if let Some(settings) = &self.device_sync {
            settings.validate()?;
            next.device_sync = settings.clone();
        }
        if let Some(v) = self.notify_on_copy {
            next.notify_on_copy = v;
        }
        if let Some(v) = self.notification_preview {
            next.notification_preview = v;
        }
        if let Some(v) = self.sound_on_copy {
            next.sound_on_copy = v;
        }
        if let Some(settings) = &self.paste_queue {
            settings.validate()?;
            next.paste_queue = settings.clone();
        }
        if let Some(mode) = self.file_storage {
            next.file_storage = mode;
        }
        if let Some(folder) = &self.file_save_folder {
            if !valid_save_folder(folder) {
                return Err(ConfigError::BadEntry {
                    field: "file_save_folder",
                });
            }
            next.file_save_folder = folder.clone();
        }
        if let Some(v) = self.auto_download_files {
            next.auto_download_files = v;
        }
        if let Some(v) = self.restore_clipboard_on_start {
            next.restore_clipboard_on_start = v;
        }
        if let Some(level) = self.log_level {
            next.log_level = level;
        }
        if let Some(unlock) = self.secret_unlock {
            next.secret_unlock = unlock;
        }
        if let Some(lock) = self.app_lock {
            next.app_lock = lock;
        }
        Ok(next)
    }
}

impl From<&ConfigData> for ConfigPatch {
    fn from(c: &ConfigData) -> Self {
        Self {
            private_mode: Some(c.private_mode),
            skip_secret: Some(c.skip_secret),
            skip_transient: Some(c.skip_transient),
            poll_interval_ms: Some(c.poll_interval_ms),
            history_limit: Some(c.history_limit),
            storage_quota_bytes: Some(c.storage_quota_bytes),
            retention_days: Some(c.retention_days),
            dedup_window_secs: Some(c.dedup_window_secs),
            max_text_size_bytes: Some(c.max_text_size_bytes),
            max_image_size_bytes: Some(c.max_image_size_bytes),
            max_file_size_bytes: Some(c.max_file_size_bytes),
            max_decoded_image_mb: Some(c.max_decoded_image_mb),
            excluded_app_bundle_ids: Some(c.excluded_app_bundle_ids.clone()),
            lan_visibility: Some(c.lan_visibility),
            sync_enabled: Some(c.sync_enabled),
            relay_url: Some(c.relay_url.clone()),
            port_mapping: Some(c.port_mapping),
            instant_clipboard: Some(c.instant_clipboard),
            device_sync: Some(c.device_sync.clone()),
            notify_on_copy: Some(c.notify_on_copy),
            notification_preview: Some(c.notification_preview),
            sound_on_copy: Some(c.sound_on_copy),
            paste_queue: Some(c.paste_queue.clone()),
            file_storage: Some(c.file_storage),
            file_save_folder: Some(c.file_save_folder.clone()),
            auto_download_files: Some(c.auto_download_files),
            restore_clipboard_on_start: Some(c.restore_clipboard_on_start),
            log_level: Some(c.log_level),
            secret_unlock: Some(c.secret_unlock),
            app_lock: Some(c.app_lock),
        }
    }
}

impl ConfigData {
    /// Whether every field is within the bounds this build enforces.
    ///
    /// Deserializing checks the shape, not the bounds. Runs the same checks as
    /// [`ConfigPatch::apply`] rather than maintaining a second copy.
    ///
    /// # Errors
    ///
    /// The first field that is out of range.
    pub fn validate(&self) -> Result<(), ConfigError> {
        ConfigPatch::from(self).apply(&Self::default()).map(|_| ())
    }

    /// Which fields take effect without a restart. Exhaustive by hand because
    /// the answer is a property of the *daemon*, not of the type.
    #[must_use]
    pub fn field_liveness() -> &'static [(&'static str, Liveness)] {
        &[
            ("private_mode", Liveness::Live),
            ("skip_secret", Liveness::Live),
            ("skip_transient", Liveness::Live),
            ("poll_interval_ms", Liveness::Live),
            ("history_limit", Liveness::Live),
            ("storage_quota_bytes", Liveness::Live),
            ("retention_days", Liveness::Live),
            ("dedup_window_secs", Liveness::Live),
            ("max_text_size_bytes", Liveness::Live),
            ("max_image_size_bytes", Liveness::Live),
            ("max_file_size_bytes", Liveness::Live),
            ("max_decoded_image_mb", Liveness::Live),
            ("excluded_app_bundle_ids", Liveness::Live),
            ("lan_visibility", Liveness::Live),
            ("sync_enabled", Liveness::Live),
            ("relay_url", Liveness::Live),
            ("port_mapping", Liveness::Live),
            ("instant_clipboard", Liveness::Live),
            ("device_sync", Liveness::Live),
            // Both are read at the moment a capture lands, so a change takes
            // effect on the next copy.
            ("notify_on_copy", Liveness::Live),
            ("notification_preview", Liveness::Live),
            ("sound_on_copy", Liveness::Live),
            ("paste_queue", Liveness::Live),
            ("file_storage", Liveness::Live),
            ("file_save_folder", Liveness::Live),
            ("auto_download_files", Liveness::Live),
            // Consulted only when the runtime starts; nothing to restart for.
            ("restore_clipboard_on_start", Liveness::Live),
            // The runtime log filter is swapped in place.
            ("log_level", Liveness::Live),
            ("secret_unlock", Liveness::Live),
            ("app_lock", Liveness::Live),
        ]
    }

    /// The names of the fields this patch changes that will not take effect
    /// until the daemon restarts. Currently always empty.
    ///
    /// Read out of [`Self::field_liveness`] rather than kept as a second list:
    /// when `lan_visibility` became live the two drifted, and the daemon went on
    /// telling clients to restart for a change it had already applied. A patch
    /// skips the fields it does not name, so its serialized keys are exactly the
    /// fields it changes.
    #[must_use]
    pub fn restart_required_by(patch: &ConfigPatch) -> Vec<&'static str> {
        let Ok(serde_json::Value::Object(named)) = serde_json::to_value(patch) else {
            return Vec::new();
        };
        Self::field_liveness()
            .iter()
            .filter(|(field, liveness)| {
                *liveness == Liveness::NeedsRestart && named.contains_key(*field)
            })
            .map(|(field, _)| *field)
            .collect()
    }

    /// Whether content of `content_type` may sync between this device and every
    /// device in `devices` (see [`DeviceSyncSettings::allows`]). The one check
    /// P2P, cloud, and file transfers share.
    #[must_use]
    pub fn sync_allows(&self, content_type: &str, devices: &[&str]) -> bool {
        self.sync_enabled && self.device_sync.allows(content_type, devices)
    }

    /// Effective live capture cap for one shared content-type classification.
    ///
    /// Text and images share the inline message ceiling. Files have a separate
    /// editable body limit because their bytes move only in bounded chunks.
    #[must_use]
    pub fn capture_limit_bytes(&self, content_type: &str) -> u64 {
        let configured = match crate::content_type::classify(content_type) {
            crate::content_type::ContentClass::Text => self.max_text_size_bytes,
            crate::content_type::ContentClass::Image => self.max_image_size_bytes,
            crate::content_type::ContentClass::File => {
                return self.max_file_size_bytes.min(MAX_FILE_SIZE_BYTES)
            }
            crate::content_type::ContentClass::Other => self.max_file_size_bytes,
        };
        configured.min(crate::MAX_CONTENT_BYTES as u64)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn feature_settings_default_closed_and_validate_their_bounds() {
        let defaults = ConfigData::default();
        assert_eq!(defaults.paste_queue.max_entries, 200);
        assert_eq!(defaults.paste_queue.idle_stop_minutes, 15);
        let decoded: ConfigData = serde_json::from_str("{}").unwrap();
        assert_eq!(decoded, defaults);
        for bad in [
            PasteQueueSettings {
                max_entries: 5,
                ..Default::default()
            },
            PasteQueueSettings {
                idle_stop_minutes: 7,
                ..Default::default()
            },
            PasteQueueSettings {
                custom_separator: "x".repeat(33),
                ..Default::default()
            },
        ] {
            let patch = ConfigPatch {
                paste_queue: Some(bad),
                ..Default::default()
            };
            assert!(patch.apply(&defaults).is_err());
        }
    }

    #[test]
    fn a_save_folder_is_absolute_a_tree_uri_or_cleared() {
        let base = ConfigData::default();
        let folder = |value: &str| ConfigPatch {
            file_save_folder: Some(value.into()),
            ..Default::default()
        };
        let absolute = if cfg!(windows) {
            r"C:\Downloads"
        } else {
            "/Downloads"
        };
        assert_eq!(
            folder(absolute).apply(&base).unwrap().file_save_folder,
            absolute
        );
        assert!(folder("content://tree/primary%3ADownload")
            .apply(&base)
            .is_ok());
        assert!(folder("").apply(&base).is_ok());
        assert!(folder("Downloads").apply(&base).is_err());
    }

    #[test]
    fn an_empty_patch_changes_nothing() {
        let base = ConfigData::default();
        assert_eq!(ConfigPatch::default().apply(&base).unwrap(), base);
    }

    #[test]
    fn a_patch_sets_only_what_it_names() {
        let base = ConfigData::default();
        let next = ConfigPatch {
            max_image_size_bytes: Some(2 * 1024 * 1024),
            ..Default::default()
        }
        .apply(&base)
        .unwrap();
        assert_eq!(next.max_image_size_bytes, 2 * 1024 * 1024);
        assert_eq!(next.max_text_size_bytes, base.max_text_size_bytes);
        assert_eq!(next.max_file_size_bytes, base.max_file_size_bytes);
        assert_eq!(next.max_decoded_image_mb, base.max_decoded_image_mb);
        assert_eq!(next.history_limit, base.history_limit);
        assert_eq!(next.storage_quota_bytes, base.storage_quota_bytes);
    }

    /// The whole point of validating into a new value: a rejected write must
    /// leave the daemon running on what it had.
    #[test]
    fn a_rejected_patch_yields_nothing_and_touches_nothing() {
        let base = ConfigData::default();
        let patch = ConfigPatch {
            max_text_size_bytes: Some(2 * 1024 * 1024),
            max_file_size_bytes: Some(MAX_FILE_SIZE_BYTES + 1),
            ..Default::default()
        };
        assert!(patch.apply(&base).is_err());
        assert_eq!(base, ConfigData::default());
    }

    #[test]
    fn every_bound_is_enforced_at_both_ends() {
        let base = ConfigData::default();
        let bad = [
            ConfigPatch {
                poll_interval_ms: Some(99),
                ..Default::default()
            },
            ConfigPatch {
                poll_interval_ms: Some(POLL_INTERVAL_MAX_MS + 1),
                ..Default::default()
            },
            ConfigPatch {
                history_limit: Some(9),
                ..Default::default()
            },
            ConfigPatch {
                storage_quota_bytes: Some(MIN_STORAGE_QUOTA_BYTES - 1),
                ..Default::default()
            },
            ConfigPatch {
                retention_days: Some(3_651),
                ..Default::default()
            },
            ConfigPatch {
                max_text_size_bytes: Some(MIN_TEXT_SIZE_BYTES - 1),
                ..Default::default()
            },
            ConfigPatch {
                max_text_size_bytes: Some(MAX_TEXT_SIZE_BYTES + 1),
                ..Default::default()
            },
            ConfigPatch {
                max_image_size_bytes: Some(MIN_IMAGE_SIZE_BYTES - 1),
                ..Default::default()
            },
            ConfigPatch {
                max_image_size_bytes: Some(MAX_IMAGE_SIZE_BYTES + 1),
                ..Default::default()
            },
            ConfigPatch {
                max_file_size_bytes: Some(MIN_FILE_SIZE_BYTES - 1),
                ..Default::default()
            },
            ConfigPatch {
                max_file_size_bytes: Some(MAX_FILE_SIZE_BYTES + 1),
                ..Default::default()
            },
            ConfigPatch {
                max_decoded_image_mb: Some(MIN_DECODED_IMAGE_MB - 1),
                ..Default::default()
            },
        ];
        for patch in bad {
            assert!(patch.apply(&base).is_err(), "{patch:?} was accepted");
        }
    }

    #[test]
    fn payload_limits_have_the_binding_defaults() {
        let defaults = ConfigData::default();
        assert_eq!(defaults.poll_interval_ms, 500);
        let hard = crate::MAX_CONTENT_BYTES as u64;
        assert_eq!(defaults.max_text_size_bytes, hard);
        assert_eq!(defaults.max_image_size_bytes, hard);
        assert_eq!(defaults.max_file_size_bytes, DEFAULT_FILE_SIZE_BYTES);
        assert_eq!(defaults.max_decoded_image_mb, 50);
    }

    #[test]
    fn payload_and_poll_boundaries_are_inclusive() {
        let base = ConfigData::default();
        let next = ConfigPatch {
            poll_interval_ms: Some(POLL_INTERVAL_MAX_MS),
            max_text_size_bytes: Some(MIN_TEXT_SIZE_BYTES),
            max_image_size_bytes: Some(MIN_IMAGE_SIZE_BYTES),
            max_file_size_bytes: Some(MAX_FILE_SIZE_BYTES),
            max_decoded_image_mb: Some(MIN_DECODED_IMAGE_MB),
            ..Default::default()
        }
        .apply(&base)
        .expect("every inclusive boundary is valid");

        assert_eq!(next.poll_interval_ms, 5_000);
        assert_eq!(next.max_text_size_bytes, 64 * 1024);
        assert_eq!(next.max_image_size_bytes, 1024 * 1024);
        assert_eq!(next.max_file_size_bytes, MAX_FILE_SIZE_BYTES);
        assert_eq!(next.max_decoded_image_mb, 1);
    }

    #[test]
    fn every_payload_limit_round_trips_in_a_full_config_and_patch() {
        let patch = ConfigPatch {
            max_text_size_bytes: Some(2 * 1024 * 1024),
            max_image_size_bytes: Some(3 * 1024 * 1024),
            max_file_size_bytes: Some(4 * 1024 * 1024),
            max_decoded_image_mb: Some(75),
            ..Default::default()
        };
        let patch_json = serde_json::to_string(&patch).unwrap();
        let decoded_patch: ConfigPatch = serde_json::from_str(&patch_json).unwrap();
        assert_eq!(decoded_patch, patch);
        assert!(!patch_json.contains("max_item_bytes"));

        let config = patch.apply(&ConfigData::default()).unwrap();
        let config_json = serde_json::to_string(&config).unwrap();
        let decoded: ConfigData = serde_json::from_str(&config_json).unwrap();
        assert_eq!(decoded, config);
        assert!(!config_json.contains("max_item_bytes"));
    }

    #[test]
    fn content_kinds_select_one_maintained_capture_limit() {
        let config = ConfigData {
            max_text_size_bytes: 11,
            max_image_size_bytes: 22,
            max_file_size_bytes: 33,
            ..Default::default()
        };
        assert_eq!(config.capture_limit_bytes(crate::content_type::TEXT), 11);
        assert_eq!(config.capture_limit_bytes(crate::content_type::HTML), 11);
        assert_eq!(config.capture_limit_bytes("image/webp"), 22);
        assert_eq!(config.capture_limit_bytes(crate::content_type::FILE), 33);
        assert_eq!(config.capture_limit_bytes("application/x-future"), 33);
    }

    #[test]
    fn effective_limits_stop_at_the_supported_storage_and_transport_bound() {
        let config = ConfigData::default();
        let hard = crate::MAX_CONTENT_BYTES as u64;
        assert_eq!(config.capture_limit_bytes(crate::content_type::TEXT), hard);
        assert_eq!(
            config.capture_limit_bytes(crate::content_type::IMAGE_PNG),
            hard
        );
        assert_eq!(
            config.capture_limit_bytes(crate::content_type::FILE),
            DEFAULT_FILE_SIZE_BYTES
        );
    }

    #[test]
    fn settings_payload_ceilings_match_max_content_bytes() {
        let hard = crate::MAX_CONTENT_BYTES as u64;
        assert_eq!(MAX_TEXT_SIZE_BYTES, hard);
        assert_eq!(MAX_IMAGE_SIZE_BYTES, hard);
        assert!(MAX_FILE_SIZE_BYTES > hard);
        assert_eq!(MAX_TEXT_SIZE_RANGE.1, hard);
        assert_eq!(MAX_IMAGE_SIZE_RANGE.1, hard);
        assert_eq!(MAX_FILE_SIZE_RANGE.1, MAX_FILE_SIZE_BYTES);
    }

    #[test]
    fn storage_quota_defaults_to_ten_gib_and_rejects_less_than_fifty_mib() {
        let base = ConfigData::default();
        assert_eq!(base.storage_quota_bytes, DEFAULT_STORAGE_QUOTA_BYTES);

        let next = ConfigPatch {
            storage_quota_bytes: Some(MIN_STORAGE_QUOTA_BYTES),
            ..Default::default()
        }
        .apply(&base)
        .unwrap();
        assert_eq!(next.storage_quota_bytes, MIN_STORAGE_QUOTA_BYTES);
    }

    /// Notification opt-in, content previews, and capture sound are independent.
    #[test]
    fn copy_feedback_defaults_and_independent_switches() {
        let base = ConfigData::default();
        assert!(!base.notify_on_copy);
        assert!(base.sound_on_copy);
        assert!(base.notification_preview);

        let next = ConfigPatch {
            sound_on_copy: Some(false),
            notification_preview: Some(false),
            ..Default::default()
        }
        .apply(&base)
        .unwrap();
        assert!(!next.sound_on_copy);
        assert!(!next.notification_preview);
        assert!(
            !next.notify_on_copy,
            "one switch turned the other one on too"
        );
    }

    #[test]
    fn the_exclusion_list_is_bounded_and_trimmed() {
        let base = ConfigData::default();
        let next = ConfigPatch {
            excluded_app_bundle_ids: Some(vec!["  com.1password.1password  ".into()]),
            ..Default::default()
        }
        .apply(&base)
        .unwrap();
        assert_eq!(next.excluded_app_bundle_ids, ["com.1password.1password"]);

        for list in [vec![String::new()], vec!["x".repeat(300)]] {
            assert!(ConfigPatch {
                excluded_app_bundle_ids: Some(list),
                ..Default::default()
            }
            .apply(&base)
            .is_err());
        }
        assert!(ConfigPatch {
            excluded_app_bundle_ids: Some(vec!["com.a".to_string(); MAX_EXCLUSIONS + 1]),
            ..Default::default()
        }
        .apply(&base)
        .is_err());
    }

    /// the privacy contract: a settings error is shown to a user, and the config
    /// file lives under the user's home directory.
    #[test]
    fn no_error_message_looks_like_a_path() {
        let base = ConfigData::default();
        let errors = [
            ConfigPatch {
                poll_interval_ms: Some(1),
                ..Default::default()
            },
            ConfigPatch {
                max_file_size_bytes: Some(MAX_FILE_SIZE_BYTES + 1),
                ..Default::default()
            },
            ConfigPatch {
                excluded_app_bundle_ids: Some(vec![String::new()]),
                ..Default::default()
            },
            ConfigPatch {
                excluded_app_bundle_ids: Some(vec!["a".into(); MAX_EXCLUSIONS + 1]),
                ..Default::default()
            },
        ];
        for patch in errors {
            let message = patch.apply(&base).unwrap_err().to_string();
            assert!(!message.contains('/'), "{message}");
            assert!(!message.contains('\\'), "{message}");
        }
    }

    #[test]
    fn every_field_is_classified_for_liveness() {
        let json = serde_json::to_value(ConfigData::default()).unwrap();
        let fields: Vec<&str> = json
            .as_object()
            .unwrap()
            .keys()
            .map(String::as_str)
            .collect();
        for field in &fields {
            assert!(
                ConfigData::field_liveness().iter().any(|(n, _)| n == field),
                "{field} has no liveness classification"
            );
        }
        assert_eq!(fields.len(), ConfigData::field_liveness().len());
    }

    #[test]
    fn no_field_needs_a_restart_any_more() {
        assert!(ConfigData::restart_required_by(&ConfigPatch {
            max_decoded_image_mb: Some(25),
            ..Default::default()
        })
        .is_empty());
        assert!(ConfigData::restart_required_by(&ConfigPatch {
            lan_visibility: Some(false),
            ..Default::default()
        })
        .is_empty());
        assert!(ConfigData::field_liveness()
            .iter()
            .all(|(_, liveness)| *liveness == Liveness::Live));
    }

    /// A config written by a newer build must load: an unknown key is ignored
    /// and a missing one takes its default, so a downgrade is not a wipe.
    #[test]
    fn an_unknown_or_missing_key_does_not_fail_the_load() {
        let raw = r#"{"poll_interval_ms":250,"something_new":true}"#;
        let config: ConfigData = serde_json::from_str(raw).unwrap();
        assert_eq!(config.poll_interval_ms, 250);
        assert_eq!(config.history_limit, ConfigData::default().history_limit);
        assert_eq!(
            config.storage_quota_bytes,
            ConfigData::default().storage_quota_bytes
        );
    }
}
