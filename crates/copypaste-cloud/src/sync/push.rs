//! The upload path: what leaves the device, sealed, signed, and what never does.
//!
//! Three rules are enforced here and nowhere else in this module: a tombstone
//! is sent as a tombstone rather than as a row that happens to have a flag set,
//! a live row is sealed with its metadata ([`crate::crypto::sealed`]), and every
//! row is signed before it is handed to the transport.

use std::collections::{HashMap, HashSet};

use super::driver::CloudSync;
use super::outcome::{SyncError, SyncStats};
use super::pull::Listed;
use super::source::{CloudSource, LocalItem, PullCursor};
use super::transport::{AuthApi, RestApi};
use crate::crypto::representations::content_hash;
use crate::crypto::{
    representations_item_id, row_id, seal_item, seal_padded_item, seal_representations,
    ParentVersion, SealedMetadata, SyncKey, REPRESENTATIONS_CONTENT_TYPE, SEALED_CONTENT_TYPE,
};
use crate::rest::item::validate_payload_metadata;
use crate::rest::{CloudItem, RowListing};

/// Rows per upsert request. Bounds request size without needing to measure it.
const UPLOAD_BATCH: usize = 50;

/// Compatibility aliases for callers that present the shared upload boundary.
///
/// The IPC owner defines the one product content cap. Keeping the historical
/// names avoids changing their public surface while making text and binary
/// upload gates agree with capture and P2P.
pub const MAX_TEXT_BYTES: usize = copypaste_ipc::MAX_CONTENT_BYTES;
pub const MAX_BINARY_BYTES: usize = copypaste_ipc::MAX_CONTENT_BYTES;

impl<R: RestApi, A: AuthApi> CloudSync<R, A> {
    /// Seal every local change since the upload floor and upsert it.
    ///
    /// Moves no cursor at all. The download watermark is
    /// [`CloudSync::pull`]'s, and moving it here would advance it past rows
    /// another device wrote in the same window; the upload floor belongs to the
    /// source, which is the only side that knows when a round finished — see
    /// [`CloudSource::upload_floor`].
    ///
    /// Idempotent. Running it twice sends the same rows twice, and the second
    /// send is an upsert onto identical values.
    ///
    /// # Errors
    ///
    /// [`SyncError::Source`] if the store fails, [`SyncError::Encrypt`] if a
    /// row cannot be sealed, and the auth and transport variants per
    /// [`CloudSync::pull`].
    pub async fn push(&self, source: &dyn CloudSource) -> Result<SyncStats, SyncError> {
        let cursor = source.pull_cursor()?;
        let (stats, listed) = self.push_listed(source, &cursor).await?;
        Listed::known(listed.as_ref())?;
        Ok(stats)
    }

    /// [`CloudSync::push`], with what it listed before it wrote anything, for
    /// the pull that follows. A row another device placed there is not written
    /// over unread: the pull reads it, and queues ours again if ours wins.
    /// Nothing goes up while the backlog is too long to know them all.
    pub(super) async fn push_listed(
        &self,
        source: &dyn CloudSource,
        cursor: &PullCursor,
    ) -> Result<(SyncStats, Option<Listed>), SyncError> {
        let row_key = self
            .row_key()
            .ok_or(SyncError::Source("the space key is not available yet"))?;
        let since = source.upload_floor()?;
        let after_item_id = source.upload_floor_item_id()?;
        let device_id = source.device_id();
        let mut stats = SyncStats::default();

        let items = source.local_changes_after(since, after_item_id.as_deref())?;
        if items.is_empty() {
            return Ok((stats, None));
        }
        let mut listed = self.list_after(cursor).await?;
        if !listed.all {
            return Ok((stats, Some(listed)));
        }
        let unread: HashMap<String, RowListing> = listed
            .rows
            .iter()
            .filter(|listing| self.wants(listing, &row_key, &mut stats))
            .map(|listing| (listing.item_id.clone(), listing.clone()))
            .collect();

        let mut rows: Vec<CloudItem> = Vec::new();

        for mut item in items {
            // A client older than row ids stores a row id it cannot open as an
            // item id; sending that back would only nest another row id.
            if row_id::is_row_id(&item.item_id) {
                continue;
            }
            let opaque = row_id::seal_id(&row_key.key, &item.item_id);
            // Preserve the original origin across hops; restamping it breaks
            // the ordering's final tie-break. Taken rather than cloned because
            // both branches below consume the rest of `item`.
            let origin = if item.origin_device_id.is_empty() {
                device_id.clone()
            } else {
                std::mem::take(&mut item.origin_device_id)
            };

            if item.deleted {
                // A tombstone carries no ciphertext, even if the caller handed
                // us a version that still has content in memory (T-4), and it
                // travels on the same upsert as a live row — the id-only PATCH
                // path is gone, because a partial write cannot sign the columns
                // it does not send.
                // The clip's other forms leave the relay with it.
                let companion = if carries_representations(&item.content_type) {
                    companion_id(&row_key.key, &item.item_id, opaque.is_some())
                } else {
                    None
                };
                rows.push(self.signed(
                    &row_key,
                    CloudItem::tombstone(
                        opaque.unwrap_or(item.item_id),
                        item.content_type,
                        item.created_at,
                        origin.clone(),
                    ),
                ));
                if let Some(companion) = companion {
                    rows.push(self.signed(
                        &row_key,
                        CloudItem::tombstone(
                            companion,
                            REPRESENTATIONS_CONTENT_TYPE,
                            item.created_at,
                            origin,
                        ),
                    ));
                }
                continue;
            }

            // Before sealing, so an item that cannot be uploaded is not paid
            // for in AEAD work, and so the limit is expressed in the size the
            // user can see rather than in base64-of-ciphertext.
            if let Some(limit) = over_size_limit(&item) {
                // Withheld, never deleted: the local copy is the durable one,
                // and refusing to upload an item is not a reason to lose it
                // (the privacy contract).
                stats.skipped_too_large += 1;
                tracing::warn!(
                    item_id = %item.item_id,
                    bytes = item.content.len(),
                    limit,
                    "withholding an item larger than the per-item upload cap"
                );
                continue;
            }

            let companion = representations_row(&item, &origin, &row_key.key, opaque.is_some())
                .map(|companion| self.signed(&row_key, companion));

            // The content type, payload metadata and source app travel inside
            // the ciphertext, so the checks the backend made on them are made
            // here; the backend sees only the sealed marker.
            let metadata = SealedMetadata {
                content_type: item.content_type,
                payload_metadata: item.payload_metadata,
                source_app_bundle_id: item.source_app_bundle_id,
                source_app_name: item.source_app_name,
            };
            validate_payload_metadata(&metadata.content_type, metadata.payload_metadata.as_deref())
                .map_err(|_| SyncError::Encrypt)?;
            // An id too long for a row id keeps the unpadded format under its
            // own id, which every reader opens.
            let (item_id, sealed) = match opaque {
                Some(row_id) => {
                    let sealed = seal_padded_item(&metadata, &item.content, &row_key.key, &row_id);
                    (row_id, sealed)
                }
                None => {
                    let sealed = seal_item(&metadata, &item.content, &row_key.key, &item.item_id);
                    (item.item_id, sealed)
                }
            };
            let (nonce, ciphertext) = sealed.map_err(|_| SyncError::Encrypt)?;

            // `from_sealed_b64` sets `deleted: false` explicitly, never
            // leaving it to the column default (T-5).
            rows.push(self.signed(
                &row_key,
                CloudItem::from_sealed_b64(
                    item_id,
                    ciphertext,
                    nonce,
                    SEALED_CONTENT_TYPE,
                    item.created_at,
                    origin,
                ),
            ));
            // After its clip, so a receiver has the clip when it reads them.
            rows.extend(companion);
        }

        rows.retain(|row| {
            unread
                .get(&row.item_id)
                .is_none_or(|unread| may_replace(row, unread))
        });
        // The pull has nothing to read where this round writes.
        let written: HashSet<&str> = rows.iter().map(|row| row.item_id.as_str()).collect();
        listed
            .rows
            .retain(|listing| !written.contains(listing.item_id.as_str()));
        for row in &rows {
            if row.content_type == REPRESENTATIONS_CONTENT_TYPE {
                continue;
            }
            if row.deleted {
                stats.tombstoned += 1;
            } else {
                stats.uploaded += 1;
            }
        }

        for batch in rows.chunks(UPLOAD_BATCH) {
            self.execute(|token| async move { self.rest.upsert(&token, batch).await })
                .await?;
            self.note_uploaded(batch);
        }

        Ok((stats, Some(listed)))
    }

    /// Stamp the metadata signature.
    ///
    /// Here, on the way out, rather than in each constructor: this is the last
    /// point every outbound row passes through, so there is no second place a
    /// row can be built and shipped unsigned. `CloudItem::validate` refuses an
    /// unsigned row at the transport as the backstop.
    fn signed(&self, key: &super::space::RowKey, mut row: CloudItem) -> CloudItem {
        row.sign_epoch(&key.key, key.epoch);
        row
    }
}

/// Whether an upload may take the place of a row still unread here. Of a live
/// one only a newer delete may: whatever its version, it can carry newer forms,
/// and the listing does not say.
fn may_replace(row: &CloudItem, unread: &RowListing) -> bool {
    if !row.deleted && !unread.deleted {
        return false;
    }
    let mine = (row.created_at, row.deleted, row.origin_device_id.as_str());
    mine > (
        unread.created_at,
        unread.deleted,
        unread.origin_device_id.as_str(),
    )
}

/// Only text and images keep other forms beside them.
fn carries_representations(content_type: &str) -> bool {
    matches!(
        copypaste_ipc::content_type::classify(content_type),
        copypaste_ipc::ContentClass::Text | copypaste_ipc::ContentClass::Image
    )
}

/// The row id of a clip's companion: opaque beside a clip under a row id, so
/// the server never sees the clip id through it.
fn companion_id(key: &SyncKey, item_id: &str, opaque: bool) -> Option<String> {
    let id = representations_item_id(item_id)?;
    if opaque {
        row_id::seal_id(key, &id)
    } else {
        Some(id)
    }
}

/// The companion row of a live item's other forms, unsigned, or `None` when
/// they cannot travel or nothing is known of them. A copy without any says so
/// in an empty one, or devices with older forms would keep them. The item
/// itself still uploads.
fn representations_row(
    item: &LocalItem,
    origin: &str,
    key: &SyncKey,
    opaque: bool,
) -> Option<CloudItem> {
    let known = !item.representations.is_empty() || item.forms_at.is_some();
    if !known || !carries_representations(&item.content_type) {
        return None;
    }
    let parent = ParentVersion {
        item_id: &item.item_id,
        created_at: item.created_at,
        origin_device_id: origin,
    };
    let sealed = companion_id(key, &item.item_id, opaque).zip(
        seal_representations(
            parent,
            &content_hash(&item.content),
            &item.representations,
            item.forms_at,
            key,
        )
        .ok(),
    );
    let Some((id, (nonce, ciphertext))) = sealed else {
        tracing::warn!(
            item_id = %item.item_id,
            "withholding an item's other forms that cannot travel with it"
        );
        return None;
    };
    Some(CloudItem::from_sealed_b64(
        id,
        ciphertext,
        nonce,
        REPRESENTATIONS_CONTENT_TYPE,
        item.created_at,
        origin,
    ))
}

/// The cap this item exceeded, or `None` if it fits.
///
/// Enforced here rather than left to the backend so the failure is local and
/// legible: the server's `octet_length(ciphertext) <= 16 MiB` check is a
/// backstop against a writer that is not this client, not the product limit,
/// and an item that trips it comes back as an opaque rejection with the whole
/// round already spent uploading it (manifest 05 §5.1 row 13).
fn over_size_limit(item: &LocalItem) -> Option<usize> {
    let limit = upload_limit(&item.content_type);
    too_large_to_sync(&item.content_type, item.content.len()).then_some(limit)
}

/// Would cloud sync refuse this plaintext payload for its size?
///
/// This is the same gate [`CloudSync::push`] applies before encryption. History
/// presenters call it so an item that can never upload is marked before the
/// first round, on every platform.
pub use copypaste_sync::too_large_to_sync;

fn upload_limit(content_type: &str) -> usize {
    if copypaste_ipc::content_type::is_text(content_type) {
        MAX_TEXT_BYTES
    } else {
        debug_assert!(copypaste_ipc::content_type::is_binary(content_type));
        MAX_BINARY_BYTES
    }
}

#[cfg(test)]
mod tests {
    use super::super::fakes::{driver, item, key, tombstone, FakeAuth, FakeRest, FakeSource};
    use super::super::source::{CloudSource, LocalRepresentation};
    use super::*;
    use crate::crypto::{decrypt_row, open_item, open_padded_item};

    fn rich(id: &str, created_at: i64, text: &str) -> LocalItem {
        let mut clip = item(id, created_at, text);
        clip.representations = vec![LocalRepresentation {
            content_type: "text/html".into(),
            bytes: zeroize::Zeroizing::new(format!("<b>{text}</b>").into_bytes()),
            captured_at: created_at,
        }];
        clip
    }

    /// A clip's other forms travel in a signed companion row after it. A
    /// client before companions reads its marker as a format-1 type and fails
    /// to open it under the format-1 AAD, so it skips the row as undecryptable
    /// and its history never sees it.
    #[tokio::test]
    async fn a_released_client_skips_a_companion_without_touching_history() {
        let source = FakeSource::with_outgoing(vec![rich("a", 1_000, "Hello")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        assert_eq!(sync.push(&source).await.unwrap().uploaded, 1);

        let rows = sync.rest.rows.lock().unwrap();
        let clip = row_id::seal_id(&key(), "a").unwrap();
        let companion_id = row_id::seal_id(&key(), "reps_a").unwrap();
        assert_eq!(rows.len(), 2);
        assert!(rows.contains_key(&clip));
        assert_eq!(row_id::open_id(&key(), &companion_id).unwrap(), "reps_a");
        let companion = &rows[&companion_id];
        companion
            .verify_epoch(&key())
            .expect("a companion is signed like every row");
        assert_eq!(companion.content_type, REPRESENTATIONS_CONTENT_TYPE);
        assert_eq!(
            (companion.created_at, companion.origin_device_id.as_str()),
            (1_000, "device-a")
        );
        assert_eq!(
            decrypt_row(
                &companion.ciphertext,
                &companion.nonce,
                &key(),
                &companion_id
            ),
            Err(crate::crypto::CloudCryptoError::AuthFailed)
        );
    }

    /// Deleting a clip takes its other forms off the relay too, not only
    /// after the retention window.
    #[tokio::test]
    async fn a_tombstone_also_tombstones_the_clips_other_forms() {
        let sync = driver(FakeRest::default(), FakeAuth::default());
        sync.push(&FakeSource::with_outgoing(vec![rich("a", 1_000, "Hello")]))
            .await
            .unwrap();

        let stats = sync
            .push(&FakeSource::with_outgoing(vec![tombstone("a", 3_000)]))
            .await
            .unwrap();

        assert_eq!(stats.tombstoned, 1, "a companion is not a clip");
        let rows = sync.rest.rows.lock().unwrap();
        let companion = &rows[&row_id::seal_id(&key(), "reps_a").unwrap()];
        assert!(companion.deleted && companion.ciphertext.is_empty());
        assert_eq!(
            (companion.content_type.as_str(), companion.created_at),
            (REPRESENTATIONS_CONTENT_TYPE, 3_000)
        );
        companion.verify(&key()).expect("signed like every row");
    }

    /// The payload of an uploaded row, opened as a receiving device does.
    fn opened(row: &CloudItem) -> Vec<u8> {
        open_padded_item(&row.ciphertext, &row.nonce, &key(), &row.item_id)
            .unwrap()
            .1
            .to_vec()
    }

    #[tokio::test]
    async fn push_seals_every_row_so_the_backend_never_sees_plaintext() {
        let source = FakeSource::with_outgoing(vec![item("a", 1_000, "hunter2 in the clear")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        let stats = sync.push(&source).await.unwrap();
        assert_eq!(stats.uploaded, 1);

        let row = sync.rest.row("a");
        assert!(!row.ciphertext.contains("hunter2"));
        assert!(!row.nonce.is_empty());
        assert!(!row.deleted, "`deleted` must always be explicit (T-5)");

        // And it is the *cloud* key that opens it, bound to this item id.
        assert_eq!(opened(&row), b"hunter2 in the clear");
        let other = row_id::seal_id(&key(), "b").unwrap();
        assert!(open_padded_item(&row.ciphertext, &row.nonce, &key(), &other).is_err());
    }

    #[tokio::test]
    async fn content_derived_ids_reach_the_backend_only_as_row_ids() {
        let image = "0b9d2f7e-4c1a-4f0e-9a51-6f2c1d3e4b5a";
        let mut png = item(image, 1_000, "\u{89}PNG");
        png.content_type = "image/png".into();
        let source = FakeSource::with_outgoing(vec![png, tombstone("gone", 2_000)]);
        let sync = driver(FakeRest::default(), FakeAuth::default());
        sync.push(&source).await.unwrap();

        let wire = serde_json::to_string(&sync.rest.sorted_rows()).unwrap();
        assert!(!wire.contains(&image[..8]) && !wire.contains("gone"));

        let receiver = FakeSource::default();
        driver(
            FakeRest::seeded(sync.rest.sorted_rows()),
            FakeAuth::default(),
        )
        .pull(&receiver)
        .await
        .unwrap();
        assert_eq!(
            receiver.get(image).unwrap().content.as_slice(),
            "\u{89}PNG".as_bytes()
        );
        assert!(receiver.get("gone").unwrap().deleted);
    }

    #[tokio::test]
    async fn file_names_hashes_flags_and_the_source_app_travel_only_sealed() {
        let sha256 = "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08";
        let flags = r#"{"credentials":true,"privacy":{"secret":true,"transient":true}}"#;
        let file = format!(
            r#"{{"filename":"payroll-2026.pdf","mime_type":"application/pdf","transfer":{{"size_bytes":4,"sha256":"{sha256}"}}}}"#
        );
        let mut text = item("a1", 1_000, "AKIAIOSFODNN7EXAMPLE");
        text.payload_metadata = Some(flags.into());
        text.source_app_bundle_id = Some("com.example.passwords".into());
        text.source_app_name = Some("Example Passwords".into());
        let mut pdf = item("b2", 2_000, "%PDF");
        pdf.content_type = "file".into();
        pdf.payload_metadata = Some(file.clone());
        let source = FakeSource::with_outgoing(vec![text, pdf]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        assert_eq!(sync.push(&source).await.unwrap().uploaded, 2);

        let rows = sync.rest.sorted_rows();
        let wire = serde_json::to_string(&rows).unwrap();
        for needle in [
            "payroll",
            "application/pdf",
            sha256,
            "secret",
            "credentials",
            "example",
            "Passwords",
            "\"file\"",
            "\"text\"",
        ] {
            assert!(!wire.contains(needle), "{needle} reached the backend");
        }
        for row in &rows {
            assert_eq!(row.content_type, SEALED_CONTENT_TYPE);
            assert_eq!(row.payload_metadata, None);
            assert_eq!(row.source_app_bundle_id, None);
            assert_eq!(row.source_app_name, None);
            row.verify(&key()).unwrap();
        }
        let sealed = |id: &str| {
            let row = sync.rest.row(id);
            open_padded_item(&row.ciphertext, &row.nonce, &key(), &row.item_id)
                .unwrap()
                .0
        };
        let pdf = sealed("b2");
        assert_eq!(pdf.content_type, "file");
        assert_eq!(pdf.payload_metadata, Some(file));
        let text = sealed("a1");
        assert_eq!(text.content_type, "text");
        assert_eq!(text.payload_metadata.as_deref(), Some(flags));
        assert_eq!(text.source_app_name.as_deref(), Some("Example Passwords"));
    }

    #[tokio::test]
    async fn a_client_before_sealed_rows_verifies_a_sealed_row_and_cannot_open_it() {
        // 0.1.4 verifies the signature, then opens the payload under the
        // format-1 AAD, and 0.1.7 under the unpadded one. Both fail, so they
        // skip the row as undecryptable and move their cursor past it.
        let source = FakeSource::with_outgoing(vec![item("a", 1_000, "new client")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());
        sync.push(&source).await.unwrap();

        let row = sync.rest.row("a");
        row.verify_epoch(&key())
            .expect("the signature is unchanged");
        assert_eq!(
            decrypt_row(&row.ciphertext, &row.nonce, &key(), &row.item_id),
            Err(crate::crypto::CloudCryptoError::AuthFailed)
        );
        assert_eq!(
            open_item(&row.ciphertext, &row.nonce, &key(), &row.item_id).unwrap_err(),
            crate::crypto::CloudCryptoError::AuthFailed
        );
    }

    #[tokio::test]
    async fn an_item_whose_metadata_the_backend_would_have_refused_is_not_sent() {
        let mut file = item("file", 1_000, "%PDF");
        file.content_type = "file".into();
        let mut app = item("app", 1_000, "text");
        app.source_app_name = Some("x".repeat(121));
        for bad in [file, app] {
            let source = FakeSource::with_outgoing(vec![bad]);
            let sync = driver(FakeRest::default(), FakeAuth::default());
            assert_eq!(sync.push(&source).await.unwrap_err(), SyncError::Encrypt);
            assert!(sync.rest.rows.lock().unwrap().is_empty());
        }
    }

    #[tokio::test]
    async fn the_nonce_and_ciphertext_are_not_transposed() {
        // `encrypt_row` returns `(nonce, ciphertext)`; a `CloudItem` names them
        // in the other order. Both are base64 `String`, so swapping them is a
        // type-correct, silent bug that only shows up as "every synced item is
        // undecryptable" on the *other* device. Assert the columns directly
        // rather than trusting the call site.
        let source = FakeSource::with_outgoing(vec![item("a", 1_000, "round trip")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());
        sync.push(&source).await.unwrap();

        let row = sync.rest.row("a");

        // The nonce column holds exactly 24 bytes; the ciphertext column holds
        // the framed plaintext padded to its 256-byte bucket plus a 16-byte
        // tag. Neither length is a coincidence, so a transposition fails here
        // even for a 24-byte plaintext.
        use base64::engine::general_purpose::STANDARD as B64;
        use base64::Engine as _;
        assert_eq!(B64.decode(&row.nonce).unwrap().len(), 24);
        assert_eq!(B64.decode(&row.ciphertext).unwrap().len(), 256 + 16);
        assert_eq!(opened(&row), b"round trip");
    }

    #[tokio::test]
    async fn every_row_that_leaves_the_device_is_signed() {
        // The upload half of manifest 05 §5.3. Asserted over the rows the
        // backend ends up holding rather than at the call site, so a second
        // construction path added later fails here.
        let mut dead = tombstone("gone", 3_000);
        dead.content = zeroize::Zeroizing::new(b"still in memory".to_vec());
        let source = FakeSource::with_outgoing(vec![item("a", 1_000, "live"), dead]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        let stats = sync.push(&source).await.unwrap();
        assert_eq!((stats.uploaded, stats.tombstoned), (1, 1));

        for row in sync.rest.sorted_rows() {
            row.verify(&key())
                .unwrap_or_else(|_| panic!("{} was uploaded unsigned", row.item_id));
        }
    }

    #[tokio::test]
    async fn a_tombstone_keeps_the_stores_created_at() {
        let stamped = 1_700_000_000_000i64;
        let source = FakeSource::with_outgoing(vec![tombstone("a", stamped)]);
        let sync = driver(FakeRest::default(), FakeAuth::default());
        sync.push(&source).await.unwrap();

        let row = sync.rest.row("a");
        assert!(row.deleted);
        assert_eq!(
            row.created_at, stamped,
            "push must not restamp a tombstone's created_at"
        );
        row.verify(&key()).expect("signed at the store stamp");
    }

    #[tokio::test]
    async fn push_is_idempotent() {
        let source =
            FakeSource::with_outgoing(vec![item("a", 1_000, "one"), item("b", 2_000, "two")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        sync.push(&source).await.unwrap();
        let after_first: Vec<_> = sync
            .rest
            .sorted_rows()
            .iter()
            .map(|r| r.item_id.clone())
            .collect();

        sync.push(&source).await.unwrap();
        let after_second: Vec<_> = sync
            .rest
            .sorted_rows()
            .iter()
            .map(|r| r.item_id.clone())
            .collect();

        // Same set of rows: the upsert conflict target is `item_id`, so a
        // replay overwrites rather than duplicating.
        assert_eq!(after_first, after_second);
        assert_eq!(sync.rest.rows.lock().unwrap().len(), 2);
    }

    #[tokio::test]
    async fn credential_shaped_text_is_uploaded_as_ordinary_content() {
        let source = FakeSource::with_outgoing(vec![item(
            "credential-shaped",
            1_000,
            "AKIAIOSFODNN7EXAMPLE",
        )]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        let stats = sync.push(&source).await.unwrap();

        assert_eq!(stats.uploaded, 1);
        assert_eq!(
            opened(&sync.rest.row("credential-shaped")),
            b"AKIAIOSFODNN7EXAMPLE"
        );
    }

    #[tokio::test]
    async fn a_delete_travels_as_a_tombstone_and_carries_no_ciphertext() {
        // T-4: even if the local version still has content in memory, the
        // tombstone must not carry it.
        let mut dead = tombstone("a", 3_000);
        dead.content = zeroize::Zeroizing::new(b"content that must not be uploaded".to_vec());

        let source = FakeSource::with_outgoing(vec![item("a", 1_000, "live"), dead]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        let stats = sync.push(&source).await.unwrap();
        assert_eq!(stats.uploaded, 1);
        assert_eq!(stats.tombstoned, 1);

        let row = sync.rest.row("a");
        assert!(row.deleted, "the tombstone did not propagate");
        assert!(row.ciphertext.is_empty(), "a tombstone carried ciphertext");
    }

    /// Manifest 05 §9.2: an item over the shared cap is withheld rather than
    /// lost or uploaded, and a later eligible item still proceeds.
    #[tokio::test]
    async fn an_item_over_the_shared_cap_is_withheld_and_the_rest_still_upload() {
        // Test inputs, not a second classifier: IPC owns these six shapes.
        for (name, content_type, binary, metadata) in [
            ("text", "text", false, None),
            ("rtf", "text/rtf", false, None),
            ("html", "text/html", false, None),
            ("image", "image/png", true, None),
            (
                "file",
                "file",
                true,
                Some(r#"{"filename":"report.pdf","mime_type":"application/pdf"}"#),
            ),
            ("future", "application/x-future", true, None),
        ] {
            let mut at_limit = item("at-limit", 1_000, "");
            let mut bytes = if binary {
                vec![0; MAX_BINARY_BYTES]
            } else {
                "\0".repeat(MAX_TEXT_BYTES).into_bytes()
            };
            if binary {
                bytes[..3].copy_from_slice(&[0, 0xff, 0x80]);
            }
            at_limit.content = zeroize::Zeroizing::new(bytes);
            at_limit.content_type = content_type.into();
            at_limit.payload_metadata = metadata.map(str::to_owned);
            let mut over_limit = at_limit.clone();
            over_limit.item_id = "over-limit".into();
            over_limit.created_at = 2_000;
            over_limit.content.push(0);
            let expected_over_limit = over_limit.clone();
            let valid = item("valid", 3_000, "small");
            let source = FakeSource::with_outgoing(vec![at_limit, over_limit, valid]);
            let sync = driver(FakeRest::default(), FakeAuth::default());

            let stats = sync.push(&source).await.unwrap();

            assert_eq!((stats.uploaded, stats.skipped_too_large), (2, 1), "{name}");
            let id = |local: &str| row_id::seal_id(&key(), local).unwrap();
            let rows = sync.rest.rows.lock().unwrap();
            let row = rows.get(&id("at-limit")).expect("exact cap uploaded");
            row.verify(&key())
                .expect("exact-cap row has a valid signature");
            assert!(
                rows.contains_key(&id("valid")),
                "{name} blocked the following item"
            );
            assert!(
                !rows.contains_key(&id("over-limit")),
                "{name} over-cap row reached backend"
            );
            drop(rows);
            assert_eq!(
                source
                    .local_changes_since(0)
                    .unwrap()
                    .into_iter()
                    .find(|item| item.item_id == "over-limit"),
                Some(expected_over_limit),
                "{name} withheld local item was lost"
            );
        }
    }

    #[test]
    fn the_caps_are_the_manifests_and_the_boundary_is_inclusive() {
        let mut at_limit = item("a", 1, "");
        at_limit.content = zeroize::Zeroizing::new(vec![b'x'; MAX_TEXT_BYTES]);
        assert_eq!(over_size_limit(&at_limit), None, "the cap itself must fit");
        assert!(!too_large_to_sync("text", MAX_TEXT_BYTES));

        at_limit.content.push(b'x');
        assert_eq!(over_size_limit(&at_limit), Some(MAX_TEXT_BYTES));
        assert!(too_large_to_sync("text", MAX_TEXT_BYTES + 1));
        assert!(too_large_to_sync("text/rtf", MAX_TEXT_BYTES + 1));
        assert!(too_large_to_sync("image/png", MAX_BINARY_BYTES + 1));

        assert_eq!(MAX_TEXT_BYTES, copypaste_ipc::MAX_CONTENT_BYTES);
        assert_eq!(MAX_BINARY_BYTES, copypaste_ipc::MAX_CONTENT_BYTES);
        assert!(too_large_to_sync("text", 5 * 1024 * 1024));
    }

    #[tokio::test]
    async fn push_does_not_move_the_download_watermark() {
        let source = FakeSource::with_outgoing(vec![item("a", 5_000, "x")]);
        let sync = driver(FakeRest::default(), FakeAuth::default());

        sync.push(&source).await.unwrap();
        assert_eq!(source.pull_cursor().unwrap(), Default::default());
    }

    /// The upload floor is what push offers from, so a download watermark that
    /// has run ahead of local time cannot strand local items.
    #[tokio::test]
    async fn push_offers_from_the_upload_floor_not_the_watermark() {
        let source = FakeSource::with_outgoing(vec![item("a", 1_000, "written here")]);
        // Another device's rows dragged the download cursor past ours.
        source
            .set_pull_cursor(&crate::sync::PullCursor {
                position: 9_000,
                ..Default::default()
            })
            .unwrap();

        let sync = driver(FakeRest::default(), FakeAuth::default());
        let stats = sync.push(&source).await.unwrap();
        assert_eq!(
            stats.uploaded, 1,
            "a local item was stranded below the cursor"
        );
        assert!(!sync.rest.row("a").deleted);

        // Once the round is over and the owner advances the floor past it, the
        // same item stops being re-offered.
        source.set_upload_floor(2_000);
        assert_eq!(sync.push(&source).await.unwrap().uploaded, 0);
    }
}
