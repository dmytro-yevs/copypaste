//! The CopyPaste runtime: storage, settings, peer sync and the request
//! dispatch shared by the desktop daemon and the Android in-process host.
//!
//! Platform hosts own native clipboard capture, lifecycle and the pieces in
//! [`RuntimeHost`]. This crate owns no cryptography, merge rules, or handshake
//! protocol; those remain in `copypaste-core`, `copypaste-sync-model` and
//! `copypaste-p2p`. It owns the glue between the store and the P2P node.

use std::collections::BTreeMap;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};

use copypaste_core::{Keyring, Store, StoreSource};
use copypaste_ipc::{CapabilityGuarantee, CapabilityState, CapabilityStatus, PlatformCapability};
use copypaste_p2p::peers::PeerStore;
use tokio::sync::{broadcast, watch};

mod assembly;
mod capture;
pub mod capture_admission;
mod capture_rules;
mod changes;
mod deadlines;
mod dispatch;
mod download_resume;
mod features;
pub mod host;
pub mod messages;
pub mod meta;
pub mod p2p;
pub mod p2p_contract;
pub mod peer_store;
mod peer_sync;
mod portable_backup;
mod secret_access;
pub mod settings;
mod space;

pub use capture::{CaptureFile, CaptureSourceApp, SmsCaptureOutcome};
pub use capture_rules::{CaptureDecision, CapturePlan, CaptureSubject, MAX_SKIPPED_CAPTURES};
use changes::Changes;
pub use deadlines::ResumeWaker;
pub use dispatch::{BlockingAdmission, Route, MAX_REORDER_IDS};
pub use features::ModuleHistoryFilters;
pub use host::{ClipboardWriter, PlatformStatus, RuntimeHost, WriteOptions};
pub use meta::{Meta, Origin};
pub use p2p::P2p;
pub use settings::{Settings, SettingsError, SettingsReadGuard, SettingsTransition};

/// Change events buffered per subscriber before it is told it lagged. Small on
/// purpose: the recovery for a lag is one extra re-read.
pub const EVENT_BUFFER: usize = 256;

/// What a host opens before the runtime is composed over it. The host owns
/// the keyring and the store so it can report their failures its own way.
pub struct RuntimeParts {
    pub data_dir: PathBuf,
    pub store: Store,
    pub keyring: Arc<Keyring>,
    pub meta: Meta,
    pub settings: Arc<Settings>,
    pub peers: PeerStore,
    pub port: u16,
    pub host: Arc<dyn RuntimeHost>,
}

/// Storage, settings and peer networking shared by every platform host.
pub struct Runtime {
    store: Store,
    keyring: Arc<Keyring>,
    meta: Meta,
    p2p: P2p,
    settings: Arc<Settings>,
    modules: Arc<copypaste_modules::ModuleHost>,
    spoilers: Arc<copypaste_core::spoiler::Spoilers>,
    instant_clipboard: Arc<copypaste_core::sync::InstantClipboard>,
    file_downloads: Arc<copypaste_core::file_download::FileDownloads>,
    file_jobs: Arc<features::FileJobs>,
    /// The sync view both transports read and write through. Its hooks hold
    /// no reference back to the runtime, so it can be held here.
    source: Arc<StoreSource>,
    host: Arc<dyn RuntimeHost>,
    data_dir: PathBuf,
    changes: Arc<Changes>,
    deadlines: Arc<deadlines::Deadlines>,
    /// Captures content rules skipped, for "Recently skipped".
    skipped_captures: capture_rules::SkippedCaptures,
    paste_queue: features::PasteQueue,
    runtime_events: broadcast::Sender<copypaste_ipc::RuntimeEventData>,
    shutdown: watch::Sender<bool>,
    listener_started: AtomicBool,
    bind_retry: peer_sync::BindRetry,
    peer_supervisor_started: AtomicBool,
    peer_session: tokio::sync::Mutex<Option<peer_sync::PeerSession>>,
    download_resume_started: AtomicBool,
    module_sync_started: AtomicBool,
    capture_running: AtomicBool,
    capture_revision: AtomicU64,
    last_published_sync_revision: AtomicU64,
}

fn locked<T>(mutex: &Mutex<T>) -> std::sync::MutexGuard<'_, T> {
    mutex
        .lock()
        .unwrap_or_else(std::sync::PoisonError::into_inner)
}

/// What platform hosts read in place. Everything else stays behind the
/// runtime's own methods.
impl Runtime {
    pub fn store(&self) -> &Store {
        &self.store
    }

    pub fn keyring(&self) -> &Arc<Keyring> {
        &self.keyring
    }

    pub fn meta(&self) -> &Meta {
        &self.meta
    }

    pub fn p2p(&self) -> &P2p {
        &self.p2p
    }

    pub fn settings(&self) -> &Arc<Settings> {
        &self.settings
    }

    pub fn modules(&self) -> &Arc<copypaste_modules::ModuleHost> {
        &self.modules
    }

    #[cfg(feature = "test-support")]
    pub fn spoilers(&self) -> &copypaste_core::spoiler::Spoilers {
        &self.spoilers
    }

    #[cfg(feature = "test-support")]
    pub fn source(&self) -> &Arc<StoreSource> {
        &self.source
    }
}

impl Runtime {
    /// The runtime half of `status`, completed by the host's platform probes.
    ///
    /// Never fails: an unreadable count is reported as zero, because a caller
    /// may be probing precisely because the database is unhappy.
    pub fn status_data(&self) -> copypaste_ipc::StatusData {
        let item_count = self.store.count().unwrap_or_else(|error| {
            tracing::warn!(?error, "could not count items for status");
            0
        });
        let (revision, config, private_mode_epoch, settings_health, running, platform) = loop {
            let revision = self.capture_revision.load(Ordering::Acquire);
            let (config, epoch, health) = {
                let settings = self.settings.get();
                (
                    settings.clone(),
                    settings.private_mode_epoch(),
                    settings.health().cloned(),
                )
            };
            let running = self.capture_running.load(Ordering::Acquire);
            let platform = self.host.platform_status();
            if revision == self.capture_revision.load(Ordering::Acquire) {
                break (revision, config, epoch, health, running, platform);
            }
        };
        let mut capabilities = platform.capabilities;
        apply_capture_policy_capabilities(&mut capabilities, &config);
        if let Some(capture) = capabilities.get_mut(&PlatformCapability::ClipboardCapture) {
            if !running {
                capture.state = CapabilityState::Error;
                capture.guarantee = CapabilityGuarantee::None;
                capture.reason = Some("Capture loop is stopped.".into());
            } else if config.private_mode {
                capture.reason = Some("Capture is paused by private mode.".into());
            }
        }
        let device_name = self.meta.device_name();
        let listen_addr = self.p2p.listen_addr();
        copypaste_ipc::StatusData {
            platform_capabilities: capabilities,
            runtime_watch: true,
            capture_watch: true,
            capture_revision: revision,
            sync_status: self.p2p.node().sync_status(config.sync_enabled),
            device_details: Some(p2p_contract::local_device_details(
                &device_name,
                listen_addr.as_deref(),
            )),
            device_name,
            device_id: Some(self.meta.device_id().to_owned()),
            version: env!("CARGO_PKG_VERSION").to_owned(),
            protocol_version: copypaste_ipc::PROTOCOL_VERSION,
            listen_addr,
            item_count,
            capture_running: running,
            clipboard_available: platform.clipboard_available,
            clipboard_backend: platform.clipboard_backend,
            private_mode: config.private_mode,
            private_mode_epoch,
            counters: platform.counters,
            // Carried on `status` so a client cannot render the settings
            // screen before it learns they are not the user's own values.
            settings_health,
        }
    }

    /// Module workers have their own lifecycle, independent of the peer port.
    /// Returns the worker the first time and `None` once it is running.
    pub fn start_module_sync(&self) -> Option<tokio::task::JoinHandle<()>> {
        // Module hosts deliver received files from their own threads.
        if let Ok(handle) = tokio::runtime::Handle::try_current() {
            self.file_jobs.attach(handle);
        }
        if self.module_sync_started.swap(true, Ordering::AcqRel) {
            return None;
        }
        let modules = Arc::clone(&self.modules);
        let shutdown = self.shutdown.subscribe();
        Some(tokio::spawn(async move {
            modules.run_sync(shutdown).await;
        }))
    }

    /// Start the background work and, while sync is on, the peer listener and
    /// the outgoing scheduler, which then follow the sync switch until
    /// [`Runtime::shutdown`]. A busy peer port is not a failure: outgoing sync
    /// still runs, and later calls try the port again after a growing wait.
    pub async fn start_listener(self: &Arc<Self>) -> Result<(), RuntimeError> {
        self.start_module_sync();
        self.start_deadlines();
        self.start_download_resume();
        self.start_peer_network();
        if !self.listener_started.load(Ordering::Acquire) && self.settings.get().sync_enabled {
            self.try_start_peer_session();
        }
        Ok(())
    }

    #[must_use]
    pub fn notify_on_copy_enabled(&self) -> bool {
        self.settings.get().notify_on_copy
    }

    #[must_use]
    pub fn notification_preview_enabled(&self) -> bool {
        self.settings.get().notification_preview
    }

    #[must_use]
    pub fn sound_on_copy_enabled(&self) -> bool {
        self.settings.get().sound_on_copy
    }

    /// Permanently closes capture and the runtime's own workers. Idempotent;
    /// call from a worker when capture scopes may be active.
    pub fn shutdown(&self) {
        self.file_downloads.cancel_all();
        let _ = self.capture_admission().shutdown();
        let _ = self.shutdown.send(true);
    }
}

/// Source exclusions need authenticated attribution: without an active source
/// adapter, capture stops rather than recording what it cannot attribute.
fn apply_capture_policy_capabilities(
    capabilities: &mut BTreeMap<PlatformCapability, CapabilityStatus>,
    settings: &copypaste_ipc::ConfigData,
) {
    if settings.excluded_app_bundle_ids.is_empty() {
        return;
    }
    let source_is_unsupported = capabilities
        .get(&PlatformCapability::SourceAttribution)
        .is_some_and(|source| source.state == CapabilityState::Unsupported);
    if !source_is_unsupported {
        return;
    }
    if let Some(capture) = capabilities.get_mut(&PlatformCapability::ClipboardCapture) {
        if capture.state == CapabilityState::Available {
            capture.state = CapabilityState::NeedsCompanion;
            capture.guarantee = CapabilityGuarantee::None;
            capture.reason = Some(
                "Source exclusions stop capture until an authenticated source adapter is active."
                    .into(),
            );
        }
    }
}

#[derive(Debug, thiserror::Error)]
pub enum RuntimeError {
    #[error("the platform keyring is unavailable")]
    Keyring,
    #[error("the history store is unavailable")]
    Storage,
    #[error("the paired-device store is unavailable")]
    PeerStore,
    #[error("the peer listener is unavailable")]
    Listener,
    #[error("the clipboard capture was refused")]
    CaptureRefused,
    #[error("the clipboard capture could not be stored")]
    Capture,
}

#[cfg(test)]
mod tests;
