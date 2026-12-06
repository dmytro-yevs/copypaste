//! Sealed rows: a format-1 row's plaintext metadata, sealed with its payload.
//!
//! ```text
//! content_type column = SEALED_CONTENT_TYPE; metadata and source-app columns = NULL
//! v2 = u32_be(header len) || header (JSON) || payload, AAD "…|2|<len>:<item_id>"
//! v3 = v2 header || u32_be(payload len) || payload || zeros, AAD "…|3|<len>:<row id>"
//! ```
//!
//! v3 rows, under an opaque [`super::row_id`], are padded to a size bucket. The
//! signature covers the marker and the ciphertext, so a sealed row cannot be
//! relabelled as format 1; tombstones stay format 1. Older clients fail to open
//! a format they do not know and skip it as undecryptable.

use serde::{Deserialize, Serialize};
use zeroize::Zeroizing;

use super::error::CloudCryptoError;
use super::key::SyncKey;
use super::row::{open, seal, versioned_aad, PADDED_AAD_SCHEMA_VERSION, SEALED_AAD_SCHEMA_VERSION};

/// The `content_type` column of every sealed row.
pub const SEALED_CONTENT_TYPE: &str = "application/vnd.copypaste.sealed";

/// Longest framed header: payload metadata at its cap with every character
/// escaped once more inside the JSON string, plus the short fields.
pub const MAX_SEALED_HEADER_BYTES: usize = 2 * copypaste_ipc::MAX_SYNC_METADATA_BYTES + 4 * 1024;

const LENGTH_BYTES: usize = 4;

/// Most bytes padding adds to a framed row below 8 MiB: Padmé rounds such a
/// length to a multiple of 128 KiB at most.
pub const MAX_PADDING_BYTES: usize = 128 * 1024;

/// Most plaintext bytes a sealed row adds to its payload.
pub const MAX_SEALED_OVERHEAD: usize =
    2 * LENGTH_BYTES + MAX_SEALED_HEADER_BYTES + MAX_PADDING_BYTES;

/// Below 4 KiB, where short secrets live, lengths round up to 256 bytes.
const SMALL_ROW_BYTES: usize = 4 * 1024;
const SMALL_STEP_BYTES: usize = 256;

/// The size bucket of a framed plaintext: 256-byte steps up to 4 KiB, then
/// Padmé, which leaks O(log log n) bits of the length and adds at most 12 %.
fn padded_len(len: usize) -> Option<usize> {
    if len <= SMALL_ROW_BYTES {
        return Some(len.max(1).div_ceil(SMALL_STEP_BYTES) * SMALL_STEP_BYTES);
    }
    let exponent = usize::BITS - 1 - len.leading_zeros();
    let exponent_bits = u32::BITS - exponent.leading_zeros();
    let mask = (1usize << (exponent - exponent_bits)) - 1;
    Some(len.checked_add(mask)? & !mask)
}

/// The columns a format-1 row carries in the clear, as the header holds them.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SealedMetadata {
    pub content_type: String,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub payload_metadata: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub source_app_bundle_id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub source_app_name: Option<String>,
}

impl SealedMetadata {
    /// The bounds the schema puts on the plaintext columns, which can no
    /// longer see these values.
    #[must_use]
    pub fn is_bounded(&self) -> bool {
        fn chars(value: &str, max: usize) -> bool {
            (1..=max).contains(&value.chars().count())
        }
        chars(&self.content_type, 128)
            && self.content_type != SEALED_CONTENT_TYPE
            && self.payload_metadata.as_deref().is_none_or(|metadata| {
                (1..=copypaste_ipc::MAX_SYNC_METADATA_BYTES).contains(&metadata.len())
            })
            && self
                .source_app_bundle_id
                .as_deref()
                .is_none_or(|id| chars(id, 255))
            && self
                .source_app_name
                .as_deref()
                .is_none_or(|name| chars(name, 120))
    }
}

/// Seal `payload` and its metadata for `item_id`. Returns
/// `(nonce_b64, ciphertext_b64)`, as [`super::encrypt_row`] does.
///
/// # Errors
///
/// [`CloudCryptoError::Internal`] for metadata outside the column bounds, or
/// a plaintext the AEAD refuses.
pub fn seal_item(
    metadata: &SealedMetadata,
    payload: &[u8],
    key: &SyncKey,
    item_id: &str,
) -> Result<(String, String), CloudCryptoError> {
    seal_framed(metadata, payload, key, item_id, false)
}

/// As [`seal_item`], padded to a size bucket, for a row stored under the opaque
/// `row_id`.
///
/// # Errors
///
/// As [`seal_item`].
pub fn seal_padded_item(
    metadata: &SealedMetadata,
    payload: &[u8],
    key: &SyncKey,
    row_id: &str,
) -> Result<(String, String), CloudCryptoError> {
    seal_framed(metadata, payload, key, row_id, true)
}

fn seal_framed(
    metadata: &SealedMetadata,
    payload: &[u8],
    key: &SyncKey,
    id: &str,
    padded: bool,
) -> Result<(String, String), CloudCryptoError> {
    const UNBOUNDED: CloudCryptoError =
        CloudCryptoError::Internal("row metadata is outside its bounds");
    if !metadata.is_bounded() {
        return Err(UNBOUNDED);
    }
    let header = serde_json::to_vec(metadata).map_err(|_| UNBOUNDED)?;
    let length = u32::try_from(header.len())
        .ok()
        .filter(|_| header.len() <= MAX_SEALED_HEADER_BYTES)
        .ok_or(UNBOUNDED)?;
    let unpadded = LENGTH_BYTES + header.len() + usize::from(padded) * LENGTH_BYTES + payload.len();
    let total = if padded {
        padded_len(unpadded).ok_or(UNBOUNDED)?
    } else {
        unpadded
    };
    let mut framed = Zeroizing::new(Vec::with_capacity(total));
    framed.extend_from_slice(&length.to_be_bytes());
    framed.extend_from_slice(&header);
    if padded {
        let payload_len = u32::try_from(payload.len()).map_err(|_| UNBOUNDED)?;
        framed.extend_from_slice(&payload_len.to_be_bytes());
    }
    framed.extend_from_slice(payload);
    framed.resize(total, 0);
    let version = if padded {
        PADDED_AAD_SCHEMA_VERSION
    } else {
        SEALED_AAD_SCHEMA_VERSION
    };
    seal(&framed, key, &versioned_aad(id, version))
}

/// Open a row sealed by [`seal_item`] under the same key and `item_id`.
///
/// # Errors
///
/// As [`super::decrypt_row`], and [`CloudCryptoError::Malformed`] for an
/// authentic plaintext whose header does not parse or is out of bounds.
pub fn open_item(
    ciphertext_b64: &str,
    nonce_b64: &str,
    key: &SyncKey,
    item_id: &str,
) -> Result<(SealedMetadata, Zeroizing<Vec<u8>>), CloudCryptoError> {
    open_framed(ciphertext_b64, nonce_b64, key, item_id, false)
}

/// Open a row sealed by [`seal_padded_item`] under the same key and `row_id`.
///
/// # Errors
///
/// As [`open_item`], and [`CloudCryptoError::Malformed`] when the payload
/// length overruns the plaintext or the padding is not zeros.
pub fn open_padded_item(
    ciphertext_b64: &str,
    nonce_b64: &str,
    key: &SyncKey,
    row_id: &str,
) -> Result<(SealedMetadata, Zeroizing<Vec<u8>>), CloudCryptoError> {
    open_framed(ciphertext_b64, nonce_b64, key, row_id, true)
}

fn open_framed(
    ciphertext_b64: &str,
    nonce_b64: &str,
    key: &SyncKey,
    id: &str,
    padded: bool,
) -> Result<(SealedMetadata, Zeroizing<Vec<u8>>), CloudCryptoError> {
    let version = if padded {
        PADDED_AAD_SCHEMA_VERSION
    } else {
        SEALED_AAD_SCHEMA_VERSION
    };
    let mut framed = open(ciphertext_b64, nonce_b64, key, &versioned_aad(id, version))?;
    let length = framed
        .first_chunk::<LENGTH_BYTES>()
        .map(|bytes| u32::from_be_bytes(*bytes) as usize)
        .filter(|length| {
            *length <= MAX_SEALED_HEADER_BYTES && LENGTH_BYTES + length <= framed.len()
        })
        .ok_or(CloudCryptoError::Malformed)?;
    let metadata: SealedMetadata =
        serde_json::from_slice(&framed[LENGTH_BYTES..LENGTH_BYTES + length])
            .map_err(|_| CloudCryptoError::Malformed)?;
    if !metadata.is_bounded() {
        return Err(CloudCryptoError::Malformed);
    }
    let mut start = LENGTH_BYTES + length;
    if padded {
        let payload_len = framed
            .get(start..start + LENGTH_BYTES)
            .and_then(|bytes| <[u8; LENGTH_BYTES]>::try_from(bytes).ok())
            .map(|bytes| u32::from_be_bytes(bytes) as usize)
            .ok_or(CloudCryptoError::Malformed)?;
        start += LENGTH_BYTES;
        let end = start
            .checked_add(payload_len)
            .filter(|end| *end <= framed.len())
            .ok_or(CloudCryptoError::Malformed)?;
        if framed[end..].iter().any(|byte| *byte != 0) {
            return Err(CloudCryptoError::Malformed);
        }
        framed.truncate(end);
    }
    framed.drain(..start);
    Ok((metadata, framed))
}

#[cfg(test)]
mod tests {
    use super::super::row::{decrypt_row, encrypt_row};
    use super::super::testkit::{key, ITEM};
    use super::*;

    const SHA256: &str = "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08";

    fn metadata() -> SealedMetadata {
        SealedMetadata {
            content_type: "file".into(),
            payload_metadata: Some(format!(
                r#"{{"privacy":{{"secret":true}},"file":{{"filename":"payroll.pdf","mime_type":"application/pdf","transfer":{{"size_bytes":4,"sha256":"{SHA256}"}}}}}}"#
            )),
            source_app_bundle_id: Some("com.example.mail".into()),
            source_app_name: Some("Example Mail".into()),
        }
    }

    #[test]
    fn metadata_and_payload_round_trip_and_nothing_is_readable_on_the_wire() {
        let (nonce, ciphertext) = seal_item(&metadata(), b"%PDF", &key(), ITEM).unwrap();
        let (opened, payload) = open_item(&ciphertext, &nonce, &key(), ITEM).unwrap();
        assert_eq!(opened, metadata());
        assert_eq!(payload.as_slice(), b"%PDF");
        let wire = format!("{nonce}{ciphertext}");
        for needle in ["payroll", "application", "Example Mail", "secret", SHA256] {
            assert!(!wire.contains(needle), "{needle} is on the wire");
        }
    }

    #[test]
    fn the_two_formats_never_open_as_each_other() {
        // What a 0.1.4 client does with a sealed row: verify, then fail to
        // open it under the format-1 AAD, and skip it.
        let (nonce, ciphertext) = seal_item(&metadata(), b"x", &key(), ITEM).unwrap();
        assert_eq!(
            decrypt_row(&ciphertext, &nonce, &key(), ITEM),
            Err(CloudCryptoError::AuthFailed)
        );
        let (nonce, ciphertext) = encrypt_row(b"x", &key(), ITEM).unwrap();
        assert_eq!(
            open_item(&ciphertext, &nonce, &key(), ITEM).unwrap_err(),
            CloudCryptoError::AuthFailed
        );
    }

    #[test]
    fn padded_rows_show_only_a_size_bucket_and_older_readers_refuse_them() {
        let text = SealedMetadata {
            content_type: "text".into(),
            payload_metadata: None,
            source_app_bundle_id: None,
            source_app_name: None,
        };
        let (_, pin) = seal_padded_item(&text, b"1234", &key(), ITEM).unwrap();
        let (nonce, password) =
            seal_padded_item(&text, b"correct horse battery staple", &key(), ITEM).unwrap();
        assert_eq!(pin.len(), password.len());
        let (_, opened) = open_padded_item(&password, &nonce, &key(), ITEM).unwrap();
        assert_eq!(opened.as_slice(), b"correct horse battery staple");
        assert_eq!(
            open_item(&password, &nonce, &key(), ITEM).unwrap_err(),
            CloudCryptoError::AuthFailed
        );
        let largest = copypaste_ipc::MAX_CONTENT_BYTES + MAX_SEALED_HEADER_BYTES + 2 * LENGTH_BYTES;
        assert!(padded_len(largest).unwrap() - largest <= MAX_PADDING_BYTES);
    }

    #[test]
    fn sealed_metadata_cannot_be_moved_to_another_item() {
        let (nonce, ciphertext) = seal_item(&metadata(), b"x", &key(), ITEM).unwrap();
        assert_eq!(
            open_item(&ciphertext, &nonce, &key(), "another-item").unwrap_err(),
            CloudCryptoError::AuthFailed
        );
    }

    #[test]
    fn metadata_outside_the_column_bounds_is_never_sealed() {
        let cases: [fn(&mut SealedMetadata); 7] = [
            |m| m.content_type.clear(),
            |m| m.content_type = "x".repeat(129),
            |m| m.content_type = SEALED_CONTENT_TYPE.into(),
            |m| m.payload_metadata = Some(String::new()),
            |m| m.payload_metadata = Some("x".repeat(copypaste_ipc::MAX_SYNC_METADATA_BYTES + 1)),
            |m| m.source_app_bundle_id = Some("x".repeat(256)),
            |m| m.source_app_name = Some(String::new()),
        ];
        for break_it in cases {
            let mut bad = metadata();
            break_it(&mut bad);
            assert!(seal_item(&bad, b"", &key(), ITEM).is_err(), "{bad:?}");
        }
    }

    #[test]
    fn the_largest_header_fits_its_bound() {
        let widest = SealedMetadata {
            content_type: "\u{1}".repeat(128),
            payload_metadata: Some("\"".repeat(copypaste_ipc::MAX_SYNC_METADATA_BYTES)),
            source_app_bundle_id: Some("\u{1}".repeat(255)),
            source_app_name: Some("\u{1}".repeat(120)),
        };
        let (nonce, ciphertext) = seal_item(&widest, b"", &key(), ITEM).unwrap();
        assert_eq!(
            open_item(&ciphertext, &nonce, &key(), ITEM).unwrap().0,
            widest
        );
    }

    #[test]
    fn an_authentic_plaintext_with_a_bad_header_is_malformed() {
        let header = |json: &str| {
            let mut framed = (json.len() as u32).to_be_bytes().to_vec();
            framed.extend_from_slice(json.as_bytes());
            framed
        };
        let mut too_long = header(r#"{"content_type":"text"}"#);
        too_long[3] += 1;
        for framed in [
            Vec::new(),
            vec![0, 0, 0],
            u32::MAX.to_be_bytes().to_vec(),
            too_long,
            header("not json"),
            header(r#"{"content_type":"text","future":true}"#),
            header(r#"{"content_type":""}"#),
        ] {
            let aad = versioned_aad(ITEM, SEALED_AAD_SCHEMA_VERSION);
            let (nonce, ciphertext) = seal(&framed, &key(), &aad).unwrap();
            assert_eq!(
                open_item(&ciphertext, &nonce, &key(), ITEM).unwrap_err(),
                CloudCryptoError::Malformed,
                "{framed:?}"
            );
        }
    }
}
