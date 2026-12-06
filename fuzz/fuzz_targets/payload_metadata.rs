#![no_main]

use copypaste_payload::{FileDescriptor, FileMetadata, PayloadMetadata, SourceAppIconMetadata};
use libfuzzer_sys::fuzz_target;

const CONTENT_TYPES: [&str; 4] = ["text", "image/png", "file", "application/octet-stream"];

// The first byte picks the content type, or the PNG source-app icon decoder.
fuzz_target!(|data: &[u8]| {
    let Some((&mode, rest)) = data.split_first() else {
        return;
    };
    if let Some(edge) = mode.checked_sub(CONTENT_TYPES.len() as u8) {
        let side = u32::from(edge % 64) + 1;
        let _ = SourceAppIconMetadata::new(rest, side, side);
        return;
    }
    let _ = FileDescriptor::from_slice(rest);
    let Ok(json) = std::str::from_utf8(rest) else {
        return;
    };
    let content_type = CONTENT_TYPES[usize::from(mode)];
    let _ = PayloadMetadata::privacy_from_json(json);
    let _ = FileMetadata::from_json(json);
    let Some(metadata) = PayloadMetadata::from_json(json, content_type) else {
        return;
    };
    // A legacy file record grows when re-encoded, so it may outgrow the cap.
    if let Some(encoded) = metadata.to_json(content_type) {
        assert_eq!(
            PayloadMetadata::from_json(&encoded, content_type),
            Some(metadata)
        );
    }
});
