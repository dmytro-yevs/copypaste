//! Importing another manager's history through the path a capture takes.
//!
//! Each clip is deduplicated against History, marked by credential detection
//! and offered to the caller's content rules, which may refuse it or change
//! how it is stored. Retention sweeps once per chunk, not once per clip, and
//! the caller hears progress between chunks; answering `false` stops the
//! import after the chunk, keeping what was stored.

use std::ops::ControlFlow;
use std::time::{Duration, Instant};

use copypaste_ipc::{ClipboardPrivacy, ConfigData, ImportData, TransferProgress};

use super::import::{ImportError, ImportOutcome};
use super::sources::{ForeignClip, ForeignContent, ReadLimits, SourceReader, SourceRow};
use crate::file_reference::FileReference;
use crate::file_transfer::FileTransferError;
use crate::ingest::{ingest_binary_batched, ingest_text_batched};
use crate::retention::{self, RetentionBatch};
use crate::rules::apply::CaptureEffects;
use crate::{IngestError, Ingested, Keyring, Store};

/// Clips per retention sweep and progress report.
const CHUNK_ITEMS: u64 = 100;
/// The longest a caller waits for progress, and so for its cancel to land.
const CHUNK_TIME: Duration = Duration::from_millis(250);

/// What the content rules read about one imported clip.
#[derive(Debug, Clone, Copy)]
pub struct ImportSubject<'a> {
    /// The text of a text clip, or the names of its files.
    pub text: Option<&'a str>,
    pub content_type: &'a str,
    pub byte_len: u64,
    pub app_id: Option<&'a str>,
    pub app_name: Option<&'a str>,
    pub privacy: ClipboardPrivacy,
    pub created_at: i64,
}

/// The content rules' answer for one clip.
#[derive(Debug)]
pub enum RuleDecision {
    Skip,
    Store {
        /// A transform's result, stored in place of the text.
        text: Option<String>,
        secret: bool,
        effects: CaptureEffects,
    },
}

impl RuleDecision {
    /// Store as read, for a caller that runs no rules.
    #[must_use]
    pub fn keep() -> Self {
        Self::Store {
            text: None,
            secret: false,
            effects: CaptureEffects::default(),
        }
    }
}

/// Imports every clip `reader` yields.
#[allow(clippy::too_many_arguments)]
pub fn import_source(
    store: &Store,
    keyring: &Keyring,
    settings: &ConfigData,
    current_settings: &dyn Fn() -> ConfigData,
    reader: &mut dyn SourceReader,
    rules: &mut dyn FnMut(&ImportSubject<'_>) -> RuleDecision,
    progress: &mut dyn FnMut(TransferProgress) -> bool,
) -> Result<ImportOutcome, ImportError> {
    let total = reader.preview().map_err(ImportError::Source)?.count;
    let mut run = Run {
        store,
        keyring,
        result: ImportData {
            inserted: 0,
            skipped: 0,
            skipped_duplicate: 0,
            skipped_empty: 0,
            skipped_too_large: 0,
            skipped_by_rule: 0,
            skipped_unreadable: 0,
            pins_failed: 0,
        },
        oldest_changed_at: None,
        batch: Some(Chunk::open(store, settings, current_settings)),
        processed: 0,
        reported: Instant::now(),
        fatal: None,
        cancelled: false,
    };
    let limits = ReadLimits::from_settings(settings);
    let read = reader.read(limits, &mut |row| {
        run.row(row, rules);
        if run.fatal.is_some() {
            return ControlFlow::Break(());
        }
        if run.processed.is_multiple_of(CHUNK_ITEMS) || run.reported.elapsed() >= CHUNK_TIME {
            run.close_chunk();
            run.reported = Instant::now();
            let processed = run.processed;
            if !progress(TransferProgress {
                processed,
                total: total.max(processed),
            }) {
                run.cancelled = true;
                return ControlFlow::Break(());
            }
            run.batch = Some(Chunk::open(store, settings, current_settings));
        }
        ControlFlow::Continue(())
    });
    run.close_chunk();
    tracing::info!(
        inserted = run.result.inserted,
        skipped = run.result.skipped,
        cancelled = run.cancelled,
        "imported another manager's history"
    );
    let fatal = match (run.fatal, read) {
        (Some(fatal), _) => Some(fatal),
        (None, Err(error)) => Some(ImportError::Source(error)),
        (None, Ok(())) => None,
    };
    if let Some(source) = fatal {
        return Err(match run.oldest_changed_at {
            Some(oldest_inserted_at) => ImportError::Partial {
                result: run.result,
                oldest_inserted_at,
                source: Box::new(source),
            },
            None => source,
        });
    }
    Ok(ImportOutcome {
        data: run.result,
        oldest_changed_at: run.oldest_changed_at,
    })
}

/// One chunk's retention batch and whether it owes a sweep.
struct Chunk<'a> {
    batch: RetentionBatch<'a>,
    inserted: bool,
    pins_failed: bool,
}

impl<'a> Chunk<'a> {
    fn open(
        store: &'a Store,
        settings: &ConfigData,
        current_settings: &'a dyn Fn() -> ConfigData,
    ) -> Self {
        Self {
            batch: retention::batch_with_current_policy(store, settings.clone(), current_settings),
            inserted: false,
            pins_failed: false,
        }
    }
}

struct Run<'a> {
    store: &'a Store,
    keyring: &'a Keyring,
    result: ImportData,
    oldest_changed_at: Option<i64>,
    batch: Option<Chunk<'a>>,
    processed: u64,
    reported: Instant,
    fatal: Option<ImportError>,
    cancelled: bool,
}

impl Run<'_> {
    /// Only a chunk that added rows owes a sweep, and not while a pin it
    /// owes is missing: the unpinned row would not be protected (DMY-156).
    fn close_chunk(&mut self) {
        if let Some(chunk) = self.batch.take() {
            if chunk.inserted && !chunk.pins_failed {
                retention::finish(chunk.batch);
            } else {
                retention::disarm(chunk.batch);
            }
        }
    }

    fn skip(&mut self, reason: fn(&mut ImportData) -> &mut u32) {
        self.result.skipped += 1;
        *reason(&mut self.result) += 1;
    }

    fn row(&mut self, row: SourceRow, rules: &mut dyn FnMut(&ImportSubject<'_>) -> RuleDecision) {
        self.processed += 1;
        let clip = match row {
            SourceRow::Clip(clip) => clip,
            SourceRow::TooLarge => return self.skip(|data| &mut data.skipped_too_large),
            SourceRow::Unreadable => return self.skip(|data| &mut data.skipped_unreadable),
        };
        let stored = match self.store_clip(&clip, rules) {
            Ok(Some(stored)) => stored,
            Ok(None) => return self.skip(|data| &mut data.skipped_by_rule),
            Err(Refused::Empty) => return self.skip(|data| &mut data.skipped_empty),
            Err(Refused::TooLarge) => return self.skip(|data| &mut data.skipped_too_large),
            Err(Refused::Unreadable) => return self.skip(|data| &mut data.skipped_unreadable),
            Err(Refused::Fatal(error)) => {
                self.fatal = Some(error);
                return;
            }
        };
        let (row, changed) = match stored {
            (Ingested::Stored(row), _) => {
                self.result.inserted += 1;
                if let Some(chunk) = self.batch.as_mut() {
                    chunk.inserted = true;
                }
                (row, true)
            }
            (Ingested::Duplicate(row), changed) => {
                self.skip(|data| &mut data.skipped_duplicate);
                (row, changed)
            }
        };
        if changed {
            self.note_changed(row.created_at);
        }
        if clip.pinned && !row.pinned {
            match self
                .store
                .set_pinned_synced(&row.id, true, &self.keyring.item_key())
            {
                Ok(true) => self.note_changed(row.created_at),
                Ok(false) | Err(_) => {
                    tracing::warn!("could not pin an imported clip");
                    self.result.pins_failed += 1;
                    if let Some(chunk) = self.batch.as_mut() {
                        chunk.pins_failed = true;
                    }
                }
            }
        }
    }

    fn note_changed(&mut self, at: i64) {
        self.oldest_changed_at = Some(self.oldest_changed_at.map_or(at, |oldest| oldest.min(at)));
    }

    /// `None` when a content rule said not to save the clip.
    fn store_clip(
        &mut self,
        clip: &ForeignClip,
        rules: &mut dyn FnMut(&ImportSubject<'_>) -> RuleDecision,
    ) -> Result<Option<(Ingested, bool)>, Refused> {
        let batch = &self.batch.as_ref().ok_or(Refused::Unreadable)?.batch;
        let created_at = clip
            .created_at
            .min(crate::now_ms().saturating_add(super::import::MAX_IMPORT_FUTURE_SKEW_MS));
        let app = (clip.app_id.as_deref(), clip.app_name.as_deref());
        let subject = |text, content_type, byte_len| ImportSubject {
            text,
            content_type,
            byte_len,
            app_id: app.0,
            app_name: app.1,
            privacy: ClipboardPrivacy {
                secret: clip.secret,
                transient: false,
            },
            created_at,
        };
        let metadata = |secret: bool| {
            (clip.secret || secret).then(|| crate::PayloadMetadata {
                privacy: ClipboardPrivacy {
                    secret: true,
                    transient: false,
                },
                ..Default::default()
            })
        };
        match &clip.content {
            ForeignContent::Text { text, content_type } => {
                let subject = subject(Some(text), content_type, text.len() as u64);
                let RuleDecision::Store {
                    text: replaced,
                    secret,
                    effects,
                } = rules(&subject)
                else {
                    return Ok(None);
                };
                let content = replaced.as_deref().unwrap_or(text);
                ingest_text_batched(
                    batch,
                    self.keyring,
                    content,
                    content_type,
                    created_at,
                    app,
                    metadata(secret).as_ref(),
                    Some(&effects),
                )
                .map(Some)
                .map_err(Refused::from)
            }
            ForeignContent::Image {
                bytes,
                content_type,
            } => {
                let RuleDecision::Store {
                    secret, effects, ..
                } = rules(&subject(None, content_type, bytes.len() as u64))
                else {
                    return Ok(None);
                };
                ingest_binary_batched(
                    batch,
                    self.keyring,
                    bytes,
                    content_type,
                    created_at,
                    app,
                    metadata(secret).as_ref(),
                    Some(&effects),
                )
                .map(Some)
                .map_err(Refused::from)
            }
            ForeignContent::Files(paths) => {
                let settings = batch.settings();
                let mut files = paths.iter().filter_map(|path| {
                    let reference = path.to_str()?;
                    let name = path.file_name()?.to_str()?;
                    crate::FileMetadata::with_source_reference(
                        name,
                        "application/octet-stream",
                        reference,
                    )
                });
                let first = files.next().ok_or(Refused::Unreadable)?;
                let more: Vec<_> = files.map(|file| (file, None)).collect();
                let reference = FileReference::prepare_set(
                    first.source_reference.as_deref().unwrap_or_default(),
                    None,
                    more,
                    settings.capture_limit_bytes(copypaste_ipc::content_type::FILE),
                )?;
                let names = crate::rules::apply::file_subject(&first);
                let RuleDecision::Store {
                    secret, effects, ..
                } = rules(&subject(
                    Some(&names),
                    copypaste_ipc::content_type::FILE,
                    reference.size(),
                ))
                else {
                    return Ok(None);
                };
                let ingested = reference.publish_with_rules(
                    self.store,
                    &self.keyring.item_key(),
                    first,
                    created_at,
                    app.0,
                    app.1,
                    metadata(secret).as_ref(),
                    settings,
                    false,
                    Some(&effects),
                )?;
                Ok(Some((ingested, true)))
            }
        }
    }
}

/// Why one clip was not stored.
enum Refused {
    Empty,
    TooLarge,
    Unreadable,
    Fatal(ImportError),
}

impl From<IngestError> for Refused {
    fn from(error: IngestError) -> Self {
        match error {
            IngestError::Empty => Self::Empty,
            IngestError::TooLarge => Self::TooLarge,
            IngestError::InvalidMetadata => Self::Unreadable,
            IngestError::Crypto(error) => Self::Fatal(ImportError::Crypto(error)),
            IngestError::Storage(error) => Self::Fatal(ImportError::Storage(error)),
        }
    }
}

impl From<FileTransferError> for Refused {
    fn from(error: FileTransferError) -> Self {
        match error {
            FileTransferError::TooLarge { .. } | FileTransferError::TooManyFiles { .. } => {
                Self::TooLarge
            }
            FileTransferError::Storage(error) => Self::Fatal(ImportError::Storage(error)),
            _ => Self::Unreadable,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::transfer::sources::{self, testkit::store, ImportSource};
    use crate::transfer::testkit::fixture;

    fn ditto(dir_name: &str) -> (tempfile::TempDir, std::path::PathBuf) {
        let utf16 = |text: &str| -> String {
            text.encode_utf16()
                .chain([0])
                .flat_map(u16::to_le_bytes)
                .map(|byte| format!("{byte:02X}"))
                .collect()
        };
        store(
            dir_name,
            &format!(
                "CREATE TABLE Main (lID INTEGER PRIMARY KEY, lDate INTEGER, bIsGroup INTEGER,
                     stickyClipOrder REAL);
                 CREATE TABLE Data (lID INTEGER PRIMARY KEY, lParentID INTEGER,
                     strClipBoardFormat TEXT, ooData BLOB);
                 INSERT INTO Main VALUES (1, 1700000000, 0, 1.0), (2, 1700000060, 0, NULL),
                     (3, 1700000120, 0, NULL);
                 INSERT INTO Data (lParentID, strClipBoardFormat, ooData) VALUES
                     (1, 'CF_UNICODETEXT', X'{}'), (2, 'CF_UNICODETEXT', X'{}'),
                     (3, 'CF_UNICODETEXT', X'{}');",
                utf16("meeting notes"),
                // Assembled here so the source holds no token-shaped literal.
                utf16(&format!("ghp_{}", "Ab3d".repeat(10))),
                utf16("skip me"),
            ),
        )
    }

    /// A second import of the same store adds nothing: every clip is the
    /// duplicate of one the first import stored, and the pin stays.
    #[test]
    fn importing_a_store_twice_stores_each_clip_once() {
        let f = fixture();
        let (_dir, path) = ditto("Ditto.db");
        let import = || {
            let mut reader = sources::open(Some(ImportSource::Ditto), Some(&path)).unwrap();
            import_source(
                &f.store,
                &f.keyring,
                &f.settings,
                &|| f.settings.clone(),
                reader.as_mut(),
                &mut |subject| match subject.text {
                    Some("skip me") => RuleDecision::Skip,
                    _ => RuleDecision::keep(),
                },
                &mut |_| true,
            )
            .unwrap()
            .data
        };

        let first = import();
        assert_eq!((first.inserted, first.skipped_by_rule), (2, 1));
        let again = import();
        assert_eq!((again.inserted, again.skipped_duplicate), (0, 2));
        assert_eq!(f.store.count().unwrap(), 2);

        let rows = f.store.list(10, 0).unwrap();
        let notes = rows
            .iter()
            .find(|row| row.pinned)
            .expect("the sticky clip is pinned");
        assert_eq!(notes.created_at, 1_700_000_000_000);
        let key = rows
            .iter()
            .find(|row| !row.pinned)
            .and_then(|row| {
                crate::PayloadMetadata::from_json(
                    row.payload_metadata.as_deref()?,
                    &row.content_type,
                )
            })
            .map(|metadata| metadata.credentials);
        assert_eq!(key, Some(true), "detection marks the key, and keeps it");
    }
}
