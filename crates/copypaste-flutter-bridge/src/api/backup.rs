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

/// One update of a portable backup or restore: records handled of `total`.
/// The last update carries the result or the error, and the stream then ends.
#[derive(Debug, Clone)]
pub struct PortableUpdate {
    pub processed: u64,
    pub total: u64,
    /// The file size after a backup, or the records added by a restore.
    pub result: Option<u64>,
    pub error: Option<RuntimeError>,
}

/// Writes a backup any device opens with `passphrase` to `file_path`, which
/// must not exist.
pub async fn portable_backup_history(
    file_path: String,
    passphrase: String,
    sink: crate::frb_generated::StreamSink<PortableUpdate>,
) {
    portable_stream(
        Method::PortableBackupStream {
            dest_path: file_path,
            passphrase,
        },
        |data| match data {
            ResponseData::Backup(summary) => Some(summary.size_bytes),
            _ => None,
        },
        sink,
    )
    .await;
}

/// Adds the clips of a portable backup to this history. Nothing is removed.
pub async fn portable_restore_history(
    file_path: String,
    passphrase: String,
    sink: crate::frb_generated::StreamSink<PortableUpdate>,
) {
    portable_stream(
        Method::PortableRestoreStream {
            src_path: file_path,
            passphrase,
        },
        |data| match data {
            ResponseData::Count(records) => Some(records),
            _ => None,
        },
        sink,
    )
    .await;
}

async fn portable_stream(
    method: Method,
    result: impl FnOnce(ResponseData) -> Option<u64>,
    sink: crate::frb_generated::StreamSink<PortableUpdate>,
) {
    let mut progress = crate::update_throttle::UpdateThrottle::default();
    let response = client::stream(method, |frame| {
        let ResponseData::Progress(done) = frame else {
            return Err(RuntimeError::internal());
        };
        if progress.observe(done.processed, done.total) {
            let _ = sink.add(PortableUpdate {
                processed: done.processed,
                total: done.total,
                result: None,
                error: None,
            });
        }
        Ok(())
    })
    .await;
    let (processed, total) = progress.last;
    let (result, error) = match response.map(|response| response.data.and_then(result)) {
        Ok(Some(value)) => (Some(value), None),
        Ok(None) => (None, Some(RuntimeError::internal())),
        Err(error) => (None, Some(error)),
    };
    let _ = sink.add(PortableUpdate {
        processed,
        total,
        result,
        error,
    });
}

/// How often scheduled portable backups run.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum BackupInterval {
    Off,
    Daily,
    Weekly,
}

/// The scheduled portable backups and what they last did.
#[derive(Debug, Clone)]
pub struct BackupScheduleData {
    pub interval: BackupInterval,
    /// A folder path or an Android tree URI; empty while off.
    pub folder: String,
    pub keep: u32,
    /// A passphrase is set, so copies are written without asking.
    pub has_key: bool,
    pub last_backup_at_ms: Option<i64>,
    pub last_failed: bool,
}

pub async fn get_backup_schedule() -> Result<BackupScheduleData, RuntimeError> {
    backup_schedule_request(None).await
}

/// Replaces the schedule. `passphrase` replaces the key copies are sealed
/// with; turning the schedule on needs one the first time.
pub async fn set_backup_schedule(
    interval: BackupInterval,
    folder: String,
    keep: u32,
    passphrase: Option<String>,
) -> Result<BackupScheduleData, RuntimeError> {
    let interval = match interval {
        BackupInterval::Off => copypaste_ipc::BackupInterval::Off,
        BackupInterval::Daily => copypaste_ipc::BackupInterval::Daily,
        BackupInterval::Weekly => copypaste_ipc::BackupInterval::Weekly,
    };
    backup_schedule_request(Some(copypaste_ipc::BackupScheduleChange {
        schedule: copypaste_ipc::BackupSchedule {
            interval,
            folder,
            keep,
        },
        passphrase,
    }))
    .await
}

async fn backup_schedule_request(
    change: Option<copypaste_ipc::BackupScheduleChange>,
) -> Result<BackupScheduleData, RuntimeError> {
    let response = client::request(Method::BackupSchedule { change }).await?;
    let Some(ResponseData::BackupSchedule(state)) = response.data else {
        return Err(RuntimeError::internal());
    };
    Ok(BackupScheduleData {
        interval: match state.schedule.interval {
            copypaste_ipc::BackupInterval::Off => BackupInterval::Off,
            copypaste_ipc::BackupInterval::Daily => BackupInterval::Daily,
            copypaste_ipc::BackupInterval::Weekly => BackupInterval::Weekly,
        },
        folder: state.schedule.folder,
        keep: state.schedule.keep,
        has_key: state.has_key,
        last_backup_at_ms: state.last_backup_at,
        last_failed: state.last_failed,
    })
}

pub async fn restore_history(file_path: String) -> Result<(), RuntimeError> {
    empty_response(Method::Restore {
        src_path: file_path,
        confirm: true,
    })
    .await
}
