//! What a session needs from the local store. The store implements it; the
//! session in `copypaste-p2p` drives it, so neither has to know the other.

use crate::protocol::{ItemSummary, SyncItem};
use crate::{DeviceProfile, SyncError};

/// What the session needs from the local store. The daemon implements it over
/// its `Store`.
///
/// # Apply must guard itself
///
/// [`apply`](SyncSource::apply) is handed a version the session believes wins,
/// but it MUST re-check with [`merge_decision`](super::merge_decision) against
/// whatever it holds now, using the stored and incoming `origin_device_id`. It
/// is the only place the true origins are known and the only layer that sees
/// concurrent local writes, and re-checking is what makes replay a no-op rather
/// than a resurrection. Return `false` when the local copy wins.
pub trait DeferredFileSource: Send {
    fn read_chunk(&mut self) -> Result<Vec<u8>, SyncError>;
    fn verify(&mut self) -> Result<(), SyncError>;
}
pub trait FileTransferObserver: Send {
    fn progress(&mut self, written: u64);
    fn finish(&mut self, error: Option<String>);
}

pub trait SyncSource {
    fn deferred_file(&self, _id: &str) -> Result<Option<Box<dyn DeferredFileSource>>, SyncError> {
        Ok(None)
    }
    fn observe_file_transfer(
        &self,
        _id: &str,
        _peer: &str,
    ) -> Option<Box<dyn FileTransferObserver>> {
        None
    }
    /// Create one isolated summary snapshot for this sync session.
    fn summary_workspace(&self) -> Result<Box<dyn super::SummaryWorkspace>, SyncError> {
        Ok(Box::new(super::MemorySummaryWorkspace::default()))
    }
    /// Resolves an authenticated offer to one local chunk. Never a path lookup
    /// supplied by the peer, and never called by ordinary history sync.
    fn file_chunk(&self, _id: &str, _sha256: &str, _index: u64) -> Result<Vec<u8>, SyncError> {
        Err(SyncError::Source("The file is unavailable.".into()))
    }
    /// Resolves the authenticated transfer's byte count before the sender
    /// streams it. This must use local metadata, not the peer's request.
    fn file_size(&self, _id: &str, _sha256: &str) -> Result<u64, SyncError> {
        Err(SyncError::Source("The file is unavailable.".into()))
    }
    /// [`observe_file_transfer`](Self::observe_file_transfer) for one member.
    fn observe_member_transfer(
        &self,
        id: &str,
        _file: u32,
        peer: &str,
    ) -> Option<Box<dyn FileTransferObserver>> {
        self.observe_file_transfer(id, peer)
    }
    /// [`deferred_file`](Self::deferred_file) for one member of a multi-file clip.
    fn deferred_member(
        &self,
        id: &str,
        file: u32,
    ) -> Result<Option<Box<dyn DeferredFileSource>>, SyncError> {
        if file == 0 {
            self.deferred_file(id)
        } else {
            Err(SyncError::Source("The file is unavailable.".into()))
        }
    }
    /// [`file_chunk`](Self::file_chunk) for one member of a multi-file clip.
    fn member_chunk(
        &self,
        id: &str,
        file: u32,
        sha256: &str,
        index: u64,
    ) -> Result<Vec<u8>, SyncError> {
        if file == 0 {
            self.file_chunk(id, sha256, index)
        } else {
            Err(SyncError::Source("The file is unavailable.".into()))
        }
    }
    /// [`file_size`](Self::file_size) for one member of a multi-file clip.
    fn member_size(&self, id: &str, file: u32, sha256: &str) -> Result<u64, SyncError> {
        if file == 0 {
            self.file_size(id, sha256)
        } else {
            Err(SyncError::Source("The file is unavailable.".into()))
        }
    }
    fn device_id(&self) -> String;
    fn device_name(&self) -> String;

    /// Ids among `ids` this device does not exchange with `peer_device_id`.
    /// They are neither advertised nor served to it.
    fn withheld_from(
        &self,
        _peer_device_id: &str,
        _ids: &[String],
    ) -> Result<std::collections::HashSet<String>, SyncError> {
        Ok(std::collections::HashSet::new())
    }

    /// Whether automatic sessions with this peer are paused. A paused device
    /// declines them; a manual send still runs.
    fn auto_sync_paused(&self, _peer_device_id: Option<&str>) -> bool {
        false
    }

    /// Whether this device accepts `item` from `peer_device_id`, dropping the
    /// extra representations it does not. A refused version is skipped like
    /// an LWW loser.
    fn accepts_from(&self, _peer_device_id: &str, _item: &mut SyncItem) -> bool {
        true
    }

    /// The ids among `clips`, live ones this device does not hold, that its own
    /// history limits would delete as soon as they were stored. They are not
    /// asked for, and count as dealt with.
    fn outside_retention(
        &self,
        _peer_device_id: &str,
        _clips: &[ItemSummary],
    ) -> Result<std::collections::HashSet<String>, SyncError> {
        Ok(std::collections::HashSet::new())
    }

    /// Versions stamped from `from_ms` on are about to be asked for. The peer
    /// takes them for delivered even if they never get stored here.
    fn expecting(&self, _from_ms: i64) {}

    /// Clears [`ItemSummary::forms_at`] of each summary with an extra that this
    /// device does not exchange with `peer_device_id`, or a peer would ask for
    /// the missing one in every session.
    fn hide_partial_forms(&self, _peer_device_id: &str, _items: &mut [ItemSummary]) {}

    fn device_profile(&self) -> DeviceProfile {
        DeviceProfile::current()
    }

    /// The relay address this device offers the peer in its hello, token
    /// included; the channel is authenticated to the pairing.
    fn relay_offer(&self) -> Option<String> {
        None
    }

    /// Summaries of everything eligible to sync.
    fn summaries(&self, since_ms: i64) -> Result<Vec<ItemSummary>, SyncError>;

    /// Metadata for local rows named by one received summary page.
    ///
    /// This is deliberately separate from [`summaries`](Self::summaries): the
    /// latter is the immutable set this device advertised to its peer, whereas
    /// this lookup is the current local comparison set for remote offers. A
    /// production implementation must read only the requested metadata and
    /// must not retain a store transaction across network I/O.
    fn local_summaries(&self, ids: &[String]) -> Result<Vec<ItemSummary>, SyncError>;

    /// Full items for the given ids, plaintext. Unknown ids are omitted rather
    /// than erroring.
    fn fetch(&self, ids: &[String]) -> Result<Vec<SyncItem>, SyncError>;

    /// Gives a live item the extra representations `peer_device_id` may have,
    /// plaintext, for a session whose peer reads them.
    fn attach_forms(&self, _peer_device_id: &str, _item: &mut SyncItem) -> Result<(), SyncError> {
        Ok(())
    }

    /// An upper bound on each item's plaintext among `ids`, from local
    /// metadata, so a server can group fetches by size. Ids without a known
    /// size are absent and are fetched one at a time.
    fn stored_sizes(
        &self,
        _ids: &[String],
    ) -> Result<std::collections::HashMap<String, u64>, SyncError> {
        Ok(std::collections::HashMap::new())
    }

    /// Applies a remote item. Returns whether it was stored.
    fn apply(&self, item: SyncItem) -> Result<bool, SyncError>;

    /// Applies a wire batch. Default loops [`apply`](Self::apply); store
    /// backends override to one write transaction.
    fn apply_batch(&self, items: Vec<SyncItem>) -> Result<Vec<bool>, SyncError> {
        items.into_iter().map(|item| self.apply(item)).collect()
    }

    /// One summary page for wire exchange, keyset-paged after `(stamp, id)`.
    ///
    /// `organization_kinds` is what the peer accepts
    /// ([`DeviceProfile::accepted_organization_kinds`]); a source that stores
    /// organization records omits every class above it.
    ///
    /// Default slices [`summaries`](Self::summaries). Store backends override
    /// to a bounded SQLite read so a catch-up round never materialises the
    /// whole history before the first page goes on the wire.
    fn summary_page(
        &self,
        since_ms: i64,
        after_id: Option<&str>,
        limit: usize,
        _organization_kinds: u32,
    ) -> Result<Vec<ItemSummary>, SyncError> {
        let all = self.summaries(since_ms)?;
        let start = match after_id {
            None => 0,
            Some(id) => all
                .iter()
                .position(|summary| summary.item_id.as_str() == id)
                .map(|index| index + 1)
                .unwrap_or(all.len()),
        };
        Ok(all.into_iter().skip(start).take(limit).collect())
    }
}
