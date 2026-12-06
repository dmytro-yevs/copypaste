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
                    .capture_text_item(token, content, TextOrigin::Clipboard, &[])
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
        self.capture_text_item(token, content, TextOrigin::Clipboard, &[])
            .map(|(_, privacy)| privacy)
    }

    /// Records one clipboard copy from every form the host read, through the
    /// selection every platform shares: the primary is stored and synced,
    /// the other forms ride along. Returns the committed privacy.
    pub fn capture_representations_operation(
        &self,
        token: u64,
        read: Vec<copypaste_core::Representation>,
    ) -> Result<copypaste_ipc::ClipboardPrivacy, RuntimeError> {
        let limits = copypaste_core::representations::Limits::new(&self.settings.config());
        let copypaste_core::representations::Assembled {
            primary, extras, ..
        } = copypaste_core::representations::assemble(read, limits)
            .ok_or(RuntimeError::CaptureRefused)?;
        if let Some(text) = primary.text() {
            return self
                .capture_text_item(token, text, TextOrigin::Clipboard, &extras)
                .map(|(_, privacy)| privacy);
        }
        self.capture_image_item(token, &primary.bytes, &primary.content_type, None, &extras)
    }

    /// Content rules run on clipboard captures; a module's capture skips them.
    fn capture_text_item(
        &self,
        token: u64,
        content: &str,
        origin: TextOrigin,
        extras: &[copypaste_core::Representation],
    ) -> Result<(String, copypaste_ipc::ClipboardPrivacy), RuntimeError> {
        let mut permit = self
            .capture_admission()
            .acquire(token, CaptureScope::Commit)
            .ok_or(RuntimeError::CaptureRefused)?;
        let source = permit.source.clone();
        let source_app = source.as_deref().map(|source| source.bundle_id.as_str());
        let source_app_name = source.as_deref().and_then(|source| source.name.as_deref());
        let source_app_icon = source.as_deref().and_then(|source| source.icon.clone());
        let created_at = now_ms();
        let plan = match origin {
            TextOrigin::Clipboard => match self.evaluate_capture(&CaptureSubject {
                text: Some(content),
                content_type: copypaste_ipc::content_type::TEXT,
                byte_len: content.len() as u64,
                source_app,
                source_app_name,
                privacy: permit.privacy,
                created_at,
                formatted: copypaste_core::representations::carries_formatting(extras),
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
        let privacy_metadata = plan.metadata(
            (!permit.privacy.is_empty() || source_app_icon.is_some()).then(|| {
                copypaste_core::PayloadMetadata {
                    secret_override: None,
                    privacy: permit.privacy,
                    source_app_icon,
                    ..Default::default()
                }
            }),
        );
        let ingested = copypaste_core::ingest::ingest_text_with_rules(
            &self.store,
            &self.keyring,
            content,
            copypaste_ipc::content_type::TEXT,
            created_at,
            source_app,
            source_app_name,
            privacy_metadata.as_ref(),
            settings,
            || self.settings.config(),
            plan.effects(),
            plan.extras(extras),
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

    fn publish_sms_code(&self, token: u64, code: &str) -> Result<(), RuntimeError> {
        let (item_id, privacy) = self.capture_text_item(token, code, TextOrigin::SmsCode, &[])?;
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
        self.capture_image_item(token, bytes, content_type, source_app, &[])
            .map(|_| ())
    }

    fn capture_image_item(
        &self,
        token: u64,
        bytes: &[u8],
        content_type: &str,
        source_app: Option<&CaptureSourceApp>,
        extras: &[copypaste_core::Representation],
    ) -> Result<copypaste_ipc::ClipboardPrivacy, RuntimeError> {
        let mut permit = self
            .capture_admission()
            .acquire(token, CaptureScope::Commit)
            .ok_or(RuntimeError::CaptureRefused)?;
        // The source admission checked outranks one the host reports at commit.
        let admitted = permit.source.clone();
        let source_app = admitted.as_deref().or(source_app);
        let created_at = now_ms();
        let plan = match self.evaluate_capture(&CaptureSubject {
            text: None,
            content_type,
            byte_len: bytes.len() as u64,
            source_app: source_app.map(|source| source.bundle_id.as_str()),
            source_app_name: source_app.and_then(|source| source.name.as_deref()),
            privacy: permit.privacy,
            created_at,
            formatted: copypaste_core::representations::carries_formatting(extras),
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
            Some(extras),
        )
        .map_err(|_| RuntimeError::Capture)?;
        let item = ingested.into_item();
        self.note_capture(item.created_at, &item.id);
        let privacy = permit.privacy;
        permit.committed();
        self.finish_capture(&item.id, &plan);
        Ok(copypaste_ipc::ClipboardPrivacy {
            secret: privacy.secret || plan.secret(),
            ..privacy
        })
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
        let admitted = permit.source.clone();
        let source_app = admitted.as_deref().or(source_app);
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
            formatted: false,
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

#[cfg(test)]
mod tests {
    use std::sync::Arc;

    use base64::{engine::general_purpose::STANDARD, Engine as _};
    use copypaste_ipc::{Method, ResponseData};

    use super::*;
    use crate::tests::{fixture, fixture_with, RecordingClipboard};

    #[tokio::test]
    async fn capture_watch_reports_runtime_and_private_transitions() {
        let (runtime, _dir) = fixture();
        let mut events = runtime.subscribe_runtime_events();
        runtime.set_capture_running(true);
        let first = events.try_recv().unwrap().capture.unwrap();
        assert!(first.capture_running);
        assert_eq!(first.capture_revision, 1);
        runtime.set_capture_running(true);
        assert!(events.try_recv().is_err());
        let response = runtime
            .request(1, Method::SetPrivateMode { enabled: true })
            .await;
        assert!(response.ok);
        let second = events.try_recv().unwrap().capture.unwrap();
        assert!(second.private_mode);
        assert_eq!(second.private_mode_epoch, 1);
        assert_eq!(second.capture_revision, 2);
    }

    #[test]
    fn detected_credentials_are_captured_with_a_hidden_preview() {
        let (runtime, _dir) = fixture();
        assert!(runtime.settings.config().skip_secret);
        // Assembled from fragments so the source holds no key-shaped literal.
        let content = format!("-----BEGIN OPENSSH {}-----\nsynthetic", "PRIVATE KEY");
        runtime.capture_text(&content).unwrap();
        let row = runtime.store.list(10, 0).unwrap().pop().unwrap();
        let preview = runtime.item_value(row, true).unwrap();
        assert!(preview.privacy.secret);
        assert!(preview.content.is_empty());
        assert_eq!(
            preview.semantic_kind,
            Some(copypaste_ipc::SemanticKind::Credentials)
        );

        // A native host learns the detected secret so its own preview hides it.
        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::Implicit)
            .unwrap();
        let token = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        let privacy = runtime
            .capture_text_operation(token, "-----BEGIN RSA PRIVATE KEY-----\nother")
            .unwrap();
        assert!(privacy.secret);
    }

    #[test]
    fn sms_code_uses_encrypted_history_events_and_clipboard_once() {
        let clipboard = Arc::new(RecordingClipboard::default());
        let (runtime, _dir) = fixture_with(clipboard.clone());
        let mut events = runtime.subscribe_events();
        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::ModuleEvent)
            .unwrap();
        let token = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        runtime.publish_sms_code(token, "007123").unwrap();
        let event = events.try_recv().unwrap();
        let id = event.captured_item_id.unwrap();
        let item = match runtime.get(0, &id).data {
            Some(ResponseData::Item(item)) => item,
            other => panic!("{other:?}"),
        };
        assert_eq!(item.content, "007123");
        assert_eq!(*clipboard.0.lock().unwrap(), ["text:007123"]);
        assert!(runtime.publish_sms_code(token, "999999").is_err());
        assert_eq!(runtime.store.count().unwrap(), 1);
        runtime.capture_admission().abandon(token);
        runtime.capture_admission().revoke_host(host).unwrap();
    }

    /// Any foreground app, the system clipboard preview and keyboard
    /// suggestions could read a code written as ordinary text.
    #[test]
    fn sms_codes_are_masked_unindexed_secrets_and_written_concealed() {
        let clipboard = Arc::new(RecordingClipboard::default());
        let (runtime, _dir) = fixture_with(clipboard.clone());
        // The default skips producer-marked secrets. The mark on a code is
        // CopyPaste's own, like a detected credential, so it is still kept.
        assert!(runtime.settings.config().skip_secret);
        // An earlier plain copy of the same digits is concealed with it.
        runtime.capture_text("424242").unwrap();
        assert_eq!(runtime.store.search("424242", 10).unwrap().len(), 1);
        let mut events = runtime.subscribe_events();
        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::ModuleEvent)
            .unwrap();
        for code in ["007123", "424242"] {
            let token = runtime
                .capture_admission()
                .begin(host, Arc::new(|| {}))
                .unwrap();
            runtime.publish_sms_code(token, code).unwrap();
            runtime.capture_admission().abandon(token);
            let id = events.try_recv().unwrap().captured_item_id.unwrap();
            let row = runtime.store.get(&id).unwrap().unwrap();
            assert!(row.clipboard_privacy().secret, "{code}");
            let preview = runtime.item_value(row.clone(), true).unwrap();
            assert!(preview.privacy.secret, "{code}");
            assert!(preview.content.is_empty(), "{code}");
            assert_eq!(runtime.item_value(row, false).unwrap().content, code);
            assert!(runtime.store.search(code, 10).unwrap().is_empty(), "{code}");
        }
        assert_eq!(runtime.store.count().unwrap(), 2);
        assert_eq!(*clipboard.0.lock().unwrap(), ["text:007123", "text:424242"]);
        let concealed = WriteOptions {
            secret: true,
            transient: false,
        };
        assert_eq!(*clipboard.1.lock().unwrap(), [concealed, concealed]);
        runtime.capture_admission().revoke_host(host).unwrap();
    }

    #[test]
    fn no_sms_module_or_revoked_privacy_scope_never_publishes_message_bodies() {
        let clipboard = Arc::new(RecordingClipboard::default());
        let (runtime, _dir) = fixture_with(clipboard.clone());
        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::ModuleEvent)
            .unwrap();
        let token = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        assert_eq!(
            runtime.capture_sms_operation(token, "Your code is 007123"),
            SmsCaptureOutcome::Ignored
        );
        assert_eq!(runtime.store.count().unwrap(), 0);
        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                private_mode: Some(true),
                ..Default::default()
            })
            .unwrap();
        assert!(runtime.publish_sms_code(token, "007123").is_err());
        assert!(runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .is_none());
        assert!(clipboard.0.lock().unwrap().is_empty());
        assert_eq!(runtime.store.count().unwrap(), 0);
        runtime.capture_admission().revoke_host(host).unwrap();
    }

    #[test]
    fn sms_capture_retries_operational_refusal_but_discards_private_mode_messages() {
        let (runtime, _dir) = fixture();
        assert_eq!(
            runtime.capture_sms_operation(999, "Your code is 007123"),
            SmsCaptureOutcome::Retry
        );

        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::ModuleEvent)
            .unwrap();
        let token = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                private_mode: Some(true),
                ..Default::default()
            })
            .unwrap();

        assert_eq!(
            runtime.capture_sms_operation(token, "Your code is 007123"),
            SmsCaptureOutcome::Ignored
        );
        runtime.capture_admission().revoke_host(host).unwrap();
    }

    #[test]
    fn platform_capture_writes_history_and_emits_captured_events() {
        let (runtime, _dir) = fixture();
        let mut events = runtime.subscribe_events();

        runtime.capture_text("copied on Android").unwrap();
        let text_event = events.try_recv().unwrap();
        assert!(text_event.captured);
        let text_id = text_event.captured_item_id.expect("captured text ID");
        assert_eq!(
            runtime.store.get(&text_id).unwrap().unwrap().content_type,
            copypaste_ipc::content_type::TEXT
        );
        assert_eq!(text_event.item_count, 1);

        runtime
            .capture_binary(
                &[1, 2, 3],
                "application/pdf",
                Some("paper.pdf"),
                Some("content://documents/paper.pdf"),
            )
            .unwrap();
        let file_event = events.try_recv().unwrap();
        let file_id = file_event
            .captured_item_id
            .as_ref()
            .expect("captured file ID");
        assert_ne!(file_id, &text_id);
        assert!(file_event.captured);
        assert_eq!(file_event.item_count, 2);
    }

    #[test]
    fn screenshot_capture_saves_available_source_fields_and_allows_missing_attribution() {
        let png = STANDARD.decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=").unwrap();
        for source in [
            None,
            Some(CaptureSourceApp {
                bundle_id: "com.example.editor".into(),
                name: None,
                icon: None,
            }),
            Some(CaptureSourceApp {
                bundle_id: "com.example.editor".into(),
                name: Some("Editor".into()),
                icon: copypaste_core::SourceAppIconMetadata::new(&png, 1, 1),
            }),
        ] {
            let (runtime, _dir) = fixture();
            let host = runtime
                .capture_admission()
                .open_host(CaptureKind::Implicit)
                .unwrap();
            let token = runtime
                .capture_admission()
                .begin(host, Arc::new(|| {}))
                .unwrap();
            runtime
                .capture_binary_operation(token, &png, "image/png", None, None, source.as_ref())
                .unwrap();
            let row = runtime.store.list(1, 0).unwrap().pop().unwrap();
            assert_eq!(
                row.app_bundle_id.as_deref(),
                source.as_ref().map(|source| source.bundle_id.as_str())
            );
            assert_eq!(
                row.app_name.as_deref(),
                source.as_ref().and_then(|source| source.name.as_deref())
            );
            assert_eq!(&*runtime.source.open_bytes(&row).unwrap(), &png);
            let item = match runtime.get(1, &row.id).data {
                Some(ResponseData::Item(item)) => item,
                other => panic!("{other:?}"),
            };
            assert_eq!(
                item.source_app_icon_id.is_some(),
                source.as_ref().is_some_and(|source| source.icon.is_some())
            );
            if let Some(icon_id) = item.source_app_icon_id {
                assert_eq!(
                    runtime
                        .store
                        .source_app_icon_by_id(&icon_id)
                        .unwrap()
                        .unwrap()
                        .png()
                        .unwrap(),
                    png
                );
            }
        }
    }

    #[test]
    fn encrypted_commit_wins_before_pause_and_pause_wins_before_new_commit() {
        use std::sync::{mpsc, Barrier};
        for kind in [CaptureKind::Implicit, CaptureKind::Explicit] {
            for binary in [false, true] {
                for duplicate in [false, true] {
                    let (runtime, _dir) = fixture();
                    let mut events = runtime.subscribe_events();
                    let capture = |runtime: &Runtime, token| {
                        if binary {
                            runtime.capture_binary_operation(
                                token,
                                b"barrier file",
                                "application/pdf",
                                Some("paper.pdf"),
                                Some("content://documents/paper.pdf"),
                                None,
                            )
                        } else {
                            runtime
                                .capture_text_operation(token, "barrier text")
                                .map(|_| ())
                        }
                    };
                    let host = runtime.capture_admission().open_host(kind).unwrap();
                    if duplicate {
                        let token = runtime
                            .capture_admission()
                            .begin(host, Arc::new(|| {}))
                            .unwrap();
                        capture(&runtime, token).unwrap();
                        runtime.capture_admission().abandon(token);
                        assert!(events.try_recv().unwrap().captured);
                    }
                    let entered = Arc::new(Barrier::new(2));
                    let release = Arc::new(Barrier::new(2));
                    let commit_entered = Arc::clone(&entered);
                    let commit_release = Arc::clone(&release);
                    runtime.capture_admission().before_next_commit(move || {
                        commit_entered.wait();
                        commit_release.wait();
                    });
                    let invalidated = Arc::new(Barrier::new(2));
                    let cancelled = Arc::clone(&invalidated);
                    let token = runtime
                        .capture_admission()
                        .begin(
                            host,
                            Arc::new(move || {
                                cancelled.wait();
                            }),
                        )
                        .unwrap();
                    let worker_runtime = Arc::clone(&runtime);
                    let worker = std::thread::spawn(move || {
                        if binary {
                            worker_runtime.capture_binary_operation(
                                token,
                                b"barrier file",
                                "application/pdf",
                                Some("paper.pdf"),
                                Some("content://documents/paper.pdf"),
                                None,
                            )
                        } else {
                            worker_runtime
                                .capture_text_operation(token, "barrier text")
                                .map(|_| ())
                        }
                    });
                    entered.wait();
                    let pause_runtime = Arc::clone(&runtime);
                    let (done_tx, done_rx) = mpsc::channel();
                    let pause = std::thread::spawn(move || {
                        pause_runtime
                            .settings
                            .apply(&copypaste_ipc::ConfigPatch {
                                private_mode: Some(true),
                                ..Default::default()
                            })
                            .unwrap();
                        done_tx.send(()).unwrap();
                    });
                    invalidated.wait();
                    assert!(done_rx.try_recv().is_err());
                    assert_eq!(
                        runtime.store.count().unwrap(),
                        usize::from(duplicate) as u64
                    );
                    release.wait();
                    worker.join().unwrap().unwrap();
                    done_rx.recv().unwrap();
                    pause.join().unwrap();
                    assert_eq!(runtime.store.count().unwrap(), 1);
                    assert!(events.try_recv().unwrap().captured);
                    let stored = runtime.store.list(1, 0).unwrap().pop().unwrap();
                    assert!(capture(&runtime, token).is_err());
                    assert_eq!(
                        runtime.store.list(1, 0).unwrap()[0].created_at,
                        stored.created_at
                    );
                    assert!(events.try_recv().is_err());
                    assert!(runtime
                        .capture_admission()
                        .acquire(token, CaptureScope::Completion)
                        .is_none());
                }
            }
        }
    }

    #[test]
    fn token_failures_and_lowered_live_caps_emit_no_success_or_duplicate_bump() {
        let (runtime, _dir) = fixture();
        let mut events = runtime.subscribe_events();
        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::Explicit)
            .unwrap();
        let failed = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        assert!(runtime
            .capture_binary_operation(failed, b"file", "application/pdf", None, None, None)
            .is_err());
        assert!(runtime
            .capture_admission()
            .acquire(failed, CaptureScope::Completion)
            .is_none());
        assert!(events.try_recv().is_err());
        assert_eq!(runtime.store.count().unwrap(), 0);
        let old = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        let large = "x".repeat(copypaste_ipc::MIN_TEXT_SIZE_BYTES as usize + 1);
        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                max_text_size_bytes: Some(copypaste_ipc::MIN_TEXT_SIZE_BYTES),
                ..Default::default()
            })
            .unwrap();
        assert!(runtime.capture_text_operation(old, &large).is_err());
        let new = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        assert!(runtime.capture_text_operation(new, &large).is_err());
        assert!(runtime
            .capture_admission()
            .acquire(new, CaptureScope::Completion)
            .is_none());
        assert!(events.try_recv().is_err());
        assert_eq!(runtime.store.count().unwrap(), 0);
    }

    #[test]
    fn files_captured_together_become_one_clip_in_order() {
        let (runtime, dir) = fixture();
        let paths = ["a.txt", "b.pdf"].map(|name| {
            let path = dir.path().join(name);
            std::fs::write(&path, name).unwrap();
            path.to_string_lossy().into_owned()
        });
        let host = runtime
            .capture_admission()
            .open_host(CaptureKind::Explicit)
            .unwrap();
        let token = runtime
            .capture_admission()
            .begin(host, Arc::new(|| {}))
            .unwrap();
        let files = [("a.txt", "text/plain"), ("b.pdf", "application/pdf")]
            .iter()
            .zip(&paths)
            .map(|((filename, mime_type), reference)| CaptureFile {
                filename,
                mime_type,
                reference,
                size_bytes: 5,
            })
            .collect::<Vec<_>>();
        runtime
            .capture_file_set_operation(token, &files, None)
            .unwrap();
        let rows = runtime.store.list(10, 0).unwrap();
        assert_eq!(rows.len(), 1);
        let stored = runtime.store.file_references(&rows[0].id).unwrap();
        assert_eq!(
            stored
                .into_iter()
                .map(|(reference, _, _)| reference)
                .collect::<Vec<_>>(),
            paths
        );
    }

    #[test]
    fn activity_host_replacement_reuses_runtime_without_reviving_old_operations() {
        let (runtime, _dir) = fixture();
        let mut events = runtime.subscribe_events();
        let old_host = runtime
            .capture_admission()
            .open_host(CaptureKind::Implicit)
            .unwrap();
        let old = runtime
            .capture_admission()
            .begin(old_host, Arc::new(|| {}))
            .unwrap();
        runtime.capture_admission().revoke_host(old_host).unwrap();
        runtime.capture_admission().drain_host(old_host).unwrap();
        assert!(runtime.capture_text_operation(old, "old activity").is_err());
        runtime.capture_text("reopened activity").unwrap();
        assert_eq!(runtime.store.count().unwrap(), 1);
        assert!(events.try_recv().unwrap().captured);
        runtime.shutdown();
        assert!(runtime.capture_text("after true shutdown").is_err());
        assert!(events.try_recv().is_err());
    }

    #[test]
    fn platform_capture_fails_closed_without_source_app_attribution() {
        let (runtime, _dir) = fixture();
        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                excluded_app_bundle_ids: Some(vec!["com.example.secret".into()]),
                ..Default::default()
            })
            .unwrap();

        assert!(!runtime.implicit_capture_allowed());
        assert!(matches!(
            runtime.capture_text("must not be captured"),
            Err(RuntimeError::CaptureRefused)
        ));
        assert_eq!(runtime.store.count().unwrap(), 0);

        runtime.capture_explicit_text("shared by the user").unwrap();
        assert_eq!(runtime.store.count().unwrap(), 1);

        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                private_mode: Some(true),
                ..Default::default()
            })
            .unwrap();
        assert!(matches!(
            runtime.capture_explicit_text("private"),
            Err(RuntimeError::CaptureRefused)
        ));
        assert_eq!(runtime.store.count().unwrap(), 1);
    }

    #[test]
    fn attributed_text_keeps_its_source_and_skips_only_an_excluded_app() {
        let (runtime, _dir) = fixture();
        runtime
            .settings
            .apply(&copypaste_ipc::ConfigPatch {
                excluded_app_bundle_ids: Some(vec!["com.example.vault".into()]),
                ..Default::default()
            })
            .unwrap();
        let admission = runtime.capture_admission();
        let host = admission.open_host(CaptureKind::Attributed).unwrap();
        let source = |id: &str| CaptureSourceApp {
            bundle_id: id.into(),
            name: Some("Notes".into()),
            icon: None,
        };
        assert!(admission
            .begin_attributed(host, source("com.example.vault"), Arc::new(|| {}))
            .is_none());
        let token = admission
            .begin_attributed(host, source("com.example.notes"), Arc::new(|| {}))
            .unwrap();
        runtime
            .capture_text_operation(token, "from an allowed app")
            .unwrap();
        let row = runtime.store.list(1, 0).unwrap().pop().unwrap();
        assert_eq!(row.app_bundle_id.as_deref(), Some("com.example.notes"));
        assert_eq!(row.app_name.as_deref(), Some("Notes"));
        assert_eq!(runtime.store.count().unwrap(), 1);
    }
}
