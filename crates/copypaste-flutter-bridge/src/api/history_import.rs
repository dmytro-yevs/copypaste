//! Importing history from another clipboard manager, or from a CopyPaste text
//! export through the `Import` method, in bounded batches.

use std::ops::ControlFlow;
use std::path::PathBuf;
use std::sync::atomic::{AtomicBool, Ordering};

use copypaste_ipc::import_sources::{ImportSource, ImportSourceOp};
use copypaste_ipc::{ExportItem, ImportData, Method, ResponseData};

use super::{expect_data, RuntimeError};
use crate::client;

/// The source id of a CopyPaste text export.
const EXPORT_SOURCE: &str = "copypaste";
/// Items and content bytes per `Import` request.
const BATCH_ITEMS: usize = 500;
const BATCH_BYTES: usize = 8 * 1024 * 1024;

/// Set by [`cancel_history_import`]; the running import stops at its next
/// progress report.
static CANCEL: AtomicBool = AtomicBool::new(false);

/// A clipboard manager found on this device.
#[derive(Debug, Clone)]
pub struct HistoryImportSource {
    pub id: String,
    pub name: String,
    /// The installed app's identifier, for its icon.
    pub app_id: Option<String>,
}

#[derive(Debug, Clone)]
pub struct HistoryImportPreview {
    pub source_id: String,
    pub name: String,
    pub count: u64,
    pub oldest_ms: Option<i64>,
    pub newest_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct HistoryImportSummary {
    pub inserted: u32,
    pub skipped: u32,
    pub skipped_duplicate: u32,
}

/// One update of a running import: clips read of `total`. The last update
/// carries the summary, the error or `cancelled`, and the stream then ends.
#[derive(Debug, Clone)]
pub struct HistoryImportUpdate {
    pub processed: u64,
    pub total: u64,
    pub summary: Option<HistoryImportSummary>,
    pub error: Option<RuntimeError>,
    pub cancelled: bool,
}

pub async fn history_import_sources() -> Result<Vec<HistoryImportSource>, RuntimeError> {
    let detected = expect_data!(
        Method::ImportSources {
            op: ImportSourceOp::Detect
        },
        ResponseData::ImportSources
    );
    Ok(detected
        .into_iter()
        .map(|detected| HistoryImportSource {
            id: detected.source.id().into(),
            name: detected.source.name().into(),
            app_id: detected.app_id,
        })
        .collect())
}

/// What importing `file_path`, or `source_id`'s usual store, would read.
/// Without a source, the file's format decides.
pub async fn preview_history_import(
    source_id: Option<String>,
    file_path: Option<String>,
) -> Result<HistoryImportPreview, RuntimeError> {
    if is_export(source_id.as_deref(), file_path.as_deref()) {
        let path = PathBuf::from(file_path.unwrap_or_default());
        return tokio::task::spawn_blocking(move || preview_export(&path))
            .await
            .map_err(|_| RuntimeError::internal())?;
    }
    let preview = expect_data!(
        Method::ImportSources {
            op: ImportSourceOp::Preview {
                source: source(source_id.as_deref())?,
                path: file_path,
            }
        },
        ResponseData::ImportPreview
    );
    Ok(HistoryImportPreview {
        source_id: preview.source.id().into(),
        name: preview.source.name().into(),
        count: preview.count,
        oldest_ms: preview.oldest_ms,
        newest_ms: preview.newest_ms,
    })
}

/// Imports `file_path`, or `source_id`'s usual store, reporting progress at
/// most every 250 ms.
pub async fn import_history(
    source_id: String,
    file_path: Option<String>,
    sink: crate::frb_generated::StreamSink<HistoryImportUpdate>,
) {
    CANCEL.store(false, Ordering::Relaxed);
    let mut progress = crate::update_throttle::UpdateThrottle::default();
    let mut report = |processed: u64, total: u64| {
        if progress.observe(processed, total) {
            let _ = sink.add(HistoryImportUpdate {
                processed,
                total,
                summary: None,
                error: None,
                cancelled: false,
            });
        }
        !CANCEL.load(Ordering::Relaxed)
    };
    let result = if source_id == EXPORT_SOURCE {
        import_export(PathBuf::from(file_path.unwrap_or_default()), &mut report).await
    } else {
        import_source(&source_id, file_path, &mut report).await
    };
    let cancelled = CANCEL.swap(false, Ordering::Relaxed);
    let (processed, total) = progress.last;
    let (summary, error) = match result {
        Ok(data) => (Some(summary(data)), None),
        Err(_) if cancelled => (None, None),
        Err(error) => (None, Some(error)),
    };
    let _ = sink.add(HistoryImportUpdate {
        processed,
        total,
        summary,
        error,
        cancelled,
    });
}

/// Stops the running import. Clips it already stored stay in History.
pub fn cancel_history_import() {
    CANCEL.store(true, Ordering::Relaxed);
}

fn is_export(source_id: Option<&str>, file_path: Option<&str>) -> bool {
    match (source_id, file_path) {
        (Some(id), _) => id == EXPORT_SOURCE,
        (None, Some(path)) => crate::export_reader::is_export(std::path::Path::new(path)),
        (None, None) => false,
    }
}

fn source(id: Option<&str>) -> Result<Option<ImportSource>, RuntimeError> {
    id.map(|id| ImportSource::from_id(id).ok_or_else(RuntimeError::internal))
        .transpose()
}

fn summary(data: ImportData) -> HistoryImportSummary {
    HistoryImportSummary {
        inserted: data.inserted,
        skipped: data.skipped,
        skipped_duplicate: data.skipped_duplicate,
    }
}

async fn import_source(
    source_id: &str,
    file_path: Option<String>,
    report: &mut (dyn FnMut(u64, u64) -> bool + Send),
) -> Result<ImportData, RuntimeError> {
    let method = Method::ImportSources {
        op: ImportSourceOp::Run {
            source: source(Some(source_id))?.ok_or_else(RuntimeError::internal)?,
            path: file_path,
        },
    };
    let response = client::stream(method, |frame| {
        let ResponseData::Progress(progress) = frame else {
            return Err(RuntimeError::internal());
        };
        if report(progress.processed, progress.total) {
            Ok(())
        } else {
            Err(RuntimeError::cancelled())
        }
    })
    .await?;
    match response.data {
        Some(ResponseData::Import(data)) => Ok(data),
        _ => Err(RuntimeError::internal()),
    }
}

fn preview_export(path: &std::path::Path) -> Result<HistoryImportPreview, RuntimeError> {
    let mut preview = HistoryImportPreview {
        source_id: EXPORT_SOURCE.into(),
        name: "CopyPaste".into(),
        count: 0,
        oldest_ms: None,
        newest_ms: None,
    };
    crate::export_reader::read_items(path, |item| {
        preview.count += 1;
        let at = item.created_at;
        preview.oldest_ms = Some(preview.oldest_ms.map_or(at, |oldest| oldest.min(at)));
        preview.newest_ms = Some(preview.newest_ms.map_or(at, |newest| newest.max(at)));
        ControlFlow::Continue(())
    })
    .map_err(|_| RuntimeError::unreadable_export())?;
    Ok(preview)
}

/// Reads the export on a blocking thread and sends it in bounded batches; a
/// batch the runtime refuses ends the import with its error.
async fn import_export(
    path: PathBuf,
    report: &mut (dyn FnMut(u64, u64) -> bool + Send),
) -> Result<ImportData, RuntimeError> {
    let total = {
        let path = path.clone();
        tokio::task::spawn_blocking(move || preview_export(&path))
            .await
            .map_err(|_| RuntimeError::internal())??
            .count
    };
    let (batches, mut queued) = tokio::sync::mpsc::channel::<Vec<ExportItem>>(1);
    let reader = tokio::task::spawn_blocking(move || {
        let mut batch = Vec::new();
        let mut bytes = 0;
        let read = crate::export_reader::read_items(&path, |item| {
            bytes += item.content.len();
            batch.push(item);
            if batch.len() < BATCH_ITEMS && bytes < BATCH_BYTES {
                return ControlFlow::Continue(());
            }
            bytes = 0;
            match batches.blocking_send(std::mem::take(&mut batch)) {
                Ok(()) => ControlFlow::Continue(()),
                Err(_) => ControlFlow::Break(()),
            }
        });
        if !batch.is_empty() {
            let _ = batches.blocking_send(batch);
        }
        read
    });
    let mut total_data = ImportData {
        inserted: 0,
        skipped: 0,
        skipped_duplicate: 0,
        skipped_empty: 0,
        skipped_too_large: 0,
        skipped_by_rule: 0,
        skipped_unreadable: 0,
        pins_failed: 0,
    };
    let mut processed = 0u64;
    let mut failed = None;
    while let Some(items) = queued.recv().await {
        let count = items.len() as u64;
        match client::request(Method::Import { items })
            .await
            .map(|reply| reply.data)
        {
            Ok(Some(ResponseData::Import(data))) => add(&mut total_data, data),
            Ok(_) => failed = Some(RuntimeError::internal()),
            Err(error) => failed = Some(error),
        }
        processed += count;
        if failed.is_some() || !report(processed, total.max(processed)) {
            break;
        }
    }
    // Closing the queue stops the reader at its next batch.
    drop(queued);
    let read = reader.await.map_err(|_| RuntimeError::internal())?;
    if let Some(error) = failed {
        return Err(error);
    }
    if CANCEL.load(Ordering::Relaxed) {
        return Err(RuntimeError::cancelled());
    }
    read.map_err(|_| RuntimeError::unreadable_export())?;
    Ok(total_data)
}

fn add(total: &mut ImportData, data: ImportData) {
    total.inserted += data.inserted;
    total.skipped += data.skipped;
    total.skipped_duplicate += data.skipped_duplicate;
    total.skipped_empty += data.skipped_empty;
    total.skipped_too_large += data.skipped_too_large;
    total.skipped_by_rule += data.skipped_by_rule;
    total.skipped_unreadable += data.skipped_unreadable;
    total.pins_failed += data.pins_failed;
}
