#![no_main]

use copypaste_cloud::rest::body::{split_row_page, RowPage};
use libfuzzer_sys::fuzz_target;

fn ids(page: &RowPage) -> (Vec<&str>, &[String], bool) {
    let rows = page.rows.iter().map(|row| row.item_id.as_str()).collect();
    (rows, &page.oversized, page.cut)
}

// A page must read the same however the socket splits it.
fuzz_target!(|data: &[u8]| {
    let Some((&split, body)) = data.split_first() else {
        return;
    };
    let whole = split_row_page(body, body.len());
    let pieces = split_row_page(body, usize::from(split));
    match (&whole, &pieces) {
        (Ok(whole), Ok(pieces)) => assert_eq!(ids(whole), ids(pieces)),
        (whole, pieces) => assert_eq!(whole.is_ok(), pieces.is_ok()),
    }
    for row in whole.iter().flat_map(|page| &page.rows) {
        let _ = row.key_epoch();
        let _ = row.ciphertext_bytes();
        let _ = row.nonce_bytes();
    }
});
