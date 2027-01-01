//! Real StoreSource sessions exercise encrypted spill on both runtime flavors.
use std::sync::Arc;

use copypaste_core::{Keyring, NewItem, Store, StoreSource};
use copypaste_p2p::protocol::SyncMessage;
use copypaste_p2p::sync::{run_initiator, run_responder, SyncChannel, SyncCursor, SyncError};
use tokio::sync::mpsc;

struct Channel {
    tx: mpsc::Sender<Vec<u8>>,
    rx: mpsc::Receiver<Vec<u8>>,
}
impl SyncChannel for Channel {
    async fn send(&mut self, message: SyncMessage) -> Result<(), SyncError> {
        self.tx
            .send(message.encode()?)
            .await
            .map_err(|_| SyncError::Channel("closed".into()))
    }
    async fn recv(&mut self) -> Result<SyncMessage, SyncError> {
        SyncMessage::decode(
            &self
                .rx
                .recv()
                .await
                .ok_or_else(|| SyncError::Channel("closed".into()))?,
        )
        .map_err(Into::into)
    }
}
fn channels() -> (Channel, Channel) {
    let (a_tx, a_rx) = mpsc::channel(8);
    let (b_tx, b_rx) = mpsc::channel(8);
    (
        Channel { tx: a_tx, rx: b_rx },
        Channel { tx: b_tx, rx: a_rx },
    )
}

fn fill(store: &Store, keys: &Keyring, count: i64) {
    let now = copypaste_core::now_ms();
    for i in 0..count {
        let id = format!("item-{i:05}");
        let content = format!("content-{i}");
        let (nonce, content_ciphertext) =
            copypaste_core::encrypt(content.as_bytes(), &keys.item_key(), &id).unwrap();
        store
            .insert(NewItem {
                id,
                nonce,
                content_ciphertext,
                content_type: "text".into(),
                content_hash: copypaste_core::compute_content_hash(content.as_bytes()),
                search_text: None,
                created_at: now - 10_000 + i,
                app_bundle_id: None,
                app_name: None,
                payload_metadata: None,
            })
            .unwrap();
    }
}

async fn large_session() {
    let root = tempfile::tempdir().unwrap();
    let keys_a = Arc::new(Keyring::from_secret(&[91; 32]));
    let keys_b = Arc::new(Keyring::from_secret(&[92; 32]));
    let a = Store::open(&root.path().join("a.db"), &keys_a.db_key()).unwrap();
    let b = Store::open(&root.path().join("b.db"), &keys_b.db_key()).unwrap();
    fill(&a, &keys_a, 5000);
    let source_a = StoreSource::new(a, keys_a, "device-a".into(), "A".into(), Default::default());
    let source_b = StoreSource::new(
        b.clone(),
        keys_b,
        "device-b".into(),
        "B".into(),
        Default::default(),
    );
    let mut left = SyncCursor::default();
    let mut right = SyncCursor::default();
    for _ in 0..6 {
        let (mut a, mut b) = channels();
        let (result_a, result_b) = tokio::join!(
            run_initiator(&mut a, &source_a, None, left),
            run_responder(&mut b, &source_b, None, right)
        );
        left = result_a.unwrap().cursor;
        right = result_b.unwrap().cursor;
    }
    assert!(root.path().join(".copypaste-sync-workspaces").is_dir());
    assert_eq!(b.count().unwrap(), 5000);
}

/// More clips than one session asks for would otherwise keep the cursor back,
/// and every session would fetch what the limit then deletes.
#[tokio::test]
async fn a_device_at_its_history_limit_fetches_nothing_the_limit_deletes() {
    let keys_a = Arc::new(Keyring::from_secret(&[93; 32]));
    let keys_b = Arc::new(Keyring::from_secret(&[94; 32]));
    let a = Store::open_in_memory(&keys_a.db_key()).unwrap();
    let b = Store::open_in_memory(&keys_b.db_key()).unwrap();
    fill(&a, &keys_a, 2_500);
    let limited = copypaste_ipc::ConfigData {
        history_limit: 1_000,
        ..Default::default()
    };
    let source_a = StoreSource::new(a, keys_a, "device-a".into(), "A".into(), Default::default());
    let source_b = StoreSource::new(b.clone(), keys_b, "device-b".into(), "B".into(), limited);
    let mut read = SyncCursor::default();
    let mut received = Vec::new();
    for _ in 0..3 {
        let (mut a, mut b) = channels();
        let (sent, got) = tokio::join!(
            run_initiator(&mut a, &source_a, None, SyncCursor::default()),
            run_responder(&mut b, &source_b, None, read)
        );
        sent.unwrap();
        let got = got.unwrap();
        read = got.cursor;
        received.push(got.stats.received);
    }
    assert_eq!(received, [1_000, 0, 0]);
    assert!(read.since_ms > b.get("item-02499").unwrap().unwrap().created_at);
}

#[tokio::test(flavor = "current_thread")]
async fn encrypted_spill_session_converges_current_thread() {
    large_session().await;
}
#[tokio::test(flavor = "multi_thread", worker_threads = 2)]
async fn encrypted_spill_session_converges_multi_thread() {
    large_session().await;
}
