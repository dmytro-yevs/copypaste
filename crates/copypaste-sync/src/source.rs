//! The local seam: what the driver is allowed to see of the daemon's history.
//!
//! Nothing here touches the network, and nothing here touches SQLite. It is the
//! contract between the two.

use serde::{Deserialize, Serialize};
use zeroize::Zeroizing;

use super::outcome::SyncError;

// The local side

/// One version of one item, in the plain.
///
/// This is the shape either side of the encryption boundary: what the daemon
/// hands up to be sealed, and what comes back down after opening. `content` is
/// plaintext here and nowhere else — the moment it leaves this process it is
/// ciphertext.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct LocalItem {
    /// Cross-device logical identity. Bound into the AEAD's associated data,
    /// and the conflict target of the upsert. Never a local row primary key
    /// (manifest 05 R-ID-1).
    pub item_id: String,
    /// Plaintext. Empty for a tombstone — see [`LocalItem::deleted`].
    #[serde(with = "payload")]
    pub content: Zeroizing<Vec<u8>>,
    pub content_type: String,
    /// Opaque payload metadata needed to restore a binary value faithfully.
    /// For file payloads this is the validated JSON form of `FileMetadata`.
    /// It is signed before leaving the device and never interpreted here.
    pub payload_metadata: Option<String>,
    /// Version stamp, Unix milliseconds.
    pub created_at: i64,
    /// A tombstone. Carried on the wire and persisted on the receiver
    /// (manifest 05 T-2); a tombstone never carries ciphertext (T-4).
    pub deleted: bool,
    /// The device that produced *this version*. Preserved across hops — never
    /// restamped with the forwarding device, or the ordering's final tie-break
    /// stops being stable.
    pub origin_device_id: String,
    pub source_app_bundle_id: Option<String>,
    pub source_app_name: Option<String>,
    /// The copy's other forms (formatted text, links, an image). Empty on a
    /// tombstone, and on a version read without them.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub representations: Vec<LocalRepresentation>,
    /// The version stamp of the newest copy whose forms are all known; any
    /// form captured before it is gone. `None` when they are not known.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub forms_at: Option<i64>,
}

/// One other form of a copy, in the plain: its shared content type
/// (`copypaste_ipc::content_type`) and its bytes.
#[derive(Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct LocalRepresentation {
    pub content_type: String,
    #[serde(with = "payload")]
    pub bytes: Zeroizing<Vec<u8>>,
    /// The version stamp of the copy it was captured with, 0 when unknown.
    #[serde(default)]
    pub captured_at: i64,
}

/// Clipboard content never reaches a log: only the type and size do.
impl std::fmt::Debug for LocalRepresentation {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        f.debug_struct("LocalRepresentation")
            .field("content_type", &self.content_type)
            .field("bytes", &self.bytes.len())
            .finish()
    }
}

/// The other forms of one version of a clip, as a transport that carries them
/// apart from the clip delivers them.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct VersionRepresentations {
    /// The clip, in provider form.
    pub item_id: String,
    pub created_at: i64,
    pub origin_device_id: String,
    /// The version's content hash: SHA-256 of its payload, lowercase hex.
    /// Empty for a set that was removed with a deleted version: a clip that
    /// outlived the delete is then short of its forms.
    pub content_hash: String,
    pub representations: Vec<LocalRepresentation>,
    /// See [`LocalItem::forms_at`].
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub forms_at: Option<i64>,
}

/// What [`CloudSource::apply_remote`] did with the version it was given.
///
/// `Declined` hands the item back rather than reporting `false`, because the
/// caller needs it again for [`CloudSource::requeue_local_winner`] and that is
/// the branch it usually does not take: returning it is what lets the applied
/// path — every row of a catch-up drain — move the decrypted plaintext instead
/// of copying it speculatively.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub enum Applied {
    /// The remote version won and the local history changed.
    Merged,
    /// The local copy won, or the two were equal on every ordering key. The
    /// local history is unchanged (INV-I1).
    Declined(Box<LocalItem>),
}

/// Where the download has reached, in the order the backend assigns.
///
/// Positions are the backend's own clock in microseconds, never a device's:
/// a row written late, or by a device whose clock is wrong, is still placed
/// after every row the backend accepted before it.
#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct PullCursor {
    /// Position of the last row passed.
    pub position: i64,
    /// The tie-break within `position`.
    pub item_id: Option<String>,
    /// The account whose rows were counted. Another account's cursor says
    /// nothing about this one's rows.
    pub account: String,
    /// Epoch of the key the rows behind the cursor were read with. Rows of a
    /// later epoch were passed unread, so a later key starts over.
    pub epoch: u64,
}

/// The daemon's history, as this driver needs to see it.
///
/// Implementations live over the store. The driver never touches SQLite, and
/// the store never touches the network.
pub trait CloudSource: Send + Sync {
    /// Signed membership is transported separately from clipboard history.
    /// `None` keeps history-only adapters on their existing transport contract.
    fn group_snapshot(&self) -> Result<Option<String>, SyncError> {
        Ok(None)
    }
    /// The roster with its admission signatures, published as a second row
    /// beside the plain one. `None` publishes only the plain row.
    fn group_endorsed(&self) -> Result<Option<String>, SyncError> {
        Ok(None)
    }
    fn apply_group(&self, _device_id: &str, _snapshot: &str) -> Result<(), SyncError> {
        Ok(())
    }
    fn group_sync_allowed(&self) -> bool {
        true
    }
    /// Current space key; `fallback` (the passphrase key) becomes epoch 0
    /// when the application has none. `None` keeps the passphrase key.
    fn space_key(
        &self,
        _fallback: Option<&[u8; 32]>,
    ) -> Result<Option<crate::space::SpaceKey>, SyncError> {
        Ok(None)
    }
    fn rotate_space(&self) -> Result<bool, SyncError> {
        Ok(false)
    }
    fn space_envelopes(&self) -> Result<Vec<crate::space::SpaceEnvelope>, SyncError> {
        Ok(Vec::new())
    }
    fn accept_space_envelopes(
        &self,
        _envelopes: &[crate::space::SpaceEnvelope],
    ) -> Result<bool, SyncError> {
        Ok(false)
    }
    fn space_recovery(&self) -> Result<Option<crate::space::SpaceRecovery>, SyncError> {
        Ok(None)
    }
    fn recover_space(&self, _epoch: u64, _plaintext: &[u8]) -> Result<bool, SyncError> {
        Ok(false)
    }
    fn confirm_space_member(&self, _device_id: &str, _epoch: u64) -> Result<(), SyncError> {
        Ok(())
    }
    fn space_departed(&self) -> Result<(), SyncError> {
        Ok(())
    }
    fn space_notice(&self) -> Result<Option<crate::space::SpaceNotice>, SyncError> {
        Ok(None)
    }
    fn space_noticed(&self) -> Result<(), SyncError> {
        Ok(())
    }
    /// This device's signed announcement of its current space key, for the
    /// account `account`. `None` when the application cannot sign one.
    fn announce_space(
        &self,
        _account: &str,
    ) -> Result<Option<crate::space::SpaceAnnouncement>, SyncError> {
        Ok(None)
    }
    /// What the application makes of these announcements. `None` when it
    /// cannot check them: any later epoch then stops uploads, as before.
    fn verify_space(
        &self,
        _account: &str,
        _announcements: &[crate::space::SpaceAnnouncement],
    ) -> Result<Option<crate::space::SpaceVerdict>, SyncError> {
        Ok(None)
    }
    /// This device's stable id. Stamped onto rows this device uploads.
    fn device_id(&self) -> String;

    /// Local versions with `created_at >= since_ms`, where `since_ms` is
    /// [`CloudSource::upload_floor`] — not the download watermark.
    ///
    /// Inclusive on purpose: re-offering the boundary row costs one idempotent
    /// upsert, and excluding it loses every row that shares the boundary
    /// millisecond.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    fn local_changes_since(&self, since_ms: i64) -> Result<Vec<LocalItem>, SyncError>;

    /// Local versions after an optional upload keyset cursor.
    ///
    /// Sources that have not persisted the tie-break retain the inclusive
    /// timestamp behaviour. Production sources override this with a database
    /// keyset query so a full timestamp bucket cannot stall behind a page cap.
    fn local_changes_after(
        &self,
        since_ms: i64,
        after_item_id: Option<&str>,
    ) -> Result<Vec<LocalItem>, SyncError> {
        let mut items = self.local_changes_since(since_ms)?;
        if let Some(item_id) = after_item_id {
            items.retain(|item| (item.created_at, item.item_id.as_str()) > (since_ms, item_id));
        }
        Ok(items)
    }

    /// Merge one remote version into the local history, reporting what happened
    /// and handing the item back when it was declined.
    ///
    /// Recheck the current local version atomically, preserving its local row id.
    /// Use the shared P2P comparator: timestamp, content hash, deleted, origin.
    /// A timestamp/hash tie chooses the tombstone before comparing origin so
    /// delayed creates cannot resurrect deletions. Maintain FTS in the same
    /// transaction. Providers authenticate rows and enforce clock skew before
    /// applying them; absence from a transit backend never means deletion.
    fn apply_remote(&self, item: LocalItem) -> Result<Applied, SyncError>;

    fn apply_remote_batch(&self, items: Vec<LocalItem>) -> Result<Vec<Applied>, SyncError> {
        items
            .into_iter()
            .map(|item| self.apply_remote(item))
            .collect()
    }

    /// The download cursor. The default value on a first run.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    fn pull_cursor(&self) -> Result<PullCursor, SyncError>;

    /// Upload progress is independent from the download cursor. Advance it
    /// after a complete round to its start time; late peer writes lower it.
    /// A source that keeps none re-offers everything, which upserts absorb.
    fn upload_floor(&self) -> Result<i64, SyncError> {
        Ok(0)
    }

    /// The tie-break half of [`upload_floor`](Self::upload_floor).
    fn upload_floor_item_id(&self) -> Result<Option<String>, SyncError> {
        Ok(None)
    }

    /// Offers again every local version from `floor_ms` on when the floor is
    /// past it. Rows written under a key the space has since replaced are
    /// refused by members that hold the new one; they go up again under it.
    fn lower_upload_floor(&self, _floor_ms: i64) -> Result<(), SyncError> {
        Ok(())
    }

    /// Schedule a local LWW winner for upload after an incoming cloud row was
    /// declined. The default is for sources that cannot preserve a local
    /// version independently of their watermark.
    fn requeue_local_winner(&self, _incoming: &LocalItem) -> Result<bool, SyncError> {
        Ok(false)
    }

    /// Give a clip already here the other forms delivered for its content. Each
    /// replaces only an older one. `true` when the clip here holds newer forms
    /// than the set and was scheduled for upload with them. A source that
    /// keeps no extra forms keeps the default.
    fn attach_representations(&self, _set: VersionRepresentations) -> Result<bool, SyncError> {
        Ok(false)
    }

    /// Persist the download cursor, all of it in one write.
    ///
    /// Must be stored independently of the item rows so that pruning history to
    /// a storage cap cannot move it backwards (INV-N5). Losing it costs
    /// re-pagination, not data.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] for a store failure.
    fn set_pull_cursor(&self, cursor: &PullCursor) -> Result<(), SyncError>;
}

mod payload {
    use base64::{engine::general_purpose::STANDARD, Engine};
    use serde::{Deserialize, Deserializer, Serializer};
    use zeroize::Zeroizing;
    pub fn serialize<S: Serializer>(value: &[u8], serializer: S) -> Result<S::Ok, S::Error> {
        serializer.serialize_str(&STANDARD.encode(value))
    }
    pub fn deserialize<'de, D: Deserializer<'de>>(
        deserializer: D,
    ) -> Result<Zeroizing<Vec<u8>>, D::Error> {
        let encoded = Zeroizing::new(String::deserialize(deserializer)?);
        STANDARD
            .decode(encoded.as_bytes())
            .map(Zeroizing::new)
            .map_err(serde::de::Error::custom)
    }
}
