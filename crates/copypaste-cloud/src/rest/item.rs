//! The row shape, and what makes one valid to send.
//!
//! The base64 encoding lives here rather than at the call sites so that there
//! is one alphabet in the crate, and the validation lives here rather than in
//! the client so that a second request path cannot forget to run it.
//!
//! # Decoding is per row, never per page
//!
//! Three columns are decoded leniently: a JSON `null` or an absent field
//! becomes an empty string rather than a deserialisation failure. That is not
//! sloppiness, it is the difference between refusing one row and refusing a
//! page. `serde` fails the whole array on the first bad element, so a single
//! row with `"ciphertext": null` — which the table permits, and which anyone
//! who can write to the account can produce — would otherwise stall the cursor
//! for good. Empty is a value the ordinary checks already reject: an unsigned
//! row fails [`CloudItem::verify`] and a live row without ciphertext fails the
//! send-side validation below.

use base64::engine::general_purpose::STANDARD as BASE64;
use base64::Engine;
use serde::{Deserialize, Deserializer, Serialize};

use super::error::RestError;
use crate::crypto::{
    sign_metadata, verify_metadata, CloudCryptoError, RowMetadata, SyncKey, SEALED_CONTENT_TYPE,
};

/// One row as it travels to and from the backend.
///
/// `Debug` is derived: every field here is metadata or ciphertext, and none of
/// it is a secret the backend does not already hold. Plaintext never reaches
/// this type.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct CloudItem {
    /// Stable across devices; the upsert conflict key. Restricted to
    /// `[A-Za-z0-9_-]` so it can be placed in a PostgREST filter without
    /// quoting rules deciding what the filter means — see [`RestError::InvalidItem`].
    pub item_id: String,
    /// base64. The server cannot read this. Empty on a tombstone.
    #[serde(default, deserialize_with = "null_as_empty")]
    pub ciphertext: String,
    /// base64.
    #[serde(default, deserialize_with = "null_as_empty")]
    pub nonce: String,
    /// [`SEALED_CONTENT_TYPE`] on a sealed row, whose real content type is
    /// inside the ciphertext with the three metadata columns below.
    pub content_type: String,
    /// Payload metadata in JSON form, in the clear. Only a format-1 row, as
    /// clients before sealed rows write, carries it or the source app; this
    /// client reads those and writes `None`.
    #[serde(default)]
    pub payload_metadata: Option<String>,
    #[serde(default)]
    pub source_app_bundle_id: Option<String>,
    #[serde(default)]
    pub source_app_name: Option<String>,
    /// Version wall clock, ms since epoch. **Not the row's birth time**: the
    /// merge orders on it, so a writer must restamp it on every mutation. A
    /// tombstone that kept the original creation time would lose to the
    /// version it deletes, and the deletion would never propagate.
    pub created_at: i64,
    /// Tombstone flag. Always serialised, including `false` (manifest T-5).
    pub deleted: bool,
    pub origin_device_id: String,
    /// HMAC over every other column, under a key derived from the sync key.
    ///
    /// The backend can neither produce nor check it: it is what tells a
    /// receiving device that this version came from something holding the sync
    /// passphrase, rather than from something holding only the account password
    /// (manifest 05 §5.3). Set by [`CloudItem::sign`], required by the
    /// send-side validation, and checked by [`CloudItem::verify`] before a row
    /// reaches the merge.
    #[serde(default, deserialize_with = "null_as_empty")]
    pub signature: String,
    /// Where the backend placed this version in its own order: `updated_at`,
    /// in microseconds since the Unix epoch. Assigned by the server on every
    /// write and never sent, so it is outside the signature. `None` only on a
    /// row built here.
    #[serde(
        default,
        rename = "updated_at",
        skip_serializing,
        deserialize_with = "fetched_position"
    )]
    pub position: Option<i64>,
}

/// What a listing says of one stored row: which version it claims to hold and
/// where the backend placed it. No payload, and nothing here is verified until
/// the row itself is fetched.
#[derive(Debug, Clone, PartialEq, Eq, Deserialize)]
pub struct RowListing {
    pub item_id: String,
    pub created_at: i64,
    pub deleted: bool,
    pub origin_device_id: String,
    #[serde(default, deserialize_with = "null_as_empty")]
    pub signature: String,
    /// As [`CloudItem::position`], and always present: a listing that does
    /// not say where a row was placed is not one this client can page.
    #[serde(rename = "updated_at", deserialize_with = "position")]
    pub position: i64,
}

impl RowListing {
    /// As [`CloudItem::key_epoch`].
    pub fn key_epoch(&self) -> Option<u64> {
        split_signature(&self.signature).map(|(epoch, _)| epoch)
    }
}

/// Length of a bare base64 HMAC-SHA256 signature.
const BARE_SIGNATURE_LEN: usize = 44;

fn split_signature(signature: &str) -> Option<(u64, &str)> {
    if signature.len() == BARE_SIGNATURE_LEN {
        return Some((0, signature));
    }
    let (digits, bare) = signature.strip_prefix('E')?.split_once('+')?;
    if bare.len() != BARE_SIGNATURE_LEN
        || digits.is_empty()
        || digits.len() > 19
        || digits.starts_with('0')
        || !digits.bytes().all(|byte| byte.is_ascii_digit())
    {
        return None;
    }
    Some((digits.parse().ok()?, bare))
}

impl CloudItem {
    /// A live row, from already-sealed bytes.
    ///
    /// The base64 encoding happens here so no caller has to pick an alphabet:
    /// one encoder, matching the one [`CloudItem::ciphertext_bytes`] decodes
    /// with.
    pub fn sealed(
        item_id: impl Into<String>,
        ciphertext: &[u8],
        nonce: &[u8],
        content_type: impl Into<String>,
        created_at: i64,
        origin_device_id: impl Into<String>,
    ) -> Self {
        Self {
            item_id: item_id.into(),
            ciphertext: BASE64.encode(ciphertext),
            nonce: BASE64.encode(nonce),
            content_type: content_type.into(),
            payload_metadata: None,
            source_app_bundle_id: None,
            source_app_name: None,
            created_at,
            deleted: false,
            origin_device_id: origin_device_id.into(),
            signature: String::new(),
            position: None,
        }
    }

    /// A live row from a payload that is *already* base64, which is the shape
    /// [`crate::crypto::encrypt_row`] hands back.
    ///
    /// Note the argument order: `ciphertext` first, then `nonce`. The crypto
    /// side returns the pair the other way round, and a swap here would be
    /// silent — every row would encrypt fine and fail to open on the peer.
    pub fn from_sealed_b64(
        item_id: impl Into<String>,
        ciphertext_b64: impl Into<String>,
        nonce_b64: impl Into<String>,
        content_type: impl Into<String>,
        created_at: i64,
        origin_device_id: impl Into<String>,
    ) -> Self {
        Self {
            item_id: item_id.into(),
            ciphertext: ciphertext_b64.into(),
            nonce: nonce_b64.into(),
            content_type: content_type.into(),
            payload_metadata: None,
            source_app_bundle_id: None,
            source_app_name: None,
            created_at,
            deleted: false,
            origin_device_id: origin_device_id.into(),
            signature: String::new(),
            position: None,
        }
    }

    /// A tombstone: a version of the item with the payload gone.
    ///
    /// Carrying no ciphertext is a hard precondition, not a nicety — a
    /// tombstone that shipped a stale payload would leak content the user
    /// deleted (manifest T-4).
    pub fn tombstone(
        item_id: impl Into<String>,
        content_type: impl Into<String>,
        created_at: i64,
        origin_device_id: impl Into<String>,
    ) -> Self {
        Self {
            item_id: item_id.into(),
            ciphertext: String::new(),
            nonce: String::new(),
            content_type: content_type.into(),
            payload_metadata: None,
            source_app_bundle_id: None,
            source_app_name: None,
            created_at,
            deleted: true,
            origin_device_id: origin_device_id.into(),
            signature: String::new(),
            position: None,
        }
    }

    /// Decode the sealed payload.
    pub fn ciphertext_bytes(&self) -> Result<Vec<u8>, RestError> {
        BASE64
            .decode(&self.ciphertext)
            .map_err(|_| RestError::Malformed)
    }

    /// Decode the nonce.
    pub fn nonce_bytes(&self) -> Result<Vec<u8>, RestError> {
        BASE64.decode(&self.nonce).map_err(|_| RestError::Malformed)
    }

    /// Stamp the metadata signature. Call this on every row before it is sent;
    /// the send-side validation refuses one that has not been.
    pub fn sign(&mut self, key: &SyncKey) {
        self.signature = sign_metadata(key, &self.metadata());
    }

    /// Check the metadata signature.
    ///
    /// # Errors
    ///
    /// [`CloudCryptoError::SignatureInvalid`] if the row was not signed by a
    /// holder of the sync key. The caller must refuse the row — never merge it,
    /// never treat a refusal as a delete.
    pub fn verify(&self, key: &SyncKey) -> Result<(), CloudCryptoError> {
        verify_metadata(key, &self.metadata(), &self.signature)
    }

    /// Sign under a space epoch key. Epoch 0 keeps the bare signature older
    /// clients understand; later epochs prefix `E<epoch>+`, which the column's
    /// base64 charset admits, so no schema change is needed.
    pub fn sign_epoch(&mut self, key: &SyncKey, epoch: u64) {
        let signature = sign_metadata(key, &self.metadata());
        self.signature = if epoch == 0 {
            signature
        } else {
            format!("E{epoch}+{signature}")
        };
    }

    /// The epoch named by the signature, or `None` when it is malformed. The
    /// tag is outside the MAC: changing it only selects a key that fails.
    pub fn key_epoch(&self) -> Option<u64> {
        split_signature(&self.signature).map(|(epoch, _)| epoch)
    }

    /// [`CloudItem::verify`] for a row signed with [`CloudItem::sign_epoch`].
    ///
    /// # Errors
    ///
    /// As [`CloudItem::verify`].
    pub fn verify_epoch(&self, key: &SyncKey) -> Result<(), CloudCryptoError> {
        let (_, signature) =
            split_signature(&self.signature).ok_or(CloudCryptoError::SignatureInvalid)?;
        verify_metadata(key, &self.metadata(), signature)
    }

    /// The fields under the signature: every column except the signature
    /// itself. Built from `self`, so signing and verifying cannot read
    /// different rows.
    fn metadata(&self) -> RowMetadata<'_> {
        RowMetadata {
            item_id: &self.item_id,
            ciphertext: &self.ciphertext,
            nonce: &self.nonce,
            content_type: &self.content_type,
            payload_metadata: self.payload_metadata.as_deref(),
            source_app_bundle_id: self.source_app_bundle_id.as_deref(),
            source_app_name: self.source_app_name.as_deref(),
            created_at: self.created_at,
            deleted: self.deleted,
            origin_device_id: &self.origin_device_id,
        }
    }

    /// Client-side preconditions, checked before anything is sent.
    pub(super) fn validate(&self) -> Result<(), RestError> {
        validate_item_id(&self.item_id)?;
        // An unsigned row is refused here rather than at the receiver, where it
        // would look like an attack: every device verifies on arrival, so
        // uploading one would silently publish a version nothing can accept.
        if self.signature.is_empty() {
            return Err(RestError::InvalidItem {
                reason: "the row's metadata was never signed",
            });
        }
        if self.deleted && !self.ciphertext.is_empty() {
            return Err(RestError::InvalidItem {
                reason: "a tombstone must not carry ciphertext",
            });
        }
        if self.deleted && self.payload_metadata.is_some() {
            return Err(RestError::InvalidItem {
                reason: "a tombstone must not carry payload metadata",
            });
        }
        if self.deleted && (self.source_app_bundle_id.is_some() || self.source_app_name.is_some()) {
            return Err(RestError::InvalidItem {
                reason: "a tombstone must not carry source app metadata",
            });
        }
        if self.content_type == SEALED_CONTENT_TYPE
            && (self.deleted
                || self.payload_metadata.is_some()
                || self.source_app_bundle_id.is_some()
                || self.source_app_name.is_some())
        {
            return Err(RestError::InvalidItem {
                reason: "a sealed row carries its metadata only inside the ciphertext",
            });
        }
        if !self.deleted {
            validate_payload_metadata(&self.content_type, self.payload_metadata.as_deref())
                .map_err(|reason| RestError::InvalidItem { reason })?;
        }
        if !self.deleted && self.ciphertext.is_empty() {
            return Err(RestError::InvalidItem {
                reason: "a live item must carry ciphertext",
            });
        }
        if self.content_type.is_empty() || self.origin_device_id.is_empty() {
            return Err(RestError::InvalidItem {
                reason: "content_type and origin_device_id are required",
            });
        }
        Ok(())
    }
}

/// What a live item's payload metadata must be, in a plaintext column or
/// sealed: present on a file, and a bounded envelope valid for the type.
///
/// # Errors
///
/// The reason the metadata cannot be sent.
pub fn validate_payload_metadata(
    content_type: &str,
    payload_metadata: Option<&str>,
) -> Result<(), &'static str> {
    match payload_metadata {
        None if content_type == copypaste_ipc::content_type::FILE => {
            Err("a file item must carry payload metadata")
        }
        Some(metadata)
            if metadata.len() > copypaste_ipc::MAX_SYNC_METADATA_BYTES
                || copypaste_payload::PayloadMetadata::from_json(metadata, content_type)
                    .is_none() =>
        {
            Err("payload metadata must be a bounded valid envelope")
        }
        _ => Ok(()),
    }
}

/// `null` (or an absent field) reads as an empty string. See the module docs:
/// this is what keeps one bad row from failing a whole page.
fn null_as_empty<'de, D>(deserializer: D) -> Result<String, D::Error>
where
    D: Deserializer<'de>,
{
    Ok(Option::<String>::deserialize(deserializer)?.unwrap_or_default())
}

/// A position that does not read as a timestamp fails the page. It is the
/// backend's own column, so an unreadable one is a response this client does
/// not understand, and skipping the row would lose it without a sign.
fn position<'de, D>(deserializer: D) -> Result<i64, D::Error>
where
    D: Deserializer<'de>,
{
    let text = String::deserialize(deserializer)?;
    parse_position(&text).ok_or_else(|| serde::de::Error::custom("unreadable position"))
}

fn fetched_position<'de, D>(deserializer: D) -> Result<Option<i64>, D::Error>
where
    D: Deserializer<'de>,
{
    position(deserializer).map(Some)
}

/// Days from the Unix epoch to a proleptic Gregorian date.
fn days_from_civil(year: i64, month: i64, day: i64) -> i64 {
    let year = year - i64::from(month <= 2);
    let (era, year_of_era) = (year.div_euclid(400), year.rem_euclid(400));
    let day_of_year = (153 * ((month + 9) % 12) + 2) / 5 + day - 1;
    era * 146_097 + year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year - 719_468
}

/// The inverse of [`days_from_civil`]: `(year, month, day)`.
fn civil_from_days(days: i64) -> (i64, i64, i64) {
    let days = days + 719_468;
    let (era, day_of_era) = (days.div_euclid(146_097), days.rem_euclid(146_097));
    let year_of_era =
        (day_of_era - day_of_era / 1_460 + day_of_era / 36_524 - day_of_era / 146_096) / 365;
    let day_of_year = day_of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
    let shifted_month = (5 * day_of_year + 2) / 153;
    let month = (shifted_month + 2) % 12 + 1;
    (
        era * 400 + year_of_era + i64::from(month <= 2),
        month,
        day_of_year - (153 * shifted_month + 2) / 5 + 1,
    )
}

/// A run of ASCII digits, as a number. A sign is not one.
fn digits(text: &str) -> Option<i64> {
    text.bytes()
        .all(|byte| byte.is_ascii_digit())
        .then(|| text.parse().ok())?
}

/// Microseconds since the Unix epoch of a `timestamptz` as Postgres spells one
/// in JSON: `2026-11-19T12:34:56.123456+00:00`, with the fraction optional and
/// any offset. `None` for anything else, `infinity` included.
pub(super) fn parse_position(text: &str) -> Option<i64> {
    let number = |range: std::ops::Range<usize>| text.get(range).and_then(digits);
    let bytes = text.as_bytes();
    let layout = bytes.len() > 19
        && bytes[4] == b'-'
        && bytes[7] == b'-'
        && matches!(bytes[10], b'T' | b' ')
        && bytes[13] == b':'
        && bytes[16] == b':';
    if !layout {
        return None;
    }
    let (year, month, day) = (number(0..4)?, number(5..7)?, number(8..10)?);
    let (hour, minute, second) = (number(11..13)?, number(14..16)?, number(17..19)?);
    if !(1..=12).contains(&month) || !(1..=31).contains(&day) || hour > 23 || minute > 59 {
        return None;
    }
    let mut rest = &text[19..];
    let mut micros = 0;
    if let Some(fraction) = rest.strip_prefix('.') {
        let len = fraction.bytes().take_while(u8::is_ascii_digit).count();
        if !(1..=6).contains(&len) {
            return None;
        }
        micros = fraction[..len].parse::<i64>().ok()? * 10_i64.pow(6 - len as u32);
        rest = &fraction[len..];
    }
    let offset_seconds = if rest == "Z" {
        0
    } else {
        let sign = match rest.as_bytes().first()? {
            b'+' => 1,
            b'-' => -1,
            _ => return None,
        };
        let (hours, minutes) = match rest.len() {
            3 => (rest.get(1..3)?, "00"),
            6 if rest.as_bytes()[3] == b':' => (rest.get(1..3)?, rest.get(4..6)?),
            _ => return None,
        };
        sign * (digits(hours)? * 3_600 + digits(minutes)? * 60)
    };
    let seconds = days_from_civil(year, month, day) * 86_400 + hour * 3_600 + minute * 60 + second
        - offset_seconds;
    Some(seconds * 1_000_000 + micros)
}

/// The spelling of a position that a PostgREST filter takes. UTC, so the value
/// holds no `+` for a query string to turn into a space, and no character that
/// separates filters.
pub(super) fn format_position(position: i64) -> String {
    let position = position.max(0);
    let (seconds, micros) = (position / 1_000_000, position % 1_000_000);
    let (year, month, day) = civil_from_days(seconds / 86_400);
    let second_of_day = seconds % 86_400;
    format!(
        "{year:04}-{month:02}-{day:02}T{:02}:{:02}:{:02}.{micros:06}Z",
        second_of_day / 3_600,
        second_of_day % 3_600 / 60,
        second_of_day % 60,
    )
}

/// An `item_id` goes into a PostgREST filter (`item_id=in.(…)`), where quoting
/// and commas are syntax. Rather than inventing an escaping scheme, restrict
/// the identifier to characters that have no meaning there — uuids, which is
/// what these are, fit comfortably.
pub(super) fn validate_item_id(item_id: &str) -> Result<(), RestError> {
    if item_id.is_empty() {
        return Err(RestError::InvalidItem {
            reason: "item_id must not be empty",
        });
    }
    let ok = item_id
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || c == '-' || c == '_');
    if ok {
        Ok(())
    } else {
        Err(RestError::InvalidItem {
            reason: "item_id must be [A-Za-z0-9_-]",
        })
    }
}

// Tests

#[cfg(test)]
mod tests {
    use super::super::testkit::{item, key};
    use super::super::SELECT_COLUMNS;
    use super::*;
    use rand::random;

    #[test]
    fn imported_file_identities_cross_the_cloud_identifier_contract() {
        let keyring = copypaste_core::Keyring::from_secret(&[39; 32]);
        let store = copypaste_core::Store::open_in_memory(&keyring.db_key()).unwrap();
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("source.pdf");
        std::fs::write(&path, b"%PDF original").unwrap();
        let mut ids = Vec::new();
        for name in ["a.pdf", "b.pdf"] {
            let item = copypaste_core::file_import::import_file(
                &store,
                &keyring,
                &path,
                name,
                "application/pdf",
                None,
                &Default::default(),
            )
            .unwrap();
            validate_item_id(&item.id).unwrap();
            assert!(item.id.len() <= 128);
            ids.push(item.id);
        }
        assert_ne!(ids[0], ids[1]);
    }

    #[test]
    fn sealed_bytes_round_trip_through_base64() {
        let ciphertext: Vec<u8> = (0u8..=255).collect();
        let nonce: [u8; 12] = random();
        let row = CloudItem::sealed("a1", &ciphertext, &nonce, "image", 1, "device-a");

        assert_eq!(row.ciphertext_bytes().expect("decode"), ciphertext);
        assert_eq!(row.nonce_bytes().expect("decode"), nonce);
        assert!(!row.deleted);
        // Standard alphabet with padding — one encoder for the whole crate.
        assert_eq!(row.nonce, BASE64.encode(nonce));
    }

    #[test]
    fn junk_base64_decodes_to_malformed_rather_than_panicking() {
        let nonce: [u8; 12] = random();
        let mut row = CloudItem::sealed("a1", b"x", &nonce, "text", 1, "device-a");
        row.ciphertext = "not base64 !!".to_string();
        assert!(matches!(row.ciphertext_bytes(), Err(RestError::Malformed)));
    }

    #[test]
    fn a_row_can_be_built_from_payloads_that_are_already_base64() {
        let nonce: [u8; 12] = random();
        let sealed = CloudItem::sealed("a1", b"ct", &nonce, "text", 9, "device-a");
        let mut same = CloudItem::from_sealed_b64(
            "a1",
            BASE64.encode(b"ct"),
            BASE64.encode(nonce),
            "text",
            9,
            "device-a",
        );
        assert_eq!(sealed, same, "the two constructors must agree");
        same.sign(&key());
        same.validate().expect("valid row");
    }

    #[test]
    fn a_constructed_tombstone_carries_no_payload() {
        let mut row = CloudItem::tombstone("a1", "text", 5, "device-a");
        assert!(row.deleted);
        assert!(row.ciphertext.is_empty());
        assert!(row.nonce.is_empty());
        row.sign(&key());
        row.validate().expect("a tombstone is a valid row to send");
    }

    #[test]
    fn an_unsigned_row_cannot_be_sent() {
        // The send-side half of the fail-closed rule: every device verifies on
        // arrival, so uploading an unsigned row would publish a version that
        // nothing — including this device — can accept.
        let nonce: [u8; 12] = random();
        let row = CloudItem::sealed("a1", b"ct", &nonce, "text", 9, "device-a");
        assert!(row.signature.is_empty());
        assert!(matches!(row.validate(), Err(RestError::InvalidItem { .. })));
    }

    #[test]
    fn signing_covers_source_icon_metadata_and_every_other_row_field() {
        let row = item("a1");
        row.verify(&key()).expect("a freshly signed row verifies");

        // The attack of manifest 05 §5.3: restamp a version so it outranks the
        // real one. The signature is what makes that visible.
        let mut restamped = row.clone();
        restamped.created_at += 60_000;
        assert_eq!(
            restamped.verify(&key()),
            Err(CloudCryptoError::SignatureInvalid)
        );

        let mut forged_tombstone = row.clone();
        forged_tombstone.deleted = true;
        forged_tombstone.ciphertext = String::new();
        assert!(forged_tombstone.verify(&key()).is_err());

        let mut forged_metadata = row.clone();
        forged_metadata.payload_metadata =
            Some(r#"{"source_app_icon":{"png_base64":"AAAA","width":64,"height":64}}"#.into());
        assert_eq!(
            forged_metadata.verify(&key()),
            Err(CloudCryptoError::SignatureInvalid)
        );
    }

    #[test]
    fn a_null_column_reads_as_empty_rather_than_failing_the_page() {
        // `serde` fails a whole array on its first bad element, so a single row
        // carrying `null` here would stall the cursor for good.
        let row: CloudItem = serde_json::from_str(
            r#"{"item_id":"a1","ciphertext":null,"nonce":null,"content_type":"text",
                "created_at":7,"deleted":true,"origin_device_id":"dev","signature":null}"#,
        )
        .expect("a null payload column must not fail deserialisation");
        assert!(row.ciphertext.is_empty());
        assert!(row.nonce.is_empty());
        assert!(row.signature.is_empty());
        // And it is still refused, by the check that is meant to refuse it.
        assert_eq!(row.verify(&key()), Err(CloudCryptoError::SignatureInvalid));
    }

    #[test]
    fn a_row_serialises_with_exactly_the_columns_the_table_has() {
        let json = serde_json::to_value(item("a1")).expect("serialise");
        let object = json.as_object().expect("object");
        let mut keys: Vec<&str> = object.keys().map(String::as_str).collect();
        keys.sort_unstable();
        assert_eq!(
            keys,
            vec![
                "ciphertext",
                "content_type",
                "created_at",
                "deleted",
                "item_id",
                "nonce",
                "origin_device_id",
                "payload_metadata",
                "signature",
                "source_app_bundle_id",
                "source_app_name",
            ]
        );
        // `updated_at` is the server's to assign: the role may not insert it,
        // so sending it would fail the whole write.
        let mut selected: Vec<&str> = SELECT_COLUMNS
            .split(',')
            .filter(|column| *column != "updated_at")
            .collect();
        selected.sort_unstable();
        assert_eq!(keys, selected, "what we write is what we read back");
    }

    #[test]
    fn a_server_position_reads_as_microseconds_and_round_trips() {
        for (text, micros) in [
            ("1970-01-01T00:00:00+00:00", 0),
            ("2026-11-19T12:34:56.123456+00:00", 1_795_091_696_123_456),
            ("2026-11-19T14:34:56.5+02:00", 1_795_091_696_500_000),
            ("2024-02-29 23:59:59.000001-05:30", 1_709_270_999_000_001),
            ("2026-11-19T12:34:56Z", 1_795_091_696_000_000),
        ] {
            assert_eq!(parse_position(text), Some(micros), "{text}");
            assert_eq!(
                parse_position(&format_position(micros)),
                Some(micros),
                "{text}"
            );
        }
        assert_eq!(
            format_position(1_795_091_696_123_456),
            "2026-11-19T12:34:56.123456Z"
        );
        for junk in ["infinity", "", "2026-11-19", "2026-13-01T00:00:00Z", "x"] {
            assert_eq!(parse_position(junk), None, "{junk}");
        }
    }

    #[test]
    fn a_tombstone_cannot_carry_file_metadata() {
        let mut row = CloudItem::tombstone("a1", "file", 5, "device-a");
        row.payload_metadata =
            Some(r#"{"filename":"report.pdf","mime_type":"application/pdf"}"#.into());
        row.sign(&key());
        assert!(matches!(row.validate(), Err(RestError::InvalidItem { .. })));
    }
}
