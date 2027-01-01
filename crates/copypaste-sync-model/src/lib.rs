//! The sync model both the store and the transports share, without either.
//!
//! Item versions and their summaries, the bounds on them, the one merge
//! comparator (manifest 05 INV-C2), the `SyncSource` contract a store fulfils
//! and the device profile a session advertises. `copypaste-core` implements
//! the contract and `copypaste-p2p` drives it; neither depends on the other.

// `forbid` on every target but Windows, whose chassis probe reads SMBIOS
// through one documented system call (`device_profile::windows_firmware`).
#![cfg_attr(not(target_os = "windows"), forbid(unsafe_code))]
#![cfg_attr(target_os = "windows", deny(unsafe_code))]

pub mod device_profile;
pub mod error;
pub mod files;
pub mod merge;
pub mod protocol;
pub mod source;
pub mod workspace;

#[cfg(target_os = "android")]
pub use device_profile::AndroidHardwareProfile;
pub use device_profile::{AuthenticatedDeviceProfile, DeviceProfile, ORGANIZATION_KINDS};
pub use error::SyncError;
pub use files::{FileRange, PeerFiles};
pub use merge::{
    merge_decision, merge_decision_by_summary, newer_forms, pin_state_wins, MergeDecision,
};
pub use protocol::{
    content_hash, plaintext_content_hash, ItemSummary, ProtocolError, SyncItem,
    FILE_RANGE_UNSUPPORTED, PROTOCOL_VERSION,
};
pub use source::{DeferredFileSource, FileTransferObserver, SyncSource};
pub use workspace::{MemorySummaryWorkspace, SummaryWorkspace};
