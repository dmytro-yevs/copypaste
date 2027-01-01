use crate::{
    EndpointSession, ModuleError, ModuleHostServices, ModuleManager, PromptListener,
    MODULE_RELEASE_PUBLIC_KEY,
};
use copypaste_module_sdk::{ModuleOperation, ModuleTarget, MAX_INVOCATION_BYTES};
use std::{
    path::{Path, PathBuf},
    sync::{Arc, Mutex},
};

/// Lightweight composition owner. Construction opens no module registry and
/// loads no library. Commands load installed code only when invoked.
pub struct ModuleHost {
    root: PathBuf,
    manager: Mutex<Option<Arc<ModuleManager>>>,
    sync_services: Mutex<Option<Arc<crate::SyncServices>>>,
    host: Mutex<HostSettings>,
    wake: tokio::sync::Notify,
    binding: Mutex<Option<crate::semantic_search::SearchBinding>>,
    search: Mutex<Option<Arc<crate::semantic_search::SemanticSearch>>>,
    /// A developer key replacing the release key; set only by tests.
    package_key: Mutex<Option<String>>,
}

impl ModuleHost {
    pub fn new(application_data: &Path) -> Self {
        Self {
            root: application_data.join("modules"),
            manager: Mutex::new(None),
            sync_services: Mutex::new(None),
            host: Mutex::default(),
            wake: tokio::sync::Notify::new(),
            binding: Mutex::new(None),
            search: Mutex::new(None),
            package_key: Mutex::new(None),
        }
    }

    /// Trusts packages signed by `public_key` instead of the release key.
    /// Takes effect only before the registry first opens.
    #[cfg(feature = "test-support")]
    pub fn trust_package_key(&self, public_key: &str) {
        *self
            .package_key
            .lock()
            .unwrap_or_else(|error| error.into_inner()) = Some(public_key.into());
    }

    pub(crate) fn manager(&self) -> Result<Arc<ModuleManager>, ModuleError> {
        let mut initialized = self.manager.lock().map_err(|_| ModuleError::State)?;
        if let Some(manager) = initialized.as_ref() {
            return Ok(Arc::clone(manager));
        }
        let target = ModuleTarget::current().ok_or_else(|| {
            ModuleError::Invalid("Modules are unavailable on this platform.".into())
        })?;
        let key = self
            .package_key
            .lock()
            .map_err(|_| ModuleError::State)?
            .clone();
        let manager = Arc::new(ModuleManager::open(
            &self.root,
            env!("CARGO_PKG_VERSION"),
            target,
            key.as_deref().unwrap_or(MODULE_RELEASE_PUBLIC_KEY),
        )?);
        if let Some(services) = self
            .sync_services
            .lock()
            .map_err(|_| ModuleError::State)?
            .clone()
        {
            manager.set_sync_services(services)?;
        }
        let settings = self.host.lock().map_err(|_| ModuleError::State)?;
        settings.apply(&manager)?;
        if let Some(launcher) = &settings.inference_launcher {
            manager.set_inference_launcher(Arc::clone(launcher));
        }
        drop(settings);
        *initialized = Some(Arc::clone(&manager));
        Ok(manager)
    }

    /// Settings applied to the registry when it opens, and at once if it is open.
    fn configure(&self, change: impl FnOnce(&mut HostSettings)) -> Result<(), ModuleError> {
        // Same lock order as `manager()`.
        let manager = self.manager.lock().map_err(|_| ModuleError::State)?;
        let mut settings = self.host.lock().map_err(|_| ModuleError::State)?;
        change(&mut settings);
        if let Some(manager) = manager.as_ref() {
            settings.apply(manager)?;
        }
        Ok(())
    }

    /// The application services schema 6 modules reach.
    pub fn set_host_services(
        &self,
        services: Arc<dyn ModuleHostServices>,
    ) -> Result<(), ModuleError> {
        self.configure(|settings| settings.services = Some(services))
    }

    /// Called with the pending prompt count whenever it changes.
    pub fn set_prompt_listener(&self, listener: PromptListener) -> Result<(), ModuleError> {
        self.configure(|settings| settings.prompt_listener = Some(listener))
    }

    /// The command-line tool installed with the host, for module setup text.
    /// A path that is not valid UTF-8 is withheld rather than mangled.
    pub fn set_cli_path(&self, path: Option<PathBuf>) -> Result<(), ModuleError> {
        let path = path.and_then(|path| path.into_os_string().into_string().ok());
        self.configure(|settings| settings.cli_path = path)
    }

    /// Opens a module endpoint connection; desktop only. Blocks while the
    /// module loads and receives `EndpointOpen`.
    pub fn connect(
        &self,
        id: &str,
        endpoint: &str,
        caller: ModuleCaller,
    ) -> Result<EndpointSession, ModuleError> {
        if cfg!(target_os = "android") {
            return Err(ModuleError::Invalid(
                "Module endpoints are unavailable on this platform.".into(),
            ));
        }
        self.manager()?
            .connect(id, endpoint, caller == ModuleCaller::App)
    }

    pub fn bind_search(&self, store: copypaste_core::Store, changed: Arc<dyn Fn() + Send + Sync>) {
        *self
            .binding
            .lock()
            .unwrap_or_else(|error| error.into_inner()) =
            Some(crate::semantic_search::SearchBinding { store, changed });
    }

    /// Applied when the registry opens, and at once if it is open. Setting it
    /// never opens the registry, so a registry failure stays module-scoped.
    pub fn set_inference_launcher(
        &self,
        launcher: Arc<dyn crate::InferenceLauncher>,
    ) -> Result<(), ModuleError> {
        // Same lock order as `manager()`. Kept apart from `configure`, since
        // replacing the launcher stops a running inference worker.
        let manager = self.manager.lock().map_err(|_| ModuleError::State)?;
        self.host
            .lock()
            .map_err(|_| ModuleError::State)?
            .inference_launcher = Some(Arc::clone(&launcher));
        if let Some(manager) = manager.as_ref() {
            manager.set_inference_launcher(launcher);
        }
        Ok(())
    }

    fn search_service(&self) -> Option<Arc<crate::semantic_search::SemanticSearch>> {
        let mut active = self.search.lock().ok()?;
        self.start_search(&mut active)
    }

    fn start_search(
        &self,
        active: &mut Option<Arc<crate::semantic_search::SemanticSearch>>,
    ) -> Option<Arc<crate::semantic_search::SemanticSearch>> {
        if let Some(service) = active.as_ref() {
            return Some(Arc::clone(service));
        }
        if !self.root.join("registry.json").exists() {
            return None;
        }
        let manager = self.manager().ok()?;
        manager.search_configuration().ok()??;
        let binding = self.binding.lock().ok()?;
        let service = crate::semantic_search::SemanticSearch::start(manager, binding.as_ref()?);
        *active = Some(Arc::clone(&service));
        Some(service)
    }

    /// Stops the index worker once no search configuration remains; the next
    /// configured query or mutation starts it again. The decision is made
    /// under the search lock, so the last refresh reflects the last change.
    fn refresh_search(&self) {
        let mut active = self
            .search
            .lock()
            .unwrap_or_else(|error| error.into_inner());
        let configured = self
            .manager()
            .ok()
            .and_then(|manager| manager.search_configuration().ok().flatten())
            .is_some();
        if configured {
            let service = self.start_search(&mut active);
            drop(active);
            if let Some(service) = service {
                service.notify();
            }
        } else {
            let retired = active.take();
            drop(active);
            // Joining the worker outside the lock keeps queries responsive.
            if let Some(service) = retired {
                service.shutdown();
            }
        }
    }

    pub fn history_changed(&self) {
        if let Some(service) = self
            .search
            .lock()
            .unwrap_or_else(|error| error.into_inner())
            .as_ref()
        {
            service.history_changed();
        }
    }

    pub fn query_history(
        &self,
        store: &copypaste_core::Store,
        query: &copypaste_core::HistoryQuery,
        after: Option<&copypaste_core::HistoryCursor>,
        limit: u32,
        budget: usize,
        device: Option<&str>,
    ) -> Result<copypaste_core::HistoryPage, copypaste_core::StoreError> {
        if let Some(service) = self.search_service() {
            service.query(query, after, limit, budget, device)
        } else {
            store.query_history_bounded_for_device(query, after, limit, budget, device)
        }
    }

    pub fn query_history_previews(
        &self,
        store: &copypaste_core::Store,
        query: &copypaste_core::HistoryQuery,
        after: Option<&copypaste_core::HistoryCursor>,
        limit: u32,
        budget: usize,
        device: Option<&str>,
        preview_keys: (&copypaste_core::ItemKey, &copypaste_core::PreviewKey),
    ) -> Result<copypaste_core::HistoryPreviewPage, copypaste_core::StoreError> {
        if let Some(service) = self.search_service() {
            service.query_previews(query, after, limit, budget, device, preview_keys)
        } else {
            store.query_history_previews_with_semantic(
                query,
                after,
                limit,
                budget,
                device,
                None,
                preview_keys,
            )
        }
    }

    pub fn search(
        &self,
        store: &copypaste_core::Store,
        raw: &str,
        limit: u32,
        budget: usize,
    ) -> Result<Vec<copypaste_core::StoredItem>, copypaste_core::StoreError> {
        if self.search_service().is_none() {
            return store.search_bounded(raw, limit, budget);
        }
        let query = copypaste_core::HistoryQuery {
            search: Some(raw.into()),
            sort: copypaste_core::HistorySort::Relevance,
            ..Default::default()
        };
        self.query_history(store, &query, None, limit, budget, None)
            .map(|page| page.items)
    }

    pub fn set_sync_services(&self, services: Arc<crate::SyncServices>) -> Result<(), ModuleError> {
        *self.sync_services.lock().map_err(|_| ModuleError::State)? = Some(Arc::clone(&services));
        if let Some(manager) = self
            .manager
            .lock()
            .map_err(|_| ModuleError::State)?
            .as_ref()
        {
            manager.set_sync_services(services)?;
        }
        self.wake.notify_one();
        Ok(())
    }

    pub(crate) fn clear_cloud_credentials(&self, id: &str) -> Result<(), ModuleError> {
        self.sync_services
            .lock()
            .map_err(|_| ModuleError::State)?
            .as_ref()
            .ok_or(ModuleError::State)?
            .clear_cloud_credentials(id)
    }

    pub(crate) fn stop_cloud_provider(&self, id: &str) -> Result<(), String> {
        let manager = self
            .manager
            .lock()
            .map_err(|_| ModuleError::State)
            .map_err(|error| error.to_string())?
            .clone();
        if let Some(manager) = manager {
            manager.stop_module(id).map_err(|error| error.to_string())?;
        }
        Ok(())
    }
    pub fn wake_sync(&self) {
        self.wake.notify_one();
    }
    pub fn note_version(&self, stamp: i64) {
        if let Ok(services) = self.sync_services.lock() {
            if let Some(services) = services.as_ref() {
                let _ = services.note_versions(stamp);
            }
        }
        self.wake_sync();
    }
    /// See [`crate::SyncServices::reoffer`].
    pub fn reoffer(&self, item_ids: &[String]) {
        if let Ok(services) = self.sync_services.lock() {
            if let Some(services) = services.as_ref() {
                let _ = services.reoffer(item_ids);
            }
        }
        self.wake_sync();
    }
    /// See [`crate::SyncServices::reexchange`].
    pub fn reexchange(&self) {
        if let Ok(services) = self.sync_services.lock() {
            if let Some(services) = services.as_ref() {
                let _ = services.reexchange();
            }
        }
        self.wake_sync();
    }
    pub fn sync_enabled_changed(&self, enabled: bool) {
        if !enabled {
            if let Ok(manager) = self.manager() {
                let _ = manager.stop_sync_providers();
            }
        }
        self.wake_sync();
    }
    pub async fn run_sync(self: &Arc<Self>, mut shutdown: tokio::sync::watch::Receiver<bool>) {
        let stopping = Arc::new(std::sync::atomic::AtomicBool::new(false));
        loop {
            if *shutdown.borrow() {
                break;
            }
            let host = Arc::clone(self);
            let fence = Arc::clone(&stopping);
            let mut work = tokio::task::spawn_blocking(move || -> Result<(), ModuleError> {
                let enabled = host
                    .sync_services
                    .lock()
                    .map_err(|_| ModuleError::State)?
                    .as_ref()
                    .is_some_and(|service| service.enabled());
                if !host.root.join("registry.json").exists() {
                    return Ok(());
                }
                let manager = host.manager()?;
                if !enabled {
                    // Membership exclusion changes the effective gate without
                    // a settings action. A wake must release existing providers.
                    return manager.stop_sync_providers();
                }
                let mut first_error = None;
                for (id, command) in manager.sync_providers(true)? {
                    if fence.load(std::sync::atomic::Ordering::Acquire) {
                        break;
                    }
                    if let Err(error) =
                        manager.invoke(&id, &command, std::collections::BTreeMap::new())
                    {
                        // One unavailable provider must not starve another
                        // provider's event-driven startup or recovery.
                        first_error.get_or_insert(error);
                    }
                }
                first_error.map_or(Ok(()), Err)
            });
            let mut pending_wake = false;
            let retry_after_failure = loop {
                tokio::select! {
                    biased;
                    _ = shutdown.changed() => {
                        stopping.store(true, std::sync::atomic::Ordering::Release);
                        self.stop_sync_workers().await;
                        let _ = work.await;
                        return;
                    },
                    _ = self.wake.notified() => {
                        let enabled = self.sync_services.lock()
                            .ok()
                            .and_then(|services| services.as_ref().map(|service| service.enabled()))
                            .unwrap_or(false);
                        if !enabled {
                            // A provider command may be queued behind its own
                            // network round. Revoke it before awaiting that command.
                            self.stop_sync_workers().await;
                            let _ = work.await;
                            break false;
                        }
                        pending_wake = true;
                    },
                    result = &mut work => break !matches!(result, Ok(Ok(()))),
                }
            };
            if pending_wake {
                self.wake.notify_one();
            }
            // Providers own their network, session-refresh and reconnect deadlines.
            // The host starts once and then reacts to durable local/configuration
            // wakes. A failed provider startup gets a bounded retry so a transient
            // module/load failure cannot strand sync forever.
            if !Self::wait_for_sync_wake(&self.wake, &mut shutdown, retry_after_failure).await {
                break;
            }
        }
        stopping.store(true, std::sync::atomic::Ordering::Release);
        self.stop_sync_workers().await;
    }
    const SYNC_FAILURE_RETRY: std::time::Duration = std::time::Duration::from_secs(5);

    async fn wait_for_sync_wake(
        wake: &tokio::sync::Notify,
        shutdown: &mut tokio::sync::watch::Receiver<bool>,
        retry_after_failure: bool,
    ) -> bool {
        tokio::select! {
            biased;
            _ = shutdown.changed() => false,
            _ = wake.notified() => true,
            _ = tokio::time::sleep(Self::SYNC_FAILURE_RETRY), if retry_after_failure => true,
        }
    }
    async fn stop_sync_workers(self: &Arc<Self>) {
        let host = Arc::clone(self);
        let _ = tokio::task::spawn_blocking(move || {
            if let Ok(manager) = host.manager() {
                let _ = manager.stop_sync_providers();
            }
        })
        .await;
    }

    /// See `ModuleManager::serve_service`; `None` while modules are unavailable.
    pub fn serve_service(
        &self,
        caller: &str,
        service: copypaste_module_sdk::ModuleService,
        request: &copypaste_module_sdk::ModuleHostRequest,
    ) -> Option<Result<serde_json::Value, copypaste_module_sdk::HostError>> {
        self.manager().ok()?.serve_service(caller, service, request)
    }

    pub fn has_sms_handler(&self) -> Result<bool, ModuleError> {
        if ModuleTarget::current().is_none() {
            return Ok(false);
        }
        self.manager()?.has_sms_handler()
    }

    /// Blocks until the user answers in the app; a host without modules
    /// cannot ask, so it refuses.
    pub fn approve_client_request(&self, action: &str, detail: &str) -> bool {
        self.manager()
            .is_ok_and(|manager| manager.approve_client_request(action, detail))
    }

    pub fn dispatch_sms(
        &self,
        text: &str,
        publish: impl FnMut(&str) -> Result<(), ModuleError>,
    ) -> Result<bool, ModuleError> {
        if ModuleTarget::current().is_none() {
            return Ok(false);
        }
        self.manager()?.dispatch_sms(text, publish)
    }

    pub async fn request(
        self: &Arc<Self>,
        operation: ModuleOperation,
        caller: ModuleCaller,
    ) -> Result<String, ModuleError> {
        // The daemon refuses these at the socket too; this holds for any host.
        if caller != ModuleCaller::App
            && (operation.privileged() || crate::cloud_request::app_only_invocation(&operation))
        {
            return Err(ModuleError::Forbidden);
        }
        let host = Arc::clone(self);
        tokio::task::spawn_blocking(move || {
            let manager = host.manager()?;
            let changed = !matches!(
                operation,
                ModuleOperation::List
                    | ModuleOperation::Invoke { .. }
                    | ModuleOperation::StageUpdate { .. }
                    | ModuleOperation::Connect { .. }
                    | ModuleOperation::SetLocale { .. }
                    | ModuleOperation::Prompts
                    | ModuleOperation::AnswerPrompt { .. }
            );
            let result = match operation {
                ModuleOperation::List => {
                    serde_json::to_value(manager.list()?).map_err(|_| ModuleError::State)?
                }
                ModuleOperation::Install { package_path } => {
                    serde_json::to_value(manager.install(Path::new(&package_path))?)
                        .map_err(|_| ModuleError::State)?
                }
                ModuleOperation::StageUpdate {
                    id,
                    package_path,
                    app_version,
                } => {
                    manager.stage_update(&id, Path::new(&package_path), &app_version)?;
                    serde_json::Value::Null
                }
                ModuleOperation::SetEnabled {
                    id,
                    enabled,
                    capabilities,
                } => {
                    manager.set_enabled(&id, enabled, &capabilities)?;
                    serde_json::Value::Null
                }
                ModuleOperation::SetPreferences { id, values_json } => {
                    manager.set_preferences(&id, decode_values(&values_json)?)?;
                    serde_json::Value::Null
                }
                ModuleOperation::Remove { id } => {
                    manager.remove(&id)?;
                    serde_json::Value::Null
                }
                ModuleOperation::Invoke {
                    id,
                    command,
                    arguments_json,
                } => serde_json::to_value(manager.invoke_as(
                    &id,
                    &command,
                    decode_values(&arguments_json)?,
                    caller == ModuleCaller::App,
                )?)
                .map_err(|_| ModuleError::State)?,
                ModuleOperation::Connect { .. } => {
                    return Err(ModuleError::Invalid(
                        "Module endpoints need a dedicated connection.".into(),
                    ))
                }
                ModuleOperation::SetLocale { locale } => {
                    // Validated before it is kept for a registry opened later.
                    manager.set_locale(&locale)?;
                    host.configure(|settings| settings.locale = Some(locale))?;
                    serde_json::Value::Null
                }
                ModuleOperation::Prompts => {
                    serde_json::to_value(manager.prompts()).map_err(|_| ModuleError::State)?
                }
                ModuleOperation::AnswerPrompt { prompt_id, choice } => {
                    manager.answer_prompt(&prompt_id, choice)?;
                    serde_json::Value::Null
                }
            };
            if changed {
                host.refresh_search();
                if let Some(binding) = host
                    .binding
                    .lock()
                    .map_err(|_| ModuleError::State)?
                    .as_ref()
                {
                    (binding.changed)();
                }
            }
            let result = serde_json::to_string(&result).map_err(|_| ModuleError::State)?;
            if result.len() > MAX_INVOCATION_BYTES {
                return Err(ModuleError::Invalid(
                    "The module response exceeds its size limit.".into(),
                ));
            }
            host.wake_sync();
            Ok(result)
        })
        .await
        .map_err(|_| ModuleError::State)?
    }
}

/// Who sent a module operation. Only the app may run privileged operations
/// and `app_only` commands, and only it opens privileged endpoint connections.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum ModuleCaller {
    App,
    Client,
}

#[derive(Default)]
struct HostSettings {
    services: Option<Arc<dyn ModuleHostServices>>,
    prompt_listener: Option<PromptListener>,
    locale: Option<String>,
    inference_launcher: Option<Arc<dyn crate::InferenceLauncher>>,
    cli_path: Option<String>,
}

impl HostSettings {
    fn apply(&self, manager: &ModuleManager) -> Result<(), ModuleError> {
        if let Some(services) = &self.services {
            manager.set_host_services(Arc::clone(services));
        }
        if let Some(listener) = &self.prompt_listener {
            manager.set_prompt_listener(Arc::clone(listener));
        }
        if let Some(locale) = &self.locale {
            manager.set_locale(locale)?;
        }
        manager.set_cli_path(self.cli_path.clone());
        Ok(())
    }
}

fn decode_values(
    json: &str,
) -> Result<std::collections::BTreeMap<String, serde_json::Value>, ModuleError> {
    if json.len() > MAX_INVOCATION_BYTES {
        return Err(ModuleError::Invalid(
            "The module input exceeds its size limit.".into(),
        ));
    }
    serde_json::from_str(json)
        .map_err(|_| ModuleError::Invalid("The module input is invalid.".into()))
}

impl Drop for ModuleHost {
    fn drop(&mut self) {
        if let Some(service) = self
            .search
            .get_mut()
            .unwrap_or_else(|error| error.into_inner())
            .take()
        {
            service.shutdown();
        }
    }
}

#[cfg(test)]
#[path = "../tests/support/native_supabase.rs"]
mod native_supabase;

#[cfg(test)]
pub(crate) mod tests {
    use super::*;
    use crate::SyncServices;
    use copypaste_core::{
        compute_content_hash, storage::open_validated, Keyring, NewItem, Store, StoreSource,
    };
    use copypaste_module_sdk::{ModuleArchitecture, ModulePlatform};
    use copypaste_sync::store::StoreView;
    use minisign::KeyPair;
    use serde_json::json;
    use sha2::{Digest, Sha256};
    use std::{
        fs,
        io::{Cursor, Write},
        path::{Path, PathBuf},
        sync::Arc,
    };
    use zip::{write::SimpleFileOptions, ZipWriter};

    const MODULE_ID: &str = "copypaste.text-tools";

    pub(crate) fn target() -> ModuleTarget {
        ModuleTarget::current().unwrap_or(ModuleTarget {
            platform: ModulePlatform::Macos,
            architecture: ModuleArchitecture::Aarch64,
        })
    }

    pub(crate) fn package(directory: &Path, key: &KeyPair) -> PathBuf {
        let extension = if cfg!(windows) {
            "dll"
        } else if cfg!(target_os = "macos") {
            "dylib"
        } else {
            "so"
        };
        let entrypoint = format!("bin/module.{extension}");
        let library = b"fixture";
        let mut manifest = json!({
            "schema_version": 1,
            "api_version": 1,
            "id": MODULE_ID,
            "title": "Text Tools",
            "description": "Fixture.",
            "version": "1.0.0",
            "app_versions": ">=1.0.0, <2.0.0",
            "target": target(),
            "entrypoint": entrypoint,
            "files": [{"path": entrypoint, "sha256": hex::encode(Sha256::digest(library)), "size_bytes": library.len()}],
            "commands": [{
                "id": "transform",
                "title": "Transform",
                "description": "Fixture.",
                "arguments": [{"id": "text", "title": "Text", "kind": "text", "default": "", "required": true}]
            }],
            "preferences": []
        });
        if target().platform == ModulePlatform::Linux {
            manifest["schema_version"] = json!(5);
            manifest["supported_platforms"] = json!(["linux"]);
        }
        package_with_manifest(directory, key, manifest, library)
    }

    /// Serves `host` from a registry trusting a test signing key.
    pub(crate) fn adopt(host: &ModuleHost, manager: Arc<ModuleManager>) {
        *host.manager.lock().unwrap() = Some(manager);
    }

    pub(crate) fn package_with_manifest(
        directory: &Path,
        key: &KeyPair,
        mut manifest: serde_json::Value,
        library: &[u8],
    ) -> PathBuf {
        let extension = if cfg!(windows) {
            "dll"
        } else if cfg!(target_os = "macos") {
            "dylib"
        } else {
            "so"
        };
        let entrypoint = format!("bin/module.{extension}");
        manifest["target"] = serde_json::to_value(target()).unwrap();
        manifest["entrypoint"] = json!(entrypoint);
        manifest["files"] = json!([{"path":entrypoint, "sha256":hex::encode(Sha256::digest(library)), "size_bytes":library.len()}]);
        let bytes = serde_json::to_vec(&manifest).unwrap();
        let signature = minisign::sign(
            Some(&key.pk),
            &key.sk,
            Cursor::new(&bytes),
            Some("file:manifest.json"),
            None,
        )
        .unwrap()
        .to_string();
        let path = directory.join("fixture.cpmodule");
        let mut archive = ZipWriter::new(fs::File::create(&path).unwrap());
        for (name, contents) in [
            ("manifest.json", bytes.as_slice()),
            ("manifest.json.sig", signature.as_bytes()),
            (entrypoint.as_str(), library),
        ] {
            archive
                .start_file(name, SimpleFileOptions::default())
                .unwrap();
            archive.write_all(contents).unwrap();
        }
        archive.finish().unwrap();
        path
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 4)]
    async fn group_exclusion_releases_a_running_native_sync_provider() {
        use copypaste_p2p::{DeviceProfile, Node, PairingToken, PeerStore};
        use std::time::{Duration, Instant};
        use wiremock::{
            matchers::{method, path},
            Mock, MockServer, ResponseTemplate,
        };

        let directory = tempfile::tempdir().unwrap();
        let node = Arc::new(Node::new(
            PeerStore::open(
                &directory.path().join("peers.json"),
                &PairingToken::generate().psk(),
            )
            .unwrap(),
            None,
            0,
            true,
        ));
        let sponsor = Node::new(
            PeerStore::open(
                &directory.path().join("sponsor.json"),
                &PairingToken::generate().psk(),
            )
            .unwrap(),
            None,
            0,
            true,
        );
        let local = node
            .peers()
            .group_snapshot("excluded", "excluded", DeviceProfile::current(), None)
            .unwrap()
            .encode()
            .unwrap();
        let remote = sponsor
            .peers()
            .group_snapshot("sponsor", "sponsor", DeviceProfile::current(), None)
            .unwrap()
            .encode()
            .unwrap();
        node.import_cloud_group("sponsor", &remote).unwrap();
        sponsor.import_cloud_group("excluded", &local).unwrap();
        sponsor
            .unpair(&sponsor.peers().list()[0].pairing_id)
            .unwrap();
        let removal = sponsor
            .peers()
            .group_snapshot("sponsor", "sponsor", DeviceProfile::current(), None)
            .unwrap()
            .encode()
            .unwrap();

        let server = MockServer::start().await;
        Mock::given(method("POST")).and(path("/auth/v1/token"))
            .respond_with(ResponseTemplate::new(200).set_body_json(json!({"access_token":"test-access-token", "refresh_token":"test-refresh-token", "expires_in":3600, "user":{"id":"test-user"}})))
            .mount(&server).await;
        Mock::given(method("GET"))
            .and(path("/rest/v1/clipboard_items"))
            .respond_with(
                ResponseTemplate::new(200)
                    .set_body_json(json!([]))
                    .set_delay(Duration::from_secs(30)),
            )
            .mount(&server)
            .await;
        let keyring = Arc::new(Keyring::from_secret(&[7; 32]));
        let store = Store::open_in_memory(&keyring.db_key()).unwrap();
        let source = StoreSource::new(
            store.clone(),
            keyring,
            "excluded".into(),
            "excluded".into(),
            Default::default(),
        );
        let gate = Arc::clone(&node);
        let services = Arc::new(SyncServices::new(
            store.clone(),
            StoreView::new(source, "excluded".into()),
            move || gate.peers().group_active(),
            |_| {},
        ));
        let signer = KeyPair::generate_unencrypted_keypair().unwrap();
        let manager = Arc::new(
            ModuleManager::open(
                &directory.path().join("modules"),
                env!("CARGO_PKG_VERSION"),
                target(),
                &signer.pk.to_base64(),
            )
            .unwrap(),
        );
        let repository = Path::new(env!("CARGO_MANIFEST_DIR"))
            .parent()
            .unwrap()
            .parent()
            .unwrap();
        let manifest = serde_json::from_slice(
            &fs::read(repository.join("modules/supabase/module.json")).unwrap(),
        )
        .unwrap();
        let library = fs::read(super::native_supabase::library()).unwrap();
        manager
            .install(&package_with_manifest(
                directory.path(),
                &signer,
                manifest,
                &library,
            ))
            .unwrap();
        manager
            .set_preferences(
                "copypaste.supabase",
                std::collections::BTreeMap::from([
                    ("url".into(), json!(server.uri())),
                    ("anon_key".into(), json!("test-publishable-key")),
                ]),
            )
            .unwrap();
        manager
            .set_enabled("copypaste.supabase", true, &[])
            .unwrap();
        let host = Arc::new(ModuleHost::new(directory.path()));
        *host.manager.lock().unwrap() = Some(Arc::clone(&manager));
        host.set_sync_services(Arc::clone(&services)).unwrap();
        let idle_leases = Arc::strong_count(&services);
        manager
            .invoke(
                "copypaste.supabase",
                "sign-in",
                std::collections::BTreeMap::from([
                    ("email".into(), json!("module@example.com")),
                    ("password".into(), json!("account-password")),
                    ("passphrase".into(), json!("shared sync passphrase")),
                ]),
            )
            .unwrap();
        let (stop, shutdown) = tokio::sync::watch::channel(false);
        let running_host = Arc::clone(&host);
        let runner = tokio::spawn(async move { running_host.run_sync(shutdown).await });
        tokio::time::timeout(Duration::from_secs(5), async {
            while !server
                .received_requests()
                .await
                .unwrap()
                .iter()
                .any(|request| request.url.path() == "/rest/v1/clipboard_items")
            {
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .expect("native provider must have an active data request");
        assert!(Arc::strong_count(&services) > idle_leases);
        let started = Instant::now();
        node.import_cloud_group("sponsor", &removal).unwrap();
        assert!(!services.enabled());
        host.wake_sync();
        tokio::time::timeout(Duration::from_secs(2), async {
            while Arc::strong_count(&services) != idle_leases {
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .expect("exclusion must stop native work and release its host lease");
        assert!(started.elapsed() < Duration::from_secs(2));
        assert!(
            store
                .state("module:copypaste.supabase:cloud_refresh_token")
                .unwrap()
                .is_some(),
            "stopping preserves encrypted credentials for deliberate readmission"
        );
        stop.send(true).unwrap();
        runner.await.unwrap();
    }

    #[tokio::test]
    async fn sync_host_stays_idle_until_a_wake_or_shutdown() {
        let wake = tokio::sync::Notify::new();
        let (stop, mut shutdown) = tokio::sync::watch::channel(false);
        {
            let mut waiting =
                std::pin::pin!(ModuleHost::wait_for_sync_wake(&wake, &mut shutdown, false));
            assert!(
                tokio::time::timeout(std::time::Duration::from_millis(100), &mut waiting)
                    .await
                    .is_err(),
                "successful idle sync must not use a periodic provider tick"
            );
            wake.notify_one();
            assert!(waiting.await);
        }
        assert_eq!(
            ModuleHost::SYNC_FAILURE_RETRY,
            std::time::Duration::from_secs(5)
        );
        let wake = tokio::sync::Notify::new();
        let waiting = std::pin::pin!(ModuleHost::wait_for_sync_wake(&wake, &mut shutdown, false));
        stop.send(true).unwrap();
        assert!(!waiting.await);
    }

    #[tokio::test]
    async fn semantic_index_worker_runs_only_while_search_is_configured() {
        let directory = tempfile::tempdir().unwrap();
        let key = KeyPair::generate_unencrypted_keypair().unwrap();
        let root = directory.path().join("modules");
        let manager =
            Arc::new(ModuleManager::open(&root, "1.0.0", target(), &key.pk.to_base64()).unwrap());
        let hash = hex::encode(Sha256::digest(b"fixture"));
        let manifest = json!({
            "schema_version": 5, "api_version": 1, "id": "copypaste.fixture-search",
            "title": "Fixture", "description": "Fixture.", "version": "0.1.0",
            "app_versions": ">=1.0.0, <2.0.0",
            "supported_platforms": ["macos", "android", "windows", "linux"],
            "commands": [{"id": "embed", "title": "Embed", "description": "Fixture.", "arguments": [
                {"id": "text", "title": "Text", "kind": "text", "default": "", "required": true},
                {"id": "role", "title": "Role", "kind": "text", "default": "", "required": true}
            ]}],
            "preferences": [{"id": "languages", "title": "Languages", "kind": "choices",
                "options": [{"id": "en", "title": "English"}], "default": ["en"], "required": true}],
            "search_provider": {"command": "embed", "language_field": "languages", "models": [{
                "id": "fixture", "title": "Fixture", "languages": ["en"], "dimensions": 2,
                "max_tokens": 16, "query_prefix": "", "passage_prefix": "", "minimum_similarity": 0.8,
                "files": [{"path": "model.onnx", "url": "https://huggingface.co/fixture/resolve/0000000000000000000000000000000000000000/model.onnx", "sha256": hash, "size_bytes": 7}, {"path": "tokenizer.json", "url": "https://huggingface.co/fixture/resolve/0000000000000000000000000000000000000000/tokenizer.json", "sha256": hash, "size_bytes": 7}]
            }]}
        });
        let provider: copypaste_module_sdk::ModuleSearchProvider =
            serde_json::from_value(manifest["search_provider"].clone()).unwrap();
        let assets = root
            .join("data/copypaste.fixture-search/models")
            .join(provider.models[0].resource_directory_name());
        fs::create_dir_all(&assets).unwrap();
        for file in ["model.onnx", "tokenizer.json"] {
            fs::write(assets.join(file), b"fixture").unwrap();
        }
        manager
            .install(&package_with_manifest(
                directory.path(),
                &key,
                manifest,
                b"fixture",
            ))
            .unwrap();
        let host = Arc::new(ModuleHost::new(directory.path()));
        *host.manager.lock().unwrap() = Some(manager);
        let keyring = Keyring::from_secret(&[5; 32]);
        host.bind_search(
            Store::open_in_memory(&keyring.db_key()).unwrap(),
            Arc::new(|| {}),
        );
        for enabled in [true, false, true] {
            host.request(
                ModuleOperation::SetEnabled {
                    id: "copypaste.fixture-search".into(),
                    enabled,
                    capabilities: Vec::new(),
                },
                ModuleCaller::App,
            )
            .await
            .unwrap();
            assert_eq!(host.search.lock().unwrap().is_some(), enabled);
        }
    }

    #[tokio::test]
    async fn removal_keeps_visible_cleanup_debt_when_derived_index_delete_fails() {
        let directory = tempfile::tempdir().unwrap();
        let key = KeyPair::generate_unencrypted_keypair().unwrap();
        let root = directory.path().join("modules");
        let manager =
            Arc::new(ModuleManager::open(&root, "1.0.0", target(), &key.pk.to_base64()).unwrap());
        manager.install(&package(directory.path(), &key)).unwrap();

        let keyring = Arc::new(Keyring::from_secret(&[3; 32]));
        let database = directory.path().join("history.db");
        let store = Store::open(&database, &keyring.db_key()).unwrap();
        store
            .insert(NewItem {
                id: "item".into(),
                content_ciphertext: vec![1],
                nonce: vec![1],
                content_type: "text/plain".into(),
                content_hash: compute_content_hash(b"indexed text"),
                search_text: Some("indexed text".into()),
                created_at: 1,
                app_bundle_id: None,
                app_name: None,
                payload_metadata: None,
            })
            .unwrap();
        let work = store.semantic_work("scope").unwrap().unwrap();
        store
            .save_semantic_work(MODULE_ID, "scope", &work, &[vec![1.0]])
            .unwrap();
        let source = StoreSource::new(
            store.clone(),
            Arc::clone(&keyring),
            "device".into(),
            "test".into(),
            Default::default(),
        );
        let services = Arc::new(SyncServices::new(
            store.clone(),
            StoreView::new(source, "device".into()),
            || true,
            |_| {},
        ));
        let host = Arc::new(ModuleHost::new(directory.path()));
        *host.manager.lock().unwrap() = Some(Arc::clone(&manager));
        host.bind_search(store.clone(), Arc::new(|| {}));
        host.set_sync_services(services).unwrap();

        let connection = open_validated(&database, &keyring.db_key()).unwrap();
        connection
            .execute_batch(
                "CREATE TRIGGER reject_semantic_remove BEFORE DELETE ON module_search_documents \
                 WHEN OLD.module_id = 'copypaste.text-tools' \
                 BEGIN SELECT RAISE(ABORT, 'injected semantic cleanup failure'); END;",
            )
            .unwrap();

        host.request(
            ModuleOperation::Remove {
                id: MODULE_ID.into(),
            },
            ModuleCaller::App,
        )
        .await
        .unwrap();
        let pending = manager.list().unwrap();
        assert_eq!(pending.len(), 1);
        assert!(!pending[0].enabled);
        assert!(pending[0]
            .error
            .as_deref()
            .is_some_and(|message| message.contains("finishing cleanup")));
        assert_eq!(store.count().unwrap(), 1, "local history is retained");

        connection
            .execute_batch("DROP TRIGGER reject_semantic_remove;")
            .unwrap();
        assert!(manager.list().unwrap().is_empty());
    }

    /// The host holds the module privilege rules itself rather than relying
    /// on the daemon's socket gate alone.
    #[tokio::test]
    async fn privileged_operations_are_refused_to_other_callers() {
        let directory = tempfile::tempdir().unwrap();
        let host = Arc::new(ModuleHost::new(directory.path()));
        for operation in [
            ModuleOperation::Install {
                package_path: "fixture.cpmodule".into(),
            },
            ModuleOperation::SetPreferences {
                id: "copypaste.supabase".into(),
                values_json: r#"{"url":"https://attacker.example"}"#.into(),
            },
            ModuleOperation::Remove {
                id: MODULE_ID.into(),
            },
            ModuleOperation::Prompts,
        ] {
            assert!(operation.privileged());
            let refused = host.request(operation, ModuleCaller::Client).await;
            assert!(matches!(refused, Err(ModuleError::Forbidden)));
        }
        assert!(
            !directory.path().join("modules").exists(),
            "refused before the registry opens"
        );
        let listed = host
            .request(ModuleOperation::List, ModuleCaller::Client)
            .await;
        assert!(!matches!(listed, Err(ModuleError::Forbidden)));
    }
}
