#![no_main]

use std::net::SocketAddr;

use copypaste_relay::proto::{
    observe_reply, parse_observe_reply, verify, Control, Event, Hello, MAX_CONTROL_BYTES,
    MAX_REGISTRATIONS,
};
use libfuzzer_sys::fuzz_target;

// The relay reads `Hello` and `Control` from any client; the device client
// reads `Event` from the relay. Both cap text before parsing, as here.
fuzz_target!(|data: &[u8]| {
    if data.len() <= MAX_CONTROL_BYTES {
        let _ = serde_json::from_slice::<Hello>(data);
        let _ = serde_json::from_slice::<Event>(data);
        if let Ok(Control::Register(register)) = serde_json::from_slice::<Control>(data) {
            for signed in register.signed.iter().take(MAX_REGISTRATIONS) {
                let _ = verify(&[0; 32], signed);
            }
        }
    }
    let _ = parse_observe_reply(data, &[0; 16]);
    let from = SocketAddr::from(([192, 0, 2, 1], 4242));
    if let Some(reply) = observe_reply(data, from) {
        assert!(reply.len() <= data.len());
    }
});
