//! Field bounds every wire value obeys, and the error that reports a breach.
//! `copypaste-p2p` applies them to whole messages at its decode boundary.

use super::{
    ItemSummary, SyncItem, MAX_CONTENT_BYTES, MAX_CONTENT_TYPE_BYTES, MAX_HASH_BYTES, MAX_ID_BYTES,
};

/// Wire-level failures.
///
/// No variant carries a filesystem path or item content because these strings
/// reach logs and user-facing errors (manifest 05 §4.7).
#[derive(Debug, Clone, PartialEq, Eq, thiserror::Error)]
pub enum ProtocolError {
    /// Fail closed: the two version ranges share no message set.
    #[error("peer speaks sync protocol v{theirs}, this build speaks v{ours}")]
    VersionMismatch { ours: u32, theirs: u32 },

    #[error("message is {bytes} bytes, over the {max}-byte limit")]
    MessageTooLarge { bytes: usize, max: usize },

    #[error("{kind} message carries {count} entries, over the limit of {max}")]
    TooManyEntries {
        kind: &'static str,
        count: usize,
        max: usize,
    },

    #[error("item content is {bytes} bytes, over the {max}-byte limit")]
    ContentTooLarge { bytes: usize, max: usize },

    #[error("items message carries {bytes} content bytes, over the {max}-byte budget")]
    BatchTooLarge { bytes: usize, max: usize },

    #[error("{field} is {len} bytes, over the {max}-byte limit")]
    FieldTooLong {
        field: &'static str,
        len: usize,
        max: usize,
    },

    #[error("{field} is empty")]
    FieldEmpty { field: &'static str },

    #[error("hello message carries an invalid listen address")]
    InvalidListenAddr,

    /// Outbound only; inbound negative timestamps are clamped.
    #[error("{field} is negative")]
    NegativeTimestamp { field: &'static str },

    #[error("pinned and pin_order are inconsistent")]
    InvalidPinState,

    #[error("message could not be encoded: {0}")]
    Encode(String),

    #[error("message could not be decoded: {0}")]
    Decode(String),
}

impl SyncItem {
    /// Apply the wire contract before this version enters an outgoing batch.
    pub fn validate(&self) -> Result<(), ProtocolError> {
        let item = self;
        check_id("item_id", &item.item_id)?;
        check_id("origin_device_id", &item.origin_device_id)?;
        check_len("content_type", &item.content_type, MAX_CONTENT_TYPE_BYTES)?;
        if !item.deleted
            && item.content_type == copypaste_ipc::content_type::FILE
            && item.payload_metadata.is_none()
        {
            return Err(ProtocolError::Decode(
                "file item has no payload metadata".into(),
            ));
        }
        if let Some(metadata) = &item.payload_metadata {
            check_len(
                "payload_metadata",
                metadata,
                copypaste_ipc::MAX_SYNC_METADATA_BYTES,
            )?;
            if item.deleted
                || copypaste_payload::PayloadMetadata::from_json(metadata, &item.content_type)
                    .is_none()
            {
                return Err(ProtocolError::Decode(
                    "item carries invalid payload metadata".into(),
                ));
            }
        }
        check_len("content_hash", &item.content_hash, MAX_HASH_BYTES)?;
        check_timestamp(item.created_at)?;
        check_timestamp(item.pin_updated_at)?;
        check_pin_state(item.pinned, item.pin_order)?;
        if !item.content.is_empty() && !item.binary_content.is_empty() {
            return Err(ProtocolError::Decode(
                "item has both text and binary content".into(),
            ));
        }
        let content_len = item.content.len().saturating_add(item.binary_content.len());
        if content_len > MAX_CONTENT_BYTES {
            return Err(ProtocolError::ContentTooLarge {
                bytes: content_len,
                max: MAX_CONTENT_BYTES,
            });
        }
        if item.deleted && (!item.representations.is_empty() || item.forms_at.is_some()) {
            return Err(ProtocolError::Decode(
                "a tombstone carries extra representations".into(),
            ));
        }
        check_count(
            "representations",
            item.representations.len(),
            copypaste_ipc::MAX_REPRESENTATIONS,
        )?;
        for rep in &item.representations {
            check_len("content_type", &rep.content_type, MAX_CONTENT_TYPE_BYTES)?;
        }
        let extras = item.representation_bytes();
        if extras > copypaste_ipc::MAX_REPRESENTATION_BYTES {
            return Err(ProtocolError::ContentTooLarge {
                bytes: extras,
                max: copypaste_ipc::MAX_REPRESENTATION_BYTES,
            });
        }
        Ok(())
    }

    /// The summed size of this item's extra representations.
    #[must_use]
    pub fn representation_bytes(&self) -> usize {
        self.representations.iter().map(|rep| rep.bytes.len()).sum()
    }
}

pub fn check_summaries(items: &[ItemSummary]) -> Result<(), ProtocolError> {
    for summary in items {
        check_id("item_id", &summary.item_id)?;
        check_id("origin_device_id", &summary.origin_device_id)?;
        check_len("content_hash", &summary.content_hash, MAX_HASH_BYTES)?;
        check_timestamp(summary.created_at)?;
        check_timestamp(summary.pin_updated_at)?;
        check_pin_state(summary.pinned, summary.pin_order)?;
    }
    Ok(())
}

pub fn check_count(kind: &'static str, count: usize, max: usize) -> Result<(), ProtocolError> {
    if count > max {
        return Err(ProtocolError::TooManyEntries { kind, count, max });
    }
    Ok(())
}

/// Empty identifiers could silently match nothing or everything downstream.
pub fn check_id(field: &'static str, value: &str) -> Result<(), ProtocolError> {
    if value.is_empty() {
        return Err(ProtocolError::FieldEmpty { field });
    }
    check_len(field, value, MAX_ID_BYTES)
}

pub fn check_len(field: &'static str, value: &str, max: usize) -> Result<(), ProtocolError> {
    if value.len() > max {
        return Err(ProtocolError::FieldTooLong {
            field,
            len: value.len(),
            max,
        });
    }
    Ok(())
}

fn check_timestamp(created_at: i64) -> Result<(), ProtocolError> {
    if created_at < 0 {
        return Err(ProtocolError::NegativeTimestamp {
            field: "created_at",
        });
    }
    Ok(())
}

fn check_pin_state(pinned: bool, pin_order: Option<f64>) -> Result<(), ProtocolError> {
    if pin_order.is_some_and(|order| !order.is_finite()) || (pinned != pin_order.is_some()) {
        return Err(ProtocolError::InvalidPinState);
    }
    Ok(())
}
