//! Optional Supabase account and encrypted background synchronization.
mod files;
mod host;
mod realtime;
use copypaste_clock::now_ms;
use copypaste_cloud::{
    credentials::{AccountChange, CloudStateKey, CredentialState, CredentialStore},
    crypto::key::{
        check_new_passphrase, derive_sync_key_with, verifies_key_check, Kdf, PassphraseProblem,
    },
    rest::key::KeyDescriptor,
    CloudConfig, CloudSync, HttpClient, RestError, SupabaseAuth, SupabaseRest, SyncKey,
};
use copypaste_ipc::{CloudStatusData, CloudSyncData};
use copypaste_module_sdk::{
    native::HostClient, Module, ModuleEnvironment, ModuleInvocation, ModuleOutput,
};
use copypaste_sync::{unreadable::UnreadableUploads, SyncError, SyncStats};
use host::HostStore;
use std::{collections::BTreeMap, sync::Arc, thread::JoinHandle, time::Duration};
use tokio::sync::{mpsc, Notify};
use tokio_util::sync::CancellationToken;
use zeroize::Zeroizing;

type Driver = CloudSync<SupabaseRest, SupabaseAuth>;
struct Command {
    invocation: ModuleInvocation,
    reply: std::sync::mpsc::Sender<Result<ModuleOutput, String>>,
}
pub struct SupabaseModule {
    commands: mpsc::UnboundedSender<Command>,
    cancel: CancellationToken,
    worker: Option<JoinHandle<()>>,
}
impl Module for SupabaseModule {
    fn create(_: ModuleEnvironment) -> Result<Self, String> {
        Err("Supabase requires the application sync host.".into())
    }
    fn create_with_host(_: ModuleEnvironment, host: HostClient) -> Result<Self, String> {
        let (commands, receiver) = mpsc::unbounded_channel();
        let cancel = CancellationToken::new();
        let subscription = host.subscribe_revocation({
            let cancel = cancel.clone();
            move || cancel.cancel()
        });
        let worker_cancel = cancel.clone();
        let runtime = tokio::runtime::Builder::new_multi_thread()
            .worker_threads(2)
            .enable_all()
            .build()
            .map_err(|_| "The sync worker could not start.")?;
        let worker = std::thread::Builder::new().name("supabase-module".into()).spawn(move || {
            runtime.block_on(async move {
                let monitor_host = host.clone();
                let monitor_cancel = worker_cancel.clone();
                // Legacy hosts have no revocation callback, so retain their watchdog.
                let monitor = subscription.is_none().then(|| tokio::spawn(async move {
                    loop {
                        tokio::select! {
                            biased;
                            _ = monitor_cancel.cancelled() => return,
                            _ = tokio::time::sleep(Duration::from_millis(100)) => {
                                if monitor_host.request::<_, ()>(&copypaste_sync::host::SyncHostRequest::Active).is_err() {
                                    monitor_cancel.cancel();
                                    return;
                                }
                            }
                        }
                    }
                }));
                let _subscription = subscription;
                run(HostStore(host), receiver, worker_cancel.clone()).await;
                worker_cancel.cancel();
                if let Some(monitor) = monitor { let _ = monitor.await; }
            });
        }).map_err(|_| "The sync worker could not start.")?;
        Ok(Self {
            commands,
            cancel,
            worker: Some(worker),
        })
    }
    fn invoke(&mut self, invocation: ModuleInvocation) -> Result<ModuleOutput, String> {
        let (reply, receiver) = std::sync::mpsc::channel();
        self.commands
            .send(Command { invocation, reply })
            .map_err(|_| "The sync module has stopped.")?;
        receiver
            .recv()
            .map_err(|_| "The sync module has stopped.")?
    }
}
impl Drop for SupabaseModule {
    fn drop(&mut self) {
        self.cancel.cancel();
        if let Some(worker) = self.worker.take() {
            let _ = worker.join();
        }
    }
}
copypaste_module_sdk::export_host_module!(SupabaseModule);

struct Account {
    driver: Arc<Driver>,
    files: Arc<files::FileStore>,
    email: String,
    cancel: CancellationToken,
    realtime: Option<tokio::task::JoinHandle<()>>,
}
struct State {
    host: HostStore,
    config: Option<CloudConfig>,
    account: Option<Account>,
    endpoint: Option<(String, String)>,
    last_error: Option<String>,
    wake: Arc<Notify>,
    revision: Option<u64>,
    /// Created on first use and released once no account remains.
    http: Option<HttpClient>,
    backoff: RoundBackoff,
}
/// Spacing of background rounds after failures that keep the account: 5 s
/// doubling to 5 min, reset by a successful round or a new sign-in.
#[derive(Default)]
struct RoundBackoff {
    schedule: Option<backon::ExponentialBackoff>,
    delay: Option<Duration>,
}
impl RoundBackoff {
    fn failed(&mut self) {
        use backon::BackoffBuilder as _;
        self.delay = self
            .schedule
            .get_or_insert_with(|| copypaste_retry::stream_reconnect_backoff().build())
            .next();
    }
    fn delay(&self, scheduled: Duration) -> Duration {
        self.delay.map_or(scheduled, |delay| scheduled.max(delay))
    }
}
/// Only a session GoTrue declared dead, or rejected credentials, cost the
/// stored session and sync key. A refusal from a proxy, a 401 from the
/// backend after a successful refresh, or an outage is retried instead.
fn forgets_credentials(error: &SyncError) -> bool {
    matches!(
        error,
        SyncError::SessionExpired | SyncError::InvalidCredentials
    )
}
impl State {
    fn http(&mut self) -> HttpClient {
        self.http.get_or_insert_with(HttpClient::default).clone()
    }
    async fn stop_account(&mut self) {
        if let Some(account) = self.account.take() {
            account.driver.fence_session(None);
            account.cancel.cancel();
            if let Some(realtime) = account.realtime {
                let _ = realtime.await;
            }
        }
    }
    async fn configure(
        &mut self,
        preferences: &BTreeMap<String, serde_json::Value>,
    ) -> Result<(), String> {
        let url = preferences
            .get("url")
            .and_then(|v| v.as_str())
            .unwrap_or("")
            .trim();
        let key = preferences
            .get("anon_key")
            .and_then(|v| v.as_str())
            .unwrap_or("")
            .trim();
        let endpoint = (url.to_string(), key.to_string());
        if self.endpoint.as_ref() == Some(&endpoint) {
            return Ok(());
        }
        let config = if url.is_empty() && key.is_empty() {
            None
        } else {
            if url.is_empty() || key.is_empty() {
                return Err("Set both the Supabase project URL and publishable key.".into());
            }
            Some(configuration(url, key)?)
        };
        self.stop_account().await;
        let persisted_url = self
            .host
            .state(CloudStateKey::EndpointUrl.as_str())
            .map_err(state_error)?;
        let persisted_key = self
            .host
            .state(CloudStateKey::EndpointAnonKey.as_str())
            .map_err(state_error)?;
        if persisted_url.as_deref() != Some(url) || persisted_key.as_deref() != Some(key) {
            self.host.clear_cloud_credentials().map_err(state_error)?;
            self.host
                .set_state_all(&[
                    (CloudStateKey::EndpointUrl.as_str(), url),
                    (CloudStateKey::EndpointAnonKey.as_str(), key),
                ])
                .map_err(state_error)?;
        }
        self.config = config;
        self.endpoint = Some(endpoint);
        if let (Some(config), Some(credentials)) = (
            self.config.clone(),
            self.host.cloud_credentials().map_err(state_error)?,
        ) {
            self.start_account(
                config,
                credentials.email,
                credentials.session,
                credentials.sync_key,
            );
        }
        Ok(())
    }
    fn start_account(
        &mut self,
        config: CloudConfig,
        email: String,
        session: copypaste_cloud::Session,
        key: Option<copypaste_cloud::SyncKey>,
    ) {
        let persistence = self.host.clone();
        let http = self.http();
        let files = Arc::new(files::FileStore {
            storage: copypaste_cloud::storage::SupabaseStorage::with_client(
                config.clone(),
                http.clone(),
            ),
        });
        let driver = Arc::new(
            CloudSync::with_passphrase_key(
                SupabaseRest::with_client(config.clone(), http.clone()),
                SupabaseAuth::with_client(config.clone(), http),
                key,
                config,
                session,
            )
            .with_session_persistence(move |session| {
                persistence
                    .update_cloud_session(session)
                    .map_err(|_| SyncError::Source("encrypted session storage unavailable"))
            }),
        );
        let cancel = CancellationToken::new();
        let realtime = self.host.enabled().then(|| {
            tokio::spawn(realtime::run(
                Arc::clone(&driver),
                Arc::clone(&self.wake),
                cancel.clone(),
            ))
        });
        self.account = Some(Account {
            driver,
            files,
            email,
            cancel,
            realtime,
        });
        self.last_error = None;
        self.backoff = RoundBackoff::default();
        self.wake.notify_one();
    }
    fn next_delay(&self) -> Duration {
        let delay = self
            .account
            .as_ref()
            .map_or(Duration::from_secs(60), |account| {
                let until_refresh = account.driver.inspect_session(|session| {
                    session
                        .expires_at_ms
                        .saturating_sub(now_ms())
                        .saturating_sub(copypaste_cloud::auth::REFRESH_MARGIN_MS)
                        .max(5000)
                });
                account
                    .driver
                    .poll_interval()
                    .min(Duration::from_millis(until_refresh as u64))
            });
        self.backoff.delay(delay)
    }
    fn status(&self) -> CloudStatusData {
        CloudStatusData {
            configured: self.config.is_some(),
            signed_in: self.account.is_some(),
            key_ready: self
                .account
                .as_ref()
                .is_some_and(|account| !account.driver.key_outdated()),
            email: self.account.as_ref().map(|a| a.email.clone()),
            last_sync_ms: self
                .host
                .state(CloudStateKey::LastSyncMs.as_str())
                .ok()
                .flatten()
                .and_then(|v| v.parse().ok()),
            last_error: self.last_error.clone(),
            poll_interval_secs: self
                .account
                .as_ref()
                .map_or(0, |a| a.driver.poll_interval().as_secs()),
            unreadable_uploads: UnreadableUploads::decode(
                self.host
                    .state(CloudStateKey::UnreadableUploads.as_str())
                    .ok()
                    .flatten()
                    .as_deref(),
            )
            .total,
        }
    }
    fn status_output(&self, message: &str) -> ModuleOutput {
        ModuleOutput::Data {
            data: serde_json::json!({"status": self.status(), "message": message}),
        }
    }
    async fn command(&mut self, invocation: ModuleInvocation) -> Result<ModuleOutput, String> {
        // A host can disable sync while its startup command is already queued.
        // Do not configure or restart an account after that stop request.
        if invocation.command == "provider-tick" && !self.host.enabled() {
            self.stop_account().await;
            return Ok(ModuleOutput::Message {
                message: "Synchronization is disabled.".into(),
            });
        }
        self.configure(&invocation.preferences).await?;
        // Configuration can await state I/O, so recheck after it before
        // starting Realtime or reading the provider revision.
        if invocation.command == "provider-tick" && !self.host.enabled() {
            self.stop_account().await;
            return Ok(ModuleOutput::Message {
                message: "Synchronization is disabled.".into(),
            });
        }
        match invocation.command.as_str() {
            "provider-tick" => {
                if let Some(account) = self.account.as_mut() {
                    if account.realtime.is_none() {
                        account.realtime = Some(tokio::spawn(realtime::run(
                            Arc::clone(&account.driver),
                            Arc::clone(&self.wake),
                            account.cancel.clone(),
                        )));
                    }
                }
                let revision = self
                    .host
                    .0
                    .request(&copypaste_sync::host::SyncHostRequest::Revision)
                    .map_err(state_error)?;
                if self.revision != Some(revision) {
                    self.revision = Some(revision);
                    if let Some(account) = &self.account {
                        account.driver.wake();
                    }
                    self.wake.notify_one();
                } else if self.account.is_some() && files::fetch_pending(&self.host) {
                    self.wake.notify_one();
                }
                Ok(ModuleOutput::Message {
                    message: "Sync scheduled.".into(),
                })
            }
            "status" => {
                let mut message = self.account.as_ref().map_or_else(
                    || "Signed out.".to_string(),
                    |a| format!("Signed in as {}.", a.email),
                );
                if !self.host.enabled() {
                    message.push_str(" Synchronization is disabled.");
                }
                if let Some(error) = &self.last_error {
                    message.push(' ');
                    message.push_str(error);
                }
                let unreadable = self.status().unreadable_uploads;
                if unreadable > 0 {
                    message.push_str(&format!(
                        " {unreadable} local items could not be read for upload."
                    ));
                }
                Ok(self.status_output(&message))
            }
            "sign-in" | "sign-up" => {
                let config = self
                    .config
                    .clone()
                    .ok_or("Configure the Supabase project first.")?;
                let email = argument(&invocation, "email")?;
                let password = Zeroizing::new(argument(&invocation, "password")?);
                // A space member may leave it empty and receive the key from
                // its other devices; a new account needs it.
                let passphrase = Zeroizing::new(optional_argument(&invocation, "passphrase"));
                let new_account = invocation.command == "sign-up";
                if new_account || !passphrase.is_empty() {
                    // An existing passphrase is not judged for strength again,
                    // but one the account service receives protects nothing.
                    match check_new_passphrase(&passphrase, Some(&password)) {
                        Err(PassphraseProblem::SameAsPassword) if !new_account => {
                            return Err("The sync passphrase matches the account password. Change it on a signed-in device.".into());
                        }
                        Err(PassphraseProblem::TooWeak) if !new_account => {}
                        result => result.map_err(passphrase_error)?,
                    }
                }
                let auth = SupabaseAuth::with_client(config.clone(), self.http());
                let session = if new_account {
                    auth.sign_up(&email, &password).await
                } else {
                    auth.sign_in(&email, &password).await
                }
                .map_err(auth_error)?;
                let key = if passphrase.is_empty() {
                    None
                } else {
                    let rest = SupabaseRest::with_client(config.clone(), self.http());
                    Some(
                        account_passphrase_key(
                            &rest,
                            &session.access_token,
                            &session.user_id,
                            &passphrase,
                            new_account,
                        )
                        .await?,
                    )
                };
                let owner = self
                    .host
                    .state(CloudStateKey::CursorUserId.as_str())
                    .map_err(state_error)?;
                let change = if owner.as_deref() == Some(session.user_id.as_str()) {
                    AccountChange::SameAccount
                } else {
                    AccountChange::SwitchedAccount
                };
                self.stop_account().await;
                self.host
                    .replace_cloud_credentials(
                        &email,
                        &session,
                        key.as_ref().map(|key| key.to_bytes()).as_deref(),
                        change,
                    )
                    .map_err(state_error)?;
                self.start_account(config, email, session, key);
                Ok(self.status_output("Signed in."))
            }
            "change-passphrase" => {
                let config = self
                    .config
                    .clone()
                    .ok_or("Configure the Supabase project first.")?;
                let account = self.account.as_ref().ok_or("Sign in first.")?;
                let passphrase = Zeroizing::new(argument(&invocation, "passphrase")?);
                check_new_passphrase(&passphrase, None).map_err(passphrase_error)?;
                let email = account.email.clone();
                let driver = Arc::clone(&account.driver);
                if driver.inspect_session(|s| s.needs_refresh(now_ms())) {
                    driver
                        .refresh_session()
                        .await
                        .map_err(|error| describe(&error))?;
                }
                let session = driver.inspect_session(Clone::clone);
                let stored = self
                    .host
                    .cloud_credentials()
                    .map_err(state_error)?
                    .and_then(|credentials| credentials.sync_key);
                let rest = SupabaseRest::with_client(config.clone(), self.http());
                let key = replacement_passphrase_key(
                    &rest,
                    &session.access_token,
                    &session.user_id,
                    &passphrase,
                    stored.as_ref(),
                )
                .await?;
                // Recovery uses the new passphrase from the current epoch on;
                // a removed device that knew the old one cannot open it.
                self.host
                    .allow_space_recovery()
                    .map_err(|_| "The space key is unavailable.")?;
                self.stop_account().await;
                self.host
                    .replace_cloud_credentials(
                        &email,
                        &session,
                        Some(&key.to_bytes()),
                        AccountChange::SameAccount,
                    )
                    .map_err(state_error)?;
                self.start_account(config, email, session, Some(key));
                Ok(self.status_output("Sync passphrase changed."))
            }
            "sign-out-others" => {
                let config = self
                    .config
                    .clone()
                    .ok_or("Configure the Supabase project first.")?;
                let account = self.account.as_ref().ok_or("Sign in first.")?;
                let token = account
                    .driver
                    .inspect_session(|s| Zeroizing::new(s.access_token.clone()));
                SupabaseAuth::with_client(config, self.http())
                    .sign_out_others(&token)
                    .await
                    .map_err(auth_error)?;
                Ok(self.status_output("Other devices were signed out of the account."))
            }
            "sign-out" => {
                let token = self.account.as_ref().map(|a| {
                    a.driver
                        .inspect_session(|s| Zeroizing::new(s.access_token.clone()))
                });
                if let Some(account) = &self.account {
                    let user = account.driver.inspect_session(|s| s.user_id.clone());
                    if let Some(token) = &token {
                        let keys = file_keys(&account.driver);
                        account
                            .files
                            .delete_all(&self.host, &user, token, keys.as_ref())
                            .await;
                    }
                }
                self.forget_account().await?;
                if let (Some(config), Some(token)) = (self.config.clone(), token) {
                    let _ = SupabaseAuth::with_client(config, self.http())
                        .sign_out(&token)
                        .await;
                }
                Ok(self.status_output("Signed out."))
            }
            "forgot-password" => {
                let config = self
                    .config
                    .clone()
                    .ok_or("Configure the Supabase project first.")?;
                let email = argument(&invocation, "email")?;
                SupabaseAuth::with_client(config, self.http())
                    .request_recovery(&email)
                    .await
                    .map_err(|error| match error {
                        copypaste_cloud::AuthError::InvalidCredentials => {
                            "Enter a valid email.".into()
                        }
                        other => recovery_error(other),
                    })?;
                Ok(self.status_output("If the account exists, a code was sent to it."))
            }
            "reset-password" => {
                let config = self
                    .config
                    .clone()
                    .ok_or("Configure the Supabase project first.")?;
                let email = argument(&invocation, "email")?;
                let code = Zeroizing::new(argument(&invocation, "code")?);
                let password = Zeroizing::new(argument(&invocation, "password")?);
                let auth = SupabaseAuth::with_client(config.clone(), self.http());
                let session = auth
                    .verify_recovery(&email, code.trim())
                    .await
                    .map_err(recovery_error)?;
                auth.update_password(&session.access_token, &password)
                    .await
                    .map_err(|error| match error {
                        copypaste_cloud::AuthError::Rejected { status: 400 | 422 } => {
                            "Choose a longer password that differs from the old one.".into()
                        }
                        other => auth_error(other),
                    })?;
                // GoTrue ended the account's other sessions, this device's
                // too, so a device on this account continues on the new one.
                let stored = self
                    .host
                    .cloud_credentials()
                    .map_err(state_error)?
                    .filter(|stored| stored.session.user_id == session.user_id);
                let Some(stored) = stored else {
                    let _ = auth.sign_out(&session.access_token).await;
                    return Ok(
                        self.status_output("Password changed. Sign in with the new password.")
                    );
                };
                self.stop_account().await;
                self.host
                    .replace_cloud_credentials(
                        &stored.email,
                        &session,
                        stored
                            .sync_key
                            .as_ref()
                            .map(|key| key.to_bytes())
                            .as_deref(),
                        AccountChange::SameAccount,
                    )
                    .map_err(state_error)?;
                self.start_account(config, stored.email, session, stored.sync_key);
                Ok(self.status_output("Password changed."))
            }
            "delete-cloud-data" => {
                let (config, session) = self.reauthenticate(&invocation).await?;
                let purged = self
                    .purge_cloud(&config, &session.access_token, false)
                    .await;
                let _ = SupabaseAuth::with_client(config, self.http())
                    .sign_out(&session.access_token)
                    .await;
                purged?;
                self.restart_after_purge().await?;
                Ok(self.status_output("Cloud data deleted."))
            }
            "delete-account" => {
                let (config, session) = self.reauthenticate(&invocation).await?;
                // A deleted account takes its sessions with it.
                if let Err(error) = self.purge_cloud(&config, &session.access_token, true).await {
                    let _ = SupabaseAuth::with_client(config, self.http())
                        .sign_out(&session.access_token)
                        .await;
                    return Err(error);
                }
                self.forget_account().await?;
                Ok(self.status_output("Account deleted."))
            }
            "sync-now" => {
                let stats = self.sync_round().await?;
                let mut message = format!(
                    "Uploaded: {}. Downloaded: {}. Applied: {}.",
                    stats.uploaded, stats.downloaded, stats.applied
                );
                if let Some(error) = &self.last_error {
                    message.push(' ');
                    message.push_str(error);
                } else if stats.skipped_undecryptable + stats.skipped_forged > 0 {
                    message.push_str(" Some remote items could not be verified or decrypted. Check the sync passphrase.");
                }
                if stats.skipped_future > 0 {
                    message.push_str(&format!(
                        " {} remote items have an invalid timestamp.",
                        stats.skipped_future
                    ));
                }
                if stats.skipped_too_large > 0 {
                    message.push_str(&format!(
                        " {} local items exceed the upload limit.",
                        stats.skipped_too_large
                    ));
                }
                Ok(ModuleOutput::Data {
                    data: serde_json::json!({"sync": stats, "message": message}),
                })
            }
            _ => Err("Unknown Supabase command.".into()),
        }
    }
    /// Forget the session and sync key on this device.
    async fn forget_account(&mut self) -> Result<(), String> {
        self.stop_account().await;
        self.host.clear_cloud_credentials().map_err(state_error)?;
        self.last_error = None;
        Ok(())
    }
    /// Removing data asks for the account password again. The fresh session
    /// serves that command only.
    async fn reauthenticate(
        &mut self,
        invocation: &ModuleInvocation,
    ) -> Result<(CloudConfig, copypaste_cloud::Session), String> {
        let config = self
            .config
            .clone()
            .ok_or("Configure the Supabase project first.")?;
        let account = self.account.as_ref().ok_or("Sign in first.")?;
        let (email, user) = (
            account.email.clone(),
            account.driver.inspect_session(|s| s.user_id.clone()),
        );
        let password = Zeroizing::new(argument(invocation, "password")?);
        let session = SupabaseAuth::with_client(config.clone(), self.http())
            .sign_in(&email, &password)
            .await
            .map_err(auth_error)?;
        if session.user_id != user {
            return Err("This password belongs to another account.".into());
        }
        Ok((config, session))
    }
    /// Removes the account's file objects, then its rows or the account.
    async fn purge_cloud(
        &mut self,
        config: &CloudConfig,
        token: &str,
        account: bool,
    ) -> Result<(), String> {
        let http = self.http();
        let rest = SupabaseRest::with_client(config.clone(), http.clone());
        let files = files::FileStore {
            storage: copypaste_cloud::storage::SupabaseStorage::with_client(config.clone(), http),
        };
        files
            .delete_account_objects(&self.host, &rest, token)
            .await?;
        if account {
            rest.delete_account(token).await
        } else {
            rest.purge_account_data(token).await
        }
        .map_err(rest_error)
    }
    /// The pull cursor and the in-memory round state start over. The upload
    /// floor stays, so the deleted history is not uploaded again.
    async fn restart_after_purge(&mut self) -> Result<(), String> {
        self.stop_account().await;
        let cursor = [
            CloudStateKey::PullPosition,
            CloudStateKey::PullItemId,
            CloudStateKey::PullAccount,
            CloudStateKey::PullEpoch,
        ]
        .map(CloudStateKey::as_str);
        self.host.clear_state(&cursor).map_err(state_error)?;
        if let (Some(config), Some(credentials)) = (
            self.config.clone(),
            self.host.cloud_credentials().map_err(state_error)?,
        ) {
            self.start_account(
                config,
                credentials.email,
                credentials.session,
                credentials.sync_key,
            );
        }
        Ok(())
    }
    async fn sync_round(&mut self) -> Result<CloudSyncData, String> {
        if !self.host.enabled() {
            return Err("Synchronization is disabled.".into());
        }
        let driver = Arc::clone(
            &self
                .account
                .as_ref()
                .ok_or("Sign in before syncing.")?
                .driver,
        );
        let started_ms = now_ms();
        let outcome = async {
            if driver.inspect_session(|s| s.needs_refresh(started_ms)) {
                driver.refresh_session().await?;
            }
            driver.sync(&self.host).await
        }
        .await;
        // A data request can rotate the token even when its later request fails.
        driver
            .inspect_session(|s| self.host.update_cloud_session(s))
            .map_err(state_error)?;
        self.host.report_round(outcome.as_ref().err());
        match outcome {
            // Nothing went up under the older key, so the upload floor and
            // file copies wait for the current one.
            Ok(stats) if driver.key_outdated() => {
                self.last_error = Some(KEY_OUTDATED.into());
                Ok(to_wire(stats))
            }
            Ok(stats) => {
                self.host
                    .commit(started_ms)
                    .map_err(|_| "The upload cursor could not be saved.")?;
                if let Some(account) = &self.account {
                    let (user, token) = driver.inspect_session(|s| {
                        (s.user_id.clone(), Zeroizing::new(s.access_token.clone()))
                    });
                    // No key yet means no file transfer, as for history.
                    if let Some(keys) = file_keys(&driver) {
                        let files = Arc::clone(&account.files);
                        files.round(&self.host, &user, &token, &keys).await;
                    }
                }
                self.host
                    .set_state_all(&[(CloudStateKey::LastSyncMs.as_str(), &now_ms().to_string())])
                    .map_err(state_error)?;
                // Uploads went on; a key change nobody in the group signed is reported.
                self.last_error = if driver.unsigned_epoch_ignored() {
                    Some(UNSIGNED_EPOCH.into())
                } else {
                    None
                };
                self.backoff = RoundBackoff::default();
                Ok(to_wire(stats))
            }
            Err(error) => {
                let message = describe(&error);
                if forgets_credentials(&error) {
                    self.stop_account().await;
                    self.host.clear_cloud_credentials().map_err(state_error)?;
                } else {
                    self.backoff.failed();
                }
                self.last_error = Some(message.into());
                Err(message.into())
            }
        }
    }
}
async fn run(
    host: HostStore,
    mut commands: mpsc::UnboundedReceiver<Command>,
    cancel: CancellationToken,
) {
    let mut state = State {
        host,
        config: None,
        account: None,
        endpoint: None,
        last_error: None,
        wake: Arc::new(Notify::new()),
        revision: None,
        http: None,
        backoff: RoundBackoff::default(),
    };
    let mut next_round = tokio::time::Instant::now() + Duration::from_secs(60);
    loop {
        let wake = Arc::clone(&state.wake);
        tokio::select! {
            biased;
            _ = cancel.cancelled() => break,
            command = commands.recv() => {
                let Some(command) = command else { break; };
                let explicit_round = command.invocation.command == "sync-now";
                let result = tokio::select! { biased; _ = cancel.cancelled() => break, result = state.command(command.invocation) => result };
                if explicit_round { next_round = tokio::time::Instant::now() + state.next_delay(); }
                let _ = command.reply.send(result);
            }
            _ = wake.notified() => {
                if state.account.is_some() && state.host.enabled() {
                    tokio::select! { biased; _ = cancel.cancelled() => break, _ = state.sync_round() => {} }
                }
                next_round = tokio::time::Instant::now() + state.next_delay();
            }
            _ = tokio::time::sleep_until(next_round) => {
                if state.account.is_some() && state.host.enabled() {
                    tokio::select! { biased; _ = cancel.cancelled() => break, _ = state.sync_round() => {} }
                }
                next_round = tokio::time::Instant::now() + state.next_delay();
            }
        }
        if state.account.is_none() {
            state.http = None;
        }
    }
    state.stop_account().await;
}
fn argument(invocation: &ModuleInvocation, id: &str) -> Result<String, String> {
    invocation
        .arguments
        .get(id)
        .and_then(|v| v.as_str())
        .filter(|s| !s.is_empty())
        .map(str::to_owned)
        .ok_or_else(|| "Complete all account fields.".into())
}
/// File keys of the space epoch the driver writes with right now.
fn file_keys<R: copypaste_cloud::sync::RestApi, A: copypaste_cloud::sync::AuthApi>(
    driver: &CloudSync<R, A>,
) -> Option<files::EpochKeys> {
    let (epoch, base) = driver.current_space_key()?;
    Some(files::EpochKeys {
        epoch,
        keys: copypaste_cloud::crypto::file::file_keys(&base, epoch),
    })
}
/// Shown while the space has a newer key than this device holds.
const KEY_OUTDATED: &str = "Sync key outdated. Enter the current passphrase or pair.";
/// Shown while the account names a later key that none of the group signed.
const UNSIGNED_EPOCH: &str = "Ignored a sync key change none of your devices signed. Change the account password and sign out other devices.";
const UNREACHABLE: &str = "The Supabase project could not be reached.";

/// How the account says its passphrase is stretched.
enum Descriptor {
    /// The project predates the descriptor table: [`Kdf::V1`], unchecked.
    Unsupported,
    /// An account from before descriptors: [`Kdf::V1`], unchecked.
    Absent,
    Present(KeyDescriptor, Kdf),
}

async fn descriptor(rest: &SupabaseRest, token: &str) -> Result<Descriptor, String> {
    match rest.fetch_key_descriptor(token).await {
        Ok(Some(descriptor)) => match Kdf::from_id(descriptor.kdf) {
            Some(kdf) => Ok(Descriptor::Present(descriptor, kdf)),
            None => Err("Update CopyPaste to use this account's sync passphrase.".into()),
        },
        Ok(None) => Ok(Descriptor::Absent),
        Err(RestError::Rejected { status: 404 }) => Ok(Descriptor::Unsupported),
        Err(_) => Err(UNREACHABLE.into()),
    }
}

/// Argon2id is CPU-bound and holds up to 64 MiB, so it stays off the reactor.
async fn derive(
    passphrase: &Zeroizing<String>,
    account_id: &str,
    kdf: Kdf,
) -> Result<SyncKey, String> {
    let (passphrase, account_id) = (passphrase.clone(), account_id.to_owned());
    tokio::task::spawn_blocking(move || derive_sync_key_with(&passphrase, &account_id, kdf))
        .await
        .ok()
        .and_then(Result::ok)
        .ok_or_else(|| "The sync key could not be derived.".into())
}

/// The key `passphrase` gives the account at sign-in. A descriptor makes a
/// wrong passphrase an error instead of a second key; a new account gets one.
async fn account_passphrase_key(
    rest: &SupabaseRest,
    token: &str,
    account_id: &str,
    passphrase: &Zeroizing<String>,
    new_account: bool,
) -> Result<SyncKey, String> {
    match descriptor(rest, token).await? {
        Descriptor::Present(descriptor, kdf) => {
            let key = derive(passphrase, account_id, kdf).await?;
            if !verifies_key_check(&key, kdf, &descriptor.key_check) {
                return Err("The sync passphrase is incorrect.".into());
            }
            Ok(key)
        }
        Descriptor::Absent if new_account => {
            let key = derive(passphrase, account_id, Kdf::CURRENT).await?;
            rest.put_key_descriptor(token, &KeyDescriptor::new(&key, Kdf::CURRENT), false)
                .await
                .map_err(|_| UNREACHABLE)?;
            Ok(key)
        }
        Descriptor::Absent | Descriptor::Unsupported => {
            derive(passphrase, account_id, Kdf::V1).await
        }
    }
}

/// The key a new passphrase gives the account, stretched with [`Kdf::CURRENT`]
/// and recorded in its descriptor. The current passphrase is refused: the
/// new epoch would be sealed under a key a removed device may hold.
async fn replacement_passphrase_key(
    rest: &SupabaseRest,
    token: &str,
    account_id: &str,
    passphrase: &Zeroizing<String>,
    stored: Option<&SyncKey>,
) -> Result<SyncKey, String> {
    let current = descriptor(rest, token).await?;
    let current_kdf = match &current {
        Descriptor::Present(_, kdf) => *kdf,
        Descriptor::Absent | Descriptor::Unsupported => Kdf::V1,
    };
    let candidate = derive(passphrase, account_id, current_kdf).await?;
    if is_current_passphrase(&candidate, &current, stored) {
        return Err("This is the current sync passphrase. Choose a new one.".into());
    }
    if matches!(current, Descriptor::Unsupported) {
        return Ok(candidate);
    }
    let key = if current_kdf == Kdf::CURRENT {
        candidate
    } else {
        derive(passphrase, account_id, Kdf::CURRENT).await?
    };
    rest.put_key_descriptor(token, &KeyDescriptor::new(&key, Kdf::CURRENT), true)
        .await
        .map_err(|_| UNREACHABLE)?;
    Ok(key)
}

/// `candidate` is stretched with the account's current [`Kdf`]; it matches the
/// account's check value or the key this device stores.
fn is_current_passphrase(
    candidate: &SyncKey,
    current: &Descriptor,
    stored: Option<&SyncKey>,
) -> bool {
    matches!(current, Descriptor::Present(descriptor, kdf)
            if verifies_key_check(candidate, *kdf, &descriptor.key_check))
        || stored.is_some_and(|key| key.ct_eq(candidate))
}

fn passphrase_error(problem: PassphraseProblem) -> String {
    match problem {
        PassphraseProblem::TooShort => "Use a sync passphrase of at least 12 characters.",
        PassphraseProblem::SameAsPassword => {
            "Use a sync passphrase that differs from the account password."
        }
        PassphraseProblem::TooWeak => {
            "This sync passphrase is easy to guess. Try four or more random words."
        }
    }
    .into()
}
fn optional_argument(invocation: &ModuleInvocation, id: &str) -> String {
    invocation
        .arguments
        .get(id)
        .and_then(|v| v.as_str())
        .map(str::to_owned)
        .unwrap_or_default()
}
fn configuration(url: &str, key: &str) -> Result<CloudConfig, String> {
    #[cfg(feature = "test-endpoints")]
    let config = CloudConfig::new_loopback(url, key);
    #[cfg(not(feature = "test-endpoints"))]
    let config = CloudConfig::new(url, key);
    config.map_err(|_| "The Supabase project URL must use HTTPS.".into())
}
fn state_error<T>(_: T) -> String {
    "Encrypted account state is unavailable.".into()
}
fn auth_error(error: copypaste_cloud::AuthError) -> String {
    match error {
        copypaste_cloud::AuthError::InvalidCredentials => "The email or password is incorrect.",
        copypaste_cloud::AuthError::EmailConfirmationRequired => {
            "Confirm your email, then sign in."
        }
        copypaste_cloud::AuthError::SessionExpired => "The session expired. Sign in again.",
        copypaste_cloud::AuthError::RateLimited { .. } => {
            "The account service is rate limiting requests."
        }
        _ => "The Supabase account service could not complete the request.",
    }
    .into()
}
fn recovery_error(error: copypaste_cloud::AuthError) -> String {
    match error {
        copypaste_cloud::AuthError::InvalidCredentials => "The email or code is incorrect.".into(),
        copypaste_cloud::AuthError::RateLimited { .. } => {
            "Wait a minute, then ask for a new code.".into()
        }
        other => auth_error(other),
    }
}
fn rest_error(error: copypaste_cloud::RestError) -> String {
    use copypaste_cloud::RestError as E;
    match error {
        E::Unauthorized => "The session was rejected. Sign in again.",
        E::RateLimited { .. } => "The sync backend is rate limiting requests.",
        // The project lacks the account functions.
        E::Rejected { status: 404 } => "Apply the latest Supabase migrations to the project.",
        E::Network(_) | E::Server { .. } => "The sync backend could not be reached.",
        _ => "The Supabase project could not complete the request.",
    }
    .into()
}
fn describe(error: &SyncError) -> &'static str {
    match error {
        SyncError::Source(_) => "The local history could not be read.",
        SyncError::Encrypt => "An item could not be encrypted for upload.",
        SyncError::Unauthorized => "The session was rejected. Sign in again.",
        SyncError::InvalidCredentials => "The stored credentials were rejected. Sign in again.",
        SyncError::SessionExpired => "The session expired. Sign in again.",
        SyncError::RateLimited => "The sync backend is rate limiting requests.",
        SyncError::Transport(_) => "The sync backend could not be reached.",
    }
}
fn to_wire(stats: SyncStats) -> CloudSyncData {
    let count = |n| u32::try_from(n).unwrap_or(u32::MAX);
    CloudSyncData {
        uploaded: count(stats.uploaded),
        tombstoned: count(stats.tombstoned),
        downloaded: count(stats.downloaded),
        applied: count(stats.applied),
        skipped_undecryptable: count(stats.skipped_undecryptable),
        skipped_forged: count(stats.skipped_forged),
        skipped_future: count(stats.skipped_future),
        skipped_too_large: count(stats.skipped_too_large),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use copypaste_module_sdk::native::{NativeBuffer, NativeHostApi, NativeHostApiV2, NativeReply};
    use std::{
        ffi::c_void,
        sync::atomic::{AtomicUsize, Ordering},
    };

    #[derive(Default)]
    struct FakeHost {
        requests: AtomicUsize,
        unsubscribed: AtomicUsize,
    }
    unsafe extern "C" fn request(context: *mut c_void, _: *const u8, _: usize) -> NativeReply {
        unsafe { &*context.cast::<FakeHost>() }
            .requests
            .fetch_add(1, Ordering::SeqCst);
        let bytes = b"null".to_vec().into_boxed_slice();
        let len = bytes.len();
        NativeReply {
            status: 0,
            buffer: NativeBuffer {
                data: Box::into_raw(bytes).cast(),
                len,
            },
        }
    }
    unsafe extern "C" fn release(buffer: NativeBuffer) {
        unsafe {
            drop(Box::from_raw(std::ptr::slice_from_raw_parts_mut(
                buffer.data,
                buffer.len,
            )))
        }
    }
    unsafe extern "C" fn subscribe(
        _: *mut c_void,
        _: unsafe extern "C" fn(*mut c_void),
        _: *mut c_void,
    ) -> u64 {
        1
    }
    unsafe extern "C" fn already_revoked(
        _: *mut c_void,
        callback: unsafe extern "C" fn(*mut c_void),
        context: *mut c_void,
    ) -> u64 {
        unsafe { callback(context) };
        0
    }
    unsafe extern "C" fn unsubscribe(context: *mut c_void, _: u64) {
        unsafe { &*context.cast::<FakeHost>() }
            .unsubscribed
            .fetch_add(1, Ordering::SeqCst);
    }
    fn host_api(host: &FakeHost) -> NativeHostApi {
        NativeHostApi {
            api_version: copypaste_module_sdk::MODULE_API_VERSION,
            struct_size: std::mem::size_of::<NativeHostApi>(),
            context: (host as *const FakeHost).cast_mut().cast(),
            request,
            release,
        }
    }

    #[test]
    fn v2_host_is_idle_without_polling_and_legacy_host_keeps_watchdog() {
        let environment = serde_json::to_vec(&ModuleEnvironment {
            package_dir: "unused".into(),
            data_dir: "unused".into(),
        })
        .unwrap();
        let modern = FakeHost::default();
        let api = NativeHostApiV2 {
            api_version: 2,
            struct_size: std::mem::size_of::<NativeHostApiV2>(),
            base: host_api(&modern),
            subscribe,
            unsubscribe,
        };
        let module = unsafe {
            copypaste_module_sdk::native::create_with_host_v2::<SupabaseModule>(
                environment.as_ptr(),
                environment.len(),
                &api,
            )
        };
        assert!(!module.is_null());
        std::thread::sleep(Duration::from_millis(250));
        unsafe { (copypaste_module_sdk::native::Export::<SupabaseModule>::API.destroy)(module) };
        assert_eq!(modern.requests.load(Ordering::SeqCst), 0);
        assert_eq!(modern.unsubscribed.load(Ordering::SeqCst), 1);

        let legacy = FakeHost::default();
        let api = host_api(&legacy);
        let module = unsafe {
            copypaste_module_sdk::native::create_with_host::<SupabaseModule>(
                environment.as_ptr(),
                environment.len(),
                &api,
            )
        };
        assert!(!module.is_null());
        let deadline = std::time::Instant::now() + Duration::from_secs(2);
        while legacy.requests.load(Ordering::SeqCst) == 0 && std::time::Instant::now() < deadline {
            std::thread::sleep(Duration::from_millis(10));
        }
        unsafe { (copypaste_module_sdk::native::Export::<SupabaseModule>::API.destroy)(module) };
        assert!(legacy.requests.load(Ordering::SeqCst) >= 1);
    }

    #[test]
    fn disabled_provider_tick_does_not_configure_or_restart_an_account() {
        let environment = serde_json::to_vec(&ModuleEnvironment {
            package_dir: "unused".into(),
            data_dir: "unused".into(),
        })
        .unwrap();
        let host = FakeHost::default();
        let api = NativeHostApiV2 {
            api_version: 2,
            struct_size: std::mem::size_of::<NativeHostApiV2>(),
            base: host_api(&host),
            subscribe,
            unsubscribe,
        };
        let module = unsafe {
            copypaste_module_sdk::native::create_with_host_v2::<SupabaseModule>(
                environment.as_ptr(),
                environment.len(),
                &api,
            )
        };
        assert!(!module.is_null());
        let invocation = serde_json::to_vec(&ModuleInvocation {
            command: "provider-tick".into(),
            arguments: BTreeMap::new(),
            preferences: BTreeMap::from([(
                "url".into(),
                serde_json::Value::String("not-a-valid-endpoint".into()),
            )]),
        })
        .unwrap();
        let reply = unsafe {
            (copypaste_module_sdk::native::Export::<SupabaseModule>::API.invoke)(
                module,
                invocation.as_ptr(),
                invocation.len(),
            )
        };
        assert_eq!(reply.status, 0);
        let output: ModuleOutput = unsafe {
            serde_json::from_slice(std::slice::from_raw_parts(
                reply.buffer.data,
                reply.buffer.len,
            ))
            .unwrap()
        };
        unsafe {
            (copypaste_module_sdk::native::Export::<SupabaseModule>::API.release)(reply.buffer)
        };
        assert!(
            matches!(output, ModuleOutput::Message { ref message } if message == "Synchronization is disabled.")
        );
        unsafe { (copypaste_module_sdk::native::Export::<SupabaseModule>::API.destroy)(module) };
        assert_eq!(host.requests.load(Ordering::SeqCst), 1);
    }

    #[test]
    fn v2_host_already_revoked_can_stop_before_first_command() {
        let environment = serde_json::to_vec(&ModuleEnvironment {
            package_dir: "unused".into(),
            data_dir: "unused".into(),
        })
        .unwrap();
        let host = FakeHost::default();
        let api = NativeHostApiV2 {
            api_version: 2,
            struct_size: std::mem::size_of::<NativeHostApiV2>(),
            base: host_api(&host),
            subscribe: already_revoked,
            unsubscribe,
        };
        let module = unsafe {
            copypaste_module_sdk::native::create_with_host_v2::<SupabaseModule>(
                environment.as_ptr(),
                environment.len(),
                &api,
            )
        };
        assert!(!module.is_null());
        unsafe { (copypaste_module_sdk::native::Export::<SupabaseModule>::API.destroy)(module) };
        assert_eq!(host.requests.load(Ordering::SeqCst), 0);
        assert_eq!(host.unsubscribed.load(Ordering::SeqCst), 0);
    }
    #[test]
    fn production_package_requires_secure_endpoints_and_host_capabilities() {
        #[cfg(not(feature = "test-endpoints"))]
        assert!(configuration("http://127.0.0.1:4000", "key").is_err());
        assert!(configuration("https://project.supabase.co", "publishable-key").is_ok());
        assert!(SupabaseModule::create(ModuleEnvironment {
            package_dir: "unused".into(),
            data_dir: "unused".into()
        })
        .is_err());
    }

    #[test]
    fn a_passphrase_change_refuses_the_current_passphrase() {
        let current = SyncKey::from_bytes([7; 32]);
        let again = SyncKey::from_bytes([7; 32]);
        let fresh = SyncKey::from_bytes([8; 32]);
        let descriptor =
            Descriptor::Present(KeyDescriptor::new(&current, Kdf::CURRENT), Kdf::CURRENT);
        // The account's check value catches it on a device that stores no key.
        assert!(is_current_passphrase(&again, &descriptor, None));
        // An account from before descriptors compares with the stored key.
        assert!(is_current_passphrase(
            &again,
            &Descriptor::Absent,
            Some(&current)
        ));
        assert!(!is_current_passphrase(&fresh, &descriptor, Some(&current)));
    }

    #[test]
    fn only_a_dead_session_or_rejected_credentials_forget_the_account() {
        assert!(forgets_credentials(&SyncError::SessionExpired));
        assert!(forgets_credentials(&SyncError::InvalidCredentials));
        for kept in [
            SyncError::Unauthorized,
            SyncError::RateLimited,
            SyncError::Transport("the account service did not renew the session"),
            SyncError::Source("store"),
            SyncError::Encrypt,
        ] {
            assert!(!forgets_credentials(&kept), "{kept:?}");
        }
    }

    #[test]
    fn failed_rounds_back_off_and_a_good_round_resets_the_spacing() {
        let mut backoff = RoundBackoff::default();
        let soon = Duration::from_secs(5);
        assert_eq!(backoff.delay(soon), soon);
        let delays: Vec<_> = (0..8)
            .map(|_| {
                backoff.failed();
                backoff.delay(soon).as_secs()
            })
            .collect();
        assert_eq!(delays, [5, 10, 20, 40, 80, 160, 300, 300]);
        // A longer idle interval is never shortened by the backoff.
        assert_eq!(
            backoff.delay(Duration::from_secs(600)),
            Duration::from_secs(600)
        );
        backoff = RoundBackoff::default();
        assert_eq!(backoff.delay(soon), soon);
    }
}
