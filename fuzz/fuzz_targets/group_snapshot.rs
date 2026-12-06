#![no_main]

use copypaste_p2p::group::GroupSnapshot;
use libfuzzer_sys::fuzz_target;

fuzz_target!(|data: &[u8]| {
    let Ok(json) = std::str::from_utf8(data) else {
        return;
    };
    let Ok(snapshot) = GroupSnapshot::decode(json) else {
        return;
    };
    let encoded = snapshot.encode().expect("a decoded roster re-encodes");
    assert_eq!(GroupSnapshot::decode(&encoded).ok(), Some(snapshot));
});
