//! What a sender other than the CopyPaste app may take while secrets are
//! locked.
//!
//! The app verifies the device owner itself before it shows or uses a secret,
//! so it is trusted with one. Any other local client gets a secret clip only
//! while the configured unlock is open or the clip is revealed, and it cannot
//! change the settings that decide what is protected. A host settles whether
//! a sender is the app only when a request reaches one of these refusals.

use std::time::Instant;

use copypaste_core::storage::paste_queue::QueueSourceKind;
use copypaste_core::transfer::SecretRows;
use copypaste_core::StoreError;
use copypaste_ipc::clips::ClipOp;
use copypaste_ipc::device_sync::DeviceSyncSettings;
use copypaste_ipc::paste_queue::{PasteQueueOp, QueueSource};
use copypaste_ipc::transforms::{TransformOp, TransformSource};
use copypaste_ipc::{ConfigData, ConfigPatch, ErrorCode, Method, Response};

use crate::messages::{storage_error, MSG_APP_SETTING, MSG_SECRET_LOCKED};
use crate::Runtime;

impl Runtime {
    /// The refusal `method` gets unless `is_app` says the sender is the app.
    /// `is_app` runs only when there is something to refuse.
    pub(crate) fn client_gate(
        &self,
        id: u64,
        method: &Method,
        is_app: &mut dyn FnMut() -> bool,
    ) -> Option<Response> {
        let refusal = match method {
            Method::SetConfig { patch } => protected_change(&self.settings.get(), patch)
                .then(|| Response::err(id, ErrorCode::Forbidden, MSG_APP_SETTING)),
            method => match self.locked_secret_in(method) {
                Ok(false) => None,
                Ok(true) => Some(Response::err(
                    id,
                    ErrorCode::SecretLocked,
                    MSG_SECRET_LOCKED,
                )),
                Err(error) => Some(storage_error(id, "secret_access", &error)),
            },
        };
        refusal.filter(|_| !is_app())
    }

    /// An export carries secret plaintext only for the app or while the
    /// unlock is open.
    pub(crate) fn export_secrets(&self, is_app: &mut dyn FnMut() -> bool) -> SecretRows {
        if self.secrets_locked() && !is_app() {
            SecretRows::Omit
        } else {
            SecretRows::Include
        }
    }

    fn secrets_locked(&self) -> bool {
        self.spoilers
            .snapshot(self.settings.get().secret_unlock, Instant::now())
            .locked
    }

    /// Whether `method` would release or unmask a secret clip that is
    /// locked. Read from row metadata; nothing is decrypted.
    fn locked_secret_in(&self, method: &Method) -> Result<bool, StoreError> {
        match method {
            Method::Get { id }
            | Method::Copy { id }
            | Method::CopyPlainText { id }
            | Method::ImagePreview { id, .. }
            | Method::SaveFile { id, .. }
            | Method::SetSecret { id, secret: false }
            | Method::SetSpoilerRevealed {
                id: Some(id),
                revealed: true,
            } => self.locked_secret(id),
            Method::Clips {
                op: ClipOp::LatestFromOtherDevice { copy: true },
            } => match self.store.latest_from_other_device(self.meta.device_id())? {
                Some((item, _, _)) => self.locked_secret(&item),
                None => Ok(false),
            },
            Method::Transforms {
                op:
                    TransformOp::Preview { source, .. }
                    | TransformOp::Run { source, .. }
                    | TransformOp::Suggest { source },
            } => match source {
                TransformSource::Clip { id } => self.locked_secret(id),
                TransformSource::Clipboard => match self.store.newest_live_key()? {
                    Some((item, _)) => self.locked_secret(&item),
                    None => Ok(false),
                },
                TransformSource::Text { .. } => Ok(false),
            },
            Method::PasteQueue {
                op: PasteQueueOp::Add { sources },
            } => {
                for source in sources {
                    if let QueueSource::Clip { id } = source {
                        if self.locked_secret(id)? {
                            return Ok(true);
                        }
                    }
                }
                Ok(false)
            }
            // What a delivery takes is chosen inside it, so any queued secret
            // keeps another client from delivering while secrets are locked.
            Method::PasteQueue {
                op: PasteQueueOp::Deliver { .. },
            } => {
                if !self.secrets_locked() {
                    return Ok(false);
                }
                for entry in self.store.paste_queue_entries()? {
                    if entry.source == QueueSourceKind::SecretSnapshot {
                        return Ok(true);
                    }
                    if let Some(clip) = &entry.clip_id {
                        if self.is_secret(clip)? {
                            return Ok(true);
                        }
                    }
                }
                Ok(false)
            }
            _ => Ok(false),
        }
    }

    fn locked_secret(&self, item_id: &str) -> Result<bool, StoreError> {
        if !self.is_secret(item_id)? {
            return Ok(false);
        }
        let snapshot = self
            .spoilers
            .snapshot(self.settings.get().secret_unlock, Instant::now());
        Ok(snapshot.locked && !snapshot.revealed_ids.iter().any(|id| id == item_id))
    }

    fn is_secret(&self, item_id: &str) -> Result<bool, StoreError> {
        Ok(self
            .store
            .live_clipboard_privacy(item_id)?
            .is_some_and(|privacy| privacy.secret))
    }
}

/// Whether `patch` changes what protects history, which only the app may do.
/// Turning sync, instant clipboard or automatic downloads off, and pausing
/// sync, stay open to every client.
fn protected_change(current: &ConfigData, patch: &ConfigPatch) -> bool {
    fn changes<T: PartialEq>(value: Option<&T>, current: &T) -> bool {
        value.is_some_and(|value| value != current)
    }
    let enables = |value: Option<bool>, current: bool| value == Some(true) && !current;
    changes(patch.secret_unlock.as_ref(), &current.secret_unlock)
        || changes(patch.skip_secret.as_ref(), &current.skip_secret)
        || changes(patch.skip_transient.as_ref(), &current.skip_transient)
        || changes(patch.relay_url.as_ref(), &current.relay_url)
        || changes(patch.file_save_folder.as_ref(), &current.file_save_folder)
        || changes(patch.log_level.as_ref(), &current.log_level)
        || enables(patch.sync_enabled, current.sync_enabled)
        || enables(patch.instant_clipboard, current.instant_clipboard)
        || enables(patch.auto_download_files, current.auto_download_files)
        || patch
            .device_sync
            .as_ref()
            .is_some_and(|after| without_pauses(after) != without_pauses(&current.device_sync))
}

/// The sync policy with every pause lifted, so two policies that differ only
/// in what is paused compare equal.
fn without_pauses(policy: &DeviceSyncSettings) -> DeviceSyncSettings {
    let mut policy = policy.clone();
    policy.paused = false;
    policy.devices.retain(|_, device| {
        device.paused = false;
        *device != Default::default()
    });
    policy
}
