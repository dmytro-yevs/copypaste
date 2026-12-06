//! Scheduled portable backups: how often, into which folder, and how many
//! copies stay there.

use serde::{Deserialize, Serialize};

use crate::config::{valid_save_folder, ConfigError};

/// Fewest and most scheduled copies kept in the folder.
pub const BACKUP_KEEP: (u32, u32) = (1, 50);

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum BackupInterval {
    #[default]
    Off,
    Daily,
    Weekly,
}

impl BackupInterval {
    /// Milliseconds between copies; `None` when off.
    #[must_use]
    pub fn period_ms(self) -> Option<i64> {
        match self {
            Self::Off => None,
            Self::Daily => Some(86_400_000),
            Self::Weekly => Some(7 * 86_400_000),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(default)]
pub struct BackupSchedule {
    pub interval: BackupInterval,
    /// An absolute path or an Android tree URI; empty while off.
    pub folder: String,
    pub keep: u32,
}

impl Default for BackupSchedule {
    fn default() -> Self {
        Self {
            interval: BackupInterval::Off,
            folder: String::new(),
            keep: 7,
        }
    }
}

impl BackupSchedule {
    /// # Errors
    ///
    /// The field that is out of bounds; a running schedule needs a folder.
    pub fn validate(&self) -> Result<(), ConfigError> {
        if !valid_save_folder(&self.folder)
            || (self.interval != BackupInterval::Off && self.folder.is_empty())
        {
            return Err(ConfigError::BadEntry {
                field: "backup_schedule.folder",
            });
        }
        if self.keep < BACKUP_KEEP.0 || self.keep > BACKUP_KEEP.1 {
            return Err(ConfigError::OutOfRange {
                field: "backup_schedule.keep",
                min: BACKUP_KEEP.0.to_string(),
                max: BACKUP_KEEP.1.to_string(),
            });
        }
        Ok(())
    }
}

/// A new schedule. `passphrase` replaces the key copies are sealed with; a
/// running schedule needs one the first time.
#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct BackupScheduleChange {
    pub schedule: BackupSchedule,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub passphrase: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Default, Serialize, Deserialize)]
pub struct BackupScheduleState {
    pub schedule: BackupSchedule,
    /// A key is stored, so copies can be written without asking.
    pub has_key: bool,
    pub last_backup_at: Option<i64>,
    /// The last scheduled copy could not be written.
    #[serde(default)]
    pub last_failed: bool,
}

/// What the app tells the runtime about its lock.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum AppLockAction {
    /// The device owner just verified.
    Unlock,
    /// The app is in use, which keeps an open lock from running out.
    Activity,
    /// Lock now, for example after the idle time passed in an open window.
    Lock,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_running_schedule_needs_a_folder_and_a_bounded_count() {
        assert!(BackupSchedule::default().validate().is_ok());
        let daily = BackupSchedule {
            interval: BackupInterval::Daily,
            folder: String::new(),
            keep: 7,
        };
        assert!(daily.validate().is_err());
        let folder = if cfg!(windows) {
            "C:\\Backups"
        } else {
            "/backups"
        };
        assert!(BackupSchedule {
            folder: folder.into(),
            ..daily.clone()
        }
        .validate()
        .is_ok());
        assert!(BackupSchedule {
            folder: folder.into(),
            keep: 0,
            ..daily
        }
        .validate()
        .is_err());
    }
}
