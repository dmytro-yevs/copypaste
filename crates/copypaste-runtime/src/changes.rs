//! The change bus: what watchers and host surfaces hear when history, the
//! library, peers, progress or the capture state change. Library and
//! progress events are coalesced through the deadline task.

use std::collections::HashMap;
use std::sync::atomic::Ordering;
use std::sync::Arc;
use std::sync::{Mutex, Weak};

use copypaste_core::storage::local_state::LibraryRevision;
use copypaste_core::{now_ms, Store};
use copypaste_ipc::{EventData, EventKind, LibraryKinds, OperationProgress};
use tokio::sync::broadcast;

use crate::{deadlines, features, locked, Runtime, RuntimeHost};

/// `Library` events are coalesced to at most one per this window.
const LIBRARY_COALESCE_MS: i64 = 500;
/// `Progress` events are coalesced to at most one per this window.
const PROGRESS_COALESCE_MS: i64 = 250;
/// Concurrent operations whose progress is coalesced.
const MAX_PROGRESS_OPERATIONS: usize = 32;

/// Change publication shared by the runtime and the hooks it installs.
pub(crate) struct Changes {
    events: broadcast::Sender<EventData>,
    store: Store,
    modules: Weak<copypaste_modules::ModuleHost>,
    host: Arc<dyn RuntimeHost>,
    deadlines: Arc<deadlines::Deadlines>,
    pub(crate) clipboard: features::ClipboardOwner,
    library: Mutex<LibraryChanges>,
    progress: Mutex<HashMap<String, ProgressSlot>>,
}

/// Library changes waiting for the coalesced `Library` event.
#[derive(Default)]
struct LibraryChanges {
    kinds: LibraryKinds,
    /// A peer or the cloud applied versions; diff the revision to learn what.
    received: bool,
    scheduled: bool,
    baseline: Option<LibraryRevision>,
}

/// The last emission of one operation's progress and the update held back.
struct ProgressSlot {
    emitted_at: i64,
    held: Option<OperationProgress>,
}

impl Changes {
    pub(crate) fn new(
        events: broadcast::Sender<EventData>,
        store: Store,
        modules: Weak<copypaste_modules::ModuleHost>,
        host: Arc<dyn RuntimeHost>,
        deadlines: Arc<deadlines::Deadlines>,
    ) -> Self {
        Self {
            events,
            store,
            modules,
            host,
            deadlines,
            clipboard: features::ClipboardOwner::default(),
            library: Mutex::default(),
            progress: Mutex::default(),
        }
    }

    /// Send one event when anyone listens; the count is read only then.
    pub(crate) fn send(&self, event: EventKind, fill: impl FnOnce(&mut EventData)) {
        if self.events.receiver_count() == 0 {
            return;
        }
        let mut data = EventData::change(event, self.store.count().unwrap_or(0));
        fill(&mut data);
        let _ = self.events.send(data);
    }

    /// Versions arrived from a peer or the cloud. The coalesced flush
    /// re-checks library kinds and sweeps deadlines, since a synced expiry
    /// may have arrived; a long pull costs one sweep per window, not per row.
    pub(crate) fn received(&self) {
        self.library_changed(LibraryKinds::default(), true);
    }

    fn library_changed(&self, kinds: LibraryKinds, received: bool) {
        let mut library = locked(&self.library);
        library.kinds = library.kinds.union(kinds);
        library.received |= received;
        if std::mem::replace(&mut library.scheduled, true) {
            return;
        }
        drop(library);
        self.deadlines.schedule(
            deadlines::DeadlineKey::new("library_event", ""),
            self.deadlines.now().saturating_add(LIBRARY_COALESCE_MS),
            Box::new(|runtime: &Runtime| runtime.flush_library()),
        );
    }

    pub(crate) fn publish(&self, event: EventKind, captured_item_id: Option<&str>) {
        if event == EventKind::Items {
            if let Some(modules) = self.modules.upgrade() {
                modules.history_changed();
            }
            self.host.surfaces_changed();
        }
        // No subscriber is the ordinary case, and `item_count` costs a
        // `SELECT COUNT(*)`, so nothing is built for nobody.
        if self.events.receiver_count() == 0 {
            return;
        }
        let _ = self.events.send(EventData {
            captured: captured_item_id.is_some(),
            captured_item_id: captured_item_id.map(str::to_owned),
            ..EventData::change(event, self.store.count().unwrap_or(0))
        });
    }

    /// A received item reached the system clipboard: copy feedback without
    /// treating the receive as local activity.
    pub(crate) fn received_copy(&self, item_id: &str) {
        self.clipboard.changed(Some(item_id));
        self.publish(EventKind::Items, Some(item_id));
        self.host.copy_feedback();
    }
}

/// The library kinds whose change markers differ between two revisions.
fn library_diff(before: &LibraryRevision, after: &LibraryRevision) -> LibraryKinds {
    [
        (before.rules != after.rules, LibraryKinds::RULES),
        (before.pipelines != after.pipelines, LibraryKinds::PIPELINES),
        (
            before.preferences != after.preferences,
            LibraryKinds::PREFERENCES,
        ),
        (
            before.set_members != after.set_members,
            LibraryKinds::SET_MEMBERS,
        ),
    ]
    .into_iter()
    .filter(|(changed, _)| *changed)
    .fold(LibraryKinds::default(), |kinds, (_, kind)| {
        kinds.union(kind)
    })
}

impl Runtime {
    pub fn subscribe_events(&self) -> broadcast::Receiver<EventData> {
        self.changes.events.subscribe()
    }

    pub fn subscribe_runtime_events(&self) -> broadcast::Receiver<copypaste_ipc::RuntimeEventData> {
        self.runtime_events.subscribe()
    }

    pub fn runtime_event_sender(&self) -> broadcast::Sender<copypaste_ipc::RuntimeEventData> {
        self.runtime_events.clone()
    }

    /// History changed on this device since `floor_ms`. Pulls both transport
    /// floors back to it and wakes them. The split from
    /// [`Runtime::note_remote_change`] keeps a received row from ringing back.
    pub fn note_local_change_since(&self, floor_ms: i64) {
        self.p2p.node().note_local_version(floor_ms);
        self.changes.publish(EventKind::Items, None);
        self.p2p.wake();
        self.modules.note_version(floor_ms);
    }

    pub fn note_local_change(&self) {
        self.note_local_change_since(now_ms());
    }

    /// A local capture: a local change plus the bit that lets the surface
    /// owning notifications tell it from a delete, a pin or an import.
    pub fn note_capture(&self, floor_ms: i64, item_id: &str) {
        self.instant_clipboard.note_local(&self.store, floor_ms);
        self.p2p.node().note_local_version(floor_ms);
        self.changes.publish(EventKind::Items, Some(item_id));
        self.p2p.wake();
        self.modules.note_version(floor_ms);
        self.on_captured(item_id);
    }

    /// History changed because a peer or the cloud delivered something, or
    /// only its presentation changed.
    pub fn note_remote_change(&self) {
        self.changes.publish(EventKind::Items, None);
    }

    /// A peer or the cloud applied versions here: history changed, library
    /// records may have, and a synced deadline may have arrived.
    pub fn note_received_change(&self) {
        self.note_remote_change();
        self.changes.received();
    }

    /// A host saw the clipboard change without capturing it (paused or
    /// excluded), so a pending restore must not overwrite it.
    pub fn note_clipboard_changed(&self) {
        self.changes.clipboard.changed(None);
    }

    /// A store deadline (a clip expiry, a purge time) was written; the
    /// deadline task re-arms when it is the earliest.
    pub fn note_store_deadline(&self, at_ms: i64) {
        self.deadlines.note_store_deadline(at_ms);
    }

    /// A committed local capture, for the features that follow captures.
    fn on_captured(&self, item_id: &str) {
        self.changes.clipboard.changed(Some(item_id));
        self.paste_queue_captured(item_id);
    }

    /// History was cleared: the paste queue and the host surfaces that show
    /// history (Android widgets) are emptied with it.
    pub(crate) fn on_history_cleared(&self) {
        self.paste_queue_history_cleared();
        self.host.history_cleared();
    }

    /// A paired device was removed: host surfaces drop what they show from it.
    pub(crate) fn on_device_removed(&self, device_id: &str) {
        self.host.device_removed(device_id);
    }

    /// Library records of `kinds` changed locally. Emits one coalesced
    /// `Library` event and drops compiled rules when rules changed.
    pub fn on_org_changed(&self, kinds: LibraryKinds) {
        self.changes.library_changed(kinds, false);
    }

    fn flush_library(&self) {
        let (mut kinds, received, baseline) = {
            let mut library = locked(&self.changes.library);
            library.scheduled = false;
            (
                std::mem::take(&mut library.kinds),
                std::mem::take(&mut library.received),
                library.baseline,
            )
        };
        if received {
            self.deadlines.request_sweep();
        }
        match self.store.library_revision() {
            Ok(current) => {
                if received {
                    kinds = kinds.union(
                        baseline.map_or(LibraryKinds::all(), |base| library_diff(&base, &current)),
                    );
                }
                locked(&self.changes.library).baseline = Some(current);
            }
            Err(_) if received => kinds = LibraryKinds::all(),
            Err(_) => {}
        }
        if kinds == LibraryKinds::default() {
            return;
        }
        self.changes
            .send(EventKind::Library, |data| data.library = Some(kinds));
    }

    /// The paste queue moved to `revision`.
    pub fn note_paste_queue_changed(&self, revision: u64) {
        self.changes.send(EventKind::PasteQueue, |data| {
            data.paste_queue_revision = Some(revision);
        });
    }

    /// A long operation advanced. Coalesced per request to one event per
    /// 250 ms; the final update is never held back.
    pub fn note_progress(&self, progress: OperationProgress) {
        let now = self.deadlines.now();
        let mut slots = locked(&self.changes.progress);
        if slots.len() >= MAX_PROGRESS_OPERATIONS && !slots.contains_key(&progress.request_id) {
            slots.clear();
        }
        let request_id = progress.request_id.clone();
        let finished = progress.done >= progress.total;
        let slot = slots.entry(request_id.clone()).or_insert(ProgressSlot {
            emitted_at: i64::MIN,
            held: None,
        });
        let due = slot.emitted_at.saturating_add(PROGRESS_COALESCE_MS);
        if !finished && now < due {
            let first_held = slot.held.replace(progress).is_none();
            drop(slots);
            if first_held {
                let request = request_id.clone();
                self.deadlines.schedule(
                    deadlines::DeadlineKey::new("progress_event", request_id),
                    due,
                    Box::new(move |runtime: &Runtime| runtime.flush_progress(&request)),
                );
            }
            return;
        }
        if finished {
            slots.remove(&request_id);
        } else {
            slot.emitted_at = now;
            slot.held = None;
        }
        drop(slots);
        if finished {
            self.deadlines
                .cancel(&deadlines::DeadlineKey::new("progress_event", request_id));
        }
        self.changes
            .send(EventKind::Progress, |data| data.operation = Some(progress));
    }

    fn flush_progress(&self, request_id: &str) {
        let now = self.deadlines.now();
        let held = locked(&self.changes.progress)
            .get_mut(request_id)
            .and_then(|slot| {
                slot.emitted_at = now;
                slot.held.take()
            });
        if let Some(held) = held {
            self.changes
                .send(EventKind::Progress, |data| data.operation = Some(held));
        }
    }

    /// Which peers there are, or something about them that no probe reports,
    /// changed. Watchers read everything about devices again.
    pub fn note_peers_changed(&self) {
        self.changes.publish(EventKind::Peers, None);
    }

    /// Publish the sync status once per revision, and only when subscribed.
    pub fn note_sync_status_changed(&self) {
        self.publish_sync_status(false);
    }

    /// A probe renewed what is known about the presence of peers. The status
    /// in the event tells watchers that nothing else about devices changed.
    pub(crate) fn note_presence_observed(&self) {
        self.publish_sync_status(true);
    }

    fn publish_sync_status(&self, repeat: bool) {
        if self.changes.events.receiver_count() == 0 {
            return;
        }
        let sync_status = self
            .p2p
            .node()
            .sync_status(self.settings.get().sync_enabled);
        if self
            .last_published_sync_revision
            .swap(sync_status.revision, Ordering::AcqRel)
            == sync_status.revision
            && !repeat
        {
            return;
        }
        let _ = self.changes.events.send(EventData {
            sync_status: Some(sync_status),
            ..EventData::change(EventKind::Peers, self.store.count().unwrap_or(0))
        });
    }

    /// Advance the capture revision, tell host surfaces, and publish status
    /// only when subscribed. Status includes no clipboard payload.
    pub fn note_capture_state_changed(&self) {
        self.capture_revision.fetch_add(1, Ordering::AcqRel);
        self.host.surfaces_changed();
        if self.runtime_events.receiver_count() == 0 {
            return;
        }
        let _ = self.runtime_events.send(copypaste_ipc::RuntimeEventData {
            file_operation: None,
            change: None,
            progress: None,
            capture: Some(self.status_data()),
        });
    }
}

#[cfg(test)]
mod tests {
    use std::time::Duration;

    use copypaste_core::{ClipboardPayload, ClipboardWriteError};
    use copypaste_ipc::Method;

    use super::*;
    use crate::tests::{fixture, fixture_with};
    use crate::{ClipboardWriter, WriteOptions};

    #[tokio::test]
    async fn item_and_peer_events_reach_independent_watchers() {
        let (runtime, _dir) = fixture();
        let mut first = runtime.subscribe_events();
        let mut second = runtime.subscribe_events();
        runtime.note_remote_change();
        assert!(matches!(
            first.recv().await.unwrap().event,
            EventKind::Items
        ));
        assert!(matches!(
            second.recv().await.unwrap().event,
            EventKind::Items
        ));
        drop(first);
        runtime.note_peers_changed();
        assert!(matches!(
            second.recv().await.unwrap().event,
            EventKind::Peers
        ));
    }

    #[tokio::test]
    async fn library_changes_coalesce_into_one_event_and_clearing_history_reaches_the_host() {
        #[derive(Default)]
        struct ClearingClipboard(Mutex<usize>);
        impl ClipboardWriter for ClearingClipboard {
            fn write(
                &self,
                _: &ClipboardPayload,
                _: &str,
                _: WriteOptions,
            ) -> Result<(), ClipboardWriteError> {
                Ok(())
            }
            fn history_cleared(&self) {
                *self.0.lock().unwrap() += 1;
            }
        }
        let clipboard = Arc::new(ClearingClipboard::default());
        let (runtime, _dir) = fixture_with(clipboard.clone());
        let task = runtime.start_deadlines().unwrap();
        let mut events = runtime.subscribe_events();
        runtime.on_org_changed(LibraryKinds::PIPELINES);
        runtime.on_org_changed(LibraryKinds::RULES);
        runtime.on_org_changed(LibraryKinds::PIPELINES);
        tokio::time::sleep(Duration::from_millis(900)).await;
        let event = events.try_recv().unwrap();
        assert_eq!(event.event, EventKind::Library);
        assert_eq!(
            event.library,
            Some(LibraryKinds::PIPELINES.union(LibraryKinds::RULES))
        );
        assert!(events.try_recv().is_err(), "one event for the burst");

        assert!(
            runtime
                .request_blocking(1, Method::DeleteAll { through: None })
                .ok
        );
        assert_eq!(*clipboard.0.lock().unwrap(), 1);
        runtime.shutdown();
        task.await.unwrap();
    }

    #[tokio::test]
    async fn host_surfaces_hear_history_and_capture_changes_but_not_rules() {
        #[derive(Default)]
        struct SurfaceClipboard(Mutex<usize>);
        impl ClipboardWriter for SurfaceClipboard {
            fn write(
                &self,
                _: &ClipboardPayload,
                _: &str,
                _: WriteOptions,
            ) -> Result<(), ClipboardWriteError> {
                Ok(())
            }
            fn surfaces_changed(&self) {
                *self.0.lock().unwrap() += 1;
            }
        }
        let clipboard = Arc::new(SurfaceClipboard::default());
        let (runtime, _dir) = fixture_with(clipboard.clone());
        let task = runtime.start_deadlines().unwrap();
        let count = || *clipboard.0.lock().unwrap();

        runtime.capture_text("shown on a widget").unwrap();
        assert_eq!(count(), 1, "a capture changes history");
        runtime.on_org_changed(LibraryKinds::RULES);
        tokio::time::sleep(Duration::from_millis(900)).await;
        assert_eq!(count(), 1, "rules are not shown on surfaces");
        assert!(
            runtime
                .request_blocking(1, Method::SetPrivateMode { enabled: true })
                .ok
        );
        assert_eq!(count(), 2, "pausing capture changes the surface state");
        runtime.shutdown();
        task.await.unwrap();
    }
}
