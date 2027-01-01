//! The session that drives the merge decision.
//!
//! The comparator is the one piece both devices must agree on exactly, so it
//! lives alone in `copypaste_sync_model::merge`, shared with the store, and is
//! tested over its whole decision space. [`plan`] sees
//! [`ItemSummary`](crate::protocol::ItemSummary)s containing every comparator
//! key; defining [`merge_decision_by_summary`] *in terms of* [`merge_decision`]
//! is what stops the planning half and the applying half reaching different
//! answers (manifest 05 INV-C2).

mod application;
mod offer;
mod plan;
mod session;
mod source;
mod summary;
mod transfer;

#[cfg(test)]
pub(crate) mod testutil;

pub use copypaste_sync_model::{
    merge_decision, merge_decision_by_summary, newer_forms, pin_state_wins, DeferredFileSource,
    FileTransferObserver, MemorySummaryWorkspace, MergeDecision, SummaryWorkspace, SyncError,
    SyncSource,
};
pub use offer::{offer_for, receive_offer, send_offer};
pub use plan::MAX_FUTURE_SKEW_MS;
pub use session::{run_initiator, run_responder, run_responder_from_first};
pub use source::{SyncChannel, SyncCursor, SyncOutcome, SyncStats, EXCHANGE_REVISION};

// A cancelled session leaves the blocking task owning the workspace until it
// completes and drops it; no SQLite operation remains on the async reactor.
async fn workspace_call<T: Send + 'static>(
    mut workspace: Box<dyn SummaryWorkspace>,
    blocking: bool,
    f: impl FnOnce(&mut dyn SummaryWorkspace) -> T + Send + 'static,
) -> Result<(Box<dyn SummaryWorkspace>, T), SyncError> {
    if !blocking {
        let result = f(&mut *workspace);
        return Ok((workspace, result));
    }
    tokio::task::spawn_blocking(move || {
        let result = f(&mut *workspace);
        (workspace, result)
    })
    .await
    .map_err(|_| SyncError::Source("the sync session workspace is unavailable".into()))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::protocol::ItemSummary;
    use std::sync::{
        atomic::{AtomicBool, Ordering},
        Arc,
    };

    struct DroppableWorkspace(Arc<AtomicBool>, MemorySummaryWorkspace);
    impl Drop for DroppableWorkspace {
        fn drop(&mut self) {
            self.0.store(true, Ordering::Release);
        }
    }
    impl SummaryWorkspace for DroppableWorkspace {
        fn may_block(&self, _: &[ItemSummary]) -> bool {
            true
        }
        fn add_advertised(&mut self, x: &[ItemSummary]) -> Result<(), SyncError> {
            self.1.add_advertised(x)
        }
        fn add_comparison(&mut self, x: &[ItemSummary]) -> Result<(), SyncError> {
            self.1.add_comparison(x)
        }
        fn add_remote(&mut self, x: &[ItemSummary]) -> Result<(), SyncError> {
            self.1.add_remote(x)
        }
        fn remote_page(&mut self, a: u64, l: usize) -> Result<Vec<(u64, ItemSummary)>, SyncError> {
            self.1.remote_page(a, l)
        }
        fn advertised(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError> {
            self.1.advertised(id)
        }
        fn comparison(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError> {
            self.1.comparison(id)
        }
        fn wanted(&mut self, id: &str) -> Result<Option<ItemSummary>, SyncError> {
            self.1.wanted(id)
        }
        fn set_wanted(&mut self, s: &ItemSummary) -> Result<(), SyncError> {
            self.1.set_wanted(s)
        }
        fn defer(&mut self, id: &str) -> Result<(), SyncError> {
            self.1.defer(id)
        }
        fn is_deferred(&mut self, id: &str) -> Result<bool, SyncError> {
            self.1.is_deferred(id)
        }
        fn finish_plan(&mut self, l: usize) -> Result<(Vec<ItemSummary>, usize), SyncError> {
            self.1.finish_plan(l)
        }
    }

    async fn cancelled_io_keeps_ownership() {
        let dropped = Arc::new(AtomicBool::new(false));
        let workspace: Box<dyn SummaryWorkspace> = Box::new(DroppableWorkspace(
            Arc::clone(&dropped),
            MemorySummaryWorkspace::default(),
        ));
        let (started_tx, started_rx) = tokio::sync::oneshot::channel();
        let (release_tx, release_rx) = std::sync::mpsc::channel();
        let task = tokio::spawn(async move {
            workspace_call(workspace, true, move |_| {
                let _ = started_tx.send(());
                release_rx.recv().unwrap();
            })
            .await
        });
        started_rx.await.unwrap();
        task.abort();
        let _ = task.await;
        assert!(!dropped.load(Ordering::Acquire));
        release_tx.send(()).unwrap();
        tokio::time::timeout(std::time::Duration::from_secs(2), async {
            while !dropped.load(Ordering::Acquire) {
                tokio::task::yield_now().await;
            }
        })
        .await
        .unwrap();
    }

    #[tokio::test(flavor = "current_thread")]
    async fn cancelled_io_current_thread_keeps_workspace_until_worker_exits() {
        cancelled_io_keeps_ownership().await;
    }
    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn cancelled_io_multi_thread_keeps_workspace_until_worker_exits() {
        cancelled_io_keeps_ownership().await;
    }
}
