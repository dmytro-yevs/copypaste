#![no_main]

use copypaste_cloud::crypto::open_sealed_plaintext;
use libfuzzer_sys::fuzz_target;

fuzz_target!(|data: &[u8]| {
    if let Ok((metadata, payload)) = open_sealed_plaintext(data) {
        assert!(metadata.is_bounded());
        assert!(payload.len() < data.len());
    }
});
