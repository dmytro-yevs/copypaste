//! The half of a `CloudSource` that is the same on every host.
//!
//! The desktop daemon and in-process runtime differ only in who guards a round and where
//! device state lives. The upload scan, the truncation bookkeeping and the page
//! merge were written twice, and two copies of the upload floor rules is how
//! the floor comes to mean two things. Nothing here takes a lock or decides
//! when a round may run: it is handed a [`Store`] and answers about rows.

use std::sync::{Arc, Mutex};

use copypaste_core::{AttachedForms, RemoteVersion, Store, StoreSource};
use tracing::warn;

use super::cloud_id;
use super::source::{Applied, LocalItem, LocalRepresentation, VersionRepresentations};
use super::unreadable::{Sweep, UnreadableUploads, UploadFloor};
use super::SyncError;

/// Local versions offered to one push.
///
/// A bound on the query and on the memory one round holds, not on what
/// eventually uploads: the floor does not advance until a round completes, so a
/// larger backlog simply takes several rounds to drain.
pub const UPLOAD_SCAN_LIMIT: i64 = 500;

pub use crate::scan::{Offer, Scan};

/// A device's history, as both hosts' cloud sources read and write it.
pub struct StoreView {
    shared: StoreSource,
    device_id: String,
    last_offer: Mutex<Offer>,
}

impl StoreView {
    #[must_use]
    pub fn new(shared: StoreSource, device_id: String) -> Self {
        Self {
            shared,
            device_id,
            last_offer: Mutex::new(Offer::default()),
        }
    }

    #[must_use]
    pub fn shared(&self) -> &StoreSource {
        &self.shared
    }

    #[must_use]
    pub fn device_id(&self) -> &str {
        &self.device_id
    }

    /// What the last [`StoreView::scan`] was shown.
    #[must_use]
    pub fn offer(&self) -> Offer {
        self.last_offer
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner)
            .clone()
    }

    /// The local versions after a keyset position, in the plain.
    ///
    /// A row that will not open under this device's own key cannot be uploaded
    /// and will not start opening, and holding the floor below it stalls every
    /// later row. So it is skipped, its id recorded, and retried at the head of
    /// the next scan — offered if it opens now, forgotten if it has gone,
    /// counted otherwise (INV-N7). Past the id bound a keyset walk carries the
    /// same guarantee (INV-N7a): that is the second page a scan reads.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    pub fn scan(
        &self,
        store: &Store,
        since_ms: i64,
        after_item_id: Option<&str>,
        started_epoch: u64,
        previously_unreadable: &UnreadableUploads,
    ) -> Result<Scan, SyncError> {
        self.scan_bounded(
            store,
            since_ms,
            after_item_id,
            started_epoch,
            previously_unreadable,
            usize::MAX,
        )
    }

    /// Bound plaintext crossing a native provider boundary while retaining a
    /// resumable keyset for every deferred row. Rows the store withholds from
    /// cloud are passed over without being offered.
    ///
    /// Rows are chosen from their headers and opened one at a time, so a
    /// round holds the budget plus one row rather than a whole scan page.
    pub fn scan_bounded(
        &self,
        store: &Store,
        since_ms: i64,
        after_item_id: Option<&str>,
        started_epoch: u64,
        previously_unreadable: &UnreadableUploads,
        max_bytes: usize,
    ) -> Result<Scan, SyncError> {
        self.scan_loading(
            store,
            since_ms,
            after_item_id,
            started_epoch,
            previously_unreadable,
            max_bytes,
            &mut |id: &str| store.version(id),
        )
    }

    fn scan_loading(
        &self,
        store: &Store,
        since_ms: i64,
        after_item_id: Option<&str>,
        started_epoch: u64,
        previously_unreadable: &UnreadableUploads,
        max_bytes: usize,
        load: &mut Load<'_>,
    ) -> Result<Scan, SyncError> {
        // A record that would not parse lost ids whose rows the floor has
        // already passed. Rescanning from the start is the only way back to
        // them (B2), and it makes the walk redundant for this round.
        let restart = previously_unreadable.reset_floor;
        let (since_ms, after_item_id) = if restart {
            (0, None)
        } else {
            (since_ms, after_item_id)
        };
        let floor = UploadFloor {
            created_at: since_ms,
            item_id: after_item_id.map(str::to_owned),
        };

        let mut unreadable = UnreadableUploads::default();
        let mut items = Vec::new();
        // Rows this device does not sync are passed over like withheld ones.
        let settings = self.shared.settings();

        let retried: Vec<String> = previously_unreadable.ids.iter().cloned().collect();
        if !retried.is_empty() {
            for chunk in retried.chunks(UPLOAD_SCAN_LIMIT as usize) {
                let withheld = store.cloud_withheld_among(chunk).map_err(source_error)?;
                for header in store.version_headers(chunk).map_err(source_error)? {
                    if withheld.contains(&header.id)
                        || !settings.sync_allows(&header.content_type, &[])
                    {
                        continue;
                    }
                    let Some(row) = reload(load, &header, &settings, false)? else {
                        continue;
                    };
                    match self.to_local(&row) {
                        Some(item)
                            if items.iter().map(offered_bytes).sum::<usize>()
                                + offered_bytes(&item)
                                <= max_bytes =>
                        {
                            items.push(item)
                        }
                        Some(_) => {
                            unreadable.track(&row.id);
                        }
                        // A row that is not in the answer at all has been
                        // deleted or pruned; forgetting it is the only correct
                        // outcome, so nothing is done for the absent case.
                        None => {
                            unreadable.track(&row.id);
                        }
                    }
                }
            }
        }

        let carried = (!restart)
            .then(|| previously_unreadable.sweep.clone())
            .flatten();
        if let Some(sweep) = carried {
            let walked = self.walk_left_behind(
                store,
                sweep,
                &floor,
                previously_unreadable,
                &mut unreadable,
                &mut items,
                max_bytes,
                load,
            )?;
            unreadable.sweep = walked;
        }

        let rows = store
            .version_headers_after(since_ms, after_item_id, UPLOAD_SCAN_LIMIT)
            .map_err(source_error)?;
        let mut offer = Offer {
            truncated: rows.len() as i64 >= UPLOAD_SCAN_LIMIT,
            last: rows.last().map_or_else(|| floor.clone(), keyset_of),
            started: floor,
            started_epoch,
        };

        items.reserve(rows.len());
        // The position *before* the row being read, which is where a walk has
        // to resume from to read that row again.
        let mut behind = offer.started.clone();
        let mut bytes = items.iter().map(offered_bytes).sum::<usize>();
        let withheld = withheld(store, &rows)?;
        for header in &rows {
            let row = if !previously_unreadable.ids.contains(&header.id)
                && !withheld.contains(&header.id)
                && settings.sync_allows(&header.content_type, &[])
            {
                reload(load, header, &settings, true)?
            } else {
                None
            };
            if let Some(row) = row {
                match self.to_local(&row) {
                    Some(item) => {
                        if bytes.saturating_add(offered_bytes(&item)) > max_bytes {
                            offer.last = behind.clone();
                            offer.truncated = true;
                            break;
                        }
                        bytes += offered_bytes(&item);
                        items.push(item);
                    }
                    None => {
                        if !unreadable.track(&row.id) {
                            unreadable.sweep_from(&behind);
                        }
                    }
                }
            }
            behind = keyset_of(header);
        }
        unreadable.settle_total();
        if unreadable.total > 0 {
            warn!(
                rows = unreadable.total,
                "some local rows could not be prepared for upload and were not offered"
            );
        }

        *self
            .last_offer
            .lock()
            .unwrap_or_else(std::sync::PoisonError::into_inner) = offer.clone();

        Ok(Scan {
            items,
            offer,
            unreadable,
        })
    }

    /// One page of the walk over rows the id bound had no room for.
    ///
    /// Bounded above by `floor`: everything at or past it belongs to the main
    /// scan, and reading it here would offer the same row twice. Reaching that
    /// boundary — or running out of rows — ends the cycle, which settles the
    /// count and sends the cursor back to `from`. `None` retires the walk: a
    /// cycle that counted nothing has nothing left behind to come back for.
    #[allow(clippy::too_many_arguments)]
    fn walk_left_behind(
        &self,
        store: &Store,
        mut sweep: Sweep,
        floor: &UploadFloor,
        previously_unreadable: &UnreadableUploads,
        found: &mut UnreadableUploads,
        items: &mut Vec<LocalItem>,
        max_bytes: usize,
        load: &mut Load<'_>,
    ) -> Result<Option<Sweep>, SyncError> {
        let settings = self.shared.settings();
        let page = store
            .version_headers_after(
                sweep.next.created_at,
                sweep.next.item_id.as_deref(),
                UPLOAD_SCAN_LIMIT,
            )
            .map_err(source_error)?;
        let mut cycled = page.len() < UPLOAD_SCAN_LIMIT as usize;
        let withheld = withheld(store, &page)?;
        for header in &page {
            let at = keyset_of(header);
            if at > *floor {
                cycled = true;
                break;
            }
            if previously_unreadable.ids.contains(&header.id)
                || withheld.contains(&header.id)
                || !settings.sync_allows(&header.content_type, &[])
            {
                sweep.next = at;
                continue;
            }
            let Some(row) = reload(load, header, &settings, true)? else {
                sweep.next = at;
                continue;
            };
            match self.to_local(&row) {
                Some(item) => {
                    if items.iter().map(offered_bytes).sum::<usize>() + offered_bytes(&item)
                        > max_bytes
                    {
                        return Ok(Some(sweep));
                    }
                    items.push(item);
                }
                None => found.record_walked(&row.id, &mut sweep),
            }
            sweep.next = at;
        }
        if !cycled {
            return Ok(Some(sweep));
        }
        sweep.settled = sweep.seen;
        sweep.seen = 0;
        sweep.next.clone_from(&sweep.from);
        Ok((sweep.settled > 0).then_some(sweep))
    }

    /// Merge a page of remote versions, answering positionally.
    ///
    /// Ids arrive in provider form ([`cloud_id`]); a declined item is handed
    /// back exactly as it came.
    ///
    /// One call into the store for the page: one read of every local version,
    /// then one write transaction. See
    /// [`copypaste_core::sync::apply_remote_versions`].
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    pub fn apply_page(&self, items: Vec<LocalItem>) -> Result<Vec<Applied>, SyncError> {
        self.apply_page_since(items).map(|(applied, _)| applied)
    }

    /// [`StoreView::apply_page`], with the oldest version in the page that
    /// changed anything here. One that is declined can still bring newer forms
    /// for the clip that won, which peers then have to be offered.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    pub fn apply_page_since(
        &self,
        items: Vec<LocalItem>,
    ) -> Result<(Vec<Applied>, Option<i64>), SyncError> {
        if items.is_empty() {
            return Ok((Vec::new(), None));
        }
        let settings = self.shared.settings();
        let (admitted, refused): (Vec<_>, Vec<_>) =
            items.into_iter().enumerate().partition(|(_, item)| {
                settings.sync_allows(&item.content_type, &[&item.origin_device_id])
            });
        if refused.is_empty() {
            return self.merge_page(admitted.into_iter().map(|(_, item)| item).collect());
        }
        let (positions, admitted): (Vec<usize>, Vec<LocalItem>) = admitted.into_iter().unzip();
        let mut answers: Vec<Option<Applied>> = Vec::new();
        answers.resize_with(positions.len() + refused.len(), || None);
        let (merged, changed_since) = self.merge_page(admitted)?;
        for (position, outcome) in positions.into_iter().zip(merged) {
            answers[position] = Some(outcome);
        }
        for (position, item) in refused {
            answers[position] = Some(Applied::Declined(Box::new(item)));
        }
        Ok((answers.into_iter().flatten().collect(), changed_since))
    }

    fn merge_page(&self, items: Vec<LocalItem>) -> Result<(Vec<Applied>, Option<i64>), SyncError> {
        if items.is_empty() {
            return Ok((Vec::new(), None));
        }
        let texts: Vec<Option<String>> = items
            .iter()
            .map(|item| {
                copypaste_ipc::content_type::is_text(&item.content_type)
                    .then(|| String::from_utf8_lossy(&item.content).into_owned())
            })
            .collect();
        let ids: Vec<_> = items
            .iter()
            .map(|item| cloud_id::to_local(&item.item_id, &item.content_type))
            .collect();
        // Copied, not moved: a declined item is handed back whole.
        let settings = self.shared.settings();
        let extras: Vec<(Vec<copypaste_core::Representation>, Option<i64>)> = items
            .iter()
            .map(|item| {
                let mut forms = item
                    .representations
                    .iter()
                    .map(|rep| copypaste_core::Representation {
                        content_type: rep.content_type.clone(),
                        bytes: rep.bytes.clone(),
                        captured_at: rep.captured_at,
                    })
                    .collect();
                let mut forms_at = item.forms_at;
                copypaste_core::representations::retain_allowed(
                    &mut forms,
                    &mut forms_at,
                    |content_type| settings.sync_allows(content_type, &[&item.origin_device_id]),
                );
                (forms, forms_at)
            })
            .collect();
        let versions: Vec<RemoteVersion<'_>> = items
            .iter()
            .zip(&ids)
            .zip(&texts)
            .zip(&extras)
            .map(|(((item, id), text), (forms, forms_at))| RemoteVersion {
                representations: forms,
                forms_at: *forms_at,
                ..remote_version(item, id, text.as_deref())
            })
            .collect();

        let applied = self
            .shared
            .apply_versions(&versions)
            .map_err(|e| SyncError::Source(e.message()))?;
        if applied.stored.len() != items.len() {
            return Err(SyncError::Source(copypaste_core::sync::MSG_STORE));
        }
        let answers = items
            .into_iter()
            .zip(applied.stored)
            .map(|(item, stored)| {
                if stored {
                    Applied::Merged
                } else {
                    Applied::Declined(Box::new(item))
                }
            })
            .collect();
        Ok((answers, applied.changed_since))
    }

    /// The stamp to lower the upload floor to so a declined row's local winner
    /// is republished, or `None` when the local copy is a plain self-echo.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    pub fn requeue_stamp(&self, incoming: &LocalItem) -> Result<Option<i64>, SyncError> {
        let text = copypaste_ipc::content_type::is_text(&incoming.content_type)
            .then(|| String::from_utf8_lossy(&incoming.content));
        let id = cloud_id::to_local(&incoming.item_id, &incoming.content_type);
        copypaste_core::local_winner_stamp(
            self.shared.store(),
            &self.device_id,
            &remote_version(incoming, &id, text.as_deref()),
        )
        .map_err(|e| SyncError::Source(e.message()))
    }

    /// One stored row in the plain, its id in provider form ([`cloud_id`]),
    /// or `None` when it will not open.
    ///
    /// A tombstone has no payload to open, and carries none on the wire either
    /// (manifest 05 T-4).
    fn to_local(&self, row: &copypaste_core::StoredItem) -> Option<LocalItem> {
        let (content, (representations, forms_at)) = if row.deleted {
            Default::default()
        } else {
            (self.shared.open_bytes(row).ok()?, self.forms(&row.id))
        };
        Some(LocalItem {
            representations,
            forms_at,
            origin_device_id: copypaste_core::origin_or(&row.origin_device_id, &self.device_id)
                .to_string(),
            item_id: cloud_id::to_provider(&row.id, &row.content_type).into_owned(),
            content,
            content_type: row.content_type.clone(),
            payload_metadata: self.shared.store().payload_metadata_for_sync(row).ok()?,
            created_at: row.created_at,
            deleted: row.deleted,
            source_app_bundle_id: row.app_bundle_id.clone(),
            source_app_name: row.app_name.clone(),
        })
    }

    /// A live row's other forms this device shares with the account, in the
    /// plain, and their stamp. A row whose forms cannot be read goes without
    /// them rather than not at all; one that will not open is left out, as on
    /// paste.
    fn forms(&self, id: &str) -> (Vec<LocalRepresentation>, Option<i64>) {
        let Ok((forms, forms_at)) = self.shared.shared_forms(id, &[]) else {
            warn!("offering an item without its extra formats");
            return (Vec::new(), None);
        };
        let forms = forms
            .into_iter()
            .map(|rep| LocalRepresentation {
                content_type: rep.content_type,
                bytes: rep.bytes,
                captured_at: rep.captured_at,
            })
            .collect();
        (forms, forms_at)
    }

    /// Give a clip here the other forms delivered for its content.
    /// Organization records carry none, so the provider id is the local one.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    pub fn attach_representations(
        &self,
        set: VersionRepresentations,
    ) -> Result<AttachedForms, SyncError> {
        let extras: Vec<_> = set
            .representations
            .into_iter()
            .map(|rep| copypaste_core::Representation {
                content_type: rep.content_type,
                bytes: rep.bytes,
                captured_at: rep.captured_at,
            })
            .collect();
        self.shared
            .attach_representations(
                &set.item_id,
                set.created_at,
                &set.origin_device_id,
                &set.content_hash,
                &extras,
                set.forms_at,
            )
            .map_err(|e| SyncError::Source(e.message()))
    }
}

/// What one offered item costs the scan's plaintext budget: its payload and
/// its other forms.
fn offered_bytes(item: &LocalItem) -> usize {
    item.representations
        .iter()
        .map(|rep| rep.bytes.len())
        .sum::<usize>()
        .saturating_add(item.content.len())
}

/// Reads one row with its payload; `None` when it has gone since its header.
type Load<'a> =
    dyn FnMut(&str) -> Result<Option<copypaste_core::StoredItem>, copypaste_core::StoreError> + 'a;

/// The row behind `header` as it is now, or `None` when it has gone or left
/// the sync filter. With `in_order`, a row restamped past its header is also
/// `None`: a keyset round must upload in ascending order, and the main scan
/// offers the row again at its new position.
fn reload(
    load: &mut Load<'_>,
    header: &copypaste_core::StoredItem,
    settings: &copypaste_ipc::ConfigData,
    in_order: bool,
) -> Result<Option<copypaste_core::StoredItem>, SyncError> {
    Ok(load(&header.id).map_err(source_error)?.filter(|row| {
        (!in_order || row.created_at <= header.created_at)
            && settings.sync_allows(&row.content_type, &[])
    }))
}

fn keyset_of(row: &copypaste_core::StoredItem) -> UploadFloor {
    UploadFloor {
        created_at: row.created_at,
        item_id: Some(row.id.clone()),
    }
}

/// Where the upload floor may move now that a round has completed.
///
/// Normally the instant the round began — everything older was offered. But
/// when the scan was truncated, only the batch that was *shown* has been
/// offered, so the floor may move no further than its newest stamp; jumping to
/// the round's start would silently drop every row the limit cut off, which is
/// exactly how a large backlog would lose all but its first page.
#[must_use]
pub fn floor_after_round(offer: &Offer, round_started_ms: i64) -> UploadFloor {
    if offer.truncated && offer.last.created_at <= round_started_ms {
        offer.last.clone()
    } else {
        UploadFloor {
            created_at: round_started_ms,
            item_id: None,
        }
    }
}

/// The `LocalItem`/`RemoteVersion` conversion both hosts made identically.
///
/// `item_id` is the local form of the provider's id, and `text` is the lossy
/// decode the caller already made, kept out of here so a page allocates its
/// decodes once. The item's other forms are the caller's to add.
fn remote_version<'a>(
    item: &'a LocalItem,
    item_id: &'a str,
    text: Option<&'a str>,
) -> RemoteVersion<'a> {
    RemoteVersion {
        representations: &[],
        forms_at: None,
        item_id,
        content: text.unwrap_or(""),
        binary_content: (!item.deleted
            && !copypaste_ipc::content_type::is_text(&item.content_type))
        .then_some(item.content.as_slice()),
        payload_metadata: item.payload_metadata.as_deref(),
        content_type: &item.content_type,
        created_at: item.created_at,
        deleted: item.deleted,
        // The cloud row carries no hash — see `RemoteVersion`.
        content_hash: None,
        origin_device_id: &item.origin_device_id,
        app_bundle_id: item.source_app_bundle_id.as_deref(),
        app_name: item.source_app_name.as_deref(),
    }
}

/// The rows a cloud upload must never carry: clips that expire within an hour
/// of creation, their notes and their tombstones.
fn withheld(
    store: &Store,
    rows: &[copypaste_core::StoredItem],
) -> Result<std::collections::HashSet<String>, SyncError> {
    let ids: Vec<String> = rows.iter().map(|row| row.id.clone()).collect();
    store.cloud_withheld_among(&ids).map_err(source_error)
}

fn source_error(e: impl std::fmt::Debug) -> SyncError {
    warn!(error = ?e, "the history database could not be read for a cloud round");
    SyncError::Source(copypaste_core::sync::MSG_STORE)
}

/// Shared so a caller can hand the view out without cloning the store.
pub type SharedStoreView = Arc<StoreView>;

#[cfg(test)]
mod tests {
    use copypaste_core::{IncomingItem, Keyring};
    use zeroize::Zeroizing;

    use super::*;

    const SECRET: [u8; 32] = [3u8; 32];
    const FOREIGN: [u8; 32] = [9u8; 32];

    /// A device, plus the keyring of the device whose rows it cannot open.
    struct Device {
        store: Store,
        here: String,
        keyring: Keyring,
        foreign: Keyring,
    }

    fn device() -> Device {
        let keyring = Keyring::from_secret(&SECRET);
        let store = Store::open_in_memory(&keyring.db_key()).expect("store");
        let here = store.device_identity("here").expect("identity").device_id;
        Device {
            store,
            here,
            keyring,
            foreign: Keyring::from_secret(&FOREIGN),
        }
    }

    impl Device {
        /// A fresh view over the same history. `StoreView` holds no state a
        /// scan reads back, so building one is exactly what a restart leaves:
        /// the persisted record, and nothing else.
        fn view(&self) -> StoreView {
            self.view_with(copypaste_ipc::ConfigData::default())
        }

        fn view_with(&self, settings: copypaste_ipc::ConfigData) -> StoreView {
            let shared = StoreSource::new(
                self.store.clone(),
                Arc::new(Keyring::from_secret(&SECRET)),
                self.here.clone(),
                "here".to_string(),
                settings,
            );
            StoreView::new(shared, self.here.clone())
        }

        /// A row at a fixed keyset position, sealed under this device's key or
        /// under the foreign one. Sealing under `foreign` is what an unreadable
        /// row is: the AEAD fails closed under this device's key. Writing the
        /// same id again with `readable` is the repair, and it deliberately
        /// keeps `created_at` — a repair that moved the row would be found by
        /// the main scan and prove nothing about what is behind the floor.
        fn put(&self, id: &str, created_at: i64, readable: bool) {
            let content = format!("clipboard {id}");
            let key = if readable {
                self.keyring.item_key()
            } else {
                self.foreign.item_key()
            };
            let (nonce, ciphertext) =
                copypaste_core::encrypt(content.as_bytes(), &key, id).expect("seal");
            let hash = copypaste_core::compute_content_hash(content.as_bytes());
            let stored = self
                .store
                .upsert(&IncomingItem {
                    id,
                    content_ciphertext: Some(&ciphertext),
                    nonce: Some(&nonce),
                    content_type: "text",
                    content_hash: &hash,
                    created_at,
                    deleted: false,
                    origin_device_id: "",
                    app_bundle_id: None,
                    app_name: None,
                    pinned: false,
                    pin_order: None,
                    pin_updated_at: 0,
                    search_text: None,
                    payload_metadata: None,
                })
                .expect("upsert");
            assert!(stored, "the dedup index refused {id}");
        }

        /// One round, driven exactly as both adapters drive it: decode the
        /// persisted record, scan from the stored floor, persist what the scan
        /// answered, then commit the floor. The view is rebuilt every time, so
        /// every round in these tests is also a restart.
        fn round(&self, floor: &mut UploadFloor, persisted: &mut Option<String>) -> Vec<String> {
            let view = self.view();
            let previous = UnreadableUploads::decode(persisted.as_deref());
            let (since, after) = if previous.reset_floor {
                (0, None)
            } else {
                (floor.created_at, floor.item_id.clone())
            };
            let scan = view
                .scan(&self.store, since, after.as_deref(), 0, &previous)
                .expect("scan");
            *persisted = Some(scan.unreadable.encode());
            *floor = floor_after_round(&scan.offer, ROUND_STARTED_MS);
            scan.items.into_iter().map(|item| item.item_id).collect()
        }
    }

    /// Well past every row's stamp, so an untruncated round moves the floor to
    /// the round's own start exactly as a live one would.
    const ROUND_STARTED_MS: i64 = 10_000;

    /// B3, reproduced. 600 rows this device cannot open is more than the retry
    /// bound *and* more than one scan page, so the floor passes rows whose ids
    /// were never recorded. Repairing one of those rows afterwards has to end
    /// with it offered: a bounded id set alone cannot promise that, and the
    /// keyset walk is what does.
    #[test]
    fn a_byte_bounded_scan_keeps_the_first_deferred_row_reachable() {
        let d = device();
        for (id, stamp) in [("a", 1000), ("b", 1001), ("c", 1002)] {
            let content = vec![id.as_bytes()[0]; 700];
            let (nonce, ciphertext) =
                copypaste_core::encrypt(&content, &d.keyring.item_key(), id).unwrap();
            d.store
                .insert(copypaste_core::NewItem {
                    id: id.into(),
                    content_ciphertext: ciphertext,
                    nonce,
                    content_type: "text".into(),
                    content_hash: copypaste_core::compute_content_hash(&content),
                    search_text: None,
                    created_at: stamp,
                    app_bundle_id: None,
                    app_name: None,
                    payload_metadata: None,
                })
                .unwrap();
        }
        let view = d.view();
        let first = view
            .scan_bounded(&d.store, 0, None, 0, &UnreadableUploads::default(), 1024)
            .unwrap();
        assert_eq!(first.items.len(), 1);
        assert!(first.offer.truncated);
        let floor = floor_after_round(&first.offer, 9000);
        assert_eq!(floor.item_id.as_deref(), Some("a"));
        let second = view
            .scan_bounded(
                &d.store,
                floor.created_at,
                floor.item_id.as_deref(),
                0,
                &first.unreadable,
                1024,
            )
            .unwrap();
        assert_eq!(second.items[0].item_id, "b");
    }

    /// A page of headers is read, but a payload only for a row the budget is
    /// still deciding about: the offered rows and the first one deferred.
    #[test]
    fn a_byte_bounded_scan_opens_only_the_rows_it_decides_on() {
        let d = device();
        for (id, stamp) in [("a", 1000), ("b", 1001), ("c", 1002), ("d", 1003)] {
            d.put(id, stamp, true);
        }
        let budget = 2 * "clipboard a".len();
        let mut loaded = Vec::new();
        let scan = d
            .view()
            .scan_loading(
                &d.store,
                0,
                None,
                0,
                &UnreadableUploads::default(),
                budget,
                &mut |id: &str| {
                    loaded.push(id.to_owned());
                    d.store.version(id)
                },
            )
            .unwrap();

        let offered: Vec<_> = scan.items.iter().map(|item| item.item_id.clone()).collect();
        assert_eq!(offered, ["a", "b"]);
        assert_eq!(loaded, ["a", "b", "c"]);
        assert!(scan.offer.truncated);
        assert_eq!(scan.offer.last.item_id.as_deref(), Some("b"));
        let public = d
            .view()
            .scan_bounded(&d.store, 0, None, 0, &UnreadableUploads::default(), budget)
            .unwrap();
        assert_eq!(
            (public.offer.truncated, public.offer.last),
            (scan.offer.truncated, scan.offer.last)
        );
    }

    /// A row hard-deleted or restamped between its header and its payload is
    /// passed over and the cursor moves past it; a restamped row is offered
    /// later at its new position, which keeps a round's uploads ascending.
    #[test]
    fn a_row_that_changed_after_its_header_is_passed_over() {
        let d = device();
        for (id, stamp) in [("a", 1000), ("b", 1001), ("c", 1002), ("d", 1003)] {
            d.put(id, stamp, true);
        }
        let scan = d
            .view()
            .scan_loading(
                &d.store,
                0,
                None,
                0,
                &UnreadableUploads::default(),
                usize::MAX,
                &mut |id: &str| match id {
                    "b" => Ok(None),
                    "c" => Ok(d.store.version(id)?.map(|mut row| {
                        row.created_at = 5_000;
                        row
                    })),
                    _ => d.store.version(id),
                },
            )
            .unwrap();

        let offered: Vec<_> = scan.items.iter().map(|item| item.item_id.clone()).collect();
        assert_eq!(offered, ["a", "d"]);
        assert!(!scan.offer.truncated);
        assert_eq!(scan.offer.last.item_id.as_deref(), Some("d"));
        assert_eq!(scan.unreadable.total, 0);
    }

    /// The retry list goes through the same loader, one row at a time.
    #[test]
    fn a_retried_row_is_loaded_through_the_loader() {
        let d = device();
        d.put("a", 1000, true);
        d.put("b", 1001, true);
        let mut previous = UnreadableUploads::default();
        previous.track("a");
        let mut loaded = Vec::new();
        let scan = d
            .view()
            .scan_loading(
                &d.store,
                0,
                None,
                0,
                &previous,
                usize::MAX,
                &mut |id: &str| {
                    loaded.push(id.to_owned());
                    d.store.version(id)
                },
            )
            .unwrap();

        let offered: Vec<_> = scan.items.iter().map(|item| item.item_id.clone()).collect();
        assert_eq!(offered, ["a", "b"]);
        assert_eq!(loaded, ["a", "b"]);
        assert!(scan.unreadable.ids.is_empty());
    }

    #[test]
    fn a_repaired_row_past_the_retry_bound_is_still_offered() {
        let device = device();
        for n in 1..=600 {
            device.put(&format!("row-{n:04}"), n, false);
        }

        let mut floor = UploadFloor::default();
        let mut persisted = None;
        for _ in 0..6 {
            device.round(&mut floor, &mut persisted);
        }
        assert_eq!(
            floor,
            UploadFloor {
                created_at: ROUND_STARTED_MS,
                item_id: None,
            },
            "the floor must still advance, or every later clip stalls behind the backlog"
        );

        device.put("row-0600", 600, true);
        let mut offered = Vec::new();
        for _ in 0..4 {
            offered.extend(device.round(&mut floor, &mut persisted));
            if offered.iter().any(|id| id == "row-0600") {
                break;
            }
        }
        assert!(
            offered.iter().any(|id| id == "row-0600"),
            "a repaired row behind the floor was stranded: {offered:?}"
        );
    }

    /// The other half of the same guarantee: the count settles on the real
    /// number once a cycle has walked the whole backlog, rather than resting at
    /// the retry bound and under-reporting for good.
    #[test]
    fn the_count_settles_on_the_whole_backlog_not_the_retry_bound() {
        let device = device();
        for n in 1..=600 {
            device.put(&format!("row-{n:04}"), n, false);
        }

        let mut floor = UploadFloor::default();
        let mut persisted = None;
        let mut total = 0;
        for _ in 0..8 {
            device.round(&mut floor, &mut persisted);
            total = UnreadableUploads::decode(persisted.as_deref()).total;
        }
        assert_eq!(total, 600);
    }

    /// 300 rows this device cannot open, settled: 256 the id list tracks and
    /// 44 the walk carries. Two rounds are what it takes to count both halves.
    fn a_backlog_just_past_the_bound() -> (Device, UploadFloor, Option<String>) {
        let device = device();
        for n in 1..=300 {
            device.put(&format!("row-{n:04}"), n, false);
        }

        let mut floor = UploadFloor::default();
        let mut persisted = None;
        for _ in 0..2 {
            device.round(&mut floor, &mut persisted);
        }
        let record = UnreadableUploads::decode(persisted.as_deref());
        assert_eq!((record.total, record.ids.len()), (300, 256));
        (device, floor, persisted)
    }

    /// INV-N7b, the over-count. A row the walk finds belongs either to the id
    /// list or to the cycle's count, and repairing tracked rows is what makes
    /// room for it to be taken by both: the round after the repair reported
    /// 244 items for the 200 that were really unreadable.
    #[test]
    fn the_count_never_exceeds_the_rows_that_are_really_unreadable() {
        let (device, mut floor, mut persisted) = a_backlog_just_past_the_bound();
        for n in 1..=100 {
            device.put(&format!("row-{n:04}"), n, true);
        }

        let mut reported = Vec::new();
        for _ in 0..4 {
            device.round(&mut floor, &mut persisted);
            reported.push(UnreadableUploads::decode(persisted.as_deref()).total);
        }
        assert!(
            reported.iter().all(|total| *total <= 200),
            "more items reported than are unreadable: {reported:?}"
        );
        assert_eq!(reported.last(), Some(&200), "{reported:?}");
    }

    /// A cycle that counts nothing retires the walk, and once a repair frees
    /// room that is because the id list took the swept rows over rather than
    /// because they are gone. Retiring must not strand them: the id list is
    /// retried by direct lookup, so one repaired afterwards is still offered.
    #[test]
    fn a_swept_row_the_id_list_took_over_is_still_offered_when_repaired() {
        let (device, mut floor, mut persisted) = a_backlog_just_past_the_bound();
        for n in 1..=100 {
            device.put(&format!("row-{n:04}"), n, true);
        }
        for _ in 0..2 {
            device.round(&mut floor, &mut persisted);
        }
        let record = UnreadableUploads::decode(persisted.as_deref());
        assert_eq!(
            record.sweep, None,
            "the walk had nothing left to come back for"
        );
        assert!(
            record.ids.contains("row-0300"),
            "the swept rows were dropped"
        );

        device.put("row-0300", 300, true);
        let offered = device.round(&mut floor, &mut persisted);
        assert!(
            offered.iter().any(|id| id == "row-0300"),
            "a row handed to the id list was stranded when the walk retired: {offered:?}"
        );
    }

    /// INV-N7b, the stale cycle. A cycle spanning several rounds settles on a
    /// figure for its region, and repairing rows there left that older, larger
    /// figure on screen for the whole of the next cycle: 1,500 reported while
    /// 500 were really unreadable. Every round rebuilds the view, so the low
    /// figures here are read back from a part-walked cycle, not held in memory.
    #[test]
    fn a_repair_between_cycles_is_not_reported_at_the_last_cycles_figure() {
        let device = device();
        for n in 1..=1500 {
            device.put(&format!("row-{n:04}"), n, false);
        }

        let mut floor = UploadFloor::default();
        let mut persisted = None;
        let mut settled = 0;
        for _ in 0..5 {
            device.round(&mut floor, &mut persisted);
            settled = UnreadableUploads::decode(persisted.as_deref()).total;
        }
        assert_eq!(settled, 1500, "a completed cycle must be exact");

        // Rows 1..=256 are the tracked ids; the walk carries the rest. Repairing
        // the first 1,000 rows it carries leaves 500 unreadable.
        for n in 257..=1256 {
            device.put(&format!("row-{n:04}"), n, true);
        }

        let mut reported = Vec::new();
        let mut walked_mid_cycle = false;
        for _ in 0..3 {
            device.round(&mut floor, &mut persisted);
            let record = UnreadableUploads::decode(persisted.as_deref());
            walked_mid_cycle |= record
                .sweep
                .as_ref()
                .is_some_and(|sweep| sweep.next > sweep.from);
            reported.push(record.total);
        }
        assert!(
            reported.iter().all(|total| *total <= 500),
            "more items reported than are unreadable: {reported:?}"
        );
        assert!(
            walked_mid_cycle,
            "no round read back a part-walked cycle: {reported:?}"
        );
        assert_eq!(reported.last(), Some(&500), "{reported:?}");
    }

    /// A restart carries nothing but the persisted record, so the walk's
    /// position has to live in it. 1,500 rows make a cycle span several rounds,
    /// which is the case a restart can lose: a device restarted more often than
    /// a cycle takes would re-read the first page for ever and never reach the
    /// far end. Every round here rebuilds the view, so every round is a restart.
    #[test]
    fn a_restart_between_every_round_still_reaches_the_far_end_of_the_walk() {
        let device = device();
        for n in 1..=1500 {
            device.put(&format!("row-{n:04}"), n, false);
        }

        let mut floor = UploadFloor::default();
        let mut persisted = None;
        for _ in 0..4 {
            device.round(&mut floor, &mut persisted);
        }
        let carried = UnreadableUploads::decode(persisted.as_deref())
            .sweep
            .expect("a backlog past the bound must leave a walk behind");
        assert!(
            carried.next > carried.from,
            "a cycle spanning rounds must persist where it got to: {carried:?}"
        );

        device.put("row-1500", 1500, true);
        let mut offered = Vec::new();
        for _ in 0..8 {
            offered.extend(device.round(&mut floor, &mut persisted));
            if offered.iter().any(|id| id == "row-1500") {
                break;
            }
        }
        assert!(
            offered.iter().any(|id| id == "row-1500"),
            "the far end of the walk was never reached across restarts"
        );
    }

    #[test]
    fn a_truncated_scan_moves_the_floor_no_further_than_what_it_showed() {
        let offer = Offer {
            truncated: true,
            last: UploadFloor {
                created_at: 5_000,
                item_id: Some("item-z".into()),
            },
            ..Offer::default()
        };
        assert_eq!(floor_after_round(&offer, 9_000), offer.last);

        let complete = Offer {
            truncated: false,
            ..offer
        };
        assert_eq!(
            floor_after_round(&complete, 9_000),
            UploadFloor {
                created_at: 9_000,
                item_id: None,
            }
        );
    }

    #[test]
    fn applying_a_cloud_page_preserves_the_capturing_app_metadata() {
        let device = device();
        let view = device.view();

        let applied = view
            .apply_page(vec![LocalItem {
                item_id: "cloud-item".into(),
                content: Zeroizing::new(b"shared text".to_vec()),
                content_type: "text".into(),
                payload_metadata: None,
                created_at: 1_700_000_000_000,
                deleted: false,
                origin_device_id: "device-b".into(),
                source_app_bundle_id: Some("com.todesktop.230313mzl4w4u92".into()),
                source_app_name: Some("Cursor".into()),
                representations: Vec::new(),
                forms_at: None,
            }])
            .unwrap();

        assert_eq!(applied, [Applied::Merged]);
        let stored = device.store.get("cloud-item").unwrap().unwrap();
        assert_eq!(
            stored.app_bundle_id.as_deref(),
            Some("com.todesktop.230313mzl4w4u92")
        );
        assert_eq!(stored.app_name.as_deref(), Some("Cursor"));
    }

    /// A clip's other forms attach only to the version they were captured
    /// with, and then travel with the clip's next upload.
    #[test]
    fn other_forms_attach_only_to_their_version_and_ride_the_next_upload() {
        let device = device();
        let view = device.view();
        let content = b"shared text";
        let applied = view
            .apply_page(vec![LocalItem {
                item_id: "cloud-item".into(),
                content: Zeroizing::new(content.to_vec()),
                content_type: "text".into(),
                payload_metadata: None,
                created_at: 1_700_000_000_000,
                deleted: false,
                origin_device_id: "device-b".into(),
                source_app_bundle_id: None,
                source_app_name: None,
                representations: Vec::new(),
                forms_at: None,
            }])
            .unwrap();
        assert_eq!(applied, [Applied::Merged]);
        let html = vec![LocalRepresentation {
            content_type: "text/html".into(),
            bytes: Zeroizing::new(b"<b>shared</b> text".to_vec()),
            captured_at: 1_700_000_000_000,
        }];
        let set = |payload: &[u8]| VersionRepresentations {
            item_id: "cloud-item".into(),
            created_at: 1_700_000_000_000,
            origin_device_id: "device-b".into(),
            content_hash: copypaste_core::compute_content_hash(payload),
            representations: html.clone(),
            forms_at: None,
        };

        let older = view.attach_representations(set(b"older text")).unwrap();
        assert_eq!(older, AttachedForms::default());
        // Beside text, a picture is still an image to the policy.
        let mut with_picture = set(content);
        with_picture.representations.push(LocalRepresentation {
            content_type: "image/png".into(),
            bytes: Zeroizing::new(b"png".to_vec()),
            captured_at: 1_700_000_000_000,
        });
        with_picture.forms_at = Some(1_700_000_000_000);
        let mut policy = copypaste_ipc::ConfigData::default();
        policy.device_sync.this_device.images = false;
        let filtered = device.view_with(policy);
        let offered = |view: &StoreView| {
            let mut items = view
                .scan(&device.store, 0, None, 0, &UnreadableUploads::default())
                .unwrap()
                .items;
            assert_eq!(items.len(), 1);
            let item = items.remove(0);
            (item.representations, item.forms_at)
        };
        let attached = filtered
            .attach_representations(with_picture.clone())
            .unwrap();
        assert!(attached.changed.is_some());
        assert_eq!(offered(&view), (html.clone(), None));

        let attached = view.attach_representations(with_picture.clone()).unwrap();
        assert!(attached.changed.is_some());
        assert_eq!(
            offered(&view),
            (with_picture.representations, with_picture.forms_at)
        );
        assert_eq!(offered(&filtered), (html, None));
    }

    /// An older version that loses can still say more of the clip's forms; the
    /// peers of this device learn that only when the host hears of it.
    #[test]
    fn forms_taken_from_a_declined_version_are_reported() {
        let device = device();
        let view = device.view();
        let version = |created_at: i64, forms_at: Option<i64>| LocalItem {
            item_id: "cloud-item".into(),
            content: Zeroizing::new(b"shared text".to_vec()),
            content_type: "text".into(),
            payload_metadata: None,
            created_at,
            deleted: false,
            origin_device_id: "device-b".into(),
            source_app_bundle_id: None,
            source_app_name: None,
            representations: Vec::new(),
            forms_at,
        };
        view.apply_page(vec![version(3_000, None)]).unwrap();

        let (applied, changed) = view
            .apply_page_since(vec![version(2_000, Some(2_000))])
            .unwrap();
        assert!(matches!(applied[..], [Applied::Declined(_)]));
        assert_eq!(changed, Some(2_000));
        let (_, changed) = view
            .apply_page_since(vec![version(2_000, Some(2_000))])
            .unwrap();
        assert_eq!(changed, None);
    }

    #[test]
    fn the_device_policy_filters_uploads_and_downloads_without_touching_history() {
        use copypaste_ipc::device_sync::{DeviceSyncSettings, PeerSyncPolicy, SyncContent};
        let device = device();
        device.put("local-text", 100, true);
        let policy = copypaste_ipc::ConfigData {
            device_sync: DeviceSyncSettings {
                this_device: SyncContent {
                    text: false,
                    ..SyncContent::ALL
                },
                devices: [(
                    "device-b".to_string(),
                    PeerSyncPolicy {
                        enabled: false,
                        ..PeerSyncPolicy::default()
                    },
                )]
                .into(),
                ..DeviceSyncSettings::default()
            },
            ..Default::default()
        };
        let view = device.view_with(policy);
        let scan = view
            .scan(&device.store, 0, None, 0, &UnreadableUploads::default())
            .unwrap();
        assert!(scan.items.is_empty());
        assert!(device.store.get("local-text").unwrap().is_some());

        let image = |id: &str, origin: &str| LocalItem {
            item_id: id.into(),
            content: Zeroizing::new(b"png".to_vec()),
            content_type: copypaste_ipc::content_type::IMAGE_PNG.into(),
            payload_metadata: None,
            created_at: 1_700_000_000_000,
            deleted: false,
            origin_device_id: origin.into(),
            source_app_bundle_id: None,
            source_app_name: None,
            representations: Vec::new(),
            forms_at: None,
        };
        let applied = view
            .apply_page(vec![
                image("from-b", "device-b"),
                image("from-c", "device-c"),
            ])
            .unwrap();
        assert!(matches!(applied[0], Applied::Declined(ref item) if item.item_id == "from-b"));
        assert_eq!(applied[1], Applied::Merged);
        assert!(device.store.get("from-b").unwrap().is_none());
    }
}
