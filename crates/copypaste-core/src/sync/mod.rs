//! The history, as a sync session sees it — one implementation for both
//! transports and for both platforms.
//!
//! [`StoreSource`] is a [`copypaste_sync_model::SyncSource`] over a plain
//! [`Store`](crate::Store). It lives here rather than in the daemon because
//! Android has no daemon: the app links this crate in its own process and
//! constructs the same source over the same store, and a second implementation
//! is how the two would come apart.
//!
//! It is also what the cloud transport merges through. The comparator is
//! [`copypaste_sync_model::merge_decision`] and it is called from exactly one
//! place ([`merge::apply_remote_version`]); two transport-specific comparators
//! violate manifest 05 INV-C2.

mod batch;
pub(crate) mod diagnostics;
mod instant_clipboard;
mod merge;
mod prepare;
mod round;
mod source;

#[cfg(test)]
mod testkit;

pub use batch::{apply_remote_p2p_versions, apply_remote_versions, P2pPin};
pub use instant_clipboard::InstantClipboard;
pub use merge::{
    apply_remote_version, local_winner_stamp, open_version, open_version_bytes, MergeError,
    OpenVersionError, RemoteVersion,
};
pub use round::{RoundGate, RoundGuard};
pub use source::{AppliedVersions, AttachedForms, StoreSource};

/// Fixed, pathless sentences: these reach a peer's log and a user's screen
/// (the privacy contract).
pub const MSG_STORE: &str = "the history database could not be read";
pub const MSG_ENCRYPT: &str = "the incoming item could not be encrypted";

/// Run a short blocking database call without stalling the reactor.
///
/// Every operation behind a [`StoreSource`] is SQLite plus an AEAD, and every
/// caller is an async task, so the work happens on whatever thread is driving
/// that task. On a multi-threaded runtime `block_in_place` hands the other
/// tasks to a different worker for the duration; on a current-thread runtime —
/// which is what `#[tokio::test]` builds — it would panic, so there the call
/// simply runs inline.
pub fn blocking<T>(f: impl FnOnce() -> T) -> T {
    use tokio::runtime::{Handle, RuntimeFlavor};
    match Handle::try_current() {
        Ok(handle) if matches!(handle.runtime_flavor(), RuntimeFlavor::MultiThread) => {
            tokio::task::block_in_place(f)
        }
        _ => f(),
    }
}
