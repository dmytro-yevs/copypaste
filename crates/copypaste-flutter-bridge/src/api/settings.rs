//! Runtime settings: capture limits, retention, sync transport, file
//! handling, notifications and the log level.

use copypaste_ipc::{Method, ResponseData};

use super::RuntimeError;
use crate::client;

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
    /// Zero keeps every item.
    pub history_limit: u32,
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
    pub secret_unlock: RuntimeSecretUnlock,
    pub app_lock: RuntimeAppLock,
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

/// When secret clips ask the device owner to verify.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RuntimeSecretUnlock {
    Always,
    Session,
    OneMinute,
    FiveMinutes,
    FifteenMinutes,
    ThirtyMinutes,
    OneHour,
    Never,
}

impl From<copypaste_ipc::SecretUnlock> for RuntimeSecretUnlock {
    fn from(unlock: copypaste_ipc::SecretUnlock) -> Self {
        use copypaste_ipc::SecretUnlock as S;
        match unlock {
            S::Always => Self::Always,
            S::Session => Self::Session,
            S::OneMinute => Self::OneMinute,
            S::FiveMinutes => Self::FiveMinutes,
            S::FifteenMinutes => Self::FifteenMinutes,
            S::ThirtyMinutes => Self::ThirtyMinutes,
            S::OneHour => Self::OneHour,
            S::Never => Self::Never,
        }
    }
}

impl From<RuntimeSecretUnlock> for copypaste_ipc::SecretUnlock {
    fn from(unlock: RuntimeSecretUnlock) -> Self {
        use RuntimeSecretUnlock as R;
        match unlock {
            R::Always => Self::Always,
            R::Session => Self::Session,
            R::OneMinute => Self::OneMinute,
            R::FiveMinutes => Self::FiveMinutes,
            R::FifteenMinutes => Self::FifteenMinutes,
            R::ThirtyMinutes => Self::ThirtyMinutes,
            R::OneHour => Self::OneHour,
            R::Never => Self::Never,
        }
    }
}

/// When opening the app or Quick Paste asks the device owner to verify.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RuntimeAppLock {
    Off,
    Immediately,
    OneMinute,
    FiveMinutes,
    FifteenMinutes,
    OneHour,
}

impl From<copypaste_ipc::AppLock> for RuntimeAppLock {
    fn from(lock: copypaste_ipc::AppLock) -> Self {
        use copypaste_ipc::AppLock as L;
        match lock {
            L::Off => Self::Off,
            L::Immediately => Self::Immediately,
            L::OneMinute => Self::OneMinute,
            L::FiveMinutes => Self::FiveMinutes,
            L::FifteenMinutes => Self::FifteenMinutes,
            L::OneHour => Self::OneHour,
        }
    }
}

impl From<RuntimeAppLock> for copypaste_ipc::AppLock {
    fn from(lock: RuntimeAppLock) -> Self {
        use RuntimeAppLock as R;
        match lock {
            R::Off => Self::Off,
            R::Immediately => Self::Immediately,
            R::OneMinute => Self::OneMinute,
            R::FiveMinutes => Self::FiveMinutes,
            R::FifteenMinutes => Self::FifteenMinutes,
            R::OneHour => Self::OneHour,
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
    pub history_limit: Option<u32>,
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
    pub secret_unlock: Option<RuntimeSecretUnlock>,
    pub app_lock: Option<RuntimeAppLock>,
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
            history_limit: patch.history_limit,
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
            secret_unlock: patch.secret_unlock.map(Into::into),
            app_lock: patch.app_lock.map(Into::into),
            ..Default::default()
        },
    })
    .await?;
    match response.data {
        Some(ResponseData::Config(applied)) => Ok(runtime_settings(applied)),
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
        history_limit: config.history_limit,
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
        secret_unlock: config.secret_unlock.into(),
        app_lock: config.app_lock.into(),
    }
}

pub(super) fn runtime_settings_health(
    health: copypaste_ipc::SettingsHealth,
) -> RuntimeSettingsHealth {
    RuntimeSettingsHealth {
        record_unreadable: health.record_unreadable,
        unreadable_fields: health.unreadable_fields,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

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
    fn settings_health_maps_for_the_flutter_status_surface() {
        let health = runtime_settings_health(copypaste_ipc::SettingsHealth {
            record_unreadable: false,
            unreadable_fields: vec!["skip_secret".into()],
        });

        assert!(!health.record_unreadable);
        assert_eq!(health.unreadable_fields, ["skip_secret"]);
    }
}
