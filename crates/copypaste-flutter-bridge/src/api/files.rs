//! File clips and transfers: saving, importing, downloads and the
//! persistent transfer records.

use copypaste_ipc::{Method, ResponseData};

use super::{empty_response, RuntimeError};
use crate::client;

#[derive(Debug, Clone)]
pub struct FileProgress {
    pub token: String,
    pub written: u64,
    pub total: u64,
}

pub async fn save_clip_file(
    id: String,
    dest_path: String,
    download_token: Option<String>,
) -> Result<(), RuntimeError> {
    empty_response(Method::SaveFile {
        id,
        dest_path,
        download_token,
    })
    .await
}

pub async fn cancel_clip_file_download(id: String) -> Result<(), RuntimeError> {
    empty_response(Method::CancelFileDownload { id }).await
}

pub async fn history_file_import_max_bytes() -> Result<u64, RuntimeError> {
    let response = client::request(Method::GetConfig).await?;
    match response.data {
        Some(ResponseData::Config(config)) => Ok(config.config.max_file_size_bytes),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn import_clip_file(
    path: String,
    filename: String,
    mime_type: String,
    source_reference: Option<String>,
) -> Result<(), RuntimeError> {
    empty_response(Method::ImportFile {
        path,
        filename,
        mime_type,
        source_reference,
    })
    .await
}

/// Persistent local transfer records shared by every UI engine.
pub async fn file_operations(
    clear: bool,
    before: Option<String>,
    id: Option<String>,
) -> Result<String, RuntimeError> {
    match client::request(Method::FileOperations { clear, before, id })
        .await?
        .data
    {
        Some(ResponseData::FileOperations(records)) => {
            serde_json::to_string(&records).map_err(|_| RuntimeError::internal())
        }
        _ => Err(RuntimeError::internal()),
    }
}
pub async fn add_file_reference(
    reference: String,
    filename: String,
    mime_type: String,
    size_hint: Option<u64>,
) -> Result<(), RuntimeError> {
    empty_response(Method::ImportFileReference {
        reference,
        filename,
        mime_type,
        size_hint,
    })
    .await
}
pub async fn start_file_download(
    id: String,
    dest_path: String,
    token: String,
) -> Result<(), RuntimeError> {
    empty_response(Method::StartFileDownload {
        id,
        dest_path,
        token,
    })
    .await
}
pub async fn downloaded_clip_file(id: String) -> Result<Option<String>, RuntimeError> {
    match client::request(Method::DownloadedFile { id }).await?.data {
        Some(ResponseData::DownloadedFile(path)) => Ok(path),
        _ => Err(RuntimeError::internal()),
    }
}

#[derive(Debug, Clone)]
pub struct FileOperationUpdate {
    pub id: Option<String>,
    pub phase: Option<FileOperationPhase>,
    pub written: u64,
    pub total: u64,
}

/// Where a transfer stands. The transfer records name the same phases in
/// snake case.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FileOperationPhase {
    Running,
    Completed,
    Failed,
    Cancelled,
    Interrupted,
}

impl From<copypaste_ipc::FileOperationPhase> for FileOperationPhase {
    fn from(phase: copypaste_ipc::FileOperationPhase) -> Self {
        match phase {
            copypaste_ipc::FileOperationPhase::Running => Self::Running,
            copypaste_ipc::FileOperationPhase::Completed => Self::Completed,
            copypaste_ipc::FileOperationPhase::Failed => Self::Failed,
            copypaste_ipc::FileOperationPhase::Cancelled => Self::Cancelled,
            copypaste_ipc::FileOperationPhase::Interrupted => Self::Interrupted,
        }
    }
}
