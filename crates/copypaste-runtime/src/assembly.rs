//! Composing a runtime: opening its stores, then wiring the sync view, the
//! module services and the change hooks over them. Spawns nothing.

use std::path::Path;
use std::sync::atomic::{AtomicBool, AtomicU64};
use std::sync::{Arc, Mutex};

use copypaste_core::{Keyring, Store, StoreSource};
use copypaste_ipc::{EventData, EventKind};
use copypaste_p2p::discovery::Discovery;
use copypaste_p2p::Node;
use tokio::sync::{broadcast, watch};

use crate::{
    changes::Changes, deadlines, features, host, peer_store, peer_sync, space, ClipboardWriter,
    Meta, P2p, Runtime, RuntimeError, RuntimeHost, RuntimeParts, Settings, EVENT_BUFFER,
};

impl Runtime {
    pub fn set_inference_launcher(
        &self,
        launcher: Arc<dyn copypaste_modules::InferenceLauncher>,
    ) -> Result<(), copypaste_modules::ModuleError> {
        self.modules.set_inference_launcher(launcher)
    }

    /// Opens only application-owned paths. The platform host must initialize
    /// its keystore before calling this constructor.
    pub fn open(data_dir: &Path, device_name: &str, port: u16) -> Result<Self, RuntimeError> {
        Self::open_with_clipboard(
            data_dir,
            device_name,
            port,
            Arc::new(host::UnavailableClipboard),
        )
    }

    pub fn open_with_clipboard(
        data_dir: &Path,
        device_name: &str,
        port: u16,
        clipboard: Arc<dyn ClipboardWriter>,
    ) -> Result<Self, RuntimeError> {
        std::fs::create_dir_all(data_dir).map_err(|_| RuntimeError::Storage)?;
        let keyring =
            Arc::new(Keyring::load_or_create(data_dir).map_err(|_| RuntimeError::Keyring)?);
        Self::open_with_keyring(
            data_dir,
            device_name,
            port,
            Arc::new(host::InProcessHost(clipboard)),
            keyring,
        )
    }

    /// Continues construction after the host has selected a keyring, so tests
    /// can inject a deterministic key without touching the platform keychain.
    pub(crate) fn open_with_keyring(
        data_dir: &Path,
        device_name: &str,
        port: u16,
        host: Arc<dyn RuntimeHost>,
        keyring: Arc<Keyring>,
    ) -> Result<Self, RuntimeError> {
        let store = Store::open(&data_dir.join("history.db"), &keyring.db_key())
            .map_err(|_| RuntimeError::Storage)?;
        copypaste_core::file_transfer::upgrade_legacy(&store, &keyring.item_key())
            .map_err(|_| RuntimeError::Storage)?;
        let meta = Meta::open(&store, device_name).map_err(|_| RuntimeError::Storage)?;
        let settings = Arc::new(Settings::load(&store));
        let peers = peer_store::open(
            &store,
            &keyring,
            &data_dir.join(copypaste_p2p::peers::DEFAULT_FILE_NAME),
        )
        .map_err(|_| RuntimeError::PeerStore)?;
        Self::assemble(RuntimeParts {
            data_dir: data_dir.to_path_buf(),
            store,
            keyring,
            meta,
            settings,
            peers,
            port,
            host,
        })
    }

    /// Compose the runtime over opened parts. Spawns nothing: the host starts
    /// the listener and the background loops it wants.
    pub fn assemble(parts: RuntimeParts) -> Result<Self, RuntimeError> {
        let RuntimeParts {
            data_dir,
            store,
            keyring,
            meta,
            settings,
            peers,
            port,
            host,
        } = parts;
        let discovery = Discovery::dormant(&meta.device_name(), port)
            .or_else(|error| {
                tracing::warn!(%error, "could not start discovery; peers must be given an address");
                Discovery::dormant("CopyPaste device", port)
            })
            .ok();
        let p2p = P2p::new(Node::new(
            peers,
            discovery,
            port,
            settings.get().lan_visibility,
        ));
        p2p.apply_network_settings(&settings.get());
        copypaste_runtime_log::set_level(settings.get().log_level);
        let modules = Arc::new(copypaste_modules::ModuleHost::new(&data_dir));
        let events = broadcast::channel(EVENT_BUFFER).0;
        let deadlines = Arc::new(deadlines::Deadlines::default());
        let changes = Arc::new(Changes::new(
            events.clone(),
            store.clone(),
            Arc::downgrade(&modules),
            Arc::clone(&host),
            Arc::clone(&deadlines),
        ));
        let instant_clipboard = Arc::new(copypaste_core::sync::InstantClipboard::default());
        let file_downloads = Arc::new(copypaste_core::file_download::FileDownloads::default());
        let file_jobs = Arc::new(features::FileJobs::new(
            store.clone(),
            Arc::clone(&keyring),
            Arc::clone(&settings),
            Arc::clone(&file_downloads),
            Arc::clone(p2p.node()),
            meta.device_id().to_owned(),
        ));
        let cloud_files = Arc::new(features::CloudFiles::new(
            store.clone(),
            Arc::clone(&keyring),
            Arc::clone(&settings),
            meta.device_id().to_owned(),
            &file_jobs,
        ));
        file_downloads.set_cloud(Arc::clone(&cloud_files) as _);
        let wake_modules = Arc::downgrade(&modules);
        cloud_files.set_wake(move || {
            if let Some(modules) = wake_modules.upgrade() {
                modules.wake_sync();
            }
        });
        let source = Arc::new(Self::sync_source(
            &store,
            &keyring,
            &meta,
            &settings,
            &modules,
            &instant_clipboard,
            &host,
            &changes,
            &file_jobs,
        ));
        p2p.node()
            .prepare_group(source.as_ref())
            .map_err(|_| RuntimeError::Storage)?;
        let search_events = events.clone();
        let search_store = store.clone();
        modules.bind_search(
            store.clone(),
            Arc::new(move || {
                let _ = search_events.send(EventData::change(
                    EventKind::Items,
                    search_store.count().unwrap_or(0),
                ));
            }),
        );
        let prompt_changes = Arc::clone(&changes);
        modules
            .set_prompt_listener(Arc::new(move |pending| {
                prompt_changes.send(EventKind::ModulePrompt, |data| {
                    data.module_prompts = Some(pending);
                });
            }))
            .map_err(|_| RuntimeError::Storage)?;
        let shutdown = watch::channel(false).0;
        Self::install_module_services(
            &store,
            &meta,
            &settings,
            &p2p,
            &modules,
            &source,
            &changes,
            &shutdown,
            &cloud_files,
        )?;
        Ok(Self {
            store,
            keyring,
            meta,
            p2p,
            settings,
            modules,
            spoilers: Default::default(),
            instant_clipboard,
            file_downloads,
            file_jobs,
            source,
            host,
            data_dir,
            changes,
            deadlines,
            skipped_captures: Mutex::default(),
            paste_queue: features::PasteQueue::default(),
            runtime_events: broadcast::channel(EVENT_BUFFER).0,
            shutdown,
            listener_started: AtomicBool::new(false),
            bind_retry: peer_sync::BindRetry::default(),
            peer_supervisor_started: AtomicBool::new(false),
            peer_session: tokio::sync::Mutex::default(),
            download_resume_started: AtomicBool::new(false),
            module_sync_started: AtomicBool::new(false),
            capture_running: AtomicBool::new(false),
            capture_revision: AtomicU64::new(0),
            last_published_sync_revision: AtomicU64::new(u64::MAX),
        })
    }

    #[allow(clippy::too_many_arguments)]
    fn sync_source(
        store: &Store,
        keyring: &Arc<Keyring>,
        meta: &Meta,
        settings: &Arc<Settings>,
        modules: &Arc<copypaste_modules::ModuleHost>,
        instant_clipboard: &Arc<copypaste_core::sync::InstantClipboard>,
        host: &Arc<dyn RuntimeHost>,
        changes: &Arc<Changes>,
        file_jobs: &Arc<features::FileJobs>,
    ) -> StoreSource {
        let received_files = Arc::clone(file_jobs);
        let source_settings = Arc::clone(settings);
        let (expected, versions) = (Arc::downgrade(modules), Arc::downgrade(modules));
        let (gate, clip_store, clip_keyring, clip_settings, writer, received) = (
            Arc::clone(instant_clipboard),
            store.clone(),
            Arc::clone(keyring),
            Arc::clone(settings),
            Arc::clone(host),
            Arc::clone(changes),
        );
        StoreSource::with_retention_settings(
            store.clone(),
            Arc::clone(keyring),
            meta.device_id().to_owned(),
            meta.device_name(),
            move || source_settings.config(),
        )
        // A peer's row carries the sender's stamp, routinely older than the
        // cloud upload floor; pull the floor back or it is never forwarded.
        .on_applying(move |stamp| {
            if let Some(modules) = expected.upgrade() {
                modules.note_version(stamp);
            }
        })
        .on_applied(move |stamp| {
            if let Some(modules) = versions.upgrade() {
                modules.note_version(stamp);
            }
        })
        .on_file_received(move |id| received_files.received(id))
        // Shares the capture authority, so a settings change cannot race the
        // native write.
        .on_clip_received(move |row| {
            clip_settings.with_capture_authority(|config, _| {
                let applied = gate.apply(
                    &clip_store,
                    &clip_keyring,
                    row,
                    || config,
                    |payload| {
                        writer.write_received(
                            &row.id,
                            payload,
                            &row.content_type,
                            row.clipboard_privacy().secret,
                        )
                    },
                );
                if applied {
                    received.received_copy(&row.id);
                }
            });
        })
    }

    #[allow(clippy::too_many_arguments)]
    fn install_module_services(
        store: &Store,
        meta: &Meta,
        settings: &Arc<Settings>,
        p2p: &P2p,
        modules: &copypaste_modules::ModuleHost,
        source: &Arc<StoreSource>,
        changes: &Arc<Changes>,
        shutdown: &watch::Sender<bool>,
        cloud_files: &Arc<features::CloudFiles>,
    ) -> Result<(), RuntimeError> {
        let running = shutdown.subscribe();
        let (enabled_settings, enabled_node) = (Arc::clone(settings), Arc::clone(p2p.node()));
        let (local_node, local_driver, local_changes) = (
            Arc::clone(p2p.node()),
            Arc::clone(&p2p.driver),
            Arc::clone(changes),
        );
        let (export_node, export_source) = (Arc::clone(p2p.node()), Arc::clone(source));
        let (endorsed_node, endorsed_source) = (Arc::clone(p2p.node()), Arc::clone(source));
        let (import_node, import_driver, import_changes) = (
            Arc::clone(p2p.node()),
            Arc::clone(&p2p.driver),
            Arc::clone(changes),
        );
        let revision_node = Arc::clone(p2p.node());
        let applying_node = Arc::clone(p2p.node());
        modules
            .set_sync_services(Arc::new(
                copypaste_modules::SyncServices::new(
                    store.clone(),
                    copypaste_sync::store::StoreView::new(
                        source
                            .without_version_hook()
                            .on_applying(move |stamp| applying_node.cursors().note_local(stamp)),
                        meta.device_id().to_owned(),
                    ),
                    move || {
                        let settings = enabled_settings.get();
                        !*running.borrow()
                            && settings.sync_enabled
                            && !settings.device_sync.paused
                            // A device that left still publishes its departure.
                            && enabled_node.peers().group_exportable()
                    },
                    // A cloud row is remote to this device but local to its
                    // peers: relay it without counting it as local activity.
                    move |stamp| {
                        local_node.cursors().note_local(stamp);
                        local_driver.wake();
                        local_changes.publish(EventKind::Items, None);
                        local_changes.received();
                    },
                )
                .with_group(
                    move || {
                        export_node
                            .export_group(export_source.as_ref())
                            .map_err(|e| e.to_string())
                    },
                    move |device_id, json| {
                        if import_node
                            .import_cloud_group(device_id, json)
                            .or_else(|error| match error {
                                copypaste_p2p::group::GroupImportError::Rejected => Ok(false),
                                error => Err(error),
                            })
                            .map_err(|e| e.to_string())?
                        {
                            import_driver.wake();
                            import_changes.publish(EventKind::Peers, None);
                        }
                        Ok(())
                    },
                    move || revision_node.peers().group_revision(),
                )
                .with_endorsed_group(move || {
                    endorsed_node
                        .export_endorsed_group(endorsed_source.as_ref())
                        .map_err(|e| e.to_string())
                })
                .with_space(Arc::new(space::NodeSpace(Arc::clone(p2p.node()))))
                .with_files(Arc::clone(cloud_files) as _),
            ))
            .map_err(|_| RuntimeError::Storage)
    }
}
