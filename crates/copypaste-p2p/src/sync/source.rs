//! What a session needs from the world around it: the channel underneath, and
//! what it reports afterwards. The local store's side, `SyncSource`, lives in
//! `copypaste-sync-model` so the store can implement it without this crate.
//!
//! Both traits are small on purpose, so the daemon can implement them without
//! reading the session logic and the tests can drive the real session functions
//! over an in-memory store and an in-memory duplex.

use std::future::Future;
use std::net::SocketAddr;

use super::SyncError;
use crate::protocol::SyncMessage;
use crate::DeviceProfile;

/// What one session moved. `skipped` counts remote versions declined: an LWW
/// loser, a timestamp beyond the skew ceiling, a want that did not fit this
/// session, an item the peer sent unasked, or an apply the source refused.
#[derive(Debug, Default, Clone, PartialEq, Eq)]
pub struct SyncStats {
    pub sent: usize,
    pub received: usize,
    pub skipped: usize,
    pub skipped_too_large: usize,
    /// Requested versions withheld by the source or still missing at `Done`.
    /// They remain behind the cursor so a later session can transfer them.
    pub skipped_unavailable: usize,
    pub skipped_invalid: usize,
    pub skipped_future: usize,
    pub deferred: usize,
}

/// The result of one completed session.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct SyncOutcome {
    pub stats: SyncStats,
    pub peer_device_id: String,
    pub peer_device_name: String,
    pub peer_profile: Option<DeviceProfile>,
    pub peer_listen_addr: Option<SocketAddr>,
    /// The relay the peer uses, when it offered one this device accepts.
    pub peer_relay: Option<crate::relay::RelayConfig>,
    pub cursor: SyncCursor,
}

/// Raised when what earlier builds left different between devices has to be
/// found again: every peer is then exchanged with in full once.
pub const EXCHANGE_REVISION: u32 = 1;

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct SyncCursor {
    pub since_ms: i64,
    pub relay_floor_ms: Option<i64>,
    /// No session completed since [`EXCHANGE_REVISION`] was raised.
    pub renew: bool,
}

impl SyncCursor {
    #[must_use]
    pub fn advertise_from(&self, peer_since_ms: i64) -> i64 {
        self.relay_floor_ms
            .map_or(peer_since_ms, |floor| floor.min(peer_since_ms))
            .max(0)
    }

    /// [`Self::advertise_from`] for a peer whose hello stated `peer_revision`.
    /// A renewal waits for the peer's own update: an older build with a
    /// history limit would fetch in every session what its limit deletes.
    #[must_use]
    pub fn advertise_to(&self, peer_since_ms: i64, peer_revision: u32) -> i64 {
        if self.renew && peer_revision >= EXCHANGE_REVISION {
            0
        } else {
            self.advertise_from(peer_since_ms)
        }
    }
}

/// The channel one session runs over. Deliberately not `transport::Session`:
/// the session logic has no business knowing about Noise. The daemon implements
/// it over the real Noise session, encoding with [`SyncMessage::encode`] and
/// decoding with [`SyncMessage::decode`] so the bounds apply on the way in.
///
/// `recv` must return an error rather than block forever when the peer goes
/// away; timeouts belong to the implementation, not here. Either half can abort
/// mid-session without a goodbye, leaving the other end waiting on a message
/// that never arrives, and a channel with no read deadline turns that into a
/// stuck task.
pub trait SyncChannel {
    fn send(&mut self, msg: SyncMessage) -> impl Future<Output = Result<(), SyncError>> + Send;
    fn recv(&mut self) -> impl Future<Output = Result<SyncMessage, SyncError>> + Send;
}
