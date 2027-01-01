//! The sync driver: local history in, cloud rows out, and back again.
//!
//! # This module does not decide which version wins
//!
//! Manifest 05 INV-C2 requires every transport to use the same full ordering.
//! The comparator lives behind [`CloudSource::apply_remote`], in the daemon's
//! store, alongside the one the P2P transport calls. This module hands a version
//! down and is told whether it won; there is no second comparator to drift.
//!
//! # `created_at` is a wall clock
//!
//! v2 has no Lamport stamp. What the stamp bought was monotonicity — a device
//! with a wrong clock could not outrank a newer write — and a wall clock can.
//! [`MAX_FUTURE_SKEW_MS`] is what replaces it: a version stamped further ahead
//! than that is refused, so one row stamped `i64::MAX` cannot win every future
//! comparison for its `item_id` and censor that item everywhere. Refusal skips
//! one version; it never fails the round and never deletes (R-CLK-2). No skew
//! correction is attempted.
//!
//! # The cursors
//!
//! The download cursor is a position the backend assigns, with the item id as
//! its tie-break; [`pull`] has its rules. The upload floor is this device's
//! own clock, and its bound is **inclusive**: manifest 05 §4.4 records that a
//! strict `>` on a millisecond cursor permanently lost every row sharing the
//! boundary millisecond once a burst filled a page. Re-offering a boundary row
//! is free — upsert and LWW both absorb it.
//!
//! The source stores both independently of the item rows, so evicting history
//! to a storage cap cannot move them backwards (INV-N5). The download cursor
//! moves past every row it reads, including ones skipped as undecryptable, so
//! an unreadable row is not re-fetched forever (INV-I4).
//!
//! # A version has to prove where it came from
//!
//! [`CloudSync::pull`] verifies each row's metadata signature before anything
//! else looks at it, and refuses what does not verify — an unsigned or wrongly
//! signed row is not a version of anything, it is a write by something that
//! does not hold the sync key (manifest 05 §5.3). Refusing is not free of
//! consequences for the cursor, and the rule that follows from that is on
//! [`pull`].
//!
//! # Errors never carry a secret
//!
//! Every [`SyncError`] payload is a `&'static str`, so there is nothing to
//! interpolate a path, a token or a passphrase into.

pub mod adapters;
pub mod cadence;
pub mod driver;
mod group;
pub mod outcome;
pub mod pull;
pub mod push;
pub mod retry;
pub mod source;
mod space;
#[cfg(feature = "storage")]
pub mod store;
pub mod transport;
pub mod unreadable;

#[cfg(test)]
mod fakes;

pub use cadence::{
    AdaptiveCadence, MAX_POLL_INTERVAL, MAX_POLL_INTERVAL_WITHOUT_PUSH, MIN_POLL_INTERVAL,
};
pub use driver::CloudSync;
pub use outcome::{SyncError, SyncStats};
pub use pull::MAX_FUTURE_SKEW_MS;
pub use push::{too_large_to_sync, MAX_BINARY_BYTES, MAX_TEXT_BYTES};
pub use source::{
    Applied, CloudSource, LocalItem, LocalRepresentation, PullCursor, VersionRepresentations,
};
#[cfg(feature = "storage")]
pub use store::{floor_after_round, Offer, Scan, StoreView, UPLOAD_SCAN_LIMIT};
pub use transport::{AuthApi, AuthFault, RestApi, TransportFault};
pub use unreadable::{Sweep, UnreadableUploads, UploadFloor};

#[cfg(test)]
mod tests {
    use std::sync::Arc;
    use std::time::Duration;

    use super::fakes::{config, item, key, session, FakeAuth, FakeRest, FakeSource, ACCOUNT, PASS};
    use super::retry::{MAX_RETRY_AFTER, RETRY_AFTER_FALLBACK};
    use super::*;
    use crate::rest::CloudItem;

    #[tokio::test]
    async fn two_devices_converge_through_the_backend() {
        // Device A pushes; device B, holding the same passphrase and account,
        // pulls and reads the plaintext back. This is the round trip that the
        // whole crate exists for.
        let backend = Arc::new(FakeRest::default());

        let a_source = FakeSource::with_outgoing(vec![item("a", 1_000, "shared clipboard text")]);
        let device_a = CloudSync::new(
            SharedRest(Arc::clone(&backend)),
            FakeAuth::default(),
            key(),
            config(),
            session("token-1"),
        );
        device_a.push(&a_source).await.unwrap();

        let b_source = FakeSource::default();
        let device_b = CloudSync::new(
            SharedRest(Arc::clone(&backend)),
            FakeAuth::default(),
            // Re-derived independently: no shared state but the passphrase.
            crate::crypto::derive_sync_key(PASS, ACCOUNT).unwrap(),
            config(),
            session("token-2"),
        );
        let stats = device_b.pull(&b_source).await.unwrap();

        assert_eq!(stats.applied, 1);
        assert_eq!(
            b_source.get("a").unwrap().content.as_slice(),
            b"shared clipboard text"
        );

        // Replaying the whole exchange changes nothing on either side.
        device_a.push(&a_source).await.unwrap();
        let replay = device_b.pull(&b_source).await.unwrap();
        assert_eq!(replay.applied, 0);
    }

    #[tokio::test]
    async fn a_file_payload_keeps_its_signed_metadata_through_cloud() {
        let backend = Arc::new(FakeRest::default());
        let metadata = r#"{"filename":"report.pdf","mime_type":"application/pdf"}"#;
        let a_source = FakeSource::with_outgoing(vec![LocalItem {
            item_id: "file-a".into(),
            content: zeroize::Zeroizing::new(b"%PDF-binary".to_vec()),
            content_type: "file".into(),
            payload_metadata: Some(metadata.into()),
            source_app_bundle_id: None,
            source_app_name: None,
            created_at: 1_000,
            deleted: false,
            origin_device_id: "device-a".into(),
            representations: Vec::new(),
            forms_at: None,
        }]);
        let device_a = CloudSync::new(
            SharedRest(Arc::clone(&backend)),
            FakeAuth::default(),
            key(),
            config(),
            session("token-1"),
        );
        device_a.push(&a_source).await.unwrap();

        let b_source = FakeSource::default();
        let device_b = CloudSync::new(
            SharedRest(Arc::clone(&backend)),
            FakeAuth::default(),
            crate::crypto::derive_sync_key(PASS, ACCOUNT).unwrap(),
            config(),
            session("token-2"),
        );
        assert_eq!(device_b.pull(&b_source).await.unwrap().applied, 1);

        let received = b_source.get("file-a").unwrap();
        assert_eq!(received.content.as_slice(), b"%PDF-binary");
        assert_eq!(received.payload_metadata.as_deref(), Some(metadata));
    }

    #[cfg(feature = "storage")]
    #[tokio::test(flavor = "multi_thread")]
    async fn explicit_privacy_survives_cloud_and_relay_without_inventing_legacy_flags() {
        use copypaste_core::{Keyring, PayloadMetadata, SourceAppIconMetadata, Store, StoreSource};
        use copypaste_ipc::{ClipboardPrivacy, ConfigData};
        let make = |secret, name: &str| {
            let keys = Arc::new(Keyring::from_secret(&[secret; 32]));
            let store = Store::open_in_memory(&keys.db_key()).unwrap();
            let identity = store.device_identity(name).unwrap();
            let shared = StoreSource::new(
                store.clone(),
                Arc::clone(&keys),
                identity.device_id.clone(),
                identity.device_name,
                ConfigData::default(),
            );
            let view = StoreView::new(shared, identity.device_id);
            (keys, store, view)
        };
        let (sender_keys, sender, sender_view) = make(111, "sender");
        let (receiver_keys, receiver, receiver_view) = make(112, "receiver");
        let (_, relay, relay_view) = make(113, "relay");
        let mut png = std::io::Cursor::new(Vec::new());
        image::DynamicImage::new_rgba8(1, 1)
            .write_to(&mut png, image::ImageFormat::Png)
            .unwrap();
        let privacy = ClipboardPrivacy {
            secret: true,
            transient: true,
        };
        let metadata = PayloadMetadata {
            credentials: false,
            secret_override: None,
            privacy,
            file: None,
            source_app_icon: SourceAppIconMetadata::new(&png.into_inner(), 1, 1),
        }
        .to_json("text")
        .unwrap();
        for (id, metadata) in [
            ("private", metadata),
            ("legacy", r#"{"legacy_private":true}"#.into()),
        ] {
            let text = format!("synthetic {id} cloud record");
            let (nonce, content_ciphertext) =
                copypaste_core::encrypt(text.as_bytes(), &sender_keys.item_key(), id).unwrap();
            sender
                .insert(copypaste_core::NewItem {
                    id: id.into(),
                    nonce,
                    content_ciphertext,
                    content_type: "text".into(),
                    content_hash: copypaste_core::compute_content_hash(text.as_bytes()),
                    search_text: None,
                    created_at: 1000,
                    app_bundle_id: Some(format!("com.example.{id}")),
                    app_name: Some("Synthetic".into()),
                    payload_metadata: Some(metadata),
                })
                .unwrap();
        }
        let backend = Arc::new(FakeRest::default());
        let device_a = CloudSync::new(
            SharedRest(Arc::clone(&backend)),
            FakeAuth::default(),
            key(),
            config(),
            session("token-1"),
        );
        let outgoing = sender_view
            .scan(&sender, 0, None, 0, &UnreadableUploads::default())
            .unwrap()
            .items;
        assert_eq!(outgoing.len(), 2);
        let a_source = FakeSource::with_outgoing(outgoing);
        assert_eq!(device_a.push(&a_source).await.unwrap().uploaded, 2);
        let device_b = CloudSync::new(
            SharedRest(Arc::clone(&backend)),
            FakeAuth::default(),
            key(),
            config(),
            session("token-2"),
        );
        let b_source = FakeSource::default();
        let downloaded = device_b.pull(&b_source).await.unwrap();
        assert_eq!(
            (
                downloaded.applied,
                downloaded.skipped_forged,
                downloaded.skipped_undecryptable
            ),
            (2, 0, 0)
        );
        let incoming = ["private", "legacy"]
            .map(|id| b_source.get(id).unwrap())
            .to_vec();
        assert!(receiver_view
            .apply_page(incoming)
            .unwrap()
            .iter()
            .all(|outcome| matches!(outcome, Applied::Merged)));
        let forwarded = receiver_view
            .scan(&receiver, 0, None, 0, &UnreadableUploads::default())
            .unwrap()
            .items;
        assert!(relay_view
            .apply_page(forwarded)
            .unwrap()
            .iter()
            .all(|outcome| matches!(outcome, Applied::Merged)));
        for id in ["private", "legacy"] {
            let row = receiver.get(id).unwrap().unwrap();
            let clear = copypaste_core::decrypt(
                &row.content_ciphertext,
                &row.nonce,
                &receiver_keys.item_key(),
                id,
            )
            .unwrap();
            assert_eq!(
                clear.as_slice(),
                format!("synthetic {id} cloud record").as_bytes()
            );
            for (store, view) in [(&receiver, &receiver_view), (&relay, &relay_view)] {
                let row = store.get(id).unwrap().unwrap();
                assert_eq!(row.clipboard_privacy().secret, id == "private");
                assert_eq!(
                    store
                        .search("synthetic", 10)
                        .unwrap()
                        .into_iter()
                        .map(|item| item.id)
                        .collect::<Vec<_>>(),
                    ["legacy"],
                );
                let metadata = view
                    .shared()
                    .store()
                    .payload_metadata_for_sync(&row)
                    .unwrap();
                if id == "private" {
                    let envelope = PayloadMetadata::from_json(&metadata.unwrap(), "text").unwrap();
                    assert_eq!(envelope.privacy, privacy);
                    assert!(envelope.source_app_icon.is_some());
                } else {
                    assert!(row.clipboard_privacy().is_empty());
                    assert!(metadata.is_none());
                }
            }
        }
        assert_eq!(
            sender
                .get("legacy")
                .unwrap()
                .unwrap()
                .payload_metadata
                .as_deref(),
            Some(r#"{"legacy_private":true}"#)
        );
    }

    /// A device whose history is a real store, with the upload floor its host
    /// keeps.
    #[cfg(feature = "storage")]
    struct Device {
        keys: Arc<copypaste_core::Keyring>,
        view: StoreView,
        floor: std::sync::Mutex<i64>,
        cursor: std::sync::Mutex<PullCursor>,
        sync: CloudSync<SharedRest, FakeAuth>,
    }

    #[cfg(feature = "storage")]
    impl Device {
        fn new(name: &str, backend: &Arc<FakeRest>) -> Self {
            use copypaste_core::{Keyring, Store, StoreSource};
            let keys = Arc::new(Keyring::from_secret(&[name.as_bytes()[0]; 32]));
            let store = Store::open_in_memory(&keys.db_key()).unwrap();
            let shared = StoreSource::new(
                store,
                Arc::clone(&keys),
                name.into(),
                name.into(),
                Default::default(),
            );
            Self {
                keys,
                view: StoreView::new(shared, name.into()),
                floor: Default::default(),
                cursor: Default::default(),
                sync: CloudSync::new(
                    SharedRest(Arc::clone(backend)),
                    FakeAuth::default(),
                    key(),
                    config(),
                    session("token-1"),
                ),
            }
        }

        fn copy(&self, at: i64, forms: &[copypaste_core::Representation]) -> String {
            copypaste_core::ingest::ingest_text_with_rules(
                self.view.shared().store(),
                &self.keys,
                "Hi",
                "text",
                at,
                None,
                None,
                None,
                &Default::default(),
                Default::default,
                &Default::default(),
                forms,
            )
            .unwrap()
            .into_item()
            .id
        }

        /// Takes a version of the clip from a peer, which says of its forms
        /// at most that the copy of `forms_at` had none.
        fn learn(&self, id: &str, created_at: i64, forms_at: Option<i64>) -> bool {
            let version = copypaste_core::RemoteVersion {
                item_id: id,
                content: "Hi",
                binary_content: None,
                payload_metadata: None,
                content_type: "text",
                created_at,
                deleted: false,
                content_hash: None,
                origin_device_id: "released",
                app_bundle_id: None,
                app_name: None,
                representations: &[],
                forms_at,
            };
            let applied = self.view.shared().apply_versions(&[version]).unwrap();
            self.requeue(applied.changed_since)
        }

        fn stamp(&self, id: &str) -> i64 {
            let store = self.view.shared().store();
            store.version(id).unwrap().unwrap().created_at
        }

        fn forms(&self, id: &str) -> Vec<Vec<u8>> {
            let (forms, _) = self.view.shared().shared_forms(id, &[]).unwrap();
            forms.into_iter().map(|form| form.bytes.to_vec()).collect()
        }

        async fn round(&self, started: i64) {
            self.sync.sync(self).await.unwrap();
            *self.floor.lock().unwrap() = started;
        }

        fn requeue(&self, stamp: Option<i64>) -> bool {
            let mut floor = self.floor.lock().unwrap();
            *floor = stamp.map_or(*floor, |stamp| stamp.min(*floor));
            stamp.is_some()
        }
    }

    #[cfg(feature = "storage")]
    impl CloudSource for Device {
        fn device_id(&self) -> String {
            self.view.device_id().into()
        }
        fn local_changes_since(&self, since_ms: i64) -> Result<Vec<LocalItem>, SyncError> {
            let store = self.view.shared().store();
            let scan = self
                .view
                .scan(store, since_ms, None, 0, &UnreadableUploads::default())?;
            Ok(scan.items)
        }
        fn apply_remote(&self, item: LocalItem) -> Result<Applied, SyncError> {
            Ok(self.view.apply_page(vec![item])?.remove(0))
        }
        fn pull_cursor(&self) -> Result<PullCursor, SyncError> {
            Ok(self.cursor.lock().unwrap().clone())
        }
        fn set_pull_cursor(&self, cursor: &PullCursor) -> Result<(), SyncError> {
            *self.cursor.lock().unwrap() = cursor.clone();
            Ok(())
        }
        fn upload_floor(&self) -> Result<i64, SyncError> {
            Ok(*self.floor.lock().unwrap())
        }
        fn requeue_local_winner(&self, incoming: &LocalItem) -> Result<bool, SyncError> {
            Ok(self.requeue(self.view.requeue_stamp(incoming)?))
        }
        fn attach_representations(&self, set: VersionRepresentations) -> Result<bool, SyncError> {
            Ok(self.requeue(self.view.attach_representations(set)?.newer_here))
        }
    }

    #[cfg(feature = "storage")]
    fn html(link: &str) -> copypaste_core::Representation {
        let body = format!("<a href={link}>Hi</a>");
        copypaste_core::Representation::new("text/html", body.into_bytes())
    }

    /// `a` was offline while `b` copied the clip again, and `b` is gone when
    /// `a` returns with an older version of its own.
    #[cfg(feature = "storage")]
    #[tokio::test]
    async fn an_unread_version_is_read_and_not_written_over() {
        let backend = Arc::new(FakeRest::default());
        let [a, b] = ["a", "b"].map(|name| Device::new(name, &backend));
        let id = a.copy(1_000, &[]);
        a.round(1_100).await;
        b.round(1_200).await;
        a.copy(2_000, &[]);
        b.copy(3_000, &[html("new")]);
        b.round(3_100).await;

        a.round(3_200).await;

        assert_eq!(backend.row(&id).created_at, 3_000);
        assert_eq!(a.stamp(&id), 3_000);
        assert_eq!(a.forms(&id), [html("new").bytes.to_vec()]);
    }

    /// Two devices can still write at once. The one whose version is lost sees
    /// the older one in its place, although it had dealt with that one before.
    #[cfg(feature = "storage")]
    #[tokio::test]
    async fn a_newer_version_lost_from_the_backend_goes_up_again() {
        let backend = Arc::new(FakeRest::default());
        let [a, b] = ["a", "b"].map(|name| Device::new(name, &backend));
        let id = a.copy(1_000, &[]);
        a.round(1_100).await;
        let earlier = backend.sorted_rows();
        assert_eq!(earlier.len(), 1, "a new clip has no older forms to retire");
        b.round(1_200).await;
        b.copy(2_000, &[]);
        b.round(2_100).await;
        backend.upsert("token-1", &earlier).await.unwrap();
        assert_eq!(backend.row(&id).created_at, 1_000);

        b.round(2_200).await;

        assert_eq!(backend.row(&id).created_at, 2_000);
    }

    /// A copy without forms says so in its own row. When that row does not go
    /// up, because a newer version is there or because others have read it,
    /// the older forms on the backend still have to be taken back.
    #[cfg(feature = "storage")]
    #[tokio::test]
    async fn a_copy_without_forms_takes_back_older_ones_under_another_version() {
        for passed_over in [true, false] {
            let backend = Arc::new(FakeRest::default());
            let [a, c] = ["a", "c"].map(|name| Device::new(name, &backend));
            let id = a.copy(1_000, &[html("old")]);
            a.round(1_100).await;
            c.round(1_200).await;
            assert_eq!(c.forms(&id).len(), 1);
            if passed_over {
                a.copy(2_000, &[]);
                // A version that knows nothing of the forms.
                let released = super::fakes::driver(FakeRest::default(), FakeAuth::default());
                let clip = FakeSource::with_outgoing(vec![item(&id, 3_000, "Hi")]);
                released.push(&clip).await.unwrap();
                let rows = released.rest.sorted_rows();
                backend.upsert("token-1", &rows).await.unwrap();
            } else {
                a.learn(&id, 3_000, None);
                a.round(3_100).await;
                c.round(3_200).await;
                assert!(a.learn(&id, 2_000, Some(2_000)));
            }
            a.round(3_300).await;
            c.round(3_400).await;

            assert_eq!((a.stamp(&id), c.stamp(&id)), (3_000, 3_000));
            assert!(c.forms(&id).is_empty(), "passed over: {passed_over}");
        }
    }

    /// A delete takes the forms off the backend with the clip. A device that
    /// had not seen it copies the clip again and has no forms to put back.
    #[cfg(feature = "storage")]
    #[tokio::test]
    async fn forms_removed_with_a_delete_that_lost_go_up_again() {
        let backend = Arc::new(FakeRest::default());
        let [a, b] = ["a", "b"].map(|name| Device::new(name, &backend));
        let id = a.copy(1_000, &[html("one")]);
        a.round(1_100).await;
        let other = super::fakes::driver(FakeRest::default(), FakeAuth::default());
        for version in [super::fakes::tombstone(&id, 2_000), item(&id, 3_000, "Hi")] {
            let source = FakeSource::with_outgoing(vec![version]);
            other.push(&source).await.unwrap();
        }
        let rows = other.rest.sorted_rows();
        assert_eq!(rows.len(), 2, "a live clip beside removed forms");
        backend.upsert("token-1", &rows).await.unwrap();

        a.round(3_100).await;
        b.round(3_200).await;

        assert_eq!((a.stamp(&id), b.stamp(&id)), (3_000, 3_000));
        assert_eq!(b.forms(&id), [html("one").bytes.to_vec()]);
    }

    /// The clip and its forms were written after the listing, which named only
    /// the older row of the forms.
    #[cfg(feature = "storage")]
    #[tokio::test]
    async fn forms_fetched_before_their_clip_are_read_again_with_it() {
        let backend = Arc::new(FakeRest::default());
        let [a, b] = ["a", "b"].map(|name| Device::new(name, &backend));
        let id = a.copy(1_000, &[html("one")]);
        a.round(1_100).await;
        let companion = crate::crypto::row_id::seal_id(&key(), &format!("reps_{id}")).unwrap();
        let mut listed = backend.list_since("token-1", 0, None, 10).await.unwrap();
        listed.retain(|row| row.item_id == companion);
        listed[0].position -= 1;
        let (cursor, _) = b.sync.load_cursor(&b).unwrap();
        let listed = super::pull::Listed {
            rows: listed,
            all: true,
        };
        b.sync.pull_from(&b, cursor, Some(listed)).await.unwrap();
        assert_eq!(b.view.shared().store().count().unwrap(), 0);

        b.round(1_200).await;

        assert_eq!(b.forms(&id), [html("one").bytes.to_vec()]);
    }

    /// `b` uploads a newer version of a clip with forms older than those of
    /// `a`: the newest forms, or their absence, win on every device, one that
    /// joins later included, and then nothing more is uploaded.
    #[cfg(feature = "storage")]
    #[tokio::test]
    async fn the_newest_forms_win_on_devices_that_meet_only_in_the_cloud() {
        for forms in [vec![html("new")], Vec::new()] {
            let backend = Arc::new(FakeRest::default());
            let [a, b, c] = ["a", "b", "c"].map(|name| Device::new(name, &backend));
            let id = a.copy(1_000, &[html("old")]);
            a.round(1_100).await;
            b.round(1_200).await;
            assert_eq!(a.copy(2_000, &forms), id);
            a.round(2_100).await;
            // A version without forms, as a released device restamps the clip.
            assert!(b.learn(&id, 3_000, None));

            for (round, device) in [&b, &a, &b, &c].into_iter().enumerate() {
                device.round(3_100 + round as i64).await;
            }

            let newest: Vec<_> = forms.iter().map(|form| form.bytes.to_vec()).collect();
            for device in [&a, &b, &c] {
                assert_eq!(device.forms(&id), newest, "{}", device.device_id());
            }
            let uploads = || backend.upserts.load(std::sync::atomic::Ordering::SeqCst);
            let settled = uploads();
            for device in [&a, &b, &c] {
                device.round(4_000).await;
            }
            assert_eq!(uploads(), settled);
        }
    }

    /// One backend shared by two drivers.
    struct SharedRest(Arc<FakeRest>);

    impl RestApi for SharedRest {
        async fn list_since(
            &self,
            token: &str,
            position: i64,
            after_item_id: Option<&str>,
            limit: u32,
        ) -> Result<Vec<crate::rest::RowListing>, TransportFault> {
            self.0
                .list_since(token, position, after_item_id, limit)
                .await
        }
        async fn fetch_rows(
            &self,
            token: &str,
            item_ids: &[String],
        ) -> Result<crate::rest::RowPage, TransportFault> {
            self.0.fetch_rows(token, item_ids).await
        }
        async fn upsert(&self, token: &str, items: &[CloudItem]) -> Result<(), TransportFault> {
            self.0.upsert(token, items).await
        }
    }

    #[test]
    fn the_tunables_are_the_documented_ones() {
        assert_eq!(MIN_POLL_INTERVAL, Duration::from_secs(5));
        assert_eq!(MAX_POLL_INTERVAL, Duration::from_secs(300));
        // Manifest 05 §4.8's "WS down / never connected" interval, exactly.
        assert_eq!(MAX_POLL_INTERVAL_WITHOUT_PUSH, Duration::from_secs(10));
        assert_eq!(RETRY_AFTER_FALLBACK, Duration::from_secs(1));
        assert_eq!(MAX_RETRY_AFTER, Duration::from_secs(30));
        // Mirrors `copypaste_p2p::sync::MAX_FUTURE_SKEW_MS`; the two transports
        // share an ordering, so they must share what counts as a valid stamp.
        assert_eq!(MAX_FUTURE_SKEW_MS, 24 * 60 * 60 * 1000);
    }
}
