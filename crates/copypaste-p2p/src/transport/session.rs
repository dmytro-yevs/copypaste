//! The established channel: framing, chunking, poisoning.
//!
//! Two framing layers, neither hand-rolled:
//!
//! 1. [`tokio_util::codec::LengthDelimitedCodec`] length-prefixes every Noise
//!    message and enforces [`MAX_NOISE_MESSAGE`] on the way in, so an oversized
//!    declaration is rejected before anything is allocated for it.
//! 2. Noise caps a message at 65535 bytes, smaller than a clipboard image, so a
//!    logical message is split across Noise messages, each carrying a one-byte
//!    record marker (`RECORD_MORE` / `RECORD_FINAL`) *inside* the AEAD. The
//!    marker is therefore authenticated: an attacker cannot truncate a message
//!    by dropping the final record, because the receiver sees the stream end
//!    mid-message and returns [`TransportError::Malformed`].
//!
//! That one byte is the only framing invented here. Reassembly is bounded by
//! [`MAX_MESSAGE_BYTES`]; past it the peer gets [`TransportError::TooLarge`]
//! rather than an unbounded allocation.

use std::fmt;
use std::net::SocketAddr;

use futures_util::{SinkExt, StreamExt};
use snow::TransportState;
use tokio_util::bytes::Bytes;
use tokio_util::codec::LengthDelimitedCodec;
use zeroize::Zeroizing;

use super::conn::Conn;
use super::TransportError;

/// Poly1305 tag length, appended to every Noise message by the AEAD.
const NOISE_TAG_LEN: usize = 16;

/// Maximum size of a single Noise message, fixed by the Noise specification.
pub const MAX_NOISE_MESSAGE: usize = 65535;

/// Maximum plaintext that fits in one Noise message.
const MAX_NOISE_PLAINTEXT: usize = MAX_NOISE_MESSAGE - NOISE_TAG_LEN;

/// One byte of record marker precedes the payload inside each Noise message.
const RECORD_HEADER_LEN: usize = 1;

/// Payload bytes carried per Noise message.
const MAX_RECORD_PAYLOAD: usize = MAX_NOISE_PLAINTEXT - RECORD_HEADER_LEN;

/// Record marker: more records follow, this logical message is not complete.
const RECORD_MORE: u8 = 0x01;

/// Record marker: last record of this logical message.
const RECORD_FINAL: u8 = 0x02;

/// Largest logical message this channel will send or reassemble.
///
/// A resource guard, not a front-line defence: the peer is authenticated by the
/// time this matters, so it bounds what one `recv` can allocate for a buggy or
/// hostile *paired* device.
///
/// Equal to [`crate::protocol::MAX_MESSAGE_BYTES`] and never smaller. The
/// protocol layer owns message-size policy; if the transport were the tighter
/// limit, a message that layer considers legal would be refused down here with
/// a transport error. The two are kept separate rather than aliased because the
/// modules are independently substitutable, and a test pins them together so
/// they cannot drift silently.
pub const MAX_MESSAGE_BYTES: usize = 32 * 1024 * 1024;

/// An established, encrypted, message-oriented channel with one peer.
///
/// Only [`Session::connect`] and [`Session::accept`] produce one, and both
/// return after the handshake completes, so a `Session` that exists is a
/// session that authenticated. The explicit Nearby bootstrap is the exception:
/// it restricts messages to 8 KiB and must complete bilateral SAS confirmation
/// before its token can be used for a separate authenticated sync session.
///
/// Not `Clone` and not shareable: `send` and `recv` take `&mut self` because
/// the Noise transport state carries a per-direction nonce counter that must
/// advance in lockstep with the wire. Give each connection its own task.
pub struct Session {
    membership_only: bool,
    conn: Conn,
    noise: TransportState,
    handshake_hash: [u8; 32],
    pairing_only: bool,
    /// Reused plaintext staging buffer, allocated once at
    /// [`MAX_NOISE_PLAINTEXT`] so it never reallocates — a growing `Vec` leaves
    /// copies of old plaintext in freed heap that nothing will ever zeroize.
    plain: Zeroizing<Vec<u8>>,
    /// Reused ciphertext staging buffer. Not secret, but sized once for the
    /// same reason.
    cipher: Vec<u8>,
    /// Set after any authentication or framing failure. The nonce sequence is
    /// no longer trustworthy at that point, so every later call fails fast
    /// instead of emitting garbage that looks like corruption.
    poisoned: bool,
}

impl Session {
    pub(crate) fn restrict_to_membership(&mut self) {
        self.membership_only = true;
    }
    pub(crate) fn is_membership_only(&self) -> bool {
        self.membership_only
    }
    pub(super) fn restrict_to_pairing(&mut self) {
        self.pairing_only = true;
    }
    pub(super) fn bind_pairing_sas(&mut self, hash: [u8; 32]) {
        self.handshake_hash = hash;
    }
    /// Re-derives the six digits from this channel and two nonces that both
    /// sides committed to before either revealed its own, so a party that
    /// knows the code cannot grind handshakes until the digits match.
    pub(crate) fn bind_committed_sas(&mut self, initiator: &[u8; 32], responder: &[u8; 32]) {
        use sha2::{Digest, Sha256};
        let mut sas = Sha256::new();
        sas.update(b"copypaste/pairing/committed-sas/v1");
        sas.update(self.handshake_hash);
        sas.update(initiator);
        sas.update(responder);
        self.handshake_hash = sas.finalize().into();
    }
    fn message_limit(&self) -> usize {
        if self.membership_only {
            crate::group::MAX_GROUP_BYTES + 256
        } else if self.pairing_only {
            8192
        } else {
            MAX_MESSAGE_BYTES
        }
    }

    /// Send one logical message, JSON-encoded, split across as many Noise
    /// messages as it needs.
    ///
    /// # Errors
    ///
    /// [`TransportError::TooLarge`] past [`MAX_MESSAGE_BYTES`] — nothing is
    /// written, so the channel stays usable; [`TransportError::Codec`] if `msg`
    /// does not serialise; [`TransportError::Io`] if the socket fails.
    pub async fn send<T: serde::Serialize>(&mut self, msg: &T) -> Result<(), TransportError> {
        if self.poisoned {
            return Err(TransportError::Malformed);
        }
        let payload = Zeroizing::new(serde_json::to_vec(msg).map_err(|_| TransportError::Codec)?);
        self.write_parts(&[&payload]).await
    }

    /// Send an already-encoded message body, exactly as given.
    ///
    /// The bytes the caller validated are the bytes that reach the wire: there
    /// is no re-parse and no re-serialisation between here and the AEAD.
    /// `payload` is taken by value in [`Zeroizing`] so the caller cannot keep a
    /// plaintext copy alive past the send (security review F-14).
    ///
    /// # Errors
    ///
    /// As [`Session::send`], minus `Codec` — nothing is serialised here.
    pub async fn send_bytes(&mut self, payload: Zeroizing<Vec<u8>>) -> Result<(), TransportError> {
        if self.poisoned {
            return Err(TransportError::Malformed);
        }
        self.write_parts(&[&payload]).await
    }

    /// Send one logical message given as consecutive parts, so a caller can
    /// write large payloads from where they already live. Records are cut
    /// exactly as for the concatenated bytes.
    ///
    /// # Errors
    ///
    /// As [`Session::send_bytes`].
    pub async fn send_parts(&mut self, parts: &[&[u8]]) -> Result<(), TransportError> {
        if self.poisoned {
            return Err(TransportError::Malformed);
        }
        self.write_parts(parts).await
    }

    async fn write_parts(&mut self, parts: &[&[u8]]) -> Result<(), TransportError> {
        let mut left = parts
            .iter()
            .try_fold(0usize, |total, part| total.checked_add(part.len()))
            .ok_or(TransportError::TooLarge)?;
        if left > self.message_limit() {
            return Err(TransportError::TooLarge);
        }
        let mut parts = parts.iter().copied();
        let mut pending: &[u8] = &[];
        // An empty logical message still needs one record or the peer's
        // `recv` blocks.
        loop {
            let take = left.min(MAX_RECORD_PAYLOAD);
            left -= take;
            self.plain.clear();
            self.plain
                .push(if left > 0 { RECORD_MORE } else { RECORD_FINAL });
            let mut need = take;
            while need > 0 {
                if pending.is_empty() {
                    pending = parts.next().ok_or(TransportError::TooLarge)?;
                }
                let (now, rest) = pending.split_at(need.min(pending.len()));
                self.plain.extend_from_slice(now);
                need -= now.len();
                pending = rest;
            }
            self.seal_record().await?;
            if left == 0 {
                return Ok(());
            }
        }
    }

    /// Receive one logical message.
    ///
    /// Returns `Ok(None)` on a clean close — the peer hung up at a message
    /// boundary, which is how a session ends normally. A close *inside* a
    /// message is [`TransportError::Malformed`], not `None`: truncation must
    /// never be mistaken for a well-formed short message.
    ///
    /// # Errors
    ///
    /// [`TransportError::Malformed`] on an authentication failure, an unknown
    /// record marker or truncation — the session is poisoned. `TooLarge` if
    /// reassembly would exceed [`MAX_MESSAGE_BYTES`]. `Codec` if the
    /// authenticated bytes did not parse as `T`, which leaves it usable.
    pub async fn recv<T: serde::de::DeserializeOwned>(
        &mut self,
    ) -> Result<Option<T>, TransportError> {
        let Some(message) = self.recv_bytes().await? else {
            return Ok(None);
        };
        serde_json::from_slice(&message)
            .map(Some)
            .map_err(|_| TransportError::Codec)
    }

    /// Receive bounded authenticated bytes without applying a payload codec.
    pub async fn recv_bytes(&mut self) -> Result<Option<Zeroizing<Vec<u8>>>, TransportError> {
        self.recv_bytes_sized(|_| None).await
    }

    /// As [`Session::recv_bytes`], with `announced` reading the total length a
    /// multi-record message declares in its first record. The buffer is then
    /// allocated once at that length, capped at the message limit; a wrong
    /// announcement only costs normal growth.
    pub async fn recv_bytes_sized(
        &mut self,
        announced: fn(&[u8]) -> Option<usize>,
    ) -> Result<Option<Zeroizing<Vec<u8>>>, TransportError> {
        if self.poisoned {
            return Err(TransportError::Malformed);
        }
        let mut message = Reassembly::new();
        let mut started = false;

        loop {
            let frame = match self.conn.frames.next().await {
                None => {
                    if started {
                        // FIN between records: the peer crashed or an attacker
                        // cut the connection. Not an empty message.
                        self.poisoned = true;
                        return Err(TransportError::Malformed);
                    }
                    return Ok(None);
                }
                Some(Ok(frame)) => frame,
                Some(Err(err)) => {
                    self.poisoned = true;
                    return Err(TransportError::Io(err));
                }
            };

            // Smallest legal Noise message here is marker + tag. Rejecting
            // short frames up front keeps `read_message` off obvious garbage.
            if frame.len() < RECORD_HEADER_LEN + NOISE_TAG_LEN || frame.len() > MAX_NOISE_MESSAGE {
                self.poisoned = true;
                return Err(TransportError::Malformed);
            }

            self.plain.resize(MAX_NOISE_PLAINTEXT, 0);
            let opened = self.noise.read_message(&frame, &mut self.plain);
            let len = match opened {
                Ok(len) => len,
                Err(_) => {
                    // Wrong key, tampering, replay, or a desynchronised nonce.
                    // Which one is deliberately not distinguishable (port
                    // manifest 02, I-15).
                    self.poisoned = true;
                    return Err(TransportError::Malformed);
                }
            };
            if len < RECORD_HEADER_LEN {
                self.poisoned = true;
                return Err(TransportError::Malformed);
            }

            let marker = self.plain[0];
            if message
                .as_slice()
                .len()
                .saturating_add(len - RECORD_HEADER_LEN)
                > self.message_limit()
            {
                self.poisoned = true;
                return Err(TransportError::TooLarge);
            }
            if !started && marker == RECORD_MORE {
                if let Some(total) = announced(&self.plain[RECORD_HEADER_LEN..len]) {
                    message.reserve_total(total.min(self.message_limit()));
                }
            }
            if let Err(err) = message.push(&self.plain[RECORD_HEADER_LEN..len]) {
                self.poisoned = true;
                return Err(err);
            }
            started = true;

            match marker {
                RECORD_MORE => continue,
                RECORD_FINAL => break,
                _ => {
                    self.poisoned = true;
                    return Err(TransportError::Malformed);
                }
            }
        }

        Ok(Some(message.into_inner()))
    }

    /// The peer's address, as the socket reports it.
    #[must_use]
    pub fn peer_addr(&self) -> SocketAddr {
        self.conn.peer_addr
    }

    /// The peer's own socket, or `None` when the session runs through a relay
    /// and the socket address is the relay's.
    #[must_use]
    pub fn direct_peer_addr(&self) -> Option<SocketAddr> {
        (!self.conn.relayed).then_some(self.conn.peer_addr)
    }

    /// Whether this session is spliced through a relay.
    #[must_use]
    pub fn is_relayed(&self) -> bool {
        self.conn.relayed
    }

    /// The local interface actually used by this authenticated TCP connection.
    pub fn local_addr(&self) -> Option<SocketAddr> {
        self.conn.local_addr
    }

    /// Six display digits bound to this exact authenticated Noise handshake.
    #[must_use]
    pub fn pairing_sas(&self) -> String {
        let value = u32::from_be_bytes(
            self.handshake_hash[..4]
                .try_into()
                .expect("the handshake hash has four prefix bytes"),
        ) % 1_000_000;
        format!("{value:06}")
    }

    /// Whether an authentication or framing failure has made this session
    /// unusable. A poisoned session returns [`TransportError::Malformed`] from
    /// every call; reconnect instead.
    #[must_use]
    pub fn is_poisoned(&self) -> bool {
        self.poisoned
    }

    /// Flush and shut the write half down, so the peer's next `recv` returns
    /// `Ok(None)` rather than an abrupt reset.
    ///
    /// # Errors
    ///
    /// [`TransportError::Io`] if the socket could not be shut down.
    pub async fn close(mut self) -> Result<(), TransportError> {
        self.conn.frames.close().await.map_err(TransportError::Io)
    }

    // -- internals ----------------------------------------------------------

    /// Wrap a completed handshake. Called only by [`super::handshake`].
    pub(super) fn new(conn: Conn, noise: TransportState, handshake_hash: [u8; 32]) -> Self {
        Self {
            membership_only: false,
            conn,
            noise,
            handshake_hash,
            pairing_only: false,
            plain: Zeroizing::new(vec![0u8; MAX_NOISE_PLAINTEXT]),
            cipher: vec![0u8; MAX_NOISE_MESSAGE],
            poisoned: false,
        }
    }

    /// Seal and write the record staged in `plain`: one marker byte and at
    /// most [`MAX_RECORD_PAYLOAD`] payload bytes.
    async fn seal_record(&mut self) -> Result<(), TransportError> {
        debug_assert!(self.plain.len() <= MAX_NOISE_PLAINTEXT);
        self.cipher.resize(MAX_NOISE_MESSAGE, 0);

        let sealed = self.noise.write_message(&self.plain, &mut self.cipher);
        let len = match sealed {
            Ok(len) => len,
            Err(_) => {
                // Reachable only if the nonce sequence is exhausted (2^64
                // messages) or the buffer sizing above is wrong. Never from
                // peer input.
                self.poisoned = true;
                return Err(TransportError::TooLarge);
            }
        };
        self.conn
            .frames
            .send(Bytes::copy_from_slice(&self.cipher[..len]))
            .await
            .map_err(TransportError::Io)
    }
}

/// Prints the peer address and nothing else. No key material, no buffer
/// contents, and no path.
impl fmt::Debug for Session {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.debug_struct("Session")
            .field("peer_addr", &self.conn.peer_addr)
            .field("relayed", &self.conn.relayed)
            .field("poisoned", &self.poisoned)
            .finish_non_exhaustive()
    }
}

/// The buffer one logical message is reassembled into.
///
/// Bounded by our own limits. It starts at one Noise message's worth of
/// plaintext, so the ordinary single-record message never allocates against
/// peer input at all. A length announced in the first record may size it
/// once, but never past the session's message limit, and it will not grow
/// past [`MAX_MESSAGE_BYTES`] — the same ceiling [`Session::send`] refuses at,
/// rather than a second limit that could drift away from it.
///
/// Growth replaces the allocation *through* `Zeroizing`, so what a reallocation
/// leaves behind is wiped and not merely freed: a `Vec` that grows on its own
/// memcpies the plaintext it has accumulated into a new allocation and frees the
/// old one intact, where nothing will ever reach it (security review F-14).
/// That is the hazard `plain` and `cipher` avoid by never growing at all; this
/// buffer cannot take that route, because its final size is not known until the
/// last record arrives.
struct Reassembly(Zeroizing<Vec<u8>>);

impl Reassembly {
    fn new() -> Self {
        Self(Zeroizing::new(Vec::with_capacity(MAX_NOISE_PLAINTEXT)))
    }

    /// Append one record's payload.
    ///
    /// # Errors
    ///
    /// [`TransportError::TooLarge`] past [`MAX_MESSAGE_BYTES`], before anything
    /// is copied or reserved, so a peer cannot spend this device's memory by
    /// declaring a message it is not allowed to send.
    fn push(&mut self, body: &[u8]) -> Result<(), TransportError> {
        let wanted = self.as_slice().len().saturating_add(body.len());
        if wanted > MAX_MESSAGE_BYTES {
            return Err(TransportError::TooLarge);
        }
        if wanted > self.0.capacity() {
            self.grow_to(
                self.0
                    .capacity()
                    .saturating_mul(2)
                    .clamp(wanted, MAX_MESSAGE_BYTES),
            );
        }
        self.0.extend_from_slice(body);
        Ok(())
    }

    /// Allocate once for a message of `total` bytes, within the ceiling.
    fn reserve_total(&mut self, total: usize) {
        if total > self.0.capacity() {
            self.grow_to(total.min(MAX_MESSAGE_BYTES));
        }
    }

    fn grow_to(&mut self, capacity: usize) {
        let mut grown = Zeroizing::new(Vec::with_capacity(capacity));
        grown.extend_from_slice(&self.0);
        // The old buffer is wiped here, on its way out.
        self.0 = grown;
    }

    fn into_inner(self) -> Zeroizing<Vec<u8>> {
        self.0
    }

    fn as_slice(&self) -> &[u8] {
        &self.0
    }
}

/// One codec configuration, used by both ends and by both phases.
///
/// `max_frame_length` is the Noise message limit, so a peer that declares a
/// larger frame is cut off by the codec before a buffer is reserved for it.
pub(crate) fn codec() -> LengthDelimitedCodec {
    LengthDelimitedCodec::builder()
        .length_field_length(4)
        .big_endian()
        .max_frame_length(MAX_NOISE_MESSAGE)
        .new_codec()
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::transport::handshake::noise_params;
    use crate::transport::testutil::{assert_no_secret, loopback, Ping};
    use crate::transport::PairingToken;
    use snow::Builder;
    use std::time::Duration;
    use tokio_util::codec::Framed;

    /// The protocol layer owns message-size policy, so this transport must not
    /// be the narrower of the two. A compile-time guard rather than a runtime
    /// assertion (port manifest 02 I-27's constant-guard shape), so drift is a
    /// build failure; inside the test module so the shipped `transport` keeps
    /// no reference to `protocol`.
    const _: () = assert!(
        MAX_MESSAGE_BYTES >= crate::protocol::MAX_MESSAGE_BYTES,
        "the transport must never impose a tighter message limit than the protocol"
    );

    #[tokio::test]
    async fn round_trip_over_loopback_in_both_directions() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();

        let server_psk = psk;
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &server_psk)
                .await
                .expect("responder");
            let got: Ping = session
                .recv()
                .await
                .expect("recv ok")
                .expect("a message, not a close");
            assert_eq!(
                got,
                Ping {
                    seq: 1,
                    note: "hello".into()
                }
            );
            session
                .send(&Ping {
                    seq: 2,
                    note: "hi back".into(),
                })
                .await
                .expect("send back");
            session.close().await.expect("clean close");
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        assert_eq!(client.peer_addr().ip(), addr.ip());
        client
            .send(&Ping {
                seq: 1,
                note: "hello".into(),
            })
            .await
            .expect("send");
        let reply: Ping = client.recv().await.expect("recv ok").expect("a message");
        assert_eq!(
            reply,
            Ping {
                seq: 2,
                note: "hi back".into()
            }
        );
        // Clean close at a message boundary is `Ok(None)`, not an error.
        let end: Option<Ping> = client.recv().await.expect("clean close is not an error");
        assert!(end.is_none());

        server.await.expect("server task");
    }

    #[tokio::test]
    async fn a_message_larger_than_one_noise_frame_round_trips() {
        // The point of the record marker: 400 KiB is roughly seven Noise
        // messages, and it must arrive as one logical message.
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();
        let big = "z".repeat(400 * 1024);
        let expected = big.clone();

        let server_psk = psk;
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &server_psk)
                .await
                .expect("responder");
            let got: String = session.recv().await.expect("recv").expect("message");
            assert_eq!(got.len(), expected.len());
            assert_eq!(got, expected);
            session.send(&got).await.expect("echo");
            session.close().await.expect("close");
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        client.send(&big).await.expect("send big");
        let echoed: String = client.recv().await.expect("recv").expect("message");
        assert_eq!(echoed, big);
        server.await.expect("server task");
    }

    #[tokio::test]
    async fn raw_binary_message_round_trips_over_noise_without_json() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();
        let expected = (0..crate::protocol::FILE_CHUNK_BYTES)
            .map(|index| (index % 251) as u8)
            .collect::<Vec<_>>();
        let outbound = expected.clone();

        let server_psk = psk;
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &server_psk)
                .await
                .expect("responder");
            let received = session
                .recv_bytes()
                .await
                .expect("receive binary")
                .expect("message");
            assert_eq!(&*received, expected.as_slice());
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        client
            .send_bytes(Zeroizing::new(outbound))
            .await
            .expect("send binary");
        server.await.expect("server task");
    }

    #[tokio::test]
    async fn oversized_message_is_rejected_without_touching_the_wire() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();

        let server_psk = psk;
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &server_psk)
                .await
                .expect("responder");
            // The oversized send must never reach here; the small one must.
            let got: String = session.recv().await.expect("recv").expect("message");
            assert_eq!(got, "still fine");
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        // Just over the cap, once JSON quoting is counted.
        let huge = "q".repeat(MAX_MESSAGE_BYTES);
        assert!(
            matches!(client.send(&huge).await, Err(TransportError::TooLarge)),
            "must refuse rather than truncate"
        );
        assert!(
            !client.is_poisoned(),
            "refusing to send must not break the session"
        );
        // Nothing was written, so the channel is still in step.
        client.send(&"still fine".to_string()).await.expect("send");
        server.await.expect("server task");
    }

    #[tokio::test]
    async fn a_message_at_the_limit_is_accepted() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();
        // MAX_MESSAGE_BYTES exactly, once JSON quoting is accounted for.
        let at_limit = "w".repeat(MAX_MESSAGE_BYTES - 2);
        let expected_len = at_limit.len();

        let server_psk = psk;
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &server_psk)
                .await
                .expect("responder");
            let got: String = session.recv().await.expect("recv").expect("message");
            assert_eq!(got.len(), expected_len);
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        client
            .send(&at_limit)
            .await
            .expect("exactly at the limit must send");
        server.await.expect("server task");
    }

    /// `send_bytes` puts the caller's bytes on the wire unchanged, and applies
    /// the same size refusal `send` does — a pre-encoded body must not be a way
    /// around [`MAX_MESSAGE_BYTES`].
    #[tokio::test]
    async fn pre_encoded_bytes_reach_the_wire_unchanged_and_stay_bounded() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();
        // Spelled by hand: a `RawValue` round trip would have re-emitted this
        // as serde_json chose to, not as it was written.
        let body = br#"{"seq":1,"note":"hello"}"#.to_vec();

        let server_psk = psk;
        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &server_psk)
                .await
                .expect("responder");
            let raw: Box<serde_json::value::RawValue> =
                session.recv().await.expect("recv").expect("message");
            assert_eq!(raw.get().as_bytes(), br#"{"seq":1,"note":"hello"}"#);
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        let oversized = Zeroizing::new(vec![b'x'; MAX_MESSAGE_BYTES + 1]);
        assert!(
            matches!(
                client.send_bytes(oversized).await,
                Err(TransportError::TooLarge)
            ),
            "an oversized pre-encoded body must be refused"
        );
        assert!(
            !client.is_poisoned(),
            "refusing to send must not break the session"
        );
        client
            .send_bytes(Zeroizing::new(body))
            .await
            .expect("send bytes");
        server.await.expect("server task");
    }

    /// Security review F-14. The buffer's size is decided by our constants, not
    /// by how long a record the peer chose to send.
    #[test]
    fn reassembly_is_sized_by_our_own_limit_not_by_the_peer() {
        let mut message = Reassembly::new();
        assert_eq!(message.0.capacity(), MAX_NOISE_PLAINTEXT);

        message.push(b"four").expect("push");
        assert_eq!(
            message.0.capacity(),
            MAX_NOISE_PLAINTEXT,
            "a peer's record length must not decide the allocation"
        );
        assert_eq!(message.as_slice(), b"four");
    }

    /// And it will not grow past the limit the sending half refuses at: the
    /// refusal is explicit, and it happens before anything is reserved.
    #[test]
    fn reassembly_refuses_at_the_message_limit_without_reserving_for_it() {
        let mut message = Reassembly::new();
        let record = vec![0xABu8; MAX_RECORD_PAYLOAD];
        while message.as_slice().len() + record.len() <= MAX_MESSAGE_BYTES {
            message.push(&record).expect("under the limit");
        }

        let filled = message.as_slice().len();
        let capacity = message.0.capacity();
        assert!(matches!(
            message.push(&record),
            Err(TransportError::TooLarge)
        ));
        assert_eq!(
            message.as_slice().len(),
            filled,
            "a refused record must not be copied in"
        );
        assert_eq!(
            message.0.capacity(),
            capacity,
            "a refused record must not be reserved for"
        );
        assert!(
            capacity <= MAX_MESSAGE_BYTES,
            "the buffer outgrew the message limit: {capacity}"
        );
    }

    #[tokio::test]
    async fn tampered_frame_fails_authentication_and_poisons_the_session() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();

        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            // Handshake honestly, then send a frame of the right shape that is
            // not a valid Noise message.
            let mut framed = Framed::new(stream, codec());
            let first = framed.next().await.expect("frame").expect("ok");
            let mut buf = vec![0u8; MAX_NOISE_MESSAGE];
            let mut hs = Builder::new(noise_params().unwrap())
                .psk(0, &psk)
                .unwrap()
                .build_responder()
                .unwrap();
            hs.read_message(&first, &mut buf).expect("valid initiation");
            let len = hs.write_message(&[], &mut buf).expect("response");
            framed
                .send(Bytes::copy_from_slice(&buf[..len]))
                .await
                .expect("send response");
            let mut noise = hs.into_transport_mode().expect("transport");
            let len = noise.write_message(b"\x02garbage", &mut buf).expect("seal");
            buf[len / 2] ^= 0x01;
            framed
                .send(Bytes::copy_from_slice(&buf[..len]))
                .await
                .expect("send tampered");
            // Hold the connection open so the failure is authentication, not EOF.
            tokio::time::sleep(Duration::from_millis(200)).await;
            drop(framed);
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        let result: Result<Option<Ping>, _> = client.recv().await;
        assert!(
            matches!(result, Err(TransportError::Malformed)),
            "tampering must fail closed, got {result:?}"
        );
        assert!(
            client.is_poisoned(),
            "a failed frame must poison the session"
        );
        // Every later call fails fast rather than emitting garbage.
        assert!(matches!(
            client
                .send(&Ping {
                    seq: 0,
                    note: String::new()
                })
                .await,
            Err(TransportError::Malformed)
        ));
        server.await.expect("server task");
    }

    #[tokio::test]
    async fn parts_reassemble_into_one_message_allocated_at_its_announced_length() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();
        let head = b"LEN?".to_vec();
        let large: Vec<u8> = (0..=255).cycle().take(MAX_RECORD_PAYLOAD + 10).collect();
        let total = head.len() + 3 + large.len();
        let expected = [&head[..], b"abc", &large].concat();

        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &psk).await.expect("responder");
            session
                .recv_bytes_sized(|first| first.starts_with(b"LEN?").then_some(1 << 20))
                .await
                .expect("recv ok")
                .expect("a message")
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        client
            .send_parts(&[&head, b"abc", &[], &large])
            .await
            .expect("send parts");
        let received = server.await.expect("server task");
        assert_eq!(received.len(), total);
        assert_eq!(&received[..], &expected[..]);
        assert_eq!(
            received.capacity(),
            1 << 20,
            "allocated once at the announcement"
        );
    }

    #[tokio::test]
    async fn truncation_mid_message_is_not_a_clean_close() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();

        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &psk).await.expect("responder");
            // One record marked "more follows", then hang up.
            session.plain.clear();
            session.plain.push(RECORD_MORE);
            session.plain.extend_from_slice(b"half a message");
            session.seal_record().await.expect("partial record");
            drop(session);
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        let result: Result<Option<Ping>, _> = client.recv().await;
        assert!(
            matches!(result, Err(TransportError::Malformed)),
            "a truncated message must not read as a close, got {result:?}"
        );
        server.await.expect("server task");
    }

    #[tokio::test]
    async fn unparseable_payload_is_codec_and_leaves_the_session_usable() {
        let (listener, addr) = loopback().await;
        let psk = PairingToken::generate().psk();

        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let mut session = Session::accept(stream, &psk).await.expect("responder");
            // Authenticates fine; is not a `Ping`.
            session.send(&"not a ping").await.expect("send string");
            session
                .send(&Ping {
                    seq: 5,
                    note: "recovered".into(),
                })
                .await
                .expect("send ping");
            session.close().await.expect("close");
        });

        let mut client = Session::connect(addr, &psk).await.expect("initiator");
        let bad: Result<Option<Ping>, _> = client.recv().await;
        assert!(matches!(bad, Err(TransportError::Codec)), "got {bad:?}");
        assert!(
            !client.is_poisoned(),
            "a parse failure is not a channel failure"
        );
        let good: Ping = client.recv().await.expect("recv").expect("message");
        assert_eq!(good.seq, 5);
        server.await.expect("server task");
    }

    #[tokio::test]
    async fn session_debug_shows_no_key_material() {
        let (listener, addr) = loopback().await;
        let token = PairingToken::generate();
        let psk = token.psk();

        let server = tokio::spawn(async move {
            let (stream, _) = listener.accept().await.expect("accept");
            let session = Session::accept(stream, &psk).await.expect("responder");
            format!("{session:?}")
        });

        let client = Session::connect(addr, &psk).await.expect("initiator");
        let rendered = format!("{client:?}");
        assert_no_secret(&rendered, &token);
        assert!(rendered.contains("peer_addr"));

        let server_rendered = server.await.expect("server task");
        assert_no_secret(&server_rendered, &token);
    }
}
