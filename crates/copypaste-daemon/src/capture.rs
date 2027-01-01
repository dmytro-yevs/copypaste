//! The capture loop, and the daemon's wrapper around the shared ingest path.
//!
//! The pipeline itself is [`copypaste_core::ingest_into`], re-exported here so
//! this crate's callers name it where they always did. It lives in the core
//! because Android links the core in-process and cannot depend on this crate,
//! which is a binary with no `lib` target. A second ingest path could bypass
//! dedup or retention.
//!
//! Manifest 01's data-loss rules that this file is responsible for:
//!
//! * **I-36** — no failure inside the pipeline may kill the poll loop. Every
//!   tick result is logged and the loop continues.
//! * Nothing acknowledges a capture without having stored it: the tick awaits
//!   the ingest before it returns, and shutdown is observed between ticks, not
//!   inside one.

use std::sync::atomic::Ordering;
use std::sync::{Arc, Mutex};
use std::time::Duration;

use base64::{engine::general_purpose::STANDARD, Engine as _};
use copypaste_source_app::SourceAppIconCache;
use tokio::sync::watch;
use tracing::{debug, error, info, warn};

pub use copypaste_core::{IngestError, Ingested};
use copypaste_runtime::{CaptureDecision, CapturePlan, CaptureSubject};

async fn wait_for_clipboard(
    signal: Option<&crate::clipboard::ChangeSignal>,
    retry: bool,
    interval: Duration,
) {
    if let Some(signal) = signal.filter(|s| s.available.load(Ordering::Acquire)) {
        if retry {
            tokio::select! {
                _ = signal.notify.notified() => {},
                _ = tokio::time::sleep(interval) => {},
            }
        } else {
            signal.notify.notified().await;
        }
    } else {
        tokio::time::sleep(interval).await;
    }
}

fn source_icon_cache() -> &'static SourceAppIconCache {
    static CACHE: std::sync::OnceLock<SourceAppIconCache> = std::sync::OnceLock::new();
    CACHE.get_or_init(SourceAppIconCache::default)
}

#[cfg(test)]
static TEST_PERSIST_MODE: Mutex<Option<TestPersistMode>> = Mutex::new(None);
#[cfg(test)]
static TEST_PERSIST_SERIAL: Mutex<()> = Mutex::new(());
#[cfg(test)]
static TEST_CAPTURE_PHASES: Mutex<TestCapturePhases> = Mutex::new(TestCapturePhases {
    busy_completed: None,
    drain: None,
    persist: None,
});

#[cfg(test)]
struct TestCapturePhases {
    busy_completed: Option<tokio::sync::oneshot::Sender<()>>,
    drain: Option<TestWorkerGate>,
    persist: Option<TestWorkerGate>,
}

#[cfg(test)]
struct TestWorkerGate {
    entered: tokio::sync::oneshot::Sender<()>,
    release: std::sync::mpsc::Receiver<()>,
}

#[cfg(test)]
enum TestWorkerPhase {
    Drain,
    Persist,
}

#[cfg(test)]
fn test_busy_completed() {
    let signal = TEST_CAPTURE_PHASES
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .busy_completed
        .take();
    if let Some(signal) = signal {
        let _ = signal.send(());
    }
}

#[cfg(test)]
fn test_worker_gate(phase: TestWorkerPhase) {
    let gate = {
        let mut phases = TEST_CAPTURE_PHASES
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        match phase {
            TestWorkerPhase::Drain => phases.drain.take(),
            TestWorkerPhase::Persist => phases.persist.take(),
        }
    };
    if let Some(gate) = gate {
        gate.entered.send(()).expect("worker phase observer");
        gate.release.recv().expect("worker phase release");
    }
}

#[cfg(test)]
#[derive(Clone, Copy)]
enum TestPersistMode {
    Busy,
    Failed,
    Panic,
}

use crate::host::Held;
use crate::AppState;

// Manifest 01 §4's 500 ms perceived-instant default now lives in
// `copypaste_ipc::ConfigData::default`, because it is a setting rather than a
// constant. Below ~100 ms the poll loop's own cost becomes visible; above ~5 s
// bursts become the norm rather than the exception, which is what the bounds in
// `copypaste_ipc::config` encode.

/// Poll the clipboard until shutdown.
///
/// The interval is read from the settings at every tick rather than captured
/// into a `tokio::time::Interval` once. That is what makes `poll_interval_ms` a
/// live setting.
pub async fn run(state: Arc<AppState>, mut shutdown: watch::Receiver<bool>) -> anyhow::Result<()> {
    state.set_capture_running(true);
    // Copies kept as files whose clips were removed while the daemon was down.
    let sweeper = Arc::clone(&state);
    drop(tokio::task::spawn_blocking(move || {
        if let Some(data_dir) = sweeper.db_path().parent() {
            crate::clipboard::spill::Spill::sweep(data_dir, sweeper.store());
        }
    }));
    info!(
        backend = state.backend_name(),
        interval_ms = state.settings().get().poll_interval_ms,
        "clipboard capture started"
    );

    let pending = Arc::new(Mutex::new(None));
    let mut accepted_failure: Option<anyhow::Error> = None;
    let change_signal = state.clipboard().change_signal();
    // The first timer checks the current clipboard, even when no event arrives
    // after listener registration. Failed reads and pending writes keep retries.
    let mut retry = true;
    let mut startup = true;
    let mut storage_retry = StorageRetryLog::default();

    let result = 'capture: loop {
        let wait = Duration::from_millis(state.settings().get().poll_interval_ms);
        tokio::select! {
            _ = shutdown.changed() => {
                while pending.lock().unwrap_or_else(|e| e.into_inner()).is_some() {
                    let worker_state = Arc::clone(&state);
                    let worker_pending = Arc::clone(&pending);
                    let result = tokio::task::spawn_blocking(move || drain_pending(&worker_state, &worker_pending)).await;
                    if let Ok(outcome) = &result {
                        storage_retry.observe(outcome);
                    }
                    match result {
                        Ok(
                            CaptureOutcome::Retried
                            | CaptureOutcome::NoCapture
                            | CaptureOutcome::Stored
                            | CaptureOutcome::PolicyCancelled
                            | CaptureOutcome::InputRejected,
                        ) => {}
                        Ok(CaptureOutcome::Failed(error)) => {
                            break 'capture Err(accepted_failure.unwrap_or_else(|| anyhow::Error::new(error).context(
                                "the accepted clipboard capture could not be persisted during shutdown",
                            )));
                        }
                        Ok(CaptureOutcome::AuthorityUnavailable) => {
                            break 'capture Err(accepted_failure.unwrap_or_else(|| anyhow::anyhow!(
                                "the accepted clipboard capture lost its settings authority during shutdown",
                            )));
                        }
                        Err(error) => {
                            break 'capture Err(accepted_failure.unwrap_or_else(|| anyhow::Error::new(error).context(
                                "the accepted clipboard capture panicked during shutdown",
                            )));
                        }
                    }
                    if pending.lock().unwrap_or_else(|e| e.into_inner()).is_some() {
                        let interval_ms = state.settings().get().poll_interval_ms;
                        tokio::time::sleep(Duration::from_millis(interval_ms)).await;
                    }
                }
                break accepted_failure.map_or(Ok(()), Err);
            },
            // `sleep` rather than a ticker: a late tick must not cause a burst
            // of catch-up ticks — the clipboard has no backlog to drain, only a
            // current value — and the wait is recomputed each time round.
            _ = wait_for_clipboard(change_signal.as_deref(), retry, wait) => {
                let startup = std::mem::take(&mut startup);
                // Bound to a local so the clipboard guard is released before
                // the handoff below rather than held across it.
                let source_attribution_required =
                    !state.settings().get().excluded_app_bundle_ids.is_empty();
                let (changed, health) = {
                    let pending = pending.lock().unwrap_or_else(|e| e.into_inner()).is_some();
                    let mut clipboard = state.clipboard();
                    (pending || clipboard.changed_with_requirements(source_attribution_required), clipboard.health())
                };
                state.observe_clipboard(health);
                if !changed {
                    retry = change_signal.is_some() && state.clipboard().retry_required();
                    continue;
                }

                let worker_state = Arc::clone(&state);
                // The pasteboard read, the AEAD seal and the SQLite write are
                // all blocking. Running them on a worker keeps the reactor free
                // for the IPC server — and reaching it costs six thread wakeups,
                // which is why an idle clipboard stops short of here.
                let worker_pending = Arc::clone(&pending);
                let outcome = tokio::task::spawn_blocking(move || {
                    tick_slot(&worker_state, &worker_pending, startup)
                })
                .await;
                if let Ok(outcome) = &outcome {
                    storage_retry.observe(outcome);
                }
                if matches!(outcome, Ok(CaptureOutcome::Stored)) {
                    crate::allocator::release_after_burst();
                }
                match outcome {
                    Ok(
                        CaptureOutcome::NoCapture
                        | CaptureOutcome::Stored
                        | CaptureOutcome::PolicyCancelled
                        | CaptureOutcome::InputRejected,
                    ) => {}
                    Ok(CaptureOutcome::Retried) => {
                        #[cfg(test)]
                        test_busy_completed();
                    }
                    Ok(CaptureOutcome::Failed(error)) => {
                        warn!(error = ?error, "capture tick failed");
                    }
                    Ok(CaptureOutcome::AuthorityUnavailable) => {
                        warn!("accepted capture lost its settings authority");
                        accepted_failure.get_or_insert_with(|| anyhow::anyhow!(
                            "the accepted clipboard capture lost its settings authority before shutdown",
                        ));
                    }
                    // Manifest 01 I-36: a failed tick is logged, never fatal.
                    Err(error) => {
                        error!(error = %error, "capture task did not complete");
                        // Joining settles the worker before inspecting its slot.
                        // A panicked accepted payload has uncertain commit status
                        // and must never be replayed or called policy-cancelled.
                        if pending.lock().unwrap_or_else(|e| e.into_inner()).take().is_some() {
                            accepted_failure.get_or_insert_with(|| anyhow::Error::new(error).context(
                                "the accepted clipboard capture panicked before shutdown",
                            ));
                        }
                    }
                }
                retry = pending.lock().unwrap_or_else(|e| e.into_inner()).is_some()
                    || (change_signal.is_some() && state.clipboard().retry_required());
            }
        }
    };

    let held_state = Arc::clone(&state);
    let _ = tokio::task::spawn_blocking(move || persist_held(&held_state)).await;
    state.set_capture_running(false);
    info!("clipboard capture stopped");
    result
}

/// What the clipboard held when capture stopped, so the next start can tell
/// the same content from a copy made while the daemon was not running.
const HELD_STATE: &str = "capture_clipboard_held";

fn persist_held(state: &AppState) {
    let Some(held) = state.host().held() else {
        return;
    };
    let generation = held.generation.map_or_else(String::new, |g| g.to_string());
    let value = format!("{generation}\n{}\n{}", held.content_type, held.content_hash);
    if state.store().set_state(HELD_STATE, &value).is_err() {
        warn!("could not record the clipboard state for the next start");
    }
}

fn restored_held(state: &AppState) -> Option<Held> {
    let value = state.store().state(HELD_STATE).ok().flatten()?;
    let mut fields = value.splitn(3, '\n');
    let generation = fields.next()?;
    Some(Held {
        generation: generation.parse().ok(),
        content_type: fields.next()?.to_owned(),
        content_hash: fields.next()?.to_owned(),
    })
}

/// A start reads the clipboard to catch copies made while the daemon was not
/// running. Content it already held then, at the same change where the
/// platform counts changes, is not a new copy and must not restamp a clip.
fn unchanged_since_stop(state: &AppState, current: Option<Held>) -> bool {
    let Some(current) = current else {
        return false;
    };
    let unchanged = restored_held(state).is_some_and(|restored| {
        restored.same_content(&current)
            && match (restored.generation, current.generation) {
                (Some(before), Some(now)) => before == now,
                _ => true,
            }
    });
    if unchanged {
        state.host().note_held(Some(current));
    }
    unchanged
}

/// One warning per transient-storage episode, including shutdown draining.
#[derive(Default)]
struct StorageRetryLog {
    active: bool,
}
impl StorageRetryLog {
    fn observe(&mut self, outcome: &CaptureOutcome) {
        if matches!(outcome, CaptureOutcome::Retried) {
            if !self.active {
                warn!("capture will retry transient storage failure");
                self.active = true;
            }
        } else if self.active {
            self.active = false;
            if matches!(outcome, CaptureOutcome::Stored) {
                info!("clipboard capture storage recovered");
            }
        }
    }
}

/// One poll. Returns `Ok(())` when there was nothing to capture.
enum CaptureOutcome {
    NoCapture,
    Retried,
    Stored,
    PolicyCancelled,
    InputRejected,
    Failed(IngestError),
    AuthorityUnavailable,
}
struct PendingCapture {
    file_reference: Option<copypaste_core::file_reference::FileReference>,
    capture: crate::clipboard::Capture,
    created_at: i64,
    privacy_epoch: u64,
    generation: Option<i64>,
}

fn tick_slot(
    state: &AppState,
    slot: &Mutex<Option<PendingCapture>>,
    startup: bool,
) -> CaptureOutcome {
    let mut slot = slot.lock().unwrap_or_else(|e| e.into_inner());
    tick_with(state, &mut slot, startup)
}
fn drain_pending(state: &AppState, slot: &Mutex<Option<PendingCapture>>) -> CaptureOutcome {
    let mut slot = slot.lock().unwrap_or_else(|e| e.into_inner());
    #[cfg(test)]
    test_worker_gate(TestWorkerPhase::Drain);
    tick_with(state, &mut slot, false)
}
#[cfg(test)]
fn tick(state: &AppState, slot: &mut Option<PendingCapture>) -> CaptureOutcome {
    tick_with(state, slot, false)
}
/// One poll of the clipboard, and the state it was started in.
struct Polled {
    capture: Option<crate::clipboard::Capture>,
    rejected_before: u64,
    generation: Option<i64>,
    privacy_epoch: u64,
}
struct WaitingRead<'a> {
    read: crate::clipboard::PendingRead,
    started: Polled,
    in_progress: crate::host::ReadInProgress<'a>,
}

fn tick_with(state: &AppState, slot: &mut Option<PendingCapture>, startup: bool) -> CaptureOutcome {
    let mut polled = None;
    loop {
        let mut waiting = None;
        let outcome = tick_step(state, slot, startup, polled.take(), &mut waiting);
        let Some(waiting) = waiting else {
            return outcome;
        };
        if state.is_draining() {
            state.host().end_reading();
        }
        // No lock is held here: a write of our own, a settings change and a
        // status request must not wait for another program.
        let capture = (waiting.read)();
        drop(waiting.in_progress);
        polled = Some(Polled {
            capture,
            ..waiting.started
        });
    }
}

/// One step of a tick under the settings authority. A read that has to wait
/// is left in `waiting`; its result comes back as `polled`.
fn tick_step<'a>(
    state: &'a AppState,
    slot: &mut Option<PendingCapture>,
    startup: bool,
    polled: Option<Polled>,
    waiting: &mut Option<WaitingRead<'a>>,
) -> CaptureOutcome {
    state
        .settings()
        .with_capture_authority(|settings, privacy_epoch| {
            if slot.is_none() {
                // Drop the clipboard guard before storage and publication. The
                // settings authority remains held for this entire step.
                let (polled, refused) = {
                    let mut clipboard = state.clipboard();
                    let polled = match polled {
                        Some(polled) => polled,
                        None => {
                            let rejected_before = clipboard.rejected_too_large_count();
                            let poll = clipboard
                                .start_poll(crate::clipboard::CapturePolicy::new(&settings));
                            let mut started = Polled {
                                capture: None,
                                rejected_before,
                                generation: clipboard.generation(),
                                privacy_epoch,
                            };
                            match poll {
                                Ok(capture) => started.capture = capture,
                                Err(read) => {
                                    *waiting = Some(WaitingRead {
                                        read,
                                        started,
                                        in_progress: state.host().note_reading(),
                                    });
                                    return CaptureOutcome::NoCapture;
                                }
                            }
                            started
                        }
                    };
                    let refused = clipboard.rejected_too_large_count() > polled.rejected_before;
                    (polled, refused)
                };
                if refused {
                    // Subscribers read the grown counter from the status and
                    // tell the user the copy was not saved.
                    state.note_capture_state_changed();
                }
                let generation = polled.generation;
                let Some(capture) = polled.capture else {
                    return CaptureOutcome::NoCapture;
                };
                if polled.privacy_epoch != privacy_epoch {
                    discard_spilled(state, &capture);
                    return CaptureOutcome::PolicyCancelled;
                }
                // Accept only the source reference and metadata; no file body is read.
                if !crate::clipboard::CapturePolicy::new(&settings).allows_materialized(&capture) {
                    discard_spilled(state, &capture);
                    return CaptureOutcome::PolicyCancelled;
                }
                if startup && unchanged_since_stop(state, Held::of_capture(generation, &capture)) {
                    discard_spilled(state, &capture);
                    return CaptureOutcome::NoCapture;
                }
                let file_reference = if let Some(path) = capture.file_path.as_ref() {
                    #[cfg(test)]
                    crate::clipboard::file_capture::note_test_open();
                    let Some(reference) = path.to_str() else {
                        reject_file_input(
                            crate::clipboard::file_capture::FileReadError::OpenFailed,
                        );
                        return CaptureOutcome::InputRejected;
                    };
                    match prepare_file_reference(
                        reference,
                        &capture,
                        settings.capture_limit_bytes("file"),
                    ) {
                        Ok(reference) => {
                            debug!("file capture reference accepted");
                            Some(reference)
                        }
                        Err(error) => {
                            use crate::clipboard::file_capture::FileReadError;
                            use copypaste_core::file_transfer::FileTransferError;
                            reject_file_input(match error {
                                FileTransferError::SourceMissing => FileReadError::OpenNotFound,
                                FileTransferError::PermissionDenied => {
                                    FileReadError::OpenPermissionDenied
                                }
                                FileTransferError::NotFile => FileReadError::NonRegular,
                                FileTransferError::TooLarge { .. }
                                | FileTransferError::TooManyFiles { .. } => FileReadError::TooLarge,
                                _ => FileReadError::ReadFailed,
                            });
                            discard_spilled(state, &capture);
                            return CaptureOutcome::InputRejected;
                        }
                    }
                } else {
                    None
                };
                *slot = Some(PendingCapture {
                    file_reference,
                    capture,
                    created_at: copypaste_core::now_ms(),
                    privacy_epoch,
                    generation,
                });
            }
            persist_pending(state, settings, privacy_epoch, slot)
        })
        .unwrap_or_else(|| {
            if let Some(pending) = slot.take() {
                discard_spilled(state, &pending.capture);
                CaptureOutcome::AuthorityUnavailable
            } else {
                CaptureOutcome::NoCapture
            }
        })
}
fn persist_pending(
    state: &AppState,
    settings: copypaste_ipc::ConfigData,
    privacy_epoch: u64,
    slot: &mut Option<PendingCapture>,
) -> CaptureOutcome {
    let pending = slot.as_ref().unwrap();
    if pending.privacy_epoch != privacy_epoch
        || !crate::clipboard::CapturePolicy::new(&settings).allows_materialized(&pending.capture)
    {
        abandon(state, slot);
        return CaptureOutcome::PolicyCancelled;
    }
    #[cfg(test)]
    if let Some(outcome) = test_persist_outcome() {
        return outcome;
    }
    let plan = match evaluate_rules(state, pending) {
        CaptureDecision::Skip => {
            abandon(state, slot);
            return CaptureOutcome::PolicyCancelled;
        }
        CaptureDecision::Store(plan) => plan,
    };
    let ingested = if let Some(reference) = &pending.file_reference {
        let capture = &pending.capture;
        reference
            .publish_with_rules(
                state.store(),
                &state.keyring().item_key(),
                capture
                    .file_metadata
                    .clone()
                    .expect("validated file metadata"),
                pending.created_at,
                capture.app_bundle_id.as_deref(),
                capture.app_name.as_deref(),
                plan.metadata(capture_metadata(capture)).as_ref(),
                &settings,
                false,
                Some(plan.effects()),
            )
            .map_err(|error| match error {
                copypaste_core::file_transfer::FileTransferError::Storage(error) => {
                    IngestError::Storage(error)
                }
                copypaste_core::file_transfer::FileTransferError::TooLarge { .. } => {
                    IngestError::TooLarge
                }
                _ => IngestError::InvalidMetadata,
            })
    } else {
        ingest_planned(
            state,
            &settings,
            &pending.capture,
            pending.created_at,
            &plan,
        )
    };
    match ingested {
        Ok(Ingested::Stored(item)) => {
            state.host().note_held(held(pending, &item));
            if pending.capture.content_type == copypaste_ipc::content_type::FILE {
                debug!("file capture stored");
            } else {
                debug!(id = %item.id, content_type = %item.content_type, "captured clipboard item");
            }
            // Wakes the watchers and pulls both sync loops to their floor, so a
            // copy here shows up over there in seconds rather than at whatever
            // interval the loops had drifted to. `note_capture` rather than
            // `note_local_change` because this is the one caller that knows the
            // change was a *copy*, which is what a client needs to decide
            // whether to notify (parity finding 18).
            announce_capture(state, item.created_at, &item.id);
            state.finish_capture(&item.id, &plan);
            sweep_spilled(state, &item.id, &pending.capture, &settings);
            *slot = None;
            CaptureOutcome::Stored
        }
        Ok(Ingested::Duplicate(item)) => {
            if pending.capture.content_type == copypaste_ipc::content_type::FILE {
                debug!("file capture deduplicated");
            } else {
                debug!(id = %item.id, "capture deduplicated against a recent item");
            }
            state.host().note_held(held(pending, &item));
            announce_capture(state, item.created_at, &item.id);
            state.finish_capture(&item.id, &plan);
            sweep_spilled(state, &item.id, &pending.capture, &settings);
            *slot = None;
            CaptureOutcome::Stored
        }
        // An empty clipboard is not a failure, and there is nothing to store.
        Err(IngestError::Empty) => {
            abandon(state, slot);
            CaptureOutcome::PolicyCancelled
        }
        // Over the size cap the user set. Reported once, at debug, rather than
        // as a tick failure: it is a decision they made, not a fault.
        Err(IngestError::TooLarge) => {
            debug!("clipboard item is over the configured size limit; not captured");
            abandon(state, slot);
            CaptureOutcome::PolicyCancelled
        }
        Err(error) if retryable_storage_error(&error) => CaptureOutcome::Retried,
        Err(error) => {
            abandon(state, slot);
            CaptureOutcome::Failed(error)
        }
    }
}

/// What the clipboard holds once `pending` is stored as `item`. A value kept
/// as a file is known by its capture, not by the clip's file offer.
fn held(pending: &PendingCapture, item: &copypaste_core::StoredItem) -> Option<Held> {
    Held::of_stored(pending.generation, item)
        .or_else(|| Held::of_capture(pending.generation, &pending.capture))
}

/// Clears a capture that will not be stored.
fn abandon(state: &AppState, slot: &mut Option<PendingCapture>) {
    if let Some(pending) = slot.take() {
        discard_spilled(state, &pending.capture);
    }
}

/// A refused copy kept as a file leaves no plaintext behind.
fn discard_spilled(state: &AppState, capture: &crate::clipboard::Capture) {
    if let (Some(data_dir), Some(path)) = (state.db_path().parent(), capture.file_path.as_deref()) {
        crate::clipboard::spill::Spill::discard(data_dir, state.store(), path);
    }
}

/// A stored copy kept as a file moves into encrypted history, and releases
/// the kept files no clip references any more, such as an earlier one this
/// copy replaced.
fn sweep_spilled(
    state: &AppState,
    id: &str,
    capture: &crate::clipboard::Capture,
    settings: &copypaste_ipc::ConfigData,
) {
    use crate::clipboard::spill::Spill;
    let Some(data_dir) = state.db_path().parent() else {
        return;
    };
    let Some(path) = capture
        .file_path
        .as_deref()
        .filter(|path| Spill::owns(data_dir, path))
    else {
        return;
    };
    let offer = capture
        .file_metadata
        .as_ref()
        .and_then(|metadata| metadata.transfer.as_ref());
    let sha256 = offer.map(|offer| offer.sha256.as_str());
    Spill::seal(state.store(), state.keyring(), id, path, sha256, settings);
    Spill::sweep(data_dir, state.store());
}

fn retryable_storage_error(error: &IngestError) -> bool {
    match error {
        IngestError::Storage(copypaste_core::StoreError::Sqlite(
            rusqlite::Error::SqliteFailure(error, _),
        )) => matches!(
            error.code,
            rusqlite::ErrorCode::DatabaseBusy | rusqlite::ErrorCode::DatabaseLocked
        ),
        IngestError::Storage(copypaste_core::StoreError::File(error)) => matches!(
            error.kind(),
            std::io::ErrorKind::Interrupted
                | std::io::ErrorKind::WouldBlock
                | std::io::ErrorKind::TimedOut
        ),
        _ => false,
    }
}

#[cfg(test)]
fn test_persist_outcome() -> Option<CaptureOutcome> {
    test_worker_gate(TestWorkerPhase::Persist);
    match *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) {
        Some(TestPersistMode::Busy) => Some(CaptureOutcome::Retried),
        Some(TestPersistMode::Failed) => Some(CaptureOutcome::Failed(IngestError::Storage(
            copypaste_core::StoreError::InvalidKey,
        ))),
        Some(TestPersistMode::Panic) => panic!("test-only blocking ingest panic"),
        None => None,
    }
}

fn announce_capture(state: &AppState, created_at: i64, item_id: &str) {
    state.note_capture(created_at, item_id);
    state.copy_feedback();
}

/// [`ingest_planned`] with no content rules, for tests that store a capture
/// directly.
#[cfg(test)]
pub(crate) fn ingest_capture(
    state: &AppState,
    settings: &copypaste_ipc::ConfigData,
    capture: impl std::borrow::Borrow<crate::clipboard::Capture>,
    created_at: i64,
) -> Result<Ingested, IngestError> {
    ingest_planned(
        state,
        settings,
        capture.borrow(),
        created_at,
        &CapturePlan::default(),
    )
}

/// The content rules' decision on a pending capture, before it is stored.
fn evaluate_rules(state: &AppState, pending: &PendingCapture) -> CaptureDecision {
    let capture = &pending.capture;
    let file = capture
        .file_metadata
        .as_ref()
        .map(copypaste_core::rules::apply::file_subject);
    let text = if copypaste_ipc::content_type::is_text(&capture.content_type) {
        Some(capture.content.as_str())
    } else {
        file.as_deref()
    };
    let byte_len = match (&pending.file_reference, &capture.binary_content) {
        (Some(reference), _) => reference.size(),
        (None, Some(bytes)) => bytes.len() as u64,
        (None, None) => capture.content.len() as u64,
    };
    state.evaluate_capture(&CaptureSubject {
        text,
        content_type: &capture.content_type,
        byte_len,
        source_app: capture.app_bundle_id.as_deref(),
        source_app_name: capture.app_name.as_deref(),
        privacy: capture.privacy,
        created_at: pending.created_at,
        formatted: copypaste_core::representations::carries_formatting(&capture.extras),
    })
}

/// `settings` is the caller's snapshot, not a second read.
///
/// A `set_config` landing between the pasteboard read and the ingest let an
/// item pass `CapturePolicy`'s limit and then meet a different one here. One
/// snapshot per capture makes the gate and the ingest the same decision. The
/// plan's effects are written in the transaction that stores the item.
fn ingest_planned(
    state: &AppState,
    settings: &copypaste_ipc::ConfigData,
    capture: &crate::clipboard::Capture,
    created_at: i64,
    plan: &CapturePlan,
) -> Result<Ingested, IngestError> {
    let payload_metadata = plan.metadata(capture_metadata(capture));
    match (
        capture.content_type.as_str(),
        capture.binary_content.as_deref(),
        capture.file_path.as_ref(),
        capture.file_metadata.as_ref(),
    ) {
        (copypaste_ipc::content_type::FILE, None, Some(path), Some(metadata))
            if metadata.is_valid() =>
        {
            prepare_file_reference(
                path.to_str().ok_or(IngestError::InvalidMetadata)?,
                capture,
                settings.capture_limit_bytes("file"),
            )
            .and_then(|reference| {
                reference.publish_with_rules(
                    state.store(),
                    &state.keyring().item_key(),
                    metadata.clone(),
                    created_at,
                    capture.app_bundle_id.as_deref(),
                    capture.app_name.as_deref(),
                    payload_metadata.as_ref(),
                    settings,
                    false,
                    Some(plan.effects()),
                )
            })
            .map_err(|error| match error {
                copypaste_core::file_transfer::FileTransferError::TooLarge { .. }
                | copypaste_core::file_transfer::FileTransferError::TooManyFiles { .. } => {
                    IngestError::TooLarge
                }
                copypaste_core::file_transfer::FileTransferError::Storage(error) => {
                    IngestError::Storage(error)
                }
                _ => IngestError::InvalidMetadata,
            })
        }
        (content_type, None, None, None)
            if crate::clipboard::format::supports(content_type)
                && copypaste_ipc::content_type::is_text(content_type) =>
        {
            copypaste_core::ingest::ingest_text_with_rules(
                state.store(),
                state.keyring(),
                plan.text(&capture.content),
                &capture.content_type,
                created_at,
                capture.app_bundle_id.as_deref(),
                capture.app_name.as_deref(),
                payload_metadata.as_ref(),
                settings,
                || state.settings().get().clone(),
                plan.effects(),
                plan.extras(&capture.extras),
            )
        }
        (content_type, Some(bytes), None, None)
            if capture.content.is_empty()
                && crate::clipboard::format::supports(content_type)
                && matches!(
                    copypaste_ipc::content_type::classify(content_type),
                    copypaste_ipc::ContentClass::Image
                ) =>
        {
            copypaste_core::ingest::ingest_binary_with_rules(
                state.store(),
                state.keyring(),
                bytes,
                content_type,
                created_at,
                capture.app_bundle_id.as_deref(),
                capture.app_name.as_deref(),
                payload_metadata.as_ref(),
                settings,
                Some(plan.effects()),
                Some(&capture.extras),
            )
        }
        (copypaste_ipc::content_type::FILE, Some(bytes), None, Some(metadata))
            if capture.content.is_empty() && !bytes.is_empty() && metadata.is_valid() =>
        {
            copypaste_core::ingest::ingest_binary_with_rules(
                state.store(),
                state.keyring(),
                bytes,
                copypaste_ipc::content_type::FILE,
                created_at,
                capture.app_bundle_id.as_deref(),
                capture.app_name.as_deref(),
                payload_metadata.as_ref(),
                settings,
                Some(plan.effects()),
                None,
            )
        }
        _ => Err(IngestError::Empty),
    }
}

fn prepare_file_reference(
    path: &str,
    capture: &crate::clipboard::Capture,
    limit: u64,
) -> Result<
    copypaste_core::file_reference::FileReference,
    copypaste_core::file_transfer::FileTransferError,
> {
    let more = capture
        .more_files
        .iter()
        .map(|metadata| (metadata.clone(), None))
        .collect();
    copypaste_core::file_reference::FileReference::prepare_set(path, None, more, limit)
}

fn capture_metadata(
    capture: &crate::clipboard::Capture,
) -> Option<copypaste_core::PayloadMetadata> {
    capture_metadata_with(capture, |app_id| {
        source_icon_cache().resolve_desktop(app_id)
    })
}

fn capture_metadata_with(
    capture: &crate::clipboard::Capture,
    resolver: impl FnOnce(&str) -> Option<copypaste_source_app::AppIcon>,
) -> Option<copypaste_core::PayloadMetadata> {
    let source_app_icon = capture
        .app_bundle_id
        .as_deref()
        .and_then(resolver)
        .and_then(|icon| {
            let png = STANDARD.decode(icon.png_base64).ok()?;
            copypaste_core::SourceAppIconMetadata::new(&png, icon.width, icon.height)
        });
    let metadata = copypaste_core::PayloadMetadata {
        credentials: false,
        secret_override: None,
        privacy: capture.privacy,
        file: capture.file_metadata.clone(),
        source_app_icon,
    };
    (metadata.file.is_some() || metadata.source_app_icon.is_some() || !metadata.privacy.is_empty())
        .then_some(metadata)
}

fn reject_file_input(reason: crate::clipboard::file_capture::FileReadError) {
    warn!(message = reason.message());
}

#[cfg(test)]
pub fn ingest(
    state: &AppState,
    content: &str,
    content_type: &str,
) -> Result<Ingested, IngestError> {
    ingest_at(state, content, content_type, copypaste_core::now_ms())
}

/// [`ingest`] with the item's own timestamp, for an import.
///
/// A restored item keeps the moment it was originally captured, which is what
/// keeps a restored history in order and its ages honest. The dedup window is
/// applied around *that* stamp, not around now, so importing a file twice
/// collapses rather than doubling.
#[cfg(test)]
pub fn ingest_at(
    state: &AppState,
    content: &str,
    content_type: &str,
    created_at: i64,
) -> Result<Ingested, IngestError> {
    let settings = state.settings().get().clone();
    // A capture records no origin: `origin_device_id` is left empty and every
    // reader substitutes this device's id (`copypaste_core::origin_or`). The
    // alternative — stamping the id on every row — costs a column of repeated
    // UUIDs and an extra argument on a path that has no opinion about sync.
    copypaste_core::ingest::ingest_into_with_capture_source_with_current_retention(
        state.store(),
        state.keyring(),
        content,
        content_type,
        created_at,
        None,
        None,
        &settings,
        || state.settings().get().clone(),
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::clipboard::windows_attribution::SourceApp;
    use crate::testutil::test_state;
    use copypaste_ipc::transport;
    use copypaste_ipc::{ErrorCode, Method, Request, Response, PROTOCOL_VERSION};
    use futures_util::StreamExt;
    use std::collections::VecDeque;
    use std::sync::atomic::{AtomicUsize, Ordering};
    use tokio::io::AsyncWriteExt;
    use tokio_util::codec::{FramedRead, LinesCodec};

    #[tokio::test(start_paused = true)]
    async fn event_wakeup_retains_retry_and_failure_fallback() {
        let signal = Arc::new(crate::clipboard::ChangeSignal {
            notify: tokio::sync::Notify::new(),
            available: std::sync::atomic::AtomicBool::new(true),
        });
        let listener = Arc::clone(&signal);
        let idle = tokio::spawn(async move {
            wait_for_clipboard(Some(&listener), false, Duration::from_millis(50)).await;
        });
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_secs(1)).await;
        assert!(!idle.is_finished(), "an idle event source must not poll");
        signal.notify.notify_one();
        idle.await.unwrap();

        let listener = Arc::clone(&signal);
        let retry = tokio::spawn(async move {
            wait_for_clipboard(Some(&listener), true, Duration::from_millis(50)).await;
        });
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(50)).await;
        retry.await.unwrap();

        signal.available.store(false, Ordering::Release);
        let listener = Arc::clone(&signal);
        let fallback = tokio::spawn(async move {
            wait_for_clipboard(Some(&listener), false, Duration::from_millis(50)).await;
        });
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(50)).await;
        fallback.await.unwrap();
    }

    struct TestPersistGuard {
        _serial: std::sync::MutexGuard<'static, ()>,
    }

    impl TestPersistGuard {
        fn set(mode: TestPersistMode) -> Self {
            let serial = TEST_PERSIST_SERIAL
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = Some(mode);
            Self { _serial: serial }
        }

        fn busy_completed(&self) -> tokio::sync::oneshot::Receiver<()> {
            let (signal, completed) = tokio::sync::oneshot::channel();
            TEST_CAPTURE_PHASES
                .lock()
                .unwrap_or_else(|e| e.into_inner())
                .busy_completed = Some(signal);
            completed
        }

        fn gate(
            &self,
            phase: TestWorkerPhase,
        ) -> (
            tokio::sync::oneshot::Receiver<()>,
            std::sync::mpsc::Sender<()>,
        ) {
            let (entered, observer) = tokio::sync::oneshot::channel();
            let (release, worker) = std::sync::mpsc::channel();
            let gate = Some(TestWorkerGate {
                entered,
                release: worker,
            });
            let mut phases = TEST_CAPTURE_PHASES
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            match phase {
                TestWorkerPhase::Drain => phases.drain = gate,
                TestWorkerPhase::Persist => phases.persist = gate,
            }
            (observer, release)
        }
    }

    impl Drop for TestPersistGuard {
        fn drop(&mut self) {
            *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
            let mut phases = TEST_CAPTURE_PHASES
                .lock()
                .unwrap_or_else(|e| e.into_inner());
            phases.busy_completed = None;
            phases.drain = None;
            phases.persist = None;
        }
    }

    #[test]
    fn storage_retry_logs_one_warning_per_episode_and_only_real_recovery() {
        let (_, log) = copypaste_runtime_log::test_support::capture(|| {
            let mut episode = StorageRetryLog::default();
            episode.observe(&CaptureOutcome::Retried);
            episode.observe(&CaptureOutcome::Retried);
            episode.observe(&CaptureOutcome::Stored);
            episode.observe(&CaptureOutcome::Stored);
            episode.observe(&CaptureOutcome::Retried);
            episode.observe(&CaptureOutcome::PolicyCancelled);
        });
        assert_eq!(
            log.matches("capture will retry transient storage failure")
                .count(),
            2
        );
        assert_eq!(
            log.matches("clipboard capture storage recovered").count(),
            1
        );
    }

    #[test]
    fn only_typed_transient_storage_errors_keep_a_capture_pending() {
        for code in [rusqlite::ffi::SQLITE_BUSY, rusqlite::ffi::SQLITE_LOCKED] {
            assert!(retryable_storage_error(&IngestError::Storage(
                copypaste_core::StoreError::Sqlite(rusqlite::Error::SqliteFailure(
                    rusqlite::ffi::Error::new(code),
                    None,
                )),
            )));
        }
        assert!(!retryable_storage_error(&IngestError::Storage(
            copypaste_core::StoreError::Sqlite(rusqlite::Error::SqliteFailure(
                rusqlite::ffi::Error::new(rusqlite::ffi::SQLITE_CONSTRAINT),
                None,
            )),
        )));
        for kind in [
            std::io::ErrorKind::Interrupted,
            std::io::ErrorKind::WouldBlock,
            std::io::ErrorKind::TimedOut,
        ] {
            assert!(retryable_storage_error(&IngestError::Storage(
                copypaste_core::StoreError::File(std::io::Error::from(kind)),
            )));
        }
        assert!(!retryable_storage_error(&IngestError::Storage(
            copypaste_core::StoreError::InvalidKey,
        )));
    }

    async fn shutdown_policy_cancels_pending_capture(
        name: &str,
        capture: crate::clipboard::Capture,
        patch: copypaste_ipc::ConfigPatch,
    ) {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            name,
            Box::new(QueuedCapture {
                values: VecDeque::from([capture, captured("B", None)]),
                polls: Arc::clone(&polls),
            }),
        );
        let mut events = state.subscribe_events();
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let busy_completed = guard.busy_completed();
        let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        busy_completed
            .await
            .expect("accepted capture completed its Busy attempt");
        state.settings().apply(&patch).expect("apply policy");
        state.request_shutdown();
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;

        task.await
            .expect("capture task did not panic")
            .expect("policy cancellation is a clean terminal outcome");
        assert_eq!(
            polls.load(Ordering::SeqCst),
            1,
            "the newer capture was polled"
        );
        assert_eq!(
            state.store().count().unwrap(),
            0,
            "cancelled capture was stored"
        );
        assert!(matches!(
            events.try_recv(),
            Err(tokio::sync::broadcast::error::TryRecvError::Empty)
        ));
        drop(guard);
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_retry_cancels_a_pending_capture_when_private_mode_turns_on() {
        shutdown_policy_cancels_pending_capture(
            "pending-private-mode",
            captured("A", None),
            copypaste_ipc::ConfigPatch {
                private_mode: Some(true),
                ..Default::default()
            },
        )
        .await;
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_retry_cancels_a_pending_capture_when_its_app_is_excluded() {
        let app = SourceApp {
            id: "com.example.capture".into(),
            name: "Capture App".into(),
        };
        shutdown_policy_cancels_pending_capture(
            "pending-excluded-app",
            captured("A", Some(app)),
            copypaste_ipc::ConfigPatch {
                excluded_app_bundle_ids: Some(vec!["com.example.capture".into()]),
                ..Default::default()
            },
        )
        .await;
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_retry_cancels_a_pending_capture_when_exclusions_lack_attribution() {
        shutdown_policy_cancels_pending_capture(
            "pending-unknown-app",
            captured("A", None),
            copypaste_ipc::ConfigPatch {
                excluded_app_bundle_ids: Some(vec!["com.example.capture".into()]),
                ..Default::default()
            },
        )
        .await;
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_retry_cancels_a_pending_capture_above_the_new_text_limit() {
        let content = "A".repeat(copypaste_ipc::MIN_TEXT_SIZE_BYTES as usize + 1);
        shutdown_policy_cancels_pending_capture(
            "pending-text-limit",
            captured(&content, None),
            copypaste_ipc::ConfigPatch {
                max_text_size_bytes: Some(copypaste_ipc::MIN_TEXT_SIZE_BYTES),
                ..Default::default()
            },
        )
        .await;
    }

    fn captured(content: &str, app: Option<SourceApp>) -> crate::clipboard::Capture {
        crate::clipboard::Capture {
            extras: Vec::new(),
            privacy: Default::default(),
            content: content.to_string(),
            binary_content: None,
            file_path: None,
            file_metadata: None,
            more_files: Vec::new(),
            content_type: copypaste_ipc::content_type::TEXT.to_string(),
            app_bundle_id: app.as_ref().map(|app| app.id.clone()),
            app_name: app.map(|app| app.name),
            source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
        }
    }

    struct QueuedCapture {
        values: VecDeque<crate::clipboard::Capture>,
        polls: Arc<AtomicUsize>,
    }
    impl crate::clipboard::ClipboardSource for QueuedCapture {
        fn poll(&mut self) -> Option<crate::clipboard::Capture> {
            self.polls.fetch_add(1, Ordering::SeqCst);
            self.values.pop_front()
        }
        fn poll_with_policy(
            &mut self,
            _: crate::clipboard::CapturePolicy<'_>,
        ) -> Option<crate::clipboard::Capture> {
            self.poll()
        }
        fn set_contents(
            &mut self,
            _: &str,
            _: crate::clipboard::WriteOptions,
        ) -> anyhow::Result<()> {
            Ok(())
        }
        fn backend_name(&self) -> &'static str {
            "fake-queued"
        }
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_retries_busy_capture_past_the_soft_budget_without_polling_newer_value() {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "busy-drain",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("A", None), captured("B", None)]),
                polls: Arc::clone(&polls),
            }),
        );
        let endpoint = crate::testutil::test_socket_path(&_dir, "daemon.sock");
        let listener = crate::server::bind(&endpoint).expect("bind");
        let server = tokio::spawn(crate::server::run(
            listener,
            Arc::clone(&state),
            state.shutdown_rx(),
        ));
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let busy_completed = guard.busy_completed();
        let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        busy_completed
            .await
            .expect("accepted capture completed its Busy attempt");
        state.request_shutdown();
        tokio::time::advance(crate::shutdown::TEARDOWN_BUDGET + Duration::from_secs(1)).await;
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        assert_eq!(state.store().count().unwrap(), 0);
        assert!(!task.is_finished());
        assert!(
            crate::server::bind(&endpoint).is_err(),
            "the daemon released its endpoint before the busy capture settled"
        );
        let stream = transport::connect(&endpoint)
            .await
            .expect("draining endpoint");
        let (reader, mut writer) = stream.into_split();
        let request = Request {
            id: 91,
            protocol_version: PROTOCOL_VERSION,
            method: Method::Add {
                content: "must not enter during drain".into(),
            },
        };
        writer
            .write_all(serde_json::to_string(&request).unwrap().as_bytes())
            .await
            .expect("request");
        writer.write_all(b"\n").await.expect("frame end");
        writer.flush().await.expect("flush");
        let mut lines = FramedRead::new(reader, LinesCodec::new());
        let response: Response = serde_json::from_str(
            &lines
                .next()
                .await
                .expect("response frame")
                .expect("valid response frame"),
        )
        .expect("typed response");
        assert_eq!(response.id, 91);
        assert_eq!(response.error_code, Some(ErrorCode::NotReady));
        *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        task.await.unwrap().unwrap();
        state.wait_for_admitted_requests().await;
        state.release_drain_listener();
        server.await.expect("listener task must not panic");
        drop(guard);
        assert_eq!(crate::testutil::contents(&state), ["A"]);
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_reports_a_permanent_failure_for_an_accepted_capture() {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "permanent-drain-failure",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("A", None)]),
                polls: Arc::clone(&polls),
            }),
        );
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let busy_completed = guard.busy_completed();
        let (drain_entered, release_drain) = guard.gate(TestWorkerPhase::Drain);
        let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        busy_completed
            .await
            .expect("accepted capture completed its Busy attempt");
        state.request_shutdown();
        drain_entered
            .await
            .expect("actual shutdown drain worker entered");
        *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) =
            Some(TestPersistMode::Failed);
        release_drain
            .send(())
            .expect("release shutdown drain fault");

        let error = task
            .await
            .expect("capture task did not panic")
            .expect_err("shutdown must fail when its accepted capture cannot persist");
        assert!(error.to_string().contains("could not be persisted"));
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        assert_eq!(state.store().count().unwrap(), 0);
        drop(guard);
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_reports_a_blocking_panic_for_an_accepted_capture() {
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "panic-drain-failure",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("A", None)]),
                polls: Arc::new(AtomicUsize::new(0)),
            }),
        );
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let busy_completed = guard.busy_completed();
        let (drain_entered, release_drain) = guard.gate(TestWorkerPhase::Drain);
        let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        busy_completed
            .await
            .expect("accepted capture completed its Busy attempt");
        state.request_shutdown();
        drain_entered
            .await
            .expect("actual shutdown drain worker entered");
        *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = Some(TestPersistMode::Panic);
        release_drain
            .send(())
            .expect("release shutdown drain fault");

        let error = task
            .await
            .expect("capture task did not panic")
            .expect_err("shutdown must fail when its blocking drain panics");
        assert!(error.to_string().contains("panicked during shutdown"));
        drop(guard);
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_retains_an_already_running_ticks_accepted_panic() {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "accepted-tick-panic",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("A", None), captured("B", None)]),
                polls: polls.clone(),
            }),
        );
        let mut events = state.subscribe_events();
        let guard = TestPersistGuard::set(TestPersistMode::Panic);
        let (persist_entered, release_tick) = guard.gate(TestWorkerPhase::Persist);
        let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        persist_entered
            .await
            .expect("ordinary tick accepted Pending before shutdown");
        assert!(state.capture_running());
        state.request_shutdown();
        release_tick
            .send(())
            .expect("release the already-running ordinary tick");

        let error = task
            .await
            .expect("capture loop must not panic")
            .expect_err("accepted ordinary tick panic must make shutdown fail");
        assert!(error.to_string().contains("panicked before shutdown"));
        assert!(error
            .downcast_ref::<tokio::task::JoinError>()
            .unwrap()
            .is_panic());
        assert!(!state.capture_running());
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        assert_eq!(state.store().count().unwrap(), 0);
        assert!(events.try_recv().is_err());
        assert!(state.settings().with_capture_authority(|_, _| ()).is_none());
        drop(guard);
    }

    #[test]
    fn accepted_pending_authority_refusal_is_a_terminal_failure_without_replay() {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "pending-authority-refusal",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("A", None), captured("B", None)]),
                polls: polls.clone(),
            }),
        );
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let mut events = state.subscribe_events();
        let mut pending = None;
        assert!(matches!(
            tick(&state, &mut pending),
            CaptureOutcome::Retried
        ));
        let worker = state.clone();
        assert!(std::thread::spawn(move || worker
            .settings()
            .with_capture_authority(|_, _| panic!("test-only authority poison")))
        .join()
        .is_err());
        assert!(matches!(
            tick(&state, &mut pending),
            CaptureOutcome::AuthorityUnavailable
        ));
        assert!(pending.is_none());
        assert!(matches!(
            tick(&state, &mut pending),
            CaptureOutcome::NoCapture
        ));
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        assert_eq!(state.store().count().unwrap(), 0);
        assert!(events.try_recv().is_err());
        drop(guard);
    }

    #[tokio::test(start_paused = true)]
    async fn shutdown_reports_unavailable_authority_for_an_accepted_capture() {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "pending-authority-shutdown",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("A", None), captured("B", None)]),
                polls: polls.clone(),
            }),
        );
        let mut events = state.subscribe_events();
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let busy_completed = guard.busy_completed();
        let (drain_entered, release_drain) = guard.gate(TestWorkerPhase::Drain);
        let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
        tokio::task::yield_now().await;
        tokio::time::advance(Duration::from_millis(
            state.settings().get().poll_interval_ms,
        ))
        .await;
        busy_completed
            .await
            .expect("accepted capture completed its Busy attempt");
        state.request_shutdown();
        drain_entered
            .await
            .expect("actual shutdown drain worker entered");
        let worker = state.clone();
        assert!(std::thread::spawn(move || worker
            .settings()
            .with_capture_authority(|_, _| panic!("test-only authority poison")))
        .join()
        .is_err());
        release_drain
            .send(())
            .expect("release unavailable-authority drain");
        let error = task
            .await
            .expect("capture loop must not panic")
            .expect_err("accepted capture authority refusal must make shutdown fail");
        assert!(error
            .to_string()
            .contains("lost its settings authority during shutdown"));
        assert!(!state.capture_running());
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        assert_eq!(state.store().count().unwrap(), 0);
        assert!(events.try_recv().is_err());
        drop(guard);
    }

    #[test]
    fn a_pre_acceptance_tick_panic_keeps_the_loop_alive_and_authority_closed() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        tokio::runtime::Builder::new_current_thread()
            .enable_all()
            .start_paused(true)
            .build()
            .unwrap()
            .block_on(async {
                struct PanickingSource {
                    entered: Option<tokio::sync::oneshot::Sender<()>>,
                    release: std::sync::mpsc::Receiver<()>,
                    polls: Arc<AtomicUsize>,
                }
                impl crate::clipboard::ClipboardSource for PanickingSource {
                    fn poll(&mut self) -> Option<crate::clipboard::Capture> {
                        self.polls.fetch_add(1, Ordering::SeqCst);
                        self.entered.take().unwrap().send(()).unwrap();
                        self.release.recv().unwrap();
                        panic!("test-only source panic before acceptance");
                    }
                    fn poll_with_policy(
                        &mut self,
                        _: crate::clipboard::CapturePolicy<'_>,
                    ) -> Option<crate::clipboard::Capture> {
                        self.poll()
                    }
                    fn set_contents(
                        &mut self,
                        _: &str,
                        _: crate::clipboard::WriteOptions,
                    ) -> anyhow::Result<()> {
                        Ok(())
                    }
                    fn backend_name(&self) -> &'static str {
                        "fake-pre-acceptance-panic"
                    }
                }
                let polls = Arc::new(AtomicUsize::new(0));
                let (entered, observer) = tokio::sync::oneshot::channel();
                let (release, worker) = std::sync::mpsc::channel();
                let (state, _dir) = crate::testutil::test_state_with_clipboard(
                    "pre-acceptance-panic",
                    Box::new(PanickingSource {
                        entered: Some(entered),
                        release: worker,
                        polls: polls.clone(),
                    }),
                );
                let task = tokio::spawn(run(Arc::clone(&state), state.shutdown_rx()));
                tokio::task::yield_now().await;
                tokio::time::advance(Duration::from_millis(
                    state.settings().get().poll_interval_ms,
                ))
                .await;
                observer
                    .await
                    .expect("ordinary tick entered source before acceptance");
                state.request_shutdown();
                release.send(()).expect("release pre-acceptance panic");
                task.await
                    .expect("capture loop must not panic")
                    .expect("pre-acceptance failure remains a logged tick failure");
                assert!(!state.capture_running());
                assert!(matches!(tick(&state, &mut None), CaptureOutcome::NoCapture));
                assert_eq!(polls.load(Ordering::SeqCst), 1);
                assert_eq!(state.store().count().unwrap(), 0);
            });
    }

    #[test]
    fn image_capture_values_are_stored_as_binary_without_search_text() {
        let (state, _dir) = test_state("image-capture");
        let bytes = vec![0x89, b'P', b'N', b'G', 7];
        let stored = ingest_capture(
            &state,
            &state.settings().get(),
            crate::clipboard::Capture {
                extras: Vec::new(),
                privacy: Default::default(),
                content: String::new(),
                binary_content: Some(bytes.clone()),
                file_path: None,
                file_metadata: None,
                more_files: Vec::new(),
                content_type: copypaste_ipc::content_type::IMAGE_PNG.to_string(),
                app_bundle_id: None,
                app_name: None,
                source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
            },
            copypaste_core::now_ms(),
        )
        .unwrap()
        .into_item();
        assert_eq!(stored.content_type, copypaste_ipc::content_type::IMAGE_PNG);
        assert_eq!(state.store().search("PNG", 10).unwrap(), Vec::new());
        let opened = copypaste_core::open_binary(
            &stored.content_ciphertext,
            &state.keyring().item_key(),
            &stored.id,
        )
        .unwrap();
        assert_eq!(opened.as_slice(), bytes.as_slice());
    }

    #[test]
    fn file_capture_registers_the_original_path_without_storing_a_body() {
        let (state, dir) = test_state("file-capture");
        let path = dir.path().join("fixture.bin");
        let bytes = b"synthetic file fixture".to_vec();
        std::fs::write(&path, &bytes).unwrap();
        let metadata = copypaste_core::FileMetadata::with_source_reference(
            "fixture.bin",
            "application/octet-stream",
            path.to_string_lossy(),
        )
        .unwrap();

        let capture = crate::clipboard::Capture {
            extras: Vec::new(),
            privacy: Default::default(),
            content: String::new(),
            binary_content: None,
            file_path: Some(path),
            file_metadata: Some(metadata.clone()),
            more_files: Vec::new(),
            content_type: copypaste_ipc::content_type::FILE.to_string(),
            app_bundle_id: None,
            app_name: None,
            source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
        };
        let stored = ingest_capture(
            &state,
            &state.settings().get(),
            &capture,
            copypaste_core::now_ms(),
        )
        .unwrap()
        .into_item();

        assert_eq!(stored.content_type, copypaste_ipc::content_type::FILE);
        assert_eq!(
            stored
                .payload_metadata
                .as_deref()
                .and_then(|value| copypaste_core::PayloadMetadata::from_json(
                    value,
                    copypaste_ipc::content_type::FILE,
                ))
                .and_then(|metadata| metadata.file),
            Some({
                let mut metadata = metadata;
                metadata.transfer =
                    copypaste_core::file_transfer::row_offer(&stored, &state.keyring().item_key())
                        .unwrap();
                metadata
            })
        );
        assert!(state.store().search("fixture", 10).unwrap().is_empty());
        assert!(!state.store().has_file_transfer(&stored.id).unwrap());
        let reference = state.store().file_reference(&stored.id).unwrap().unwrap();
        assert_eq!(reference.0, capture.file_path.unwrap().to_str().unwrap());
        assert_eq!(reference.1, bytes.len() as u64);
    }

    #[test]
    fn file_capture_rejects_a_file_above_its_configured_limit() {
        let (state, dir) = test_state("oversized-file-capture");
        let settings = copypaste_ipc::ConfigData {
            max_file_size_bytes: copypaste_ipc::MIN_FILE_SIZE_BYTES,
            ..Default::default()
        };
        let path = dir.path().join("oversized.bin");
        std::fs::write(
            &path,
            vec![0; copypaste_ipc::MIN_FILE_SIZE_BYTES as usize + 1],
        )
        .unwrap();
        let metadata =
            copypaste_core::FileMetadata::new("oversized.bin", "application/octet-stream").unwrap();

        let capture = crate::clipboard::Capture {
            extras: Vec::new(),
            privacy: Default::default(),
            content: String::new(),
            binary_content: None,
            file_path: Some(path),
            file_metadata: Some(metadata),
            more_files: Vec::new(),
            content_type: copypaste_ipc::content_type::FILE.to_string(),
            app_bundle_id: None,
            app_name: None,
            source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
        };
        assert!(matches!(
            ingest_capture(&state, &settings, &capture, copypaste_core::now_ms()),
            Err(IngestError::TooLarge)
        ));
        assert_eq!(state.store().count().unwrap(), 0);
    }

    #[test]
    fn rich_text_and_html_captures_use_the_text_ingest_path() {
        let (state, _dir) = test_state("rich-text-capture");
        for (content, content_type) in [
            ("{\\rtf1 synthetic}", copypaste_ipc::content_type::RICH_TEXT),
            ("<p>synthetic</p>", copypaste_ipc::content_type::HTML),
        ] {
            let stored = ingest_capture(
                &state,
                &state.settings().get(),
                crate::clipboard::Capture {
                    extras: Vec::new(),
                    privacy: Default::default(),
                    content: content.to_string(),
                    binary_content: None,
                    file_path: None,
                    file_metadata: None,
                    more_files: Vec::new(),
                    content_type: content_type.to_string(),
                    app_bundle_id: None,
                    app_name: None,
                    source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
                },
                copypaste_core::now_ms(),
            )
            .unwrap()
            .into_item();
            assert_eq!(stored.content_type, content_type);
        }
        assert_eq!(state.store().search("synthetic", 10).unwrap().len(), 2);
    }

    #[test]
    fn capture_keeps_its_admission_snapshot_when_retention_reads_live_settings() {
        let (state, _dir) = test_state("capture-ingress-snapshot");
        let snapshot = state.settings().get().clone();
        state
            .settings()
            .apply(&copypaste_ipc::ConfigPatch {
                max_text_size_bytes: Some(copypaste_ipc::MIN_TEXT_SIZE_BYTES),
                ..Default::default()
            })
            .unwrap();
        let content = "x".repeat(copypaste_ipc::MIN_TEXT_SIZE_BYTES as usize + 1);

        assert!(ingest_capture(
            &state,
            &snapshot,
            captured(&content, None),
            copypaste_core::now_ms(),
        )
        .is_ok());
    }

    struct OnceCapture {
        inner: Option<crate::clipboard::Capture>,
    }

    impl crate::clipboard::ClipboardSource for OnceCapture {
        fn poll(&mut self) -> Option<crate::clipboard::Capture> {
            self.inner.take()
        }

        fn poll_with_policy(
            &mut self,
            _policy: crate::clipboard::CapturePolicy<'_>,
        ) -> Option<crate::clipboard::Capture> {
            self.poll()
        }

        fn set_contents(
            &mut self,
            _text: &str,
            _: crate::clipboard::WriteOptions,
        ) -> anyhow::Result<()> {
            Ok(())
        }

        fn backend_name(&self) -> &'static str {
            "fake-memory"
        }
    }

    #[test]
    fn a_recopy_wakes_the_ui_and_sync_like_a_fresh_capture() {
        // `persist_pending` has test-only fault injection shared by the async
        // shutdown tests above. Keep this normal-path assertion out of that
        // injected scope, or parallel test execution can turn its recopy into
        // a synthetic retry.
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let content = "the same clipping again";
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "recopy-wake",
            Box::new(OnceCapture {
                inner: Some(captured(content, None)),
            }),
        );
        // Seed a strictly older stamp; consecutive writes may share one millisecond.
        let first = ingest_at(
            &state,
            content,
            copypaste_ipc::content_type::TEXT,
            copypaste_core::now_ms().saturating_sub(1),
        )
        .unwrap()
        .into_item();
        assert_eq!(state.store().count().unwrap(), 1);

        let mut events = state.subscribe_events();
        let mut pending = None;
        assert_eq!(
            crate::notify::count_requests(|| {
                assert!(matches!(tick(&state, &mut pending), CaptureOutcome::Stored));
            }),
            1
        );

        let after = state.store().get(&first.id).unwrap().unwrap();
        assert!(
            after.created_at > first.created_at,
            "the recopy never reached ingest"
        );
        assert_eq!(state.store().count().unwrap(), 1);

        let event = events
            .try_recv()
            .expect("a recopy must publish a capture event");
        assert!(
            event.captured,
            "UI watchers and notify_on_copy stay asleep on recopy"
        );
        assert_eq!(event.item_count, 1);
    }
    struct CountedCapture(Option<crate::clipboard::Capture>, i64);
    impl crate::clipboard::ClipboardSource for CountedCapture {
        fn poll(&mut self) -> Option<crate::clipboard::Capture> {
            self.0.take()
        }
        fn poll_with_policy(
            &mut self,
            _: crate::clipboard::CapturePolicy<'_>,
        ) -> Option<crate::clipboard::Capture> {
            self.poll()
        }
        fn generation(&mut self) -> Option<i64> {
            Some(self.1)
        }
        fn set_contents(
            &mut self,
            _: &str,
            _: crate::clipboard::WriteOptions,
        ) -> anyhow::Result<()> {
            Ok(())
        }
        fn backend_name(&self) -> &'static str {
            "fake-counted"
        }
    }

    #[test]
    fn a_start_restamps_held_content_only_when_the_clipboard_changed_while_stopped() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let content = "held across a restart";
        for (generation_at_start, recopied) in [(7, false), (8, true)] {
            let (state, _dir) = crate::testutil::test_state_with_clipboard(
                "restart-held",
                Box::new(CountedCapture(
                    Some(captured(content, None)),
                    generation_at_start,
                )),
            );
            let first = ingest_at(
                &state,
                content,
                copypaste_ipc::content_type::TEXT,
                copypaste_core::now_ms().saturating_sub(1),
            )
            .unwrap()
            .into_item();
            state.host().note_held(Held::of_stored(Some(7), &first));
            persist_held(&state);
            state.host().note_held(None);

            tick_with(&state, &mut None, true);

            let after = state.store().get(&first.id).unwrap().unwrap();
            assert_eq!(after.created_at > first.created_at, recopied);
            assert_eq!(
                state.host().held().and_then(|held| held.generation),
                Some(generation_at_start)
            );
        }
    }

    #[test]
    fn a_large_value_seen_again_stays_one_clip_and_leaves_no_file() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let dir = tempfile::tempdir().unwrap();
        let settings = copypaste_ipc::ConfigData::default();
        let spill = crate::clipboard::spill::Spill::new(dir.path());
        let large = |bytes: &[u8]| {
            spill
                .store(copypaste_ipc::content_type::IMAGE_PNG, bytes, &settings)
                .unwrap()
        };
        // The copy, its source closing, a restart and another image.
        let values = [&b"image A"[..], b"image A", b"image A", b"image B"].map(large);
        let (state, dir) = crate::testutil::reopen_with(
            dir,
            "large-again",
            Box::new(QueuedCapture {
                values: values.into(),
                polls: Arc::default(),
            }),
        );
        let newest = || state.store().newest_live_key().unwrap().unwrap();

        tick(&state, &mut None);
        let copied = newest();
        tick(&state, &mut None);
        let closed = newest();
        assert_eq!(closed.0, copied.0);
        assert!(closed.1 > copied.1, "a recopy moves the clip up");

        persist_held(&state);
        state.host().note_held(None);
        tick_with(&state, &mut None, true);
        assert_eq!(newest(), closed, "a start is not a copy");
        tick(&state, &mut None);
        assert_eq!(state.store().count().unwrap(), 2);

        let kept = std::fs::read_dir(dir.path().join("clipboard-files")).unwrap();
        assert_eq!(kept.count(), 0, "every value is in encrypted history");
    }

    #[test]
    fn pending_busy_retains_payload_evidence_and_timestamp_without_repolling() {
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "frozen-pending",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("frozen", None), captured("newer", None)]),
                polls: polls.clone(),
            }),
        );
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let mut slot = None;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
        let frozen = slot.as_ref().unwrap().capture.clone();
        let created_at = slot.as_ref().unwrap().created_at;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
        assert_eq!(slot.as_ref().unwrap().capture, frozen);
        assert_eq!(slot.as_ref().unwrap().created_at, created_at);
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Stored));
        assert_eq!(crate::testutil::contents(&state), ["frozen"]);
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        drop(guard);
    }

    fn deferred_file(path: &std::path::Path) -> crate::clipboard::Capture {
        crate::clipboard::Capture {
            extras: Vec::new(),
            privacy: Default::default(),
            content: String::new(),
            binary_content: None,
            file_path: Some(path.to_owned()),
            file_metadata: Some(
                copypaste_core::FileMetadata::with_source_reference(
                    path.file_name().unwrap().to_str().unwrap(),
                    "application/octet-stream",
                    path.to_str().unwrap(),
                )
                .unwrap(),
            ),
            more_files: Vec::new(),
            content_type: copypaste_ipc::content_type::FILE.into(),
            // Invalid package syntax keeps this fake's icon resolution off native APIs.
            app_bundle_id: Some("SyntheticOwner".into()),
            app_name: Some("Synthetic owner".into()),
            source_policy: crate::clipboard::SourcePolicyEvidence::Legacy,
        }
    }

    #[test]
    fn a_start_leaves_a_copied_file_where_it_is_in_history() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("report.txt");
        std::fs::write(&path, b"report").unwrap();
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "restart-held-file",
            Box::new(QueuedCapture {
                values: VecDeque::from([deferred_file(&path), deferred_file(&path)]),
                polls: Arc::default(),
            }),
        );
        tick(&state, &mut None);
        let copied = state.store().newest_live_key().unwrap().unwrap();
        persist_held(&state);
        state.host().note_held(None);

        tick_with(&state, &mut None, true);

        assert_eq!(state.store().newest_live_key().unwrap(), Some(copied));
    }

    #[test]
    fn files_copied_together_are_stored_as_one_clip_in_clipboard_order() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let dir = tempfile::tempdir().unwrap();
        let paths: Vec<_> = ["c.txt", "a.txt", "b.txt"]
            .iter()
            .enumerate()
            .map(|(index, name)| {
                let path = dir.path().join(name);
                std::fs::write(&path, vec![b'x'; index + 1]).unwrap();
                path
            })
            .collect();
        let mut capture = deferred_file(&paths[0]);
        capture.more_files = paths[1..]
            .iter()
            .map(|path| deferred_file(path).file_metadata.unwrap())
            .collect();
        let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
            "fake-file-set",
            Box::new(QueuedCapture {
                values: VecDeque::from([capture]),
                polls: Arc::new(AtomicUsize::new(0)),
            }),
        );
        let mut events = state.subscribe_events();
        let mut slot = None;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Stored));
        assert_eq!(state.store().count().unwrap(), 1);
        let id = events.try_recv().unwrap().captured_item_id.unwrap();
        let references = state.store().file_references(&id).unwrap();
        let stored: Vec<_> = references
            .iter()
            .map(|(reference, size, _)| (reference.as_str(), *size))
            .collect();
        let expected: Vec<_> = paths
            .iter()
            .enumerate()
            .map(|(index, path)| (path.to_str().unwrap(), index as u64 + 1))
            .collect();
        assert_eq!(stored, expected);
    }

    #[test]
    fn file_pending_keeps_only_reference_metadata_across_busy_mutation_and_deletion() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("private-file-token");
        let original = b"private payload token".to_vec();
        std::fs::write(&path, &original).unwrap();
        let polls = Arc::new(AtomicUsize::new(0));
        let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
            "fake-frozen-file",
            Box::new(QueuedCapture {
                values: VecDeque::from([deferred_file(&path)]),
                polls: polls.clone(),
            }),
        );
        let mut events = state.subscribe_events();
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        crate::clipboard::file_capture::reset_test_open_count();
        let mut slot = None;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
        let frozen = slot.as_ref().unwrap().capture.clone();
        let time = slot.as_ref().unwrap().created_at;
        assert!(
            frozen.binary_content.is_none(),
            "Pending files must not retain a file-sized plaintext vector"
        );
        assert!(slot.as_ref().unwrap().file_reference.is_some());
        assert_eq!(
            state.store().count().unwrap(),
            0,
            "An unpublished reference must not appear in History"
        );
        assert!(events.try_recv().is_err());
        std::fs::write(&path, b"replacement token").unwrap();
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
        assert_eq!(slot.as_ref().unwrap().capture, frozen);
        assert_eq!(slot.as_ref().unwrap().created_at, time);
        std::fs::remove_file(&path).unwrap();
        *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Stored));
        assert_eq!(polls.load(Ordering::SeqCst), 1);
        assert_eq!(crate::clipboard::file_capture::test_open_count(), 1);
        assert!(slot.is_none());
        let event = events.try_recv().unwrap();
        assert!(event.captured);
        let stored = state
            .store()
            .get(event.captured_item_id.as_deref().unwrap())
            .unwrap()
            .unwrap();
        assert_eq!(stored.created_at, time);
        assert_eq!(stored.app_bundle_id.as_deref(), Some("SyntheticOwner"));
        assert!(!state.store().has_file_transfer(&stored.id).unwrap());
        let reference = state.store().file_reference(&stored.id).unwrap().unwrap();
        assert_eq!(reference.0, path.to_str().unwrap());
        assert_eq!(reference.1, original.len() as u64);
        assert!(matches!(
            copypaste_core::file_reference::source(state.store(), &stored.id, 0),
            Err(copypaste_core::file_transfer::FileTransferError::SourceMissing)
        ));
        assert_eq!(
            stored
                .payload_metadata
                .as_deref()
                .and_then(|m| copypaste_core::PayloadMetadata::from_json(
                    m,
                    copypaste_ipc::content_type::FILE
                ))
                .and_then(|m| m.file),
            frozen.file_metadata.map(|mut metadata| {
                metadata.transfer =
                    copypaste_core::file_transfer::row_offer(&stored, &state.keyring().item_key())
                        .unwrap();
                metadata
            })
        );
        drop(guard);
    }
    #[test]
    fn file_capture_keeps_normal_outcomes_out_of_default_logs() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("secret-locator-token");
        std::fs::write(&path, b"secret-payload-token").unwrap();
        let mut value = deferred_file(&path);
        value.app_bundle_id = Some("secret-app-token".into());
        value.app_name = Some("secret-app-name-token".into());
        let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
            "fake-safe-file-log",
            Box::new(OnceCapture { inner: Some(value) }),
        );
        let (_, captured) = copypaste_runtime_log::test_support::capture(|| {
            assert!(matches!(tick(&state, &mut None), CaptureOutcome::Stored));
            tracing::info!(
                private_field = "secret-structured-token",
                "formatter field-drop control"
            );
            tracing::debug!("secret-debug-token");
        });
        assert!(!captured.contains("secret-structured-token"));
        assert!(!captured.contains("secret-debug-token"));
        assert_eq!(
            captured.matches("file capture reference accepted").count(),
            0
        );
        assert_eq!(captured.matches("file capture stored").count(), 0);
        for token in [
            "secret-locator-token",
            "secret-payload-token",
            "secret-app-token",
            "secret-app-name-token",
            path.to_str().unwrap(),
        ] {
            assert!(!captured.contains(token));
        }
        let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
            "fake-safe-file-reject-log",
            Box::new(OnceCapture {
                inner: Some(deferred_file(&dir.path().join("secret-missing-token"))),
            }),
        );
        let (_, rejected) = copypaste_runtime_log::test_support::capture(|| {
            assert!(matches!(
                tick(&state, &mut None),
                CaptureOutcome::InputRejected
            ));
            assert!(matches!(tick(&state, &mut None), CaptureOutcome::NoCapture));
        });
        assert_eq!(rejected.matches("file capture input rejected").count(), 1);
        assert!(rejected.contains("file capture input rejected: source not found"));
        assert!(!rejected.contains("secret-missing-token"));
    }

    #[test]
    fn every_reader_rejection_survives_actual_default_runtime_formatter() {
        use crate::clipboard::file_capture::FileReadError::*;
        let reasons = [
            OpenPermissionDenied,
            OpenNotFound,
            OpenFailed,
            StatFailed,
            NonRegular,
            TooLarge,
            UnsupportedEmptyFile,
            AllocationFailed,
            ReadPermissionDenied,
            ReadFailed,
            SourceChanged,
        ];
        let (_, log) = copypaste_runtime_log::test_support::capture(|| {
            for reason in reasons {
                reject_file_input(reason);
            }
            tracing::warn!(
                error = "secret-localized-os-error",
                filename = "secret-filename",
                url = "file:///secret-url",
                bytes = "secret-payload",
                "formatter boundary control"
            );
        });
        assert_eq!(
            log.matches("file capture input rejected:").count(),
            reasons.len()
        );
        let mut distinct = std::collections::HashSet::new();
        for reason in reasons {
            let message = reason.message();
            assert!(distinct.insert(message));
            assert_eq!(
                log.lines().filter(|line| line.ends_with(message)).count(),
                1
            );
        }
        for token in [
            "secret-localized-os-error",
            "secret-filename",
            "secret-url",
            "secret-payload",
        ] {
            assert!(!log.contains(token));
        }
        assert!(log.contains("formatter boundary control"));
    }
    #[test]
    fn default_runtime_log_is_quiet_for_file_retries_and_duplicate_commits() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("secret-retry-file");
        std::fs::write(&path, b"secret-retry-bytes").unwrap();
        let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
            "fake-file-log-retry",
            Box::new(QueuedCapture {
                values: VecDeque::from([deferred_file(&path), deferred_file(&path)]),
                polls: Arc::new(AtomicUsize::new(0)),
            }),
        );
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let mut slot = None;
        let (_, log) = copypaste_runtime_log::test_support::capture(|| {
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
            *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Stored));
        });
        assert_eq!(log.matches("file capture reference accepted").count(), 0);
        assert_eq!(log.matches("file capture stored").count(), 0);
        assert!(!log.contains("file capture deduplicated"));
        let (_, duplicate) = copypaste_runtime_log::test_support::capture(|| {
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Stored));
        });
        assert_eq!(
            duplicate.matches("file capture reference accepted").count(),
            0
        );
        assert_eq!(duplicate.matches("file capture deduplicated").count(), 0);
        assert!(!duplicate.contains("file capture stored"));
        for output in [&log, &duplicate] {
            assert!(!output.contains("secret-retry-file"));
            assert!(!output.contains("secret-retry-bytes"));
        }
        drop(guard);
    }

    #[test]
    fn admitted_file_read_commit_and_announcement_finish_before_settings_response() {
        struct BarrierFile {
            entered: std::sync::mpsc::Sender<()>,
            release: std::sync::mpsc::Receiver<()>,
            path: std::path::PathBuf,
        }
        impl crate::clipboard::ClipboardSource for BarrierFile {
            fn poll(&mut self) -> Option<crate::clipboard::Capture> {
                self.entered.send(()).unwrap();
                self.release.recv().unwrap();
                Some(deferred_file(&self.path))
            }
            fn poll_with_policy(
                &mut self,
                _: crate::clipboard::CapturePolicy<'_>,
            ) -> Option<crate::clipboard::Capture> {
                self.poll()
            }
            fn set_contents(
                &mut self,
                _: &str,
                _: crate::clipboard::WriteOptions,
            ) -> anyhow::Result<()> {
                Ok(())
            }
            fn backend_name(&self) -> &'static str {
                "fake-file-barrier"
            }
        }
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        for narrow in [false, true] {
            let dir = tempfile::tempdir().unwrap();
            let path = dir.path().join("file");
            std::fs::write(&path, b"file bytes").unwrap();
            let (entered_tx, entered_rx) = std::sync::mpsc::channel();
            let (release_tx, release_rx) = std::sync::mpsc::channel();
            let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
                "fake-file-settings-order",
                Box::new(BarrierFile {
                    entered: entered_tx,
                    release: release_rx,
                    path,
                }),
            );
            let mut events = state.subscribe_events();
            let worker = state.clone();
            let capture = std::thread::spawn(move || {
                crate::clipboard::file_capture::reset_test_open_count();
                let result = tick(&worker, &mut None);
                (result, crate::clipboard::file_capture::test_open_count())
            });
            entered_rx.recv().unwrap();
            let (started_tx, started_rx) = std::sync::mpsc::channel();
            let (response_tx, response_rx) = std::sync::mpsc::channel();
            let worker = state.clone();
            let setter = std::thread::spawn(move || {
                started_tx.send(()).unwrap();
                let method = if narrow {
                    Method::SetPrivateMode { enabled: true }
                } else {
                    Method::SetConfig {
                        patch: copypaste_ipc::ConfigPatch {
                            private_mode: Some(true),
                            ..Default::default()
                        },
                    }
                };
                response_tx
                    .send(crate::server::dispatch::dispatch_store(&worker, 1, method))
                    .unwrap();
            });
            started_rx.recv().unwrap();
            assert!(response_rx.try_recv().is_err());
            assert!(state.settings().transition_is_in_progress());
            release_tx.send(()).unwrap();
            let (outcome, opens) = capture.join().unwrap();
            assert!(matches!(outcome, CaptureOutcome::Stored));
            assert_eq!(opens, 1);
            assert!(events.try_recv().unwrap().captured);
            assert!(response_rx.recv().unwrap().ok);
            setter.join().unwrap();
            assert_eq!(state.store().count().unwrap(), 1);
        }
    }

    #[test]
    fn nothing_waits_while_another_program_is_asked_for_its_copy() {
        use crate::clipboard::{Capture, CapturePolicy, ClipboardSource, PendingRead};
        use copypaste_runtime::RuntimeHost as _;
        /// Its reads end only when they are replaced or passed over.
        struct SilentOwner {
            started: std::sync::mpsc::Sender<()>,
            read: Option<std::sync::mpsc::Sender<()>>,
        }
        impl ClipboardSource for SilentOwner {
            fn poll(&mut self) -> Option<Capture> {
                unreachable!("the capture loop starts its polls")
            }
            fn poll_with_policy(&mut self, policy: CapturePolicy<'_>) -> Option<Capture> {
                assert!(policy.settings.private_mode);
                self.read = None;
                None
            }
            fn start_poll(&mut self, _: CapturePolicy<'_>) -> Result<Option<Capture>, PendingRead> {
                let (read, ended) = std::sync::mpsc::channel();
                self.read = Some(read);
                self.started.send(()).unwrap();
                let read: PendingRead = Box::new(move || {
                    let _ = ended.recv_timeout(Duration::from_secs(5));
                    None
                });
                Err(read)
            }
            fn set_contents(
                &mut self,
                _: &str,
                _: crate::clipboard::WriteOptions,
            ) -> anyhow::Result<()> {
                self.read = None;
                Ok(())
            }
            fn backend_name(&self) -> &'static str {
                "silent-owner"
            }
        }
        let write = |state: &AppState, received| {
            let text = copypaste_core::ClipboardPayload::Text("ours".to_owned().into());
            let kind = copypaste_ipc::content_type::TEXT;
            if received {
                state.host().write_received("id", &text, kind, false)
            } else {
                let options = crate::clipboard::WriteOptions::copy(false);
                state.host().write("id", &text, kind, options)
            }
        };
        let request = |state: &AppState, method| {
            assert!(crate::server::dispatch::dispatch_store(state, 1, method).ok);
        };
        let set = |patch| Method::SetConfig { patch };
        type Action<'a> = Box<dyn Fn(&AppState) + 'a>;
        let goes_on: Action<'_> = Box::new(|state| {
            request(state, Method::Status);
            request(
                state,
                set(copypaste_ipc::ConfigPatch {
                    history_limit: Some(900),
                    ..Default::default()
                }),
            );
            let unread = Err(copypaste_core::ClipboardWriteError::Unchanged);
            assert_eq!(write(state, true), unread, "the copy is not read yet");
            assert!(state.host().reads_newer_copy());
            write(state, false).unwrap();
        });
        let pauses: Action<'_> =
            Box::new(|state| request(state, Method::SetPrivateMode { enabled: true }));
        let stops: Action<'_> = Box::new(AppState::request_shutdown);
        for (name, action) in [("write", goes_on), ("pause", pauses), ("shutdown", stops)] {
            let (started, reading) = std::sync::mpsc::channel();
            let source = SilentOwner {
                started,
                read: None,
            };
            let (state, _dir) =
                crate::testutil::test_state_with_clipboard("silent-owner", Box::new(source));
            let worker = Arc::clone(&state);
            let capture = std::thread::spawn(move || tick(&worker, &mut None));
            reading.recv().unwrap();
            let asked = std::time::Instant::now();
            action(&state);
            let outcome = capture.join().unwrap();
            assert!(asked.elapsed() < Duration::from_secs(2), "{name} waited");
            assert!(matches!(outcome, CaptureOutcome::NoCapture));
        }
    }

    #[test]
    fn file_pending_private_mode_aba_cancels_without_announcement() {
        for narrow_route in [false, true] {
            let dir = tempfile::tempdir().unwrap();
            let path = dir.path().join("file");
            std::fs::write(&path, b"frozen").unwrap();
            let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
                "fake-file-aba",
                Box::new(OnceCapture {
                    inner: Some(deferred_file(&path)),
                }),
            );
            let guard = TestPersistGuard::set(TestPersistMode::Busy);
            let mut slot = None;
            let mut events = state.subscribe_events();
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
            std::fs::remove_file(&path).unwrap();
            for enabled in [true, false] {
                let method = if narrow_route {
                    Method::SetPrivateMode { enabled }
                } else {
                    Method::SetConfig {
                        patch: copypaste_ipc::ConfigPatch {
                            private_mode: Some(enabled),
                            ..Default::default()
                        },
                    }
                };
                assert!(crate::server::dispatch::dispatch_store(&state, 1, method).ok);
            }
            *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
            assert!(matches!(
                tick(&state, &mut slot),
                CaptureOutcome::PolicyCancelled
            ));
            assert!(slot.is_none());
            assert_eq!(state.store().count().unwrap(), 0);
            while let Ok(event) = events.try_recv() {
                assert!(!event.captured);
            }
            drop(guard);
        }
    }
    #[test]
    fn denied_deferred_file_never_materializes_and_input_failure_is_terminal() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let dir = tempfile::tempdir().unwrap();
        let absent = dir.path().join("absent");
        for deny in [true, false] {
            let (state, _store_dir) = crate::testutil::test_state_with_clipboard(
                "fake-file-rejected",
                Box::new(OnceCapture {
                    inner: Some(deferred_file(&absent)),
                }),
            );
            if deny {
                assert!(
                    crate::server::dispatch::dispatch_store(
                        &state,
                        1,
                        Method::SetPrivateMode { enabled: true }
                    )
                    .ok
                );
            }
            crate::clipboard::file_capture::reset_test_open_count();
            let mut slot = None;
            let outcome = tick(&state, &mut slot);
            assert!(if deny {
                matches!(outcome, CaptureOutcome::PolicyCancelled)
            } else {
                matches!(outcome, CaptureOutcome::InputRejected)
            });
            assert_eq!(
                crate::clipboard::file_capture::test_open_count(),
                usize::from(!deny)
            );
            assert!(slot.is_none());
            assert_eq!(state.store().count().unwrap(), 0);
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::NoCapture));
        }
    }

    #[test]
    fn both_config_routes_revoke_pending_after_private_mode_round_trip() {
        for narrow_route in [false, true] {
            let polls = Arc::new(AtomicUsize::new(0));
            let (state, _dir) = crate::testutil::test_state_with_clipboard(
                "epoch-round-trip",
                Box::new(QueuedCapture {
                    values: VecDeque::from([captured("frozen", None)]),
                    polls: polls.clone(),
                }),
            );
            let guard = TestPersistGuard::set(TestPersistMode::Busy);
            let mut slot = None;
            assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
            for enabled in [true, false] {
                let method = if narrow_route {
                    Method::SetPrivateMode { enabled }
                } else {
                    Method::SetConfig {
                        patch: copypaste_ipc::ConfigPatch {
                            private_mode: Some(enabled),
                            ..Default::default()
                        },
                    }
                };
                assert!(crate::server::dispatch::dispatch_store(&state, 1, method).ok);
            }
            *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
            let polls_after_transition = polls.load(Ordering::SeqCst);
            assert_eq!(polls_after_transition, 2);
            assert!(matches!(
                tick(&state, &mut slot),
                CaptureOutcome::PolicyCancelled
            ));
            assert!(slot.is_none());
            assert_eq!(state.store().count().unwrap(), 0);
            assert_eq!(polls.load(Ordering::SeqCst), polls_after_transition);
            drop(guard);
        }
    }

    #[test]
    fn exclusion_round_trip_revokes_pending_even_when_current_policy_allows() {
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "exclusion-round-trip",
            Box::new(QueuedCapture {
                values: VecDeque::from([captured("frozen", None)]),
                polls: Arc::new(AtomicUsize::new(0)),
            }),
        );
        let guard = TestPersistGuard::set(TestPersistMode::Busy);
        let mut slot = None;
        assert!(matches!(tick(&state, &mut slot), CaptureOutcome::Retried));
        for excluded in [vec!["Safari".into()], vec![]] {
            assert!(
                crate::server::dispatch::dispatch_store(
                    &state,
                    1,
                    Method::SetConfig {
                        patch: copypaste_ipc::ConfigPatch {
                            excluded_app_bundle_ids: Some(excluded),
                            ..Default::default()
                        }
                    }
                )
                .ok
            );
        }
        *TEST_PERSIST_MODE.lock().unwrap_or_else(|e| e.into_inner()) = None;
        assert!(matches!(
            tick(&state, &mut slot),
            CaptureOutcome::PolicyCancelled
        ));
        assert_eq!(state.store().count().unwrap(), 0);
        drop(guard);
    }

    struct BarrierCapture {
        entered: std::sync::mpsc::Sender<()>,
        release: std::sync::mpsc::Receiver<()>,
    }
    impl crate::clipboard::ClipboardSource for BarrierCapture {
        fn poll(&mut self) -> Option<crate::clipboard::Capture> {
            self.entered.send(()).unwrap();
            self.release.recv().unwrap();
            Some(captured("ordered", None))
        }
        fn poll_with_policy(
            &mut self,
            _: crate::clipboard::CapturePolicy<'_>,
        ) -> Option<crate::clipboard::Capture> {
            self.poll()
        }
        fn set_contents(
            &mut self,
            _: &str,
            _: crate::clipboard::WriteOptions,
        ) -> anyhow::Result<()> {
            Ok(())
        }
        fn backend_name(&self) -> &'static str {
            "fake-barrier"
        }
    }
    #[test]
    fn capture_announcement_finishes_before_later_settings_response_on_both_routes() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        for narrow_route in [false, true] {
            let (entered_tx, entered_rx) = std::sync::mpsc::channel();
            let (release_tx, release_rx) = std::sync::mpsc::channel();
            let (state, _dir) = crate::testutil::test_state_with_clipboard(
                "capture-authority",
                Box::new(BarrierCapture {
                    entered: entered_tx,
                    release: release_rx,
                }),
            );
            let mut events = state.subscribe_events();
            let worker_state = state.clone();
            let capture = std::thread::spawn(move || tick(&worker_state, &mut None));
            entered_rx.recv().unwrap();
            let (started_tx, started_rx) = std::sync::mpsc::channel();
            let (response_tx, response_rx) = std::sync::mpsc::channel();
            let settings_state = state.clone();
            let setter = std::thread::spawn(move || {
                started_tx.send(()).unwrap();
                let method = if narrow_route {
                    Method::SetPrivateMode { enabled: true }
                } else {
                    Method::SetConfig {
                        patch: copypaste_ipc::ConfigPatch {
                            private_mode: Some(true),
                            ..Default::default()
                        },
                    }
                };
                let response = crate::server::dispatch::dispatch_store(&settings_state, 1, method);
                response_tx.send(response).unwrap();
            });
            started_rx.recv().unwrap();
            assert!(response_rx.try_recv().is_err());
            assert!(state.settings().transition_is_in_progress());
            release_tx.send(()).unwrap();
            assert!(matches!(capture.join().unwrap(), CaptureOutcome::Stored));
            assert!(response_rx.recv().unwrap().ok);
            setter.join().unwrap();
            assert_eq!(crate::testutil::contents(&state), ["ordered"]);
            assert!(events.try_recv().unwrap().captured);
        }
    }

    fn add_rule(state: &AppState, id: &str, name: &str, definition: &str) {
        use copypaste_core::storage::organization::{
            ContentRuleRecord, Record, RuleOrigin, RulePlacementRecord,
        };
        let rule = ContentRuleRecord {
            id: id.into(),
            origin: RuleOrigin::User,
            builtin_version: None,
            customized_fields: Vec::new(),
            name: name.into(),
            definition_json: definition.into(),
            device_scope: Vec::new(),
            schema_version: 1,
            effective_from: 0,
            deleted_at: None,
            base_stamp: None,
        };
        let placement = RulePlacementRecord {
            id: id.into(),
            enabled: true,
            order_key: "m".into(),
        };
        state
            .store()
            .write_organization_records(
                &state.keyring().item_key(),
                [
                    Record::ContentRule(rule),
                    Record::ContentRulePlacement(placement),
                ],
            )
            .unwrap();
    }

    const SKIP_EVERYTHING: &str = r#"{"match":"all","conditions":[{"type":"size","unit":"bytes","op":"greater_than","value":0}],"actions":[{"type":"dont_save"}]}"#;

    #[test]
    fn a_dont_save_rule_stores_nothing_and_records_the_skip() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let vault = SourceApp {
            id: "com.example.vault".into(),
            name: "Vault".into(),
        };
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "rule-skip",
            Box::new(OnceCapture {
                inner: Some(captured("vault entry 1234", Some(vault))),
            }),
        );
        add_rule(
            &state,
            "skip-vault",
            "Skip the vault",
            r#"{"match":"all","conditions":[{"type":"source_app","any_of":["com.example.vault"]}],"actions":[{"type":"dont_save"}]}"#,
        );
        let mut pending = None;
        assert!(matches!(
            tick(&state, &mut pending),
            CaptureOutcome::PolicyCancelled
        ));
        assert!(pending.is_none());
        assert_eq!(state.store().count().unwrap(), 0);
        assert!(state.store().search("vault", 10).unwrap().is_empty());
        let skipped = state.skipped_captures();
        assert_eq!(skipped.len(), 1);
        assert_eq!(skipped[0].rule_name, "Skip the vault");
        assert_eq!(skipped[0].source_app_name.as_deref(), Some("Vault"));
    }

    /// Hands back what was written, with the markers it was written with.
    struct EchoClipboard {
        next: Option<crate::clipboard::Capture>,
        writes: Arc<Mutex<Vec<(String, bool)>>>,
    }

    impl crate::clipboard::ClipboardSource for EchoClipboard {
        fn poll(&mut self) -> Option<crate::clipboard::Capture> {
            self.next.take()
        }

        fn poll_with_policy(
            &mut self,
            _: crate::clipboard::CapturePolicy<'_>,
        ) -> Option<crate::clipboard::Capture> {
            self.poll()
        }

        fn set_contents(
            &mut self,
            text: &str,
            options: crate::clipboard::WriteOptions,
        ) -> anyhow::Result<()> {
            self.writes
                .lock()
                .unwrap()
                .push((text.to_owned(), options.transient));
            let mut echo = captured(text, None);
            echo.privacy = copypaste_ipc::ClipboardPrivacy {
                secret: options.secret,
                transient: options.transient,
            };
            self.next = Some(echo);
            Ok(())
        }

        fn backend_name(&self) -> &'static str {
            "fake-echo"
        }
    }

    #[test]
    fn a_transform_rule_that_replaces_the_clipboard_stores_one_item() {
        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let writes = Arc::new(Mutex::new(Vec::new()));
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "rule-transform",
            Box::new(EchoClipboard {
                next: Some(captured("shout this", None)),
                writes: Arc::clone(&writes),
            }),
        );
        add_rule(
            &state,
            "upper",
            "Upper case",
            r#"{"match":"all","conditions":[{"type":"content_text","op":"contains","value":"shout"}],"actions":[{"type":"transform","transform_id":"case.upper","replace_clipboard":true}]}"#,
        );
        let mut pending = None;
        assert!(matches!(tick(&state, &mut pending), CaptureOutcome::Stored));
        assert_eq!(crate::testutil::contents(&state), ["SHOUT THIS"]);
        assert_eq!(
            *writes.lock().unwrap(),
            [("SHOUT THIS".to_owned(), true)],
            "the result replaces the clipboard as a transient own write"
        );
        // The echoed result is not captured a second time.
        assert!(matches!(
            tick(&state, &mut pending),
            CaptureOutcome::PolicyCancelled
        ));
        assert_eq!(state.store().count().unwrap(), 1);
    }

    #[test]
    fn history_adds_recopies_and_delivered_text_never_run_rules() {
        use copypaste_ipc::clips::{ClipOp, Delivery};

        let (state, _dir, writes) =
            crate::testutil::test_state_watching_clipboard("rules-own-writes");
        add_rule(&state, "skip-all", "Skip everything", SKIP_EVERYTHING);
        assert!(crate::testutil::calls::add(&state, 1, "a history item").ok);
        let id = state.store().list(1, 0).unwrap()[0].id.clone();
        assert!(crate::testutil::calls::copy(&state, 2, &id).ok);

        let delivered = state.request_blocking(
            3,
            Method::Clips {
                op: ClipOp::DeliverText {
                    text: "hello from a module".into(),
                    secret: false,
                    delivery: Delivery::Copy,
                    record: None,
                    cursor_graphemes_from_end: None,
                },
            },
        );
        assert!(delivered.ok, "{delivered:?}");

        assert_eq!(crate::testutil::contents(&state), ["a history item"]);
        assert_eq!(writes.count(), 2);
        assert!(state.skipped_captures().is_empty());
    }

    #[test]
    fn credential_rules_mark_a_capture_secret_and_the_enabled_expiry_deletes_it_in_15_minutes() {
        use copypaste_core::rules::builtin;
        use copypaste_core::storage::organization::{Record, RulePlacementRecord};

        let _serial = TEST_PERSIST_SERIAL
            .lock()
            .unwrap_or_else(|e| e.into_inner());
        let (state, _dir) = crate::testutil::test_state_with_clipboard(
            "rule-credentials",
            Box::new(OnceCapture {
                inner: Some(captured(
                    "-----BEGIN OPENSSH PRIVATE KEY-----\nb3BlbnNzaC1rZXktdjE\n",
                    None,
                )),
            }),
        );
        let key = state.keyring().item_key();
        for rule in builtin::builtins() {
            let placement = RulePlacementRecord {
                enabled: true,
                ..rule.placement()
            };
            state
                .store()
                .write_organization_records(
                    &key,
                    [
                        Record::ContentRule(rule.record(0)),
                        Record::ContentRulePlacement(placement),
                    ],
                )
                .unwrap();
        }
        let mut pending = None;
        assert!(matches!(tick(&state, &mut pending), CaptureOutcome::Stored));
        let item = state.store().list(1, 0).unwrap().remove(0);
        assert!(item.clipboard_privacy().secret);
        let annotations = state
            .store()
            .item_annotations(std::slice::from_ref(&item.id));
        let annotations = annotations.unwrap().remove(&item.id).unwrap();
        assert!(!annotations.hidden_from_integrations);
        assert_eq!(
            annotations.expires_at,
            Some(item.created_at + 15 * 60 * 1000)
        );
        assert!(state
            .store()
            .cloud_withheld_among(std::slice::from_ref(&item.id))
            .unwrap()
            .contains(&item.id));
    }
}
