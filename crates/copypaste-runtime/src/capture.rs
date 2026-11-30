//! The capture pipeline: text, SMS codes, images and files a platform host
//! captured, through capture admission and content rules into the
//! encrypted history. SMS codes skip the rules and are always secrets.

use std::sync::atomic::Ordering;
use std::sync::Arc;

use copypaste_core::{now_ms, ClipboardPayload};

use crate::capture_admission::{CaptureAdmission, CaptureKind, CaptureScope};
use crate::{CaptureDecision, CapturePlan, CaptureSubject, Runtime, RuntimeError, WriteOptions};

/// Outcome for one SMS inbox row. Android advances its durable inbox cursor
/// only for terminal outcomes, so a temporary host or storage failure leaves
/// the row available for the next existing inbox scan.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum SmsCaptureOutcome {
    Captured,
    Ignored,
    Retry,
}

/// Where captured text came from, which decides how it is stored.
#[derive(Clone, Copy, Debug, Eq, PartialEq)]
enum TextOrigin {
    /// The system clipboard or an explicit share: content rules run.
    Clipboard,
    /// A code a module recognized in an SMS: no rules, always a secret.
    SmsCode,
}

/// One file of a native file capture; `size_bytes` is required for `content://`.
pub struct CaptureFile<'a> {
    pub filename: &'a str,
    pub mime_type: &'a str,
    pub reference: &'a str,
    pub size_bytes: u64,
}

/// Optional application identity captured by a native host with the payload.
pub struct CaptureSourceApp {
    pub bundle_id: String,
    pub name: Option<String>,
    pub icon: Option<copypaste_core::SourceAppIconMetadata>,
}

impl Runtime {
    pub fn capture_revision(&self) -> u64 {
        self.capture_revision.load(Ordering::Acquire)
    }

    pub fn capture_running(&self) -> bool {
        self.capture_running.load(Ordering::Acquire)
    }

    pub fn set_capture_running(&self, running: bool) {
        if self.capture_running.swap(running, Ordering::AcqRel) != running {
            self.note_capture_state_changed();
        }
    }

    /// Returns a policy snapshot for status presentation, never read authority.
    #[must_use]
    pub fn implicit_capture_allowed(&self) -> bool {
        let settings = self.settings.get();
        !settings.private_mode && settings.excluded_app_bundle_ids.is_empty()
    }

    pub fn capture_admission(&self) -> &CaptureAdmission {
        &self.settings.capture
    }

    /// Records text captured by an in-process platform host.
    ///
    /// Android owns the permission and clipboard-read mechanics. The shared
    /// runtime remains the only owner of encryption, deduplication, retention,
    /// exclusions and History change events.
    pub fn capture_text(&self, content: &str) -> Result<(), RuntimeError> {
        self.capture_text_with_policy(content, false).map(|_| ())
    }

    /// Records text from an explicit Android Share or Process Text action.
    pub fn capture_explicit_text(&self, content: &str) -> Result<(), RuntimeError> {
        self.capture_text_with_policy(content, true).map(|_| ())
    }

    /// Captures text and returns the id of the history item that holds it.
    pub(crate) fn capture_text_with_policy(
        &self,
        content: &str,
        explicit: bool,
    ) -> Result<String, RuntimeError> {
        let host = self
            .capture_admission()
            .open_host(if explicit {
                CaptureKind::Explicit
            } else {
                CaptureKind::Implicit
            })
            .ok_or(RuntimeError::CaptureRefused)?;
        let result = self
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .ok_or(RuntimeError::CaptureRefused)
            .and_then(|token| {
                let result = self
                    .capture_text_item(token, content, TextOrigin::Clipboard)
                    .map(|(id, _)| id);
                self.capture_admission().abandon(token);
                result
            });
        let _ = self.capture_admission().revoke_host(host);
        result
    }

    /// Returns the privacy the capture was committed with, so a native host
    /// can hide its own preview of a secret exactly as the app does.
    pub fn capture_text_operation(
        &self,
        token: u64,
        content: &str,
    ) -> Result<copypaste_ipc::ClipboardPrivacy, RuntimeError> {
        self.capture_text_item(token, content, TextOrigin::Clipboard)
            .map(|(_, privacy)| privacy)
    }

    /// Content rules run on clipboard captures; a module's capture skips them.
    fn capture_text_item(
        &self,
        token: u64,
        content: &str,
        origin: TextOrigin,
    ) -> Result<(String, copypaste_ipc::ClipboardPrivacy), RuntimeError> {
        let mut permit = self
            .capture_admission()
            .acquire(token, CaptureScope::Commit)
            .ok_or(RuntimeError::CaptureRefused)?;
        let created_at = now_ms();
        let plan = match origin {
            TextOrigin::Clipboard => match self.evaluate_capture(&CaptureSubject {
                text: Some(content),
                content_type: copypaste_ipc::content_type::TEXT,
                byte_len: content.len() as u64,
                source_app: None,
                source_app_name: None,
                privacy: permit.privacy,
                created_at,
            }) {
                CaptureDecision::Skip => return Err(RuntimeError::CaptureRefused),
                CaptureDecision::Store(plan) => plan,
            },
            // Marked like a detected credential, so the producer-hint gate
            // that refuses secrets does not drop the code.
            TextOrigin::SmsCode => CapturePlan::concealed(),
        };
        let content = plan.text(content);
        // Detection only marks the item; producer markers alone gate capture.
        let detected =
            copypaste_core::classify_credentials(copypaste_ipc::content_type::TEXT, content)
                .unwrap_or_default();
        let settings = &permit.config;
        let privacy_metadata = plan.metadata((!permit.privacy.is_empty()).then_some(
            copypaste_core::PayloadMetadata {
                secret_override: None,
                privacy: permit.privacy,
                ..Default::default()
            },
        ));
        let ingested = copypaste_core::ingest::ingest_text_with_rules(
            &self.store,
            &self.keyring,
            content,
            copypaste_ipc::content_type::TEXT,
            created_at,
            None,
            None,
            privacy_metadata.as_ref(),
            settings,
            || self.settings.config(),
            plan.effects(),
        )
        .map_err(|_| RuntimeError::Capture)?;
        let privacy = permit.privacy.union(detected);
        let privacy = copypaste_ipc::ClipboardPrivacy {
            secret: privacy.secret || plan.secret(),
            ..privacy
        };
        let item = ingested.into_item();
        self.note_capture(item.created_at, &item.id);
        permit.committed();
        self.finish_capture(&item.id, &plan);
        Ok((item.id, privacy))
    }

    pub fn has_sms_module(&self) -> Result<bool, copypaste_modules::ModuleError> {
        self.modules.has_sms_handler()
    }

    /// The SMS body is invocation-only. Only the recognized code enters the
    /// encrypted History, as a secret: masked, never indexed, synced only as
    /// secrets are, and concealed on the system clipboard. Publication holds
    /// the same admission scope used by native clipboard capture.
    pub fn capture_sms_operation(&self, token: u64, text: &str) -> SmsCaptureOutcome {
        let mut read = self.capture_admission().acquire(token, CaptureScope::Read);
        if read.is_none() {
            return if self.sms_capture_paused() {
                SmsCaptureOutcome::Ignored
            } else {
                SmsCaptureOutcome::Retry
            };
        }
        match self.modules.dispatch_sms(text, |code| {
            drop(read.take());
            self.publish_sms_code(token, code)
                .map_err(|_| copypaste_modules::ModuleError::State)?;
            Ok(())
        }) {
            Ok(true) => SmsCaptureOutcome::Captured,
            // No unique authentication code is a terminal result. Disabled
            // handlers also arrive here after the module lifecycle closes.
            Ok(false) => SmsCaptureOutcome::Ignored,
            Err(_) if self.sms_capture_paused() => SmsCaptureOutcome::Ignored,
            Err(_) => SmsCaptureOutcome::Retry,
        }
    }

    /// SMS monitoring deliberately discards messages received while private
    /// mode is on. Other admission failures are transient and must be retried.
    #[must_use]
    pub fn sms_capture_paused(&self) -> bool {
        self.settings.config().private_mode
    }

    pub(crate) fn publish_sms_code(&self, token: u64, code: &str) -> Result<(), RuntimeError> {
        let (item_id, privacy) = self.capture_text_item(token, code, TextOrigin::SmsCode)?;
        let completion = self
            .capture_admission()
            .acquire(token, CaptureScope::Completion)
            .ok_or(RuntimeError::CaptureRefused)?;
        self.host
            .write(
                &item_id,
                &ClipboardPayload::Text(code.to_owned().into()),
                copypaste_ipc::content_type::TEXT,
                WriteOptions::copy(privacy.secret || completion.privacy.secret),
            )
            .map_err(|_| RuntimeError::Capture)?;
        self.changes.clipboard.changed(Some(&item_id));
        Ok(())
    }

    /// Records an image or file captured by an in-process platform host.
    pub fn capture_binary(
        &self,
        bytes: &[u8],
        content_type: &str,
        filename: Option<&str>,
        source_reference: Option<&str>,
    ) -> Result<(), RuntimeError> {
        self.capture_binary_with_policy(bytes, content_type, filename, source_reference, false)
    }

    /// Records a binary value from an explicit Android Share action.
    pub fn capture_explicit_binary(
        &self,
        bytes: &[u8],
        content_type: &str,
        filename: Option<&str>,
        source_reference: Option<&str>,
    ) -> Result<(), RuntimeError> {
        self.capture_binary_with_policy(bytes, content_type, filename, source_reference, true)
    }

    fn capture_binary_with_policy(
        &self,
        bytes: &[u8],
        content_type: &str,
        filename: Option<&str>,
        source_reference: Option<&str>,
        explicit: bool,
    ) -> Result<(), RuntimeError> {
        let host = self
            .capture_admission()
            .open_host(if explicit {
                CaptureKind::Explicit
            } else {
                CaptureKind::Implicit
            })
            .ok_or(RuntimeError::CaptureRefused)?;
        let result = self
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .ok_or(RuntimeError::CaptureRefused)
            .and_then(|token| {
                let result = self.capture_binary_operation(
                    token,
                    bytes,
                    content_type,
                    filename,
                    source_reference,
                    None,
                );
                self.capture_admission().abandon(token);
                result
            });
        let _ = self.capture_admission().revoke_host(host);
        result
    }

    pub fn capture_binary_operation(
        &self,
        token: u64,
        bytes: &[u8],
        content_type: &str,
        filename: Option<&str>,
        source_reference: Option<&str>,
        source_app: Option<&CaptureSourceApp>,
    ) -> Result<(), RuntimeError> {
        if !content_type.starts_with("image/") {
            return self.capture_file_operation(
                token,
                bytes.len() as u64,
                filename.ok_or(RuntimeError::Capture)?,
                content_type,
                source_reference.ok_or(RuntimeError::Capture)?,
                source_app,
            );
        }
        let mut permit = self
            .capture_admission()
            .acquire(token, CaptureScope::Commit)
            .ok_or(RuntimeError::CaptureRefused)?;
        let created_at = now_ms();
        let plan = match self.evaluate_capture(&CaptureSubject {
            text: None,
            content_type,
            byte_len: bytes.len() as u64,
            source_app: source_app.map(|source| source.bundle_id.as_str()),
            source_app_name: source_app.and_then(|source| source.name.as_deref()),
            privacy: permit.privacy,
            created_at,
        }) {
            CaptureDecision::Skip => return Err(RuntimeError::CaptureRefused),
            CaptureDecision::Store(plan) => plan,
        };
        let settings = &permit.config;
        let metadata = copypaste_core::PayloadMetadata {
            credentials: false,
            secret_override: None,
            privacy: permit.privacy,
            file: None,
            source_app_icon: source_app.and_then(|source| source.icon.clone()),
        };
        let metadata = plan.metadata(
            (!metadata.privacy.is_empty()
                || metadata.file.is_some()
                || metadata.source_app_icon.is_some())
            .then_some(metadata),
        );
        let ingested = copypaste_core::ingest::ingest_binary_with_rules(
            &self.store,
            &self.keyring,
            bytes,
            content_type,
            created_at,
            source_app.map(|source| source.bundle_id.as_str()),
            source_app.and_then(|source| source.name.as_deref()),
            metadata.as_ref(),
            settings,
            Some(plan.effects()),
        )
        .map_err(|_| RuntimeError::Capture)?;
        let item = ingested.into_item();
        self.note_capture(item.created_at, &item.id);
        permit.committed();
        self.finish_capture(&item.id, &plan);
        Ok(())
    }

    pub fn capture_file_operation(
        &self,
        token: u64,
        size_bytes: u64,
        filename: &str,
        mime_type: &str,
        reference: &str,
        source_app: Option<&CaptureSourceApp>,
    ) -> Result<(), RuntimeError> {
        self.capture_file_set_operation(
            token,
            &[CaptureFile {
                filename,
                mime_type,
                reference,
                size_bytes,
            }],
            source_app,
        )
    }

    /// Store files copied or shared together as one clip, in order.
    pub fn capture_file_set_operation(
        &self,
        token: u64,
        files: &[CaptureFile<'_>],
        source_app: Option<&CaptureSourceApp>,
    ) -> Result<(), RuntimeError> {
        let mut permit = self
            .capture_admission()
            .acquire(token, CaptureScope::Commit)
            .ok_or(RuntimeError::CaptureRefused)?;
        let (first, more) = files.split_first().ok_or(RuntimeError::Capture)?;
        let file_metadata = |file: &CaptureFile<'_>| {
            copypaste_core::FileMetadata::with_source_reference(
                file.filename,
                file.mime_type,
                file.reference,
            )
            .ok_or(RuntimeError::Capture)
        };
        let metadata = file_metadata(first)?;
        let more = more
            .iter()
            .map(|file| Ok((file_metadata(file)?, Some(file.size_bytes))))
            .collect::<Result<Vec<_>, RuntimeError>>()?;
        let context = copypaste_core::PayloadMetadata {
            privacy: permit.privacy,
            source_app_icon: source_app.and_then(|source| source.icon.clone()),
            ..Default::default()
        };
        let reference = copypaste_core::file_reference::FileReference::prepare_set(
            first.reference,
            Some(first.size_bytes),
            more,
            permit.config.capture_limit_bytes("file"),
        )
        .map_err(|_| RuntimeError::Capture)?;
        let created_at = now_ms();
        let subject = copypaste_core::rules::apply::file_subject(&metadata);
        let plan = match self.evaluate_capture(&CaptureSubject {
            text: Some(&subject),
            content_type: copypaste_ipc::content_type::FILE,
            byte_len: reference.size(),
            source_app: source_app.map(|source| source.bundle_id.as_str()),
            source_app_name: source_app.and_then(|source| source.name.as_deref()),
            privacy: permit.privacy,
            created_at,
        }) {
            CaptureDecision::Skip => return Err(RuntimeError::CaptureRefused),
            CaptureDecision::Store(plan) => plan,
        };
        let context = plan.metadata(Some(context));
        let row = reference
            .publish_with_rules(
                &self.store,
                &self.keyring.item_key(),
                metadata,
                created_at,
                source_app.map(|source| source.bundle_id.as_str()),
                source_app.and_then(|source| source.name.as_deref()),
                context.as_ref(),
                &permit.config,
                false,
                Some(plan.effects()),
            )
            .map_err(|_| RuntimeError::Capture)?;
        let item = row.into_item();
        self.note_capture(item.created_at, &item.id);
        permit.committed();
        self.finish_capture(&item.id, &plan);
        Ok(())
    }
}
