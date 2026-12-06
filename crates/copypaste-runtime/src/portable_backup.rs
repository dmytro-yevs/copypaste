//! Portable backups on request and on a schedule, and the app lock.
//!
//! A scheduled copy is due one interval after the last one. It runs from the
//! deadline task, which picks up a due copy at start, on resume and after a
//! quiet spell, so a daily copy holds no timer of its own. The key copies are
//! sealed with is derived once from the passphrase and kept in the encrypted
//! store; the folder keeps at most the chosen number of copies, oldest go
//! first, and only copies this device wrote are ever removed.

use std::time::Instant;

use copypaste_core::history_error::HistoryError;
use copypaste_core::portable_backup;
use copypaste_core::portable_backup::SealKey;
use copypaste_core::transfer::SecretRows;
use copypaste_ipc::{
    AppLockAction, BackupData, BackupSchedule, BackupScheduleChange, BackupScheduleState,
    ErrorCode, Method, Response, ResponseData, TransferProgress,
};
use serde::{Deserialize, Serialize};

use crate::deadlines::DeadlineKey;
use crate::Runtime;

const KEY_SCHEDULE: &str = "backup_schedule";
/// Hex of the salt followed by the derived key.
const KEY_SEAL: &str = "backup_schedule_key";
const KEY_LAST: &str = "backup_schedule_last";
/// Locations of the copies this device wrote, oldest first.
const KEY_FILES: &str = "backup_schedule_files";
const DEADLINE_OWNER: &str = "scheduled_backup";
const APP_LOCK_OWNER: &str = "app_lock";
/// A failed copy is tried again after this long rather than a whole interval.
const RETRY_MS: i64 = 60 * 60 * 1000;

#[derive(Default, Serialize, Deserialize)]
struct LastRun {
    at: Option<i64>,
    failed: bool,
}

impl Runtime {
    /// A backup any device opens with `passphrase`.
    pub(crate) fn portable_backup(
        &self,
        id: u64,
        dest_path: &str,
        passphrase: &str,
        secrets: SecretRows,
        on_progress: impl FnMut(TransferProgress) -> bool,
    ) -> Response {
        let result = portable_backup::seal_key(passphrase).and_then(|key| {
            portable_backup::backup_to_path(
                &self.store,
                &self.keyring,
                self.meta.device_id(),
                &self.settings.config(),
                &key,
                secrets,
                dest_path,
                on_progress,
            )
        });
        match result {
            Ok(size_bytes) => Response::ok(id, ResponseData::Backup(BackupData { size_bytes })),
            Err(error) => error.response(id),
        }
    }

    /// Merge a portable backup, then take on the settings it carried; for a
    /// client other than the app, only those it could set itself.
    pub(crate) fn portable_restore(
        &self,
        id: u64,
        src_path: &str,
        passphrase: &str,
        is_app: &mut dyn FnMut() -> bool,
        on_progress: impl FnMut(TransferProgress) -> bool,
    ) -> Response {
        let started = copypaste_core::now_ms();
        let restored = match portable_backup::restore_from_path(
            &self.store,
            &self.keyring,
            self.meta.device_id(),
            &self.settings.config(),
            src_path,
            passphrase,
            on_progress,
        ) {
            Ok(restored) => restored,
            Err(error) => return error.response(id),
        };
        if let Some(patch) = &restored.settings {
            let applied = self
                .client_gate(
                    id,
                    &Method::SetConfig {
                        patch: patch.clone(),
                    },
                    is_app,
                )
                .unwrap_or_else(|| self.set_config(id, patch));
            if !applied.ok {
                tracing::warn!("the settings a portable backup carried were not applied");
            }
        }
        if restored.records > 0 {
            self.note_local_change_since(restored.floor.map_or(started, |at| at.min(started)));
        }
        Response::ok(id, ResponseData::Count(restored.records))
    }

    /// Read the schedule, or replace it and the key its copies use.
    pub(crate) fn backup_schedule(
        &self,
        id: u64,
        change: Option<BackupScheduleChange>,
    ) -> Response {
        if let Some(change) = change {
            if let Err(error) = change.schedule.validate() {
                return Response::err(id, ErrorCode::InvalidRequest, error.to_string());
            }
            if let Some(passphrase) = change.passphrase.as_deref() {
                let key = match portable_backup::seal_key(passphrase) {
                    Ok(key) => key,
                    Err(error) => return error.response(id),
                };
                let stored = portable_backup::encode_key(&key);
                if let Err(error) = self.store.set_state(KEY_SEAL, &stored) {
                    tracing::warn!(?error, "the scheduled backup key could not be saved");
                    return HistoryError::Backup.response(id);
                }
            }
            let running = change.schedule.interval.period_ms().is_some();
            if running && self.seal_key().is_none() {
                return HistoryError::WeakBackupPassphrase.response(id);
            }
            let encoded = serde_json::to_string(&change.schedule).unwrap_or_default();
            if let Err(error) = self.store.set_state(KEY_SCHEDULE, &encoded) {
                tracing::warn!(?error, "the backup schedule could not be saved");
                return HistoryError::Backup.response(id);
            }
            self.arm_scheduled_backup();
        }
        Response::ok(
            id,
            ResponseData::BackupSchedule(self.backup_schedule_state()),
        )
    }

    fn backup_schedule_state(&self) -> BackupScheduleState {
        let last = self.last_run();
        BackupScheduleState {
            schedule: self.schedule(),
            has_key: self.seal_key().is_some(),
            last_backup_at: last.at,
            last_failed: last.failed,
        }
    }

    fn schedule(&self) -> BackupSchedule {
        self.read_state(KEY_SCHEDULE).unwrap_or_default()
    }

    fn last_run(&self) -> LastRun {
        self.read_state(KEY_LAST).unwrap_or_default()
    }

    fn read_state<T: for<'de> Deserialize<'de>>(&self, key: &str) -> Option<T> {
        let raw = self.store.state(key).ok().flatten()?;
        serde_json::from_str(&raw).ok()
    }

    fn seal_key(&self) -> Option<SealKey> {
        let raw = self.store.state(KEY_SEAL).ok().flatten()?;
        portable_backup::decode_key(&raw)
    }

    /// Put the next scheduled copy on the deadline task, or take it off.
    pub(crate) fn arm_scheduled_backup(&self) {
        let key = DeadlineKey::new(DEADLINE_OWNER, "");
        let Some(period) = self.schedule().interval.period_ms() else {
            self.deadlines.cancel(&key);
            return;
        };
        let last = self.last_run();
        let due = match last.at {
            Some(at) if last.failed => at.saturating_add(RETRY_MS),
            Some(at) => at.saturating_add(period),
            None => self.deadlines.now(),
        };
        self.deadlines
            .schedule(key, due, Box::new(Runtime::run_scheduled_backup));
    }

    fn run_scheduled_backup(&self) {
        let schedule = self.schedule();
        if schedule.interval.period_ms().is_none() {
            return;
        }
        let now = copypaste_core::now_ms();
        let result = match self.seal_key() {
            Some(key) => portable_backup::backup_to_folder(
                &self.store,
                &self.keyring,
                self.meta.device_id(),
                &self.settings.config(),
                &key,
                &schedule.folder,
                &backup_name(now),
                &self.data_dir,
            ),
            None => Err(HistoryError::WeakBackupPassphrase),
        };
        let failed = match result {
            Ok(location) => {
                self.keep_newest(location, schedule.keep);
                false
            }
            Err(error) => {
                tracing::warn!(?error, "a scheduled backup failed");
                true
            }
        };
        let last = serde_json::to_string(&LastRun {
            at: Some(now),
            failed,
        })
        .unwrap_or_default();
        if let Err(error) = self.store.set_state(KEY_LAST, &last) {
            tracing::warn!(?error, "the scheduled backup time could not be saved");
        }
        self.arm_scheduled_backup();
    }

    /// Record a new copy and remove the oldest beyond `keep`.
    fn keep_newest(&self, location: String, keep: u32) {
        let mut files: Vec<String> = self.read_state(KEY_FILES).unwrap_or_default();
        files.push(location);
        let excess = files.len().saturating_sub(keep as usize);
        for old in files.drain(..excess) {
            portable_backup::remove_backup(&old);
        }
        let encoded = serde_json::to_string(&files).unwrap_or_default();
        if let Err(error) = self.store.set_state(KEY_FILES, &encoded) {
            tracing::warn!(?error, "the scheduled backup list could not be saved");
        }
    }

    /// What the app reports about its lock, answered as the spoiler state.
    pub(crate) fn app_lock(&self, id: u64, action: AppLockAction) -> Response {
        let now = Instant::now();
        let changed = match action {
            AppLockAction::Unlock => self.spoilers.unlock_app(now),
            AppLockAction::Activity => {
                self.spoilers.use_app(self.settings.get().app_lock, now);
                false
            }
            AppLockAction::Lock => self.spoilers.lock_app(),
        };
        if changed {
            self.note_remote_change();
        }
        if action != AppLockAction::Lock {
            self.arm_app_lock_expiry();
        }
        let unlock = self.settings.get().secret_unlock;
        self.spoiler_reply(id, self.spoilers.snapshot(unlock, now))
    }
}

impl Runtime {
    /// Wake every surface when an idle lock runs out, so an open window
    /// locks without a timer of its own.
    fn arm_app_lock_expiry(&self) {
        let key = DeadlineKey::new(APP_LOCK_OWNER, "");
        let Some(idle) = self.settings.get().app_lock.idle() else {
            self.deadlines.cancel(&key);
            return;
        };
        let idle_ms = i64::try_from(idle.as_millis()).unwrap_or(i64::MAX);
        let at = self
            .deadlines
            .now()
            .saturating_add(idle_ms)
            .saturating_add(1_000);
        self.deadlines.schedule(
            key,
            at,
            Box::new(|runtime: &Runtime| {
                let lock = runtime.settings.get().app_lock;
                if runtime.spoilers.app_locked(lock, Instant::now()) {
                    runtime.note_remote_change();
                }
            }),
        );
    }
}

/// A sortable local-time name, unique to the second.
fn backup_name(now_ms: i64) -> String {
    let stamp = jiff::Timestamp::from_millisecond(now_ms)
        .map(|at| {
            at.to_zoned(jiff::tz::TimeZone::system())
                .strftime("%Y-%m-%d %H-%M-%S")
                .to_string()
        })
        .unwrap_or_else(|_| now_ms.to_string());
    format!("CopyPaste {stamp}.{}", portable_backup::EXTENSION)
}
