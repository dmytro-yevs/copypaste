//! Fixtures shared by the sync test modules.
//!
//! Test-only. The comparator tests, the planner tests and the session tests all
//! build the same shapes, and the session tests need a store and a channel that
//! behave the way the daemon's must — so those live here once rather than three
//! times.

use std::collections::HashMap;
use std::sync::Mutex;

use tokio::sync::mpsc;

use super::{
    merge_decision, pin_state_wins, run_initiator, run_responder, MergeDecision, SyncChannel,
    SyncCursor, SyncError, SyncOutcome, SyncSource,
};
use crate::protocol::{content_hash, ItemSummary, SyncItem, SyncMessage};
use crate::DeviceProfile;

pub(crate) fn source_icon_metadata() -> String {
    let mut png = std::io::Cursor::new(Vec::new());
    image::DynamicImage::new_rgba8(1, 1)
        .write_to(&mut png, image::ImageFormat::Png)
        .unwrap();
    copypaste_payload::PayloadMetadata {
        source_app_icon: copypaste_payload::SourceAppIconMetadata::new(&png.into_inner(), 1, 1),
        ..Default::default()
    }
    .to_json("text")
    .unwrap()
}

pub(crate) fn summary(id: &str, created_at: i64, hash: &str, deleted: bool) -> ItemSummary {
    ItemSummary {
        item_id: id.into(),
        created_at,
        deleted,
        content_hash: hash.into(),
        origin_device_id: "test-device".into(),
        pinned: false,
        pin_order: None,
        pin_updated_at: 0,
        forms_at: None,
        picture_form: false,
        forms_tag: 0,
    }
}

pub(crate) fn item(id: &str, created_at: i64, content: &str, origin: &str) -> SyncItem {
    SyncItem {
        representations: Vec::new(),
        forms_at: None,
        item_id: id.into(),
        content: content.into(),
        binary_content: Vec::new(),
        payload_metadata: None,
        source_app_bundle_id: None,
        source_app_name: None,
        content_type: "text".into(),
        created_at,
        deleted: false,
        // A real digest, because the receiving session recomputes it: a fixture
        // with a stand-in hash would be dropped exactly as a hostile peer's is.
        content_hash: content_hash(content),
        origin_device_id: origin.into(),
        pinned: false,
        pin_order: None,
        pin_updated_at: 0,
    }
}

/// Stands in for an organization record of a class legacy peers decline.
pub(crate) const LIBRARY_CONTENT_TYPE: &str = "test/library";

pub(crate) fn library_item(id: &str, created_at: i64, origin: &str) -> SyncItem {
    SyncItem {
        representations: Vec::new(),
        content_type: LIBRARY_CONTENT_TYPE.into(),
        ..item(id, created_at, id, origin)
    }
}

pub(crate) fn tombstone(id: &str, created_at: i64, hash: &str, origin: &str) -> SyncItem {
    SyncItem {
        representations: Vec::new(),
        forms_at: None,
        item_id: id.into(),
        content: String::new(),
        binary_content: Vec::new(),
        payload_metadata: None,
        source_app_bundle_id: None,
        source_app_name: None,
        content_type: "text".into(),
        created_at,
        deleted: true,
        content_hash: hash.into(),
        origin_device_id: origin.into(),
        pinned: false,
        pin_order: None,
        pin_updated_at: 0,
    }
}

/// An in-memory store that behaves the way the daemon's `Store` must:
/// `apply` re-runs the comparator against what it holds, using the true
/// origins, and reports whether anything changed.
pub(crate) struct TestSource {
    device_id: String,
    device_name: String,
    items: Mutex<HashMap<String, SyncItem>>,
    /// Items the source hands back even though they were not requested —
    /// used to prove the session refuses them.
    smuggle: Mutex<Vec<SyncItem>>,
    /// `(peer device id, content type)` pairs this source does not exchange.
    blocked: Mutex<Vec<(String, String)>>,
    profile: DeviceProfile,
}

impl TestSource {
    pub(crate) fn new(device_id: &str, items: Vec<SyncItem>) -> Self {
        Self {
            device_id: device_id.into(),
            device_name: format!("{device_id} name"),
            items: Mutex::new(items.into_iter().map(|i| (i.item_id.clone(), i)).collect()),
            smuggle: Mutex::new(Vec::new()),
            blocked: Mutex::new(Vec::new()),
            profile: DeviceProfile::current(),
        }
    }

    /// Stop exchanging `content_type` with `peer`, in both directions.
    pub(crate) fn block(&self, peer: &str, content_type: &str) {
        self.blocked
            .lock()
            .unwrap()
            .push((peer.into(), content_type.into()));
    }

    fn blocks(&self, peer: &str, content_type: &str) -> bool {
        self.blocked
            .lock()
            .unwrap()
            .iter()
            .any(|(p, kind)| p == peer && kind == content_type)
    }

    /// A source that says hello the way a build without library records does.
    pub(crate) fn legacy(device_id: &str, items: Vec<SyncItem>) -> Self {
        Self {
            profile: DeviceProfile {
                organization_kinds: None,
                ..DeviceProfile::current()
            },
            ..Self::new(device_id, items)
        }
    }

    /// Arrange for `fetch` to return this item whatever it was asked for.
    pub(crate) fn smuggle(&self, item: SyncItem) {
        self.smuggle.lock().unwrap().push(item);
    }

    pub(crate) fn snapshot(&self) -> Vec<SyncItem> {
        let mut v: Vec<_> = self.items.lock().unwrap().values().cloned().collect();
        v.sort_by(|a, b| a.item_id.cmp(&b.item_id));
        v
    }

    pub(crate) fn get(&self, id: &str) -> Option<SyncItem> {
        self.items.lock().unwrap().get(id).cloned()
    }

    pub(crate) fn page(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: usize,
    ) -> Vec<ItemSummary> {
        self.page_for(since_ms, after_id, limit, crate::ORGANIZATION_KINDS)
    }

    /// [`Self::page`] as offered to a peer accepting `organization_kinds`.
    pub(crate) fn page_for(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: usize,
        organization_kinds: u32,
    ) -> Vec<ItemSummary> {
        let legacy = organization_kinds <= 1;
        let mut v: Vec<_> = self
            .items
            .lock()
            .unwrap()
            .values()
            .filter(|i| !legacy || i.content_type != LIBRARY_CONTENT_TYPE)
            .map(|i| i.summary())
            .filter(|s| super::summary::summary_key(s) >= since_ms)
            .collect();
        v.sort_by_key(|s| (super::summary::summary_key(s), s.item_id.clone()));
        let start = match after_id {
            None => 0,
            Some(id) => v
                .iter()
                .position(|summary| summary.item_id.as_str() == id)
                .map(|index| index + 1)
                .unwrap_or(v.len()),
        };
        v.into_iter().skip(start).take(limit).collect()
    }
}

impl SyncSource for TestSource {
    fn device_id(&self) -> String {
        self.device_id.clone()
    }

    fn device_name(&self) -> String {
        self.device_name.clone()
    }

    fn withheld_from(
        &self,
        peer_device_id: &str,
        ids: &[String],
    ) -> Result<std::collections::HashSet<String>, SyncError> {
        let items = self.items.lock().unwrap();
        Ok(ids
            .iter()
            .filter(|id| {
                items
                    .get(*id)
                    .is_some_and(|item| self.blocks(peer_device_id, &item.content_type))
            })
            .cloned()
            .collect())
    }

    fn accepts_from(&self, peer_device_id: &str, item: &mut SyncItem) -> bool {
        !self.blocks(peer_device_id, &item.content_type)
    }

    fn summaries(&self, since_ms: i64) -> Result<Vec<ItemSummary>, SyncError> {
        Ok(self.page(since_ms, None, usize::MAX))
    }

    fn local_summaries(&self, ids: &[String]) -> Result<Vec<ItemSummary>, SyncError> {
        let items = self.items.lock().unwrap();
        Ok(ids
            .iter()
            .filter_map(|id| items.get(id).map(SyncItem::summary))
            .collect())
    }

    fn summary_page(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: usize,
        organization_kinds: u32,
    ) -> Result<Vec<ItemSummary>, SyncError> {
        Ok(self.page_for(since_ms, after_id, limit, organization_kinds))
    }

    fn device_profile(&self) -> DeviceProfile {
        self.profile.clone()
    }

    /// Like the store, extras are read on their own, only for a peer that
    /// reads them.
    fn fetch(&self, ids: &[String]) -> Result<Vec<SyncItem>, SyncError> {
        let items = self.items.lock().unwrap();
        let mut out: Vec<_> = ids
            .iter()
            .filter_map(|id| items.get(id))
            .cloned()
            .map(|mut item| {
                item.representations.clear();
                item.forms_at = None;
                item
            })
            .collect();
        out.extend(self.smuggle.lock().unwrap().iter().cloned());
        Ok(out)
    }

    fn attach_forms(&self, _peer_device_id: &str, item: &mut SyncItem) -> Result<(), SyncError> {
        if let Some(held) = self.items.lock().unwrap().get(&item.item_id) {
            item.representations.clone_from(&held.representations);
            item.forms_at = held.forms_at;
        }
        Ok(())
    }

    fn apply(&self, incoming: SyncItem) -> Result<bool, SyncError> {
        let mut items = self.items.lock().unwrap();
        if let Some(local) = items.get(&incoming.item_id) {
            let decision = merge_decision(
                &local.summary(),
                &local.origin_device_id,
                &incoming.summary(),
                &incoming.origin_device_id,
            );
            if decision == MergeDecision::KeepLocal {
                if !incoming.deleted && pin_state_wins(&local.summary(), &incoming.summary()) {
                    let mut merged = local.clone();
                    merged.pinned = incoming.pinned;
                    merged.pin_order = incoming.pin_order;
                    merged.pin_updated_at = incoming.pin_updated_at;
                    items.insert(incoming.item_id.clone(), merged);
                    return Ok(true);
                }
                return Ok(false);
            }
            let mut merged = incoming;
            if !merged.deleted && !pin_state_wins(&local.summary(), &merged.summary()) {
                merged.pinned = local.pinned;
                merged.pin_order = local.pin_order;
                merged.pin_updated_at = local.pin_updated_at;
            }
            items.insert(merged.item_id.clone(), merged);
            return Ok(true);
        }
        items.insert(incoming.item_id.clone(), incoming);
        Ok(true)
    }
}

/// One end of an in-memory duplex. Messages go through the real encoder and
/// decoder, so every bound in `protocol` is exercised by every session test.
pub(super) struct MemChannel {
    tx: mpsc::Sender<Vec<u8>>,
    rx: mpsc::Receiver<Vec<u8>>,
}

pub(super) fn duplex() -> (MemChannel, MemChannel) {
    let (a_tx, b_rx) = mpsc::channel(8);
    let (b_tx, a_rx) = mpsc::channel(8);
    (
        MemChannel { tx: a_tx, rx: a_rx },
        MemChannel { tx: b_tx, rx: b_rx },
    )
}

impl SyncChannel for MemChannel {
    async fn send(&mut self, msg: SyncMessage) -> Result<(), SyncError> {
        let bytes = msg.encode()?;
        self.tx
            .send(bytes)
            .await
            .map_err(|_| SyncError::Channel("peer went away".into()))
    }

    async fn recv(&mut self) -> Result<SyncMessage, SyncError> {
        let bytes = self
            .rx
            .recv()
            .await
            .ok_or_else(|| SyncError::Channel("peer went away".into()))?;
        Ok(SyncMessage::decode(&bytes)?)
    }
}

/// A channel that replays a fixed script and records what it was sent —
/// for the cases a well-behaved peer cannot produce.
pub(super) struct ScriptChannel {
    script: std::collections::VecDeque<SyncMessage>,
    pub(super) sent: Vec<SyncMessage>,
}

impl ScriptChannel {
    pub(super) fn new(script: Vec<SyncMessage>) -> Self {
        Self {
            script: script.into(),
            sent: Vec::new(),
        }
    }
}

impl SyncChannel for ScriptChannel {
    async fn send(&mut self, msg: SyncMessage) -> Result<(), SyncError> {
        self.sent.push(msg);
        Ok(())
    }

    async fn recv(&mut self) -> Result<SyncMessage, SyncError> {
        self.script
            .pop_front()
            .ok_or_else(|| SyncError::Channel("script exhausted".into()))
    }
}

/// Runs both halves over one duplex.
///
/// Each half drops its end when it finishes, so a half that fails leaves the
/// other with a closed channel rather than a wait that never ends — a test
/// that hangs says far less than one that fails.
pub(super) async fn try_session(
    a: &TestSource,
    b: &TestSource,
) -> (
    Result<SyncOutcome, SyncError>,
    Result<SyncOutcome, SyncError>,
) {
    try_session_with_listen_addresses(a, b, None, None).await
}

pub(super) async fn try_session_with_listen_addresses(
    a: &TestSource,
    b: &TestSource,
    a_listen_addr: Option<&str>,
    b_listen_addr: Option<&str>,
) -> (
    Result<SyncOutcome, SyncError>,
    Result<SyncOutcome, SyncError>,
) {
    try_session_with(
        a,
        b,
        a_listen_addr,
        b_listen_addr,
        SyncCursor::default(),
        SyncCursor::default(),
    )
    .await
}

pub(super) async fn try_session_with(
    a: &TestSource,
    b: &TestSource,
    a_listen_addr: Option<&str>,
    b_listen_addr: Option<&str>,
    a_cursor: SyncCursor,
    b_cursor: SyncCursor,
) -> (
    Result<SyncOutcome, SyncError>,
    Result<SyncOutcome, SyncError>,
) {
    let (ca, cb) = duplex();
    tokio::join!(
        async move {
            let mut ca = ca;
            let out = run_initiator(&mut ca, a, a_listen_addr, a_cursor).await;
            drop(ca);
            out
        },
        async move {
            let mut cb = cb;
            let out = run_responder(&mut cb, b, b_listen_addr, b_cursor).await;
            drop(cb);
            out
        }
    )
}

pub(crate) async fn session(a: &TestSource, b: &TestSource) -> (SyncOutcome, SyncOutcome) {
    let (ra, rb) = try_session(a, b).await;
    (ra.expect("initiator"), rb.expect("responder"))
}

pub(super) async fn session_with(
    a: &TestSource,
    b: &TestSource,
    a_cursor: SyncCursor,
    b_cursor: SyncCursor,
) -> (SyncOutcome, SyncOutcome) {
    let (ra, rb) = try_session_with(a, b, None, None, a_cursor, b_cursor).await;
    (ra.expect("initiator"), rb.expect("responder"))
}
