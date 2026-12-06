//! Importing the history another clipboard manager keeps on this device.

use std::path::Path;

use copypaste_core::transfer::{self, sources};
use copypaste_core::ImportError;
use copypaste_ipc::import_sources::ImportSourceOp;
use copypaste_ipc::{ErrorCode, Response, ResponseData};

use crate::messages::{storage_error, MSG_ENCRYPT};
use crate::Runtime;

impl Runtime {
    /// `emit` receives the progress frames of a run and answers `false` to
    /// stop it.
    pub(crate) fn import_sources(
        &self,
        id: u64,
        op: ImportSourceOp,
        emit: &mut dyn FnMut(Response) -> bool,
    ) -> Response {
        match op {
            ImportSourceOp::Detect => {
                Response::ok(id, ResponseData::ImportSources(sources::detect()))
            }
            ImportSourceOp::Preview { source, path } => {
                match sources::open(source, path.as_deref().map(Path::new))
                    .and_then(|mut reader| reader.preview())
                {
                    Ok(preview) => Response::ok(id, ResponseData::ImportPreview(preview)),
                    Err(error) => source_error(id, &error),
                }
            }
            ImportSourceOp::Run { source, path } => {
                let mut reader = match sources::open(Some(source), path.as_deref().map(Path::new)) {
                    Ok(reader) => reader,
                    Err(error) => return source_error(id, &error),
                };
                let settings = self.settings.config();
                let outcome = transfer::import_source(
                    &self.store,
                    &self.keyring,
                    &settings,
                    &|| self.settings.config(),
                    reader.as_mut(),
                    &mut |subject| self.evaluate_import(subject),
                    &mut |progress| emit(Response::ok(id, ResponseData::Progress(progress))),
                );
                drop(reader);
                self.after_source_import(id, outcome)
            }
        }
    }

    fn after_source_import(
        &self,
        id: u64,
        outcome: Result<transfer::ImportOutcome, ImportError>,
    ) -> Response {
        // Imported stamps predate the transport floors; pull them back so the
        // clips are offered, and let rule expiries re-arm their deadline.
        let changed_since = |oldest: i64| {
            self.note_local_change_since(oldest);
            self.deadlines.request_sweep();
        };
        match outcome {
            Ok(outcome) => {
                if let Some(oldest) = outcome.oldest_changed_at {
                    changed_since(oldest);
                }
                Response::ok(id, ResponseData::Import(outcome.data))
            }
            Err(ImportError::Partial {
                oldest_inserted_at,
                source,
                ..
            }) => {
                changed_since(oldest_inserted_at);
                import_error(id, *source)
            }
            Err(error) => import_error(id, error),
        }
    }
}

fn import_error(id: u64, error: ImportError) -> Response {
    match error {
        ImportError::Source(error) => source_error(id, &error),
        ImportError::Storage(error) => storage_error(id, "import", &error),
        error => {
            tracing::warn!(?error, "an import from another manager failed");
            Response::err(id, ErrorCode::Internal, MSG_ENCRYPT)
        }
    }
}

fn source_error(id: u64, error: &sources::SourceError) -> Response {
    let code = match error {
        sources::SourceError::NotFound => ErrorCode::NotFound,
        sources::SourceError::Unrecognized => ErrorCode::UnsupportedContent,
        sources::SourceError::PermissionDenied => ErrorCode::Forbidden,
        sources::SourceError::Unreadable => ErrorCode::InvalidRequest,
    };
    Response::err(id, code, error.to_string())
}
