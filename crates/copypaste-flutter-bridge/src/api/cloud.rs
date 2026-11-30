//! The cloud account: status, sign-in, sign-up, sign-out and sync.

use copypaste_ipc::{Method, ResponseData};

use super::RuntimeError;
use crate::client;

#[derive(Debug, Clone)]
pub struct CloudAccountStatus {
    pub configured: bool,
    pub signed_in: bool,
    pub key_ready: bool,
    pub email: Option<String>,
    pub last_sync_ms: Option<i64>,
    pub last_error: Option<String>,
    pub unreadable_uploads: u32,
}

#[derive(Debug, Clone)]
pub struct CloudSyncSummary {
    pub uploaded: u32,
    pub tombstoned: u32,
    pub downloaded: u32,
    pub applied: u32,
    pub skipped_undecryptable: u32,
    pub skipped_forged: u32,
    pub skipped_future: u32,
    pub skipped_too_large: u32,
}

pub async fn cloud_account_status() -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudStatus).await
}

pub async fn cloud_sign_in(
    email: String,
    password: String,
    passphrase: String,
) -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudSignIn {
        email,
        password,
        passphrase,
    })
    .await
}

pub async fn cloud_sign_up(
    email: String,
    password: String,
    passphrase: String,
) -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudSignUp {
        email,
        password,
        passphrase,
    })
    .await
}

pub async fn cloud_sign_out() -> Result<CloudAccountStatus, RuntimeError> {
    cloud_status_response(Method::CloudSignOut).await
}

pub async fn cloud_sync_now() -> Result<CloudSyncSummary, RuntimeError> {
    let response = client::request(Method::CloudSyncNow).await?;
    match response.data {
        Some(ResponseData::CloudSync(summary)) => Ok(CloudSyncSummary {
            uploaded: summary.uploaded,
            tombstoned: summary.tombstoned,
            downloaded: summary.downloaded,
            applied: summary.applied,
            skipped_undecryptable: summary.skipped_undecryptable,
            skipped_forged: summary.skipped_forged,
            skipped_future: summary.skipped_future,
            skipped_too_large: summary.skipped_too_large,
        }),
        _ => Err(RuntimeError::internal()),
    }
}

pub(crate) async fn cloud_status_response(
    method: Method,
) -> Result<CloudAccountStatus, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::CloudStatus(status)) => Ok(CloudAccountStatus {
            configured: status.configured,
            signed_in: status.signed_in,
            key_ready: status.key_ready,
            email: status.email,
            last_sync_ms: status.last_sync_ms,
            last_error: status.last_error,
            unreadable_uploads: status.unreadable_uploads,
        }),
        _ => Err(RuntimeError::internal()),
    }
}
