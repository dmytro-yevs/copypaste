#![no_main]

use std::collections::HashMap;
use std::net::{IpAddr, Ipv4Addr};

use copypaste_p2p::discovery::{peer_from_record, MAX_PAIRING_IDS_PER_PEER};
use libfuzzer_sys::fuzz_target;

// Input: the service name on the first line, then one `key=value` TXT
// attribute per line, as any LAN host may publish them.
fuzz_target!(|data: &[u8]| {
    let Ok(text) = std::str::from_utf8(data) else {
        return;
    };
    let mut lines = text.split('\n');
    let service_name = lines.next().unwrap_or_default();
    let attributes: HashMap<String, String> = lines
        .map(|line| line.split_once('=').unwrap_or((line, "")))
        .map(|(key, value)| (key.to_owned(), value.to_owned()))
        .collect();
    let host = IpAddr::V4(Ipv4Addr::new(192, 0, 2, 7));
    if let Some(peer) = peer_from_record(service_name, host, 4242, &attributes, 0) {
        assert!(peer.pairing_ids.len() <= MAX_PAIRING_IDS_PER_PEER);
    }
});
