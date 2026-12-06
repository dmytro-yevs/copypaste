//! Companion rows: a clip's other forms beside the row of its version, whose
//! own format is unchanged.
//!
//! ```text
//! item_id = "reps_" || parent id; content_type = REPRESENTATIONS_CONTENT_TYPE
//! created_at, origin_device_id = the parent version's
//! plaintext = u32_be(header length) || header (JSON) || each form's bytes
//! AAD = "copypaste/v2/cloud-row-aead|3|<len>:<parent id>|<created_at>|<len>:<origin>"
//! ```
//!
//! The AAD binds the forms to one clip and version stamp; the sealed header
//! names the clip's content hash, so they attach only to that exact version.

use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use zeroize::Zeroizing;

use copypaste_sync::LocalRepresentation;

use super::error::CloudCryptoError;
use super::key::SyncKey;
use super::row::{open, seal, versioned_aad, REPRESENTATIONS_AAD_SCHEMA_VERSION};
use super::sealed::MAX_SEALED_OVERHEAD;

/// The `content_type` column of every companion row. A released client reads
/// it as a format-1 type, fails to open the row under the format-1 AAD and
/// skips it as undecryptable, as it skips sealed rows: its history never sees
/// one.
pub const REPRESENTATIONS_CONTENT_TYPE: &str = "application/vnd.copypaste.representations";

/// No generated id holds `_` (UUIDs, `file-import-`, `org-v1-`), so a
/// companion id never names a clip, and it sorts after a UUID it shares a
/// write with.
const ID_PREFIX: &str = "reps_";
/// The `item_id` column's bound.
const MAX_ITEM_ID_CHARS: usize = 128;
const MAX_CONTENT_TYPE_CHARS: usize = 128;
const LENGTH_BYTES: usize = 4;
/// Every entry at its widest, its type escaped once more inside JSON.
const MAX_HEADER_BYTES: usize = 4 * 1024;
const HASH_HEX_CHARS: usize = 64;

// A maximal companion stays within what the transport reads of any row.
const _: () = assert!(LENGTH_BYTES + MAX_HEADER_BYTES <= MAX_SEALED_OVERHEAD);
const _: () = assert!(copypaste_ipc::MAX_REPRESENTATION_BYTES <= copypaste_ipc::MAX_CONTENT_BYTES);

/// The version of a clip a companion row belongs to.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct ParentVersion<'a> {
    pub item_id: &'a str,
    pub created_at: i64,
    pub origin_device_id: &'a str,
}

#[derive(Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
struct Header {
    content_hash: String,
    representations: Vec<Entry>,
}

#[derive(Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
struct Entry {
    content_type: String,
    len: usize,
}

impl Header {
    /// One to [`copypaste_ipc::MAX_REPRESENTATIONS`] non-empty forms, each
    /// type once, within [`copypaste_ipc::MAX_REPRESENTATION_BYTES`] together.
    fn is_bounded(&self) -> bool {
        let types_bounded = self.representations.iter().enumerate().all(|(at, entry)| {
            (1..=MAX_CONTENT_TYPE_CHARS).contains(&entry.content_type.len())
                && entry
                    .content_type
                    .bytes()
                    .all(|byte| byte.is_ascii_graphic())
                && entry.len > 0
                && self.representations[..at]
                    .iter()
                    .all(|earlier| earlier.content_type != entry.content_type)
        });
        let total = self
            .representations
            .iter()
            .try_fold(0usize, |sum, entry| sum.checked_add(entry.len));
        self.content_hash.len() == HASH_HEX_CHARS
            && self
                .content_hash
                .bytes()
                .all(|byte| byte.is_ascii_digit() || (b'a'..=b'f').contains(&byte))
            && (1..=copypaste_ipc::MAX_REPRESENTATIONS).contains(&self.representations.len())
            && types_bounded
            && total.is_some_and(|total| total <= copypaste_ipc::MAX_REPRESENTATION_BYTES)
    }
}

/// The companion row id for the clip `item_id`, or `None` when it would not
/// fit the column.
#[must_use]
pub fn representations_item_id(item_id: &str) -> Option<String> {
    (!item_id.is_empty() && ID_PREFIX.len() + item_id.len() <= MAX_ITEM_ID_CHARS)
        .then(|| format!("{ID_PREFIX}{item_id}"))
}

/// The clip a companion row id names.
#[must_use]
pub fn representations_parent(companion_id: &str) -> Option<&str> {
    companion_id
        .strip_prefix(ID_PREFIX)
        .filter(|parent| !parent.is_empty())
}

/// SHA-256 of a version's payload in lowercase hex: the content hash a store
/// keeps for it.
#[must_use]
pub fn content_hash(payload: &[u8]) -> String {
    hex::encode(Sha256::digest(payload))
}

fn aad(parent: ParentVersion<'_>) -> Vec<u8> {
    let mut aad = versioned_aad(parent.item_id, REPRESENTATIONS_AAD_SCHEMA_VERSION);
    let origin = parent.origin_device_id.as_bytes();
    aad.extend_from_slice(format!("|{}|{}:", parent.created_at, origin.len()).as_bytes());
    aad.extend_from_slice(origin);
    aad
}

/// Seal `representations` for the version `parent` whose payload hashes to
/// `content_hash`. Returns `(nonce_b64, ciphertext_b64)`.
///
/// # Errors
///
/// [`CloudCryptoError::Internal`] for a set outside its bounds, or a
/// plaintext the AEAD refuses.
pub fn seal_representations(
    parent: ParentVersion<'_>,
    content_hash: &str,
    representations: &[LocalRepresentation],
    key: &SyncKey,
) -> Result<(String, String), CloudCryptoError> {
    const UNBOUNDED: CloudCryptoError =
        CloudCryptoError::Internal("the clip's other forms are outside their bounds");
    let header = Header {
        content_hash: content_hash.to_owned(),
        representations: representations
            .iter()
            .map(|rep| Entry {
                content_type: rep.content_type.clone(),
                len: rep.bytes.len(),
            })
            .collect(),
    };
    if !header.is_bounded() {
        return Err(UNBOUNDED);
    }
    let header = serde_json::to_vec(&header).map_err(|_| UNBOUNDED)?;
    let length = u32::try_from(header.len())
        .ok()
        .filter(|_| header.len() <= MAX_HEADER_BYTES)
        .ok_or(UNBOUNDED)?;
    let payload: usize = representations.iter().map(|rep| rep.bytes.len()).sum();
    let mut framed = Zeroizing::new(Vec::with_capacity(LENGTH_BYTES + header.len() + payload));
    framed.extend_from_slice(&length.to_be_bytes());
    framed.extend_from_slice(&header);
    for rep in representations {
        framed.extend_from_slice(&rep.bytes);
    }
    seal(&framed, key, &aad(parent))
}

/// Open a companion row sealed by [`seal_representations`] for `parent`.
/// Returns the parent's content hash and its other forms.
///
/// # Errors
///
/// As [`super::decrypt_row`], and [`CloudCryptoError::Malformed`] for an
/// authentic plaintext whose header does not parse, is out of bounds, or does
/// not account for the bytes after it exactly.
pub fn open_representations(
    ciphertext_b64: &str,
    nonce_b64: &str,
    key: &SyncKey,
    parent: ParentVersion<'_>,
) -> Result<(String, Vec<LocalRepresentation>), CloudCryptoError> {
    let framed = open(ciphertext_b64, nonce_b64, key, &aad(parent))?;
    let length = framed
        .first_chunk::<LENGTH_BYTES>()
        .map(|bytes| u32::from_be_bytes(*bytes) as usize)
        .filter(|length| *length <= MAX_HEADER_BYTES && LENGTH_BYTES + length <= framed.len())
        .ok_or(CloudCryptoError::Malformed)?;
    let header: Header = serde_json::from_slice(&framed[LENGTH_BYTES..LENGTH_BYTES + length])
        .map_err(|_| CloudCryptoError::Malformed)?;
    if !header.is_bounded() {
        return Err(CloudCryptoError::Malformed);
    }
    let mut at = LENGTH_BYTES + length;
    let total: usize = header.representations.iter().map(|entry| entry.len).sum();
    if framed.len() - at != total {
        return Err(CloudCryptoError::Malformed);
    }
    let representations = header
        .representations
        .into_iter()
        .map(|entry| {
            let bytes = Zeroizing::new(framed[at..at + entry.len].to_vec());
            at += entry.len;
            LocalRepresentation {
                content_type: entry.content_type,
                bytes,
            }
        })
        .collect();
    Ok((header.content_hash, representations))
}

#[cfg(test)]
mod tests {
    use super::super::row::decrypt_row;
    use super::super::testkit::{key, ITEM};
    use super::*;

    fn html(bytes: &[u8]) -> LocalRepresentation {
        LocalRepresentation {
            content_type: "text/html".into(),
            bytes: Zeroizing::new(bytes.to_vec()),
        }
    }

    fn parent(item_id: &str, created_at: i64) -> ParentVersion<'_> {
        ParentVersion {
            item_id,
            created_at,
            origin_device_id: "device-a",
        }
    }

    /// The forms open for the version they were sealed for and for no other
    /// clip, stamp or origin, and never as a format-1 row.
    #[test]
    fn a_companion_opens_only_for_its_own_parent_version() {
        let hash = content_hash(b"Hello");
        let reps = [
            html(b"<b>Hello</b>"),
            LocalRepresentation {
                content_type: "image/png".into(),
                bytes: Zeroizing::new(vec![0x89, b'P', b'N', b'G']),
            },
        ];
        let (nonce, ciphertext) =
            seal_representations(parent(ITEM, 1_000), &hash, &reps, &key()).unwrap();

        let (opened_hash, opened) =
            open_representations(&ciphertext, &nonce, &key(), parent(ITEM, 1_000)).unwrap();
        assert_eq!(opened_hash, hash);
        assert_eq!(opened, reps);

        for other in [
            parent("another-item", 1_000),
            parent(ITEM, 1_001),
            ParentVersion {
                origin_device_id: "device-b",
                ..parent(ITEM, 1_000)
            },
        ] {
            assert_eq!(
                open_representations(&ciphertext, &nonce, &key(), other).unwrap_err(),
                CloudCryptoError::AuthFailed,
                "{other:?}"
            );
        }
        let companion = representations_item_id(ITEM).unwrap();
        assert_eq!(representations_parent(&companion), Some(ITEM));
        assert_eq!(
            decrypt_row(&ciphertext, &nonce, &key(), &companion),
            Err(CloudCryptoError::AuthFailed)
        );
    }
}
