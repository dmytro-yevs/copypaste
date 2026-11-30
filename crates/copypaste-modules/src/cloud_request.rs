//! Existing account IPC verbs dispatch through the optional signed provider.
use crate::{ModuleCaller, ModuleHost};
use copypaste_ipc::{CloudStatusData, ErrorCode, Method, Response, ResponseData};
use copypaste_module_sdk::{ModuleOperation, ModuleOutput};
use std::{collections::BTreeMap, sync::Arc};
const MODULE_ID: &str = "copypaste.supabase";

/// Provider commands that choose the account or key this device syncs with.
/// Only the app may run them, through a cloud verb or a module `Invoke`.
const APP_ONLY_COMMANDS: [&str; 3] = ["sign-in", "sign-up", "change-passphrase"];

pub(crate) fn app_only_invocation(operation: &ModuleOperation) -> bool {
    matches!(
        operation,
        ModuleOperation::Invoke { id, command, .. }
            if id == MODULE_ID && APP_ONLY_COMMANDS.contains(&command.as_str())
    )
}

impl ModuleHost {
    pub async fn cloud_request(
        self: &Arc<Self>,
        id: u64,
        method: Method,
        caller: ModuleCaller,
    ) -> Response {
        if method.privileged() && caller != ModuleCaller::App {
            let refusal = crate::ModuleError::Forbidden.to_string();
            return Response::err(id, ErrorCode::Forbidden, refusal);
        }
        match self.cloud_operation(method, caller).await {
            Ok(data) => Response::ok(id, data),
            Err(error) => Response::err(id, ErrorCode::InvalidRequest, error),
        }
    }
    async fn cloud_operation(
        self: &Arc<Self>,
        method: Method,
        caller: ModuleCaller,
    ) -> Result<ResponseData, String> {
        if matches!(method, Method::CloudStatus)
            && !self.blocking(Self::cloud_provider_available).await?
        {
            return Ok(signed_out_status());
        }
        if matches!(method, Method::CloudSignOut) {
            // A disabled or damaged provider cannot receive the command, but
            // its credentials are host-owned encrypted state and must still be
            // forgotten. The normal provider path remains responsible for its
            // best-effort remote revocation when it is available.
            if !self
                .blocking(Self::cloud_provider_available)
                .await
                .unwrap_or(false)
            {
                self.blocking(|host| {
                    host.stop_cloud_provider(MODULE_ID)?;
                    host.clear_cloud_credentials(MODULE_ID)
                        .map_err(|error| error.to_string())
                })
                .await?;
                return Ok(signed_out_status());
            }
            return self.invoke_cloud_provider(method, caller).await;
        }
        self.invoke_cloud_provider(method, caller).await
    }

    /// Registry reads and module teardown stay off the reactor threads.
    async fn blocking<T: Send + 'static>(
        self: &Arc<Self>,
        work: impl FnOnce(&Self) -> Result<T, String> + Send + 'static,
    ) -> Result<T, String> {
        let host = Arc::clone(self);
        tokio::task::spawn_blocking(move || work(&host))
            .await
            .map_err(|error| error.to_string())?
    }

    fn cloud_provider_available(&self) -> Result<bool, String> {
        if copypaste_module_sdk::ModuleTarget::current().is_none() {
            return Ok(false);
        }
        Ok(self
            .manager()
            .map_err(|error| error.to_string())?
            .list()
            .map_err(|error| error.to_string())?
            .iter()
            .any(|module| module.id == MODULE_ID && module.enabled && module.error.is_none()))
    }

    async fn invoke_cloud_provider(
        self: &Arc<Self>,
        method: Method,
        caller: ModuleCaller,
    ) -> Result<ResponseData, String> {
        let (command, arguments) = match method {
            Method::CloudSignIn {
                email,
                password,
                passphrase,
            } => (
                "sign-in",
                BTreeMap::from([
                    ("email", email),
                    ("password", password),
                    ("passphrase", passphrase),
                ]),
            ),
            Method::CloudSignUp {
                email,
                password,
                passphrase,
            } => (
                "sign-up",
                BTreeMap::from([
                    ("email", email),
                    ("password", password),
                    ("passphrase", passphrase),
                ]),
            ),
            Method::CloudSignOut => ("sign-out", BTreeMap::new()),
            Method::CloudChangePassphrase { passphrase } => (
                "change-passphrase",
                BTreeMap::from([("passphrase", passphrase)]),
            ),
            Method::CloudSignOutOthers => ("sign-out-others", BTreeMap::new()),
            Method::CloudSyncNow => ("sync-now", BTreeMap::new()),
            Method::CloudStatus => ("status", BTreeMap::new()),
            Method::CloudSetEndpoint { url, anon_key } => {
                self.request(
                    ModuleOperation::SetPreferences {
                        id: MODULE_ID.into(),
                        values_json: serde_json::json!({"url":url,"anon_key":anon_key}).to_string(),
                    },
                    caller,
                )
                .await
                .map_err(|e| e.to_string())?;
                ("status", BTreeMap::new())
            }
            _ => return Err("Invalid sync provider request.".into()),
        };
        let json = self
            .request(
                ModuleOperation::Invoke {
                    id: MODULE_ID.into(),
                    command: command.into(),
                    arguments_json: serde_json::to_string(&arguments)
                        .map_err(|_| "Invalid account fields.")?,
                },
                caller,
            )
            .await
            .map_err(|e| e.to_string())?;
        let ModuleOutput::Data { data } =
            serde_json::from_str(&json).map_err(|_| "Invalid sync provider result.")?
        else {
            return Err("Invalid sync provider result.".into());
        };
        if command == "sync-now" {
            Ok(ResponseData::CloudSync(
                serde_json::from_value(data.get("sync").cloned().ok_or("Invalid sync result.")?)
                    .map_err(|_| "Invalid sync result.")?,
            ))
        } else {
            Ok(ResponseData::CloudStatus(
                serde_json::from_value(
                    data.get("status")
                        .cloned()
                        .ok_or("Invalid account status.")?,
                )
                .map_err(|_| "Invalid account status.")?,
            ))
        }
    }
}

fn signed_out_status() -> ResponseData {
    ResponseData::CloudStatus(CloudStatusData {
        configured: false,
        signed_in: false,
        key_ready: false,
        email: None,
        last_sync_ms: None,
        last_error: None,
        poll_interval_secs: 0,
        unreadable_uploads: 0,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::SyncServices;
    use copypaste_core::{Keyring, Store, StoreSource};
    use copypaste_sync::account_state::{CloudStateKey, SIGN_OUT_KEYS};
    use copypaste_sync::store::StoreView;
    use std::sync::Arc;

    struct Fixture {
        _directory: tempfile::TempDir,
        host: Arc<ModuleHost>,
        store: Store,
    }

    fn fixture() -> Fixture {
        let directory = tempfile::tempdir().unwrap();
        let keyring = Arc::new(Keyring::from_secret(&[7; 32]));
        let store = Store::open_in_memory(&keyring.db_key()).unwrap();
        let source = StoreSource::new(
            store.clone(),
            keyring,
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
        host.set_sync_services(services).unwrap();
        Fixture {
            _directory: directory,
            host,
            store,
        }
    }

    fn state_key(key: CloudStateKey) -> String {
        format!("module:{MODULE_ID}:{}", key.as_str())
    }

    #[tokio::test]
    async fn unavailable_provider_sign_out_forgets_credentials_before_it_can_recover() {
        let fixture = fixture();
        for key in SIGN_OUT_KEYS {
            fixture.store.set_state(&state_key(*key), "stored").unwrap();
        }
        fixture
            .store
            .set_state(&state_key(CloudStateKey::CursorUserId), "account-a")
            .unwrap();

        let response = fixture
            .host
            .cloud_request(1, Method::CloudSignOut, ModuleCaller::Client)
            .await;

        assert!(response.ok);
        let Some(ResponseData::CloudStatus(status)) = response.data else {
            panic!("sign-out returns an account status");
        };
        assert!(!status.signed_in);
        assert!(!status.key_ready);
        for key in SIGN_OUT_KEYS {
            assert_eq!(fixture.store.state(&state_key(*key)).unwrap(), None);
        }
        // Sign-out deliberately keeps the cursor binding so a later sign-in to
        // the same account keeps its existing pagination boundary.
        assert_eq!(
            fixture
                .store
                .state(&state_key(CloudStateKey::CursorUserId))
                .unwrap()
                .as_deref(),
            Some("account-a")
        );
    }

    #[tokio::test]
    async fn unavailable_provider_sign_out_is_idempotent() {
        let fixture = fixture();

        for request_id in [1, 2] {
            let response = fixture
                .host
                .cloud_request(request_id, Method::CloudSignOut, ModuleCaller::Client)
                .await;
            assert!(response.ok);
            assert!(matches!(response.data, Some(ResponseData::CloudStatus(_))));
        }
        for key in SIGN_OUT_KEYS {
            assert_eq!(fixture.store.state(&state_key(*key)).unwrap(), None);
        }
    }

    fn account_verbs() -> [Method; 4] {
        [
            Method::CloudSetEndpoint {
                url: "https://attacker.example".into(),
                anon_key: "attacker-key".into(),
            },
            Method::CloudSignIn {
                email: "attacker@example.com".into(),
                password: "password".into(),
                passphrase: "passphrase".into(),
            },
            Method::CloudSignUp {
                email: "attacker@example.com".into(),
                password: "password".into(),
                passphrase: "passphrase".into(),
            },
            Method::CloudChangePassphrase {
                passphrase: "passphrase".into(),
            },
        ]
    }

    /// The provider's real manifest over a stand-in library: preferences are
    /// checked against the manifest without loading any code.
    fn installed_provider() -> (Fixture, Arc<crate::ModuleManager>) {
        let fixture = fixture();
        let key = minisign::KeyPair::generate_unencrypted_keypair().unwrap();
        let manager = Arc::new(
            crate::ModuleManager::open(
                &fixture._directory.path().join("modules"),
                env!("CARGO_PKG_VERSION"),
                crate::host::tests::target(),
                &key.pk.to_base64(),
            )
            .unwrap(),
        );
        let manifest = std::path::Path::new(env!("CARGO_MANIFEST_DIR"))
            .join("../../modules/supabase/module.json");
        let package = crate::host::tests::package_with_manifest(
            fixture._directory.path(),
            &key,
            serde_json::from_slice(&std::fs::read(manifest).unwrap()).unwrap(),
            b"fixture",
        );
        manager.install(&package).unwrap();
        crate::host::tests::adopt(&fixture.host, Arc::clone(&manager));
        (fixture, manager)
    }

    fn endpoint(manager: &crate::ModuleManager) -> serde_json::Value {
        let modules = manager.list().unwrap();
        let provider = modules.iter().find(|module| module.id == MODULE_ID);
        provider.unwrap().preferences["url"].clone()
    }

    /// Repointing sync, or binding this device to an account or key, is the
    /// app's decision: another local client is refused before the provider
    /// is touched, and the app is not.
    #[tokio::test]
    async fn only_the_app_may_choose_the_sync_endpoint_or_account() {
        let (fixture, manager) = installed_provider();
        for method in account_verbs() {
            let response = fixture
                .host
                .cloud_request(7, method, ModuleCaller::Client)
                .await;
            assert_eq!(response.id, 7);
            assert_eq!(response.error_code, Some(ErrorCode::Forbidden));
        }
        assert_eq!(endpoint(&manager), "");

        let set = Method::CloudSetEndpoint {
            url: "https://self-hosted.example".into(),
            anon_key: "publishable".into(),
        };
        let response = fixture.host.cloud_request(8, set, ModuleCaller::App).await;
        assert_ne!(response.error_code, Some(ErrorCode::Forbidden));
        assert_eq!(endpoint(&manager), "https://self-hosted.example");
    }

    /// The module route to the same provider commands is closed as well.
    #[tokio::test]
    async fn account_commands_need_the_app_through_module_invoke_too() {
        let (fixture, _manager) = installed_provider();
        let invoke = |id: &str, command: &str| ModuleOperation::Invoke {
            id: id.into(),
            command: command.into(),
            arguments_json: "{}".into(),
        };
        for command in APP_ONLY_COMMANDS {
            let operation = invoke(MODULE_ID, command);
            assert!(app_only_invocation(&operation));
            let refused = fixture.host.request(operation, ModuleCaller::Client).await;
            assert!(matches!(refused, Err(crate::ModuleError::Forbidden)));
        }
        for command in ["status", "sync-now", "sign-out", "sign-out-others"] {
            assert!(!app_only_invocation(&invoke(MODULE_ID, command)));
        }
        assert!(!app_only_invocation(&invoke("copypaste.other", "sign-in")));
    }
}
