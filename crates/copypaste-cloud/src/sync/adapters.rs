//! The production transports.
//!
//! Two adapters, each a `match` from a sibling's error enum onto the four things
//! this driver knows how to do about a failure. All the behaviour is in the
//! other files; this is the translation.

use std::time::Duration;

use super::transport::{AuthApi, AuthFault, RestApi, TransportFault};
use crate::auth::Session;
use crate::rest::CloudItem;

/// `RestError` -> [`TransportFault`].
///
/// The interesting arm is the transient one. `SupabaseRest` retries `Network`
/// and `Server` under the crate's single `backon` policy *before* surfacing
/// them, so by the time one arrives here the 1 s → 30 s × 4 budget that
/// manifest 05 §4.6.3 asks for has already been spent. It is still classified
/// as [`TransportFault::Transient`] — that is what it is, and it is what a log
/// or a status UI wants to say — and
/// [`CloudSync::execute`](super::CloudSync::execute) deliberately does not
/// retry it, so there is exactly one transient ladder in the crate.
fn classify_rest(err: crate::rest::RestError) -> TransportFault {
    use crate::rest::RestError as E;
    match err {
        E::Unauthorized => TransportFault::Unauthorized,
        E::RateLimited { retry_after_secs } => TransportFault::RateLimited {
            retry_after: retry_after_secs.map(Duration::from_secs),
        },
        E::Network(_) => TransportFault::Transient("could not reach the sync backend"),
        E::Server { .. } => TransportFault::Transient("the sync backend faulted"),
        // Refreshing the token cannot fix RLS refusing the row, a missing
        // unique index behind the upsert's conflict target, a malformed
        // response, or an item this client refused to send.
        E::Forbidden => TransportFault::Permanent("the account may not touch these rows"),
        E::Rejected { .. } => TransportFault::Permanent("the sync backend rejected the request"),
        E::Malformed => {
            TransportFault::Permanent("the sync backend returned an unexpected response")
        }
        E::InvalidItem { reason } => TransportFault::Permanent(reason),
    }
}

impl RestApi for crate::rest::SupabaseRest {
    async fn fetch_space_envelopes(
        &self,
        token: &str,
        device_id: &str,
    ) -> Result<Option<Vec<copypaste_sync::space::SpaceEnvelope>>, TransportFault> {
        match crate::rest::SupabaseRest::fetch_space_envelopes(self, token, device_id).await {
            Ok(rows) => Ok(Some(rows)),
            // A project without the space migration keeps working on epoch 0.
            Err(crate::rest::RestError::Rejected { status: 404 }) => Ok(None),
            Err(error) => Err(classify_rest(error)),
        }
    }
    async fn fetch_space_index(
        &self,
        token: &str,
        epoch: u64,
    ) -> Result<Vec<crate::rest::space::SpaceIndexEntry>, TransportFault> {
        crate::rest::SupabaseRest::fetch_space_index(self, token, epoch)
            .await
            .map_err(classify_rest)
    }
    async fn newest_space_epoch(&self, token: &str) -> Result<Option<u64>, TransportFault> {
        match crate::rest::SupabaseRest::newest_space_epoch(self, token).await {
            Err(crate::rest::RestError::Rejected { status: 404 }) => Ok(None),
            result => result.map_err(classify_rest),
        }
    }
    async fn insert_space_envelopes(
        &self,
        token: &str,
        rows: &[copypaste_sync::space::SpaceEnvelope],
    ) -> Result<(), TransportFault> {
        crate::rest::SupabaseRest::insert_space_envelopes(self, token, rows)
            .await
            .map_err(classify_rest)
    }
    async fn delete_space_envelopes(
        &self,
        token: &str,
        sender: &str,
        before_epoch: u64,
    ) -> Result<(), TransportFault> {
        crate::rest::SupabaseRest::delete_space_envelopes(self, token, sender, before_epoch)
            .await
            .map_err(classify_rest)
    }
    async fn fetch_space_announcements(
        &self,
        token: &str,
        from_epoch: u64,
    ) -> Result<Option<Vec<copypaste_sync::space::SpaceAnnouncement>>, TransportFault> {
        match crate::rest::SupabaseRest::fetch_space_announcements(self, token, from_epoch).await {
            Ok(rows) => Ok(Some(rows)),
            // A project without the announcement migration: nothing is signed.
            Err(crate::rest::RestError::Rejected { status: 404 }) => Ok(None),
            Err(error) => Err(classify_rest(error)),
        }
    }
    async fn insert_space_announcement(
        &self,
        token: &str,
        row: &copypaste_sync::space::SpaceAnnouncement,
    ) -> Result<(), TransportFault> {
        crate::rest::SupabaseRest::insert_space_announcement(self, token, row)
            .await
            .map_err(classify_rest)
    }
    async fn delete_space_announcements(
        &self,
        token: &str,
        signer: &str,
        before_epoch: u64,
    ) -> Result<(), TransportFault> {
        match crate::rest::SupabaseRest::delete_space_announcements(
            self,
            token,
            signer,
            before_epoch,
        )
        .await
        {
            Err(crate::rest::RestError::Rejected { status: 404 }) => Ok(()),
            result => result.map_err(classify_rest),
        }
    }
    async fn fetch_group_catalog(
        &self,
        token: &str,
        after_device: Option<&str>,
    ) -> Result<Vec<crate::rest::group::GroupVersion>, TransportFault> {
        crate::rest::SupabaseRest::fetch_group_catalog(self, token, after_device)
            .await
            .map_err(classify_rest)
    }
    async fn fetch_groups(
        &self,
        token: &str,
        device_ids: &[String],
    ) -> Result<Vec<crate::rest::GroupRow>, TransportFault> {
        crate::rest::SupabaseRest::fetch_groups(self, token, device_ids)
            .await
            .map_err(classify_rest)
    }
    async fn upsert_group(
        &self,
        token: &str,
        row: &crate::rest::GroupRow,
    ) -> Result<(), TransportFault> {
        crate::rest::SupabaseRest::upsert_group(self, token, row)
            .await
            .map_err(classify_rest)
    }
    async fn list_since(
        &self,
        token: &str,
        position: i64,
        after_item_id: Option<&str>,
        limit: u32,
    ) -> Result<Vec<crate::rest::RowListing>, TransportFault> {
        crate::rest::SupabaseRest::list_since(self, token, position, after_item_id, limit)
            .await
            .map_err(classify_rest)
    }

    async fn fetch_rows(
        &self,
        token: &str,
        item_ids: &[String],
    ) -> Result<crate::rest::RowPage, TransportFault> {
        crate::rest::SupabaseRest::fetch_rows(self, token, item_ids)
            .await
            .map_err(classify_rest)
    }

    async fn upsert(&self, token: &str, items: &[CloudItem]) -> Result<(), TransportFault> {
        crate::rest::SupabaseRest::upsert(self, token, items)
            .await
            .map(|_| ())
            .map_err(classify_rest)
    }
}

/// `AuthError` -> [`AuthFault`].
///
/// The two credential cases stay apart: GoTrue answers `invalid_grant` for
/// both a bad password and a dead refresh token, and `auth.rs` has already
/// disambiguated them by grant kind (manifest 05 §4.6.1). Collapsing them here
/// would throw that away and tell a user to retype a password that was fine.
fn classify_auth(err: crate::auth::AuthError) -> AuthFault {
    use crate::auth::AuthError as E;
    match err {
        E::InvalidCredentials => AuthFault::InvalidCredentials,
        // GoTrue named the refresh token dead. Sign-in is the recovery, and it
        // is the caller's decision to make, never a silent downgrade (INV-N6).
        E::SessionExpired => AuthFault::SessionExpired,
        // The caller forgets the stored session and sync key on an expired
        // one, so anything short of GoTrue saying so is transient: a proxy or
        // WAF refusal, a 2xx that is not a session, or a sign-up-only answer.
        E::RefreshRefused { .. }
        | E::Rejected { .. }
        | E::Malformed
        | E::EmailConfirmationRequired => {
            AuthFault::Unavailable("the account service did not renew the session")
        }
        E::RateLimited { retry_after_secs } => AuthFault::RateLimited {
            retry_after: retry_after_secs.map(Duration::from_secs),
        },
        E::Network(_) => AuthFault::Unavailable("could not reach the account service"),
        E::Server { .. } => AuthFault::Unavailable("the account service faulted"),
    }
}

impl AuthApi for crate::auth::SupabaseAuth {
    async fn refresh(&self, refresh_token: &str) -> Result<Session, AuthFault> {
        crate::auth::SupabaseAuth::refresh(self, refresh_token)
            .await
            .map_err(classify_auth)
    }
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use backon::ExponentialBuilder;

    use super::super::fakes::{key, session, FakeRest};
    use super::super::{CloudSync, SyncError};
    use crate::auth::stub::{Reply, Stub};
    use crate::auth::SupabaseAuth;
    use crate::CloudConfig;

    fn driver(stub: &Stub) -> CloudSync<FakeRest, SupabaseAuth> {
        let config = CloudConfig::new_loopback(&stub.base_url, "anon").unwrap();
        let auth = SupabaseAuth::new(config.clone()).with_retry_policy(
            ExponentialBuilder::new()
                .with_min_delay(Duration::from_millis(1))
                .with_max_delay(Duration::from_millis(2))
                .with_max_times(2),
        );
        CloudSync::new(FakeRest::default(), auth, key(), config, session("t"))
    }

    #[tokio::test]
    async fn a_refresh_refused_by_a_proxy_keeps_the_session_for_a_later_retry() {
        for reply in [
            Reply::text(403, "<html>Request blocked by WAF</html>"),
            Reply::json(401, r#"{"message":"Invalid API key"}"#),
            Reply::json(400, r#"{"code":400,"error_code":"bad_json"}"#),
            Reply::json(200, r#"{"nonsense":true}"#),
            Reply::text(200, "<html>captive portal</html>"),
        ] {
            let stub = Stub::start(vec![reply], 1..).await;
            let sync = driver(&stub);

            let err = sync.refresh_session().await.unwrap_err();

            assert!(matches!(err, SyncError::Transport(_)), "{err:?}");
            assert!(!sync.session_is_fenced(), "{err:?} ended the session");
        }
    }

    #[tokio::test]
    async fn only_a_dead_refresh_token_ends_the_session() {
        let stub = Stub::start(
            vec![Reply::json(
                400,
                r#"{"code":400,"error_code":"refresh_token_not_found","msg":"Invalid Refresh Token: Refresh Token Not Found"}"#,
            )],
            1,
        )
        .await;
        let sync = driver(&stub);

        assert_eq!(sync.refresh_session().await, Err(SyncError::SessionExpired));
        assert!(sync.session_is_fenced());
    }
}
