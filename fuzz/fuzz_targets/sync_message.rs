#![no_main]

use copypaste_p2p::SyncMessage;
use libfuzzer_sys::fuzz_target;
use zeroize::Zeroizing;

// Covers the JSON codec, file chunks and the binary items envelope.
fuzz_target!(|data: &[u8]| {
    let owned = SyncMessage::decode_owned(Zeroizing::new(data.to_vec()));
    let Ok(message) = SyncMessage::decode(data) else {
        assert!(owned.is_err());
        return;
    };
    assert_eq!(owned.ok().as_ref(), Some(&message));
    let encoded = message.encode().expect("a decoded message re-encodes");
    assert_eq!(SyncMessage::decode(&encoded).ok(), Some(message));
});
