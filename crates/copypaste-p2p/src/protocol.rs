//! Wire data for one authenticated peer connection; sync orchestration lives in
//! [`crate::sync`].
//!
//! [`SyncItem::content`] is plaintext inside the Noise channel. The sender's
//! ciphertext is sealed under a device-local key with the item id in its AEAD,
//! so forwarding it would produce data the receiver cannot open. Nothing in
//! this module should reach disk or a log.
//!
//! Item payloads, text and binary alike, travel as raw bytes after a JSON
//! metadata header in one binary items envelope; other messages are JSON.
//! Items, summaries and their bounds are `copypaste-sync-model`'s, re-exported.

use serde::{Deserialize, Serialize};

use crate::DeviceProfile;

mod codec;
mod items;

pub(crate) use codec::validate_device_profile;
pub use copypaste_sync_model::protocol::{
    content_hash, content_hash_bytes, plaintext_content_hash, ItemSummary, ProtocolError, SyncItem,
    FILE_CHUNK_BYTES, FILE_RANGE_UNSUPPORTED, MAX_CONTENT_BYTES, MAX_CONTENT_TYPE_BYTES,
    MAX_DEVICE_NAME_BYTES, MAX_HASH_BYTES, MAX_ID_BYTES, MAX_ITEMS_PER_MESSAGE,
    MAX_ITEM_BYTES_PER_MESSAGE, MAX_LISTEN_ADDR_BYTES, MAX_MESSAGE_BYTES, MAX_OFFER_ITEMS,
    MAX_REQUEST_IDS_PER_MESSAGE, MAX_SUMMARIES_PER_MESSAGE, MAX_SUMMARY_PAGES_PER_SESSION,
    MIN_PROTOCOL_VERSION, PROTOCOL_VERSION,
};

/// The message sets one side speaks. Every versioned message states its
/// sender's range: `protocol_version` carries `min` and `max_protocol_version`
/// carries `max` when it differs, so a single-version range is the v11 wire
/// form unchanged and a released v11 build accepts any range starting at 11.
/// Versioned messages must stay readable by every version in the range; only
/// what follows them may depend on the negotiated version. An offer's sender
/// learns the receiver's newest version from its request; a file request gets
/// no versioned reply, so only its receiver learns both ranges.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) struct VersionRange {
    pub(crate) min: u32,
    pub(crate) max: u32,
}

impl VersionRange {
    pub(crate) const SUPPORTED: Self = Self {
        min: MIN_PROTOCOL_VERSION,
        max: PROTOCOL_VERSION,
    };

    /// The range a received message states.
    pub(crate) fn from_wire(protocol_version: u32, max_protocol_version: Option<u32>) -> Self {
        Self {
            min: protocol_version,
            max: max_protocol_version.unwrap_or(protocol_version),
        }
    }

    /// The `max_protocol_version` a message stating this range carries.
    pub(crate) fn wire_max(self) -> Option<u32> {
        (self.max != self.min).then_some(self.max)
    }

    /// The newest version both sides speak. No common version is a clear error
    /// rather than a degraded session.
    pub(crate) fn negotiate(self, peer: Self) -> Result<u32, ProtocolError> {
        let version = self.max.min(peer.max);
        if version < self.min.max(peer.min) {
            return Err(ProtocolError::VersionMismatch {
                ours: self.max,
                theirs: peer.max,
            });
        }
        Ok(version)
    }
}

fn is_first_file(file: &u32) -> bool {
    *file == 0
}

/// One message on the wire.
#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(tag = "t", rename_all = "snake_case")]
pub enum SyncMessage {
    Group {
        protocol_version: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
        snapshot: crate::group::GroupSnapshot,
        /// Signed admissions of the members in `snapshot`. Older versions
        /// skip the field and accept members without them.
        #[serde(default, skip_serializing_if = "Vec::is_empty")]
        endorsements: Vec<crate::group::Endorsement>,
    },
    /// A bounded application-level liveness probe. It is sent only after the
    /// Noise handshake authenticated the pairing and never enters sync.
    Probe {
        protocol_version: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
        nonce: u64,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        profile: Option<DeviceProfile>,
    },
    /// Echoes exactly one authenticated [`Self::Probe`] nonce.
    ProbeAck {
        protocol_version: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
        nonce: u64,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        profile: Option<DeviceProfile>,
    },
    Hello {
        protocol_version: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
        device_id: String,
        device_name: String,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        profile: Option<DeviceProfile>,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        listen_addr: Option<String>,
        #[serde(default)]
        since_ms: i64,
        /// The sender's relay address, token included, offered to a paired
        /// device that has none. Older peers ignore the field.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        relay: Option<String>,
        /// [`crate::sync::EXCHANGE_REVISION`] of the sender's build; older
        /// builds leave it out.
        #[serde(default, skip_serializing_if = "is_zero")]
        exchange_revision: u32,
    },
    /// Opens a manual send: the chosen versions, outside any session cursor.
    Offer {
        protocol_version: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
        device_id: String,
        items: Vec<ItemSummary>,
    },
    Summary {
        items: Vec<ItemSummary>,
        /// More pages follow from this peer. Both sides exchange one page per
        /// turn, so a large history cannot fill the channel before either end
        /// reads.
        more: bool,
    },
    Request {
        item_ids: Vec<String>,
        /// The newest version the requester speaks, answering an offer, whose
        /// sender has no other way to learn it. Older peers ignore the field.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
    },
    /// Encoded only as the binary items envelope, never as JSON.
    #[serde(skip)]
    Items {
        items: Vec<SyncItem>,
    },
    /// Explicit file retrieval, on a separate authenticated connection.
    FileRequest {
        protocol_version: u32,
        #[serde(default, skip_serializing_if = "Option::is_none")]
        max_protocol_version: Option<u32>,
        item_id: String,
        sha256: String,
        /// The offered file size, used to bound every requested chunk index.
        size: u64,
        /// The first chunk to send. A non-zero index resumes a transfer;
        /// peers without resume refuse it with [`FILE_RANGE_UNSUPPORTED`].
        index: u64,
        /// The member of a multi-file clip. Omitted for the first or only
        /// file, so the request stays readable by older peers.
        #[serde(default, skip_serializing_if = "is_first_file")]
        file: u32,
    },
    FileChunk {
        index: u64,
        bytes: Vec<u8>,
    },
    FileUnavailable {
        reason: String,
    },
    FileChecksum {
        sha256: String,
    },
    Done,
}

impl SyncMessage {
    /// A short name for this variant, for error messages and tracing. Never
    /// includes any field value.
    pub fn kind(&self) -> &'static str {
        match self {
            Self::Group { .. } => "group",
            Self::Probe { .. } => "probe",
            Self::ProbeAck { .. } => "probe_ack",
            Self::Hello { .. } => "hello",
            Self::Offer { .. } => "offer",
            Self::Summary { .. } => "summary",
            Self::Request { .. } => "request",
            Self::Items { .. } => "items",
            Self::Done => "done",
            Self::FileRequest { .. } => "file_request",
            Self::FileChunk { .. } => "file_chunk",
            Self::FileUnavailable { .. } => "file_unavailable",
            Self::FileChecksum { .. } => "file_checksum",
        }
    }
}

#[allow(clippy::trivially_copy_pass_by_ref)]
fn is_zero(value: &u32) -> bool {
    *value == 0
}

#[cfg(test)]
mod tests {
    use super::*;

    const fn range(min: u32, max: u32) -> VersionRange {
        VersionRange { min, max }
    }

    #[test]
    fn overlapping_ranges_agree_on_the_newest_common_version() {
        // A released v11 build states `protocol_version` alone.
        let released = VersionRange::from_wire(11, None);
        assert_eq!(range(11, 12).negotiate(released), Ok(11));
        assert_eq!(released.negotiate(range(11, 12)), Ok(11));
        assert_eq!(range(11, 12).negotiate(range(12, 14)), Ok(12));
        assert_eq!(range(11, 14).negotiate(range(12, 13)), Ok(13));
    }

    #[test]
    fn ranges_without_a_common_version_fail_closed() {
        assert_eq!(
            range(12, 13).negotiate(range(11, 11)),
            Err(ProtocolError::VersionMismatch {
                ours: 13,
                theirs: 11
            })
        );
        assert_eq!(
            range(11, 11).negotiate(range(12, 13)),
            Err(ProtocolError::VersionMismatch {
                ours: 11,
                theirs: 13
            })
        );
        assert!(range(11, 12).negotiate(range(12, 11)).is_err());
    }
}
