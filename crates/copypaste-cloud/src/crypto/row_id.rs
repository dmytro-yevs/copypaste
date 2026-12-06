//! Opaque row ids: content-derived item ids, the same in every account, under
//! deterministic authenticated encryption with a key of the space epoch.
//!
//! ```text
//! row id = "Z_" || base64url(nonce || XChaCha20-Poly1305(id key, nonce, encoded id))
//! nonce = HMAC-SHA256(nonce key, encoded id)[..24]; encoded id = tag || bytes
//! ```
//!
//! Equal ids give equal row ids within an epoch, so an upsert still replaces
//! its row; the server learns only that equality. The reader recovers the item
//! id, so a tombstone needs no payload to name what it deletes. A companion id
//! flags its clip's tag ([`COMPANION`]), so it fits where its clip's id fits.

use base64::engine::general_purpose::URL_SAFE_NO_PAD as B64URL;
use base64::Engine as _;
use chacha20poly1305::{
    aead::{Aead, KeyInit, Payload},
    Key, XChaCha20Poly1305, XNonce,
};
use hkdf::Hkdf;
use hmac::{Hmac, Mac};
use sha2::Sha256;
use zeroize::Zeroizing;

use super::error::CloudCryptoError;
use super::key::{SyncKey, KEY_LEN};
use super::representations::{representations_item_id, representations_parent};
use super::row::{NONCE_LEN, TAG_LEN};

/// Marks a row id. Item ids are lowercase or contain no underscore here, so
/// the signed id alone selects how a row is read.
pub const ROW_ID_PREFIX: &str = "Z_";

const INFO_NONCE: &[u8] = b"copypaste/v3/cloud-row-id/nonce-hmac-sha256";
const INFO_CIPHER: &[u8] = b"copypaste/v3/cloud-row-id/xchacha20poly1305";
const AAD: &[u8] = b"copypaste/v3/cloud-row-id";
/// The provider form of organization ids (`copypaste_sync::cloud_id`).
const ORGANIZATION_PREFIX: &str = "org-v1-";
const MAX_ROW_ID_LEN: usize = 128;

const RAW: u8 = 0;
const UUID: u8 = 1;
const ORGANIZATION: u8 = 2;
/// Flag on a tag: the id is the companion of the id that follows.
const COMPANION: u8 = 0x80;

/// Whether `id` is a row id rather than an item id.
#[must_use]
pub fn is_row_id(id: &str) -> bool {
    id.starts_with(ROW_ID_PREFIX)
}

/// The row id for `item_id`, or `None` when it would not fit the column.
#[must_use]
pub fn seal_id(key: &SyncKey, item_id: &str) -> Option<String> {
    if item_id.is_empty() || is_row_id(item_id) {
        return None;
    }
    let encoded = encode(item_id);
    let nonce = synthetic_nonce(key, &encoded);
    let sealed = cipher(key)
        .encrypt(
            XNonce::from_slice(&nonce),
            Payload {
                msg: &encoded,
                aad: AAD,
            },
        )
        .ok()?;
    let mut bytes = nonce.to_vec();
    bytes.extend_from_slice(&sealed);
    let id = format!("{ROW_ID_PREFIX}{}", B64URL.encode(bytes));
    (id.len() <= MAX_ROW_ID_LEN).then_some(id)
}

/// The item id a row id names.
///
/// # Errors
///
/// [`CloudCryptoError::Malformed`] for a string that is not a row id, and
/// [`CloudCryptoError::AuthFailed`] for one this key did not seal.
pub fn open_id(key: &SyncKey, row_id: &str) -> Result<String, CloudCryptoError> {
    let bytes = row_id
        .strip_prefix(ROW_ID_PREFIX)
        .and_then(|body| B64URL.decode(body).ok())
        .filter(|bytes| bytes.len() > NONCE_LEN + TAG_LEN)
        .ok_or(CloudCryptoError::Malformed)?;
    let (nonce, sealed) = bytes.split_at(NONCE_LEN);
    let encoded = Zeroizing::new(
        cipher(key)
            .decrypt(
                XNonce::from_slice(nonce),
                Payload {
                    msg: sealed,
                    aad: AAD,
                },
            )
            .map_err(|_| CloudCryptoError::AuthFailed)?,
    );
    // One spelling per id: a key holder cannot mint a second row id for it.
    // Reached only after the tag verified, so the comparison is no oracle.
    if synthetic_nonce(key, &encoded) != nonce {
        return Err(CloudCryptoError::AuthFailed);
    }
    let id = decode(&encoded).ok_or(CloudCryptoError::Malformed)?;
    if encode(&id) != *encoded {
        return Err(CloudCryptoError::AuthFailed);
    }
    Ok(id)
}

fn subkey(key: &SyncKey, info: &[u8]) -> Zeroizing<[u8; KEY_LEN]> {
    let hk = Hkdf::<Sha256>::from_prk(key.material())
        .expect("a 32-byte PRK is at least the hash output length");
    let mut okm = Zeroizing::new([0u8; KEY_LEN]);
    hk.expand(info, okm.as_mut())
        .expect("HKDF expand of 32 bytes cannot fail");
    okm
}

fn cipher(key: &SyncKey) -> XChaCha20Poly1305 {
    XChaCha20Poly1305::new(Key::from_slice(subkey(key, INFO_CIPHER).as_ref()))
}

fn synthetic_nonce(key: &SyncKey, encoded: &[u8]) -> [u8; NONCE_LEN] {
    let mut mac = <Hmac<Sha256> as Mac>::new_from_slice(subkey(key, INFO_NONCE).as_ref())
        .expect("HMAC accepts any key length");
    mac.update(encoded);
    let mut nonce = [0u8; NONCE_LEN];
    nonce.copy_from_slice(&mac.finalize().into_bytes()[..NONCE_LEN]);
    nonce
}

fn encode(id: &str) -> Vec<u8> {
    if let Some(parent) = representations_parent(id).filter(|p| representations_parent(p).is_none())
    {
        let mut encoded = encode(parent);
        encoded[0] |= COMPANION;
        return encoded;
    }
    if let Some(bytes) = uuid_bytes(id) {
        return [&[UUID][..], &bytes].concat();
    }
    if let Some(digest) = id
        .strip_prefix(ORGANIZATION_PREFIX)
        .and_then(lowercase_hex::<32>)
    {
        return [&[ORGANIZATION][..], &digest].concat();
    }
    [&[RAW][..], id.as_bytes()].concat()
}

fn decode(encoded: &[u8]) -> Option<String> {
    let (tag, body) = encoded.split_first()?;
    let id = match *tag & !COMPANION {
        UUID => {
            let hex = hex::encode(<[u8; 16]>::try_from(body).ok()?);
            format!(
                "{}-{}-{}-{}-{}",
                &hex[..8],
                &hex[8..12],
                &hex[12..16],
                &hex[16..20],
                &hex[20..]
            )
        }
        ORGANIZATION => format!(
            "{ORGANIZATION_PREFIX}{}",
            hex::encode(<[u8; 32]>::try_from(body).ok()?)
        ),
        RAW => String::from_utf8(body.to_vec()).ok()?,
        _ => return None,
    };
    let valid = !id.is_empty()
        && !is_row_id(&id)
        && id
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_');
    if !valid {
        return None;
    }
    if *tag & COMPANION == 0 {
        return Some(id);
    }
    representations_item_id(&id)
}

/// The 16 bytes of a canonical lowercase hyphenated UUID.
fn uuid_bytes(id: &str) -> Option<[u8; 16]> {
    let bytes = id.as_bytes();
    if bytes.len() != 36 || [8, 13, 18, 23].iter().any(|&at| bytes[at] != b'-') {
        return None;
    }
    lowercase_hex::<16>(&id.replace('-', ""))
}

fn lowercase_hex<const N: usize>(text: &str) -> Option<[u8; N]> {
    if text.len() != N * 2 || !text.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f')) {
        return None;
    }
    let mut out = [0u8; N];
    hex::decode_to_slice(text, &mut out).ok()?;
    Some(out)
}

#[cfg(test)]
mod tests {
    use super::super::testkit::key;
    use super::*;

    #[test]
    fn row_ids_hide_content_ids_and_open_only_under_their_key() {
        let other = SyncKey::from_bytes([9; KEY_LEN]);
        let ids = [
            "0b9d2f7e-4c1a-4f0e-9a51-6f2c1d3e4b5a".to_string(),
            format!("org-v1-{}", "ab".repeat(32)),
            "file-import-0b9d2f7e-4c1a-4f0e-9a51-6f2c1d3e4b5a".to_string(),
            "0B9D2F7E-4C1A-4F0E-9A51-6F2C1D3E4B5A".to_string(),
            "reps_0b9d2f7e-4c1a-4f0e-9a51-6f2c1d3e4b5a".to_string(),
            format!("reps_org-v1-{}", "ab".repeat(32)),
        ];
        for id in &ids {
            let row_id = seal_id(&key(), id).unwrap();
            assert!(row_id.len() <= MAX_ROW_ID_LEN && is_row_id(&row_id));
            assert!(!row_id.contains(&id[..8]), "{row_id} shows {id}");
            assert_eq!(seal_id(&key(), id).as_deref(), Some(row_id.as_str()));
            assert_ne!(seal_id(&other, id), Some(row_id.clone()));
            assert_eq!(open_id(&key(), &row_id).unwrap(), *id);
            assert_eq!(open_id(&other, &row_id), Err(CloudCryptoError::AuthFailed));
        }
        assert!(seal_id(&key(), &"x".repeat(MAX_ROW_ID_LEN)).is_none());
    }
}
