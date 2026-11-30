//! Text history export, encrypted backup and restore.

use copypaste_ipc::{Method, ResponseData};

use super::{empty_response, RuntimeError};
use crate::client;

#[derive(Debug, Clone)]
pub struct TextExportSummary {
    pub exported: u32,
    pub skipped_non_text: u32,
    pub skipped_undecryptable: u32,
}

#[derive(Debug, Clone)]
pub struct BackupSummary {
    pub size_bytes: u64,
}

/// One update of a running text export: rows read of `total`. The last update
/// carries the summary or the error, and the stream then ends.
#[derive(Debug, Clone)]
pub struct TextExportUpdate {
    pub processed: u64,
    pub total: u64,
    pub summary: Option<TextExportSummary>,
    pub error: Option<RuntimeError>,
}

/// One update of a running backup: database pages copied of `total`. The last
/// update carries the summary or the error, and the stream then ends.
#[derive(Debug, Clone)]
pub struct BackupUpdate {
    pub processed: u64,
    pub total: u64,
    pub summary: Option<BackupSummary>,
    pub error: Option<RuntimeError>,
}

/// Writes the text history to `file_path`, which must not exist, in this
/// process, reporting progress at most every 250 ms.
pub async fn export_text_history(
    file_path: String,
    sink: crate::frb_generated::StreamSink<TextExportUpdate>,
) {
    let mut progress = crate::update_throttle::UpdateThrottle::default();
    let result = export_text(&file_path, |processed, total| {
        if progress.observe(processed, total) {
            let _ = sink.add(TextExportUpdate {
                processed,
                total,
                summary: None,
                error: None,
            });
        }
    })
    .await;
    let (processed, total) = progress.last;
    let (summary, error) = match result {
        Ok(summary) => (Some(summary), None),
        Err(error) => (None, Some(error)),
    };
    let _ = sink.add(TextExportUpdate {
        processed,
        total,
        summary,
        error,
    });
}

async fn export_text(
    file_path: &str,
    mut on_progress: impl FnMut(u64, u64),
) -> Result<TextExportSummary, RuntimeError> {
    let mut file = crate::export_file::ExportFile::create(std::path::Path::new(file_path))
        .map_err(|_| RuntimeError::export_write_failed())?;
    let response = client::stream(Method::ExportStream, |frame| {
        let ResponseData::ExportChunk(chunk) = frame else {
            return Err(RuntimeError::internal());
        };
        file.write_items(&chunk.items)
            .map_err(|_| RuntimeError::export_write_failed())?;
        on_progress(chunk.progress.processed, chunk.progress.total);
        Ok(())
    })
    .await?;
    let Some(ResponseData::Export(summary)) = response.data else {
        return Err(RuntimeError::internal());
    };
    let exported = file
        .finish(&summary)
        .map_err(|_| RuntimeError::export_write_failed())?;
    Ok(TextExportSummary {
        exported: u32::try_from(exported).unwrap_or(u32::MAX),
        skipped_non_text: summary.skipped_non_text,
        skipped_undecryptable: summary.skipped_undecryptable,
    })
}

/// Writes an encrypted backup to `file_path`, which must not exist, reporting
/// progress at most every 250 ms.
pub async fn backup_history(
    file_path: String,
    sink: crate::frb_generated::StreamSink<BackupUpdate>,
) {
    let mut progress = crate::update_throttle::UpdateThrottle::default();
    let response = client::stream(
        Method::BackupStream {
            dest_path: file_path,
        },
        |frame| {
            let ResponseData::Progress(copied) = frame else {
                return Err(RuntimeError::internal());
            };
            if progress.observe(copied.processed, copied.total) {
                let _ = sink.add(BackupUpdate {
                    processed: copied.processed,
                    total: copied.total,
                    summary: None,
                    error: None,
                });
            }
            Ok(())
        },
    )
    .await;
    let (processed, total) = progress.last;
    let (summary, error) = match response.map(|response| response.data) {
        Ok(Some(ResponseData::Backup(summary))) => (
            Some(BackupSummary {
                size_bytes: summary.size_bytes,
            }),
            None,
        ),
        Ok(_) => (None, Some(RuntimeError::internal())),
        Err(error) => (None, Some(error)),
    };
    let _ = sink.add(BackupUpdate {
        processed,
        total,
        summary,
        error,
    });
}

pub async fn restore_history(file_path: String) -> Result<(), RuntimeError> {
    empty_response(Method::Restore {
        src_path: file_path,
        confirm: true,
    })
    .await
}
