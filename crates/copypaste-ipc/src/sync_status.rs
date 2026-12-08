//! Display-safe observations of real peer synchronization sessions.

use serde::{Deserialize, Serialize};

#[derive(Debug, Default, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SyncPhase {
    #[default]
    Unavailable,
    Disabled,
    Waiting,
    Syncing,
    Synced,
    Failed,
}

/// The relay presence connection, as the sync settings show it.
#[derive(Debug, Default, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum RelayState {
    #[default]
    Off,
    Connecting,
    Connected,
    Unauthorized,
    Unreachable,
}

#[derive(Debug, Default, Clone, Serialize, Deserialize)]
pub struct PeerSyncStatus {
    pub pairing_id: String,
    pub name: String,
    pub phase: SyncPhase,
    pub started_at_ms: Option<i64>,
    pub last_success_ms: Option<i64>,
    pub sent: u64,
    pub received: u64,
    pub skipped_too_large: u64,
    pub error: Option<String>,
    #[serde(default)]
    pub issues: Vec<crate::sync_issue::SyncIssue>,
    #[serde(default)]
    pub connection: crate::DevicePresence,
    #[serde(default)]
    pub checking: bool,
    #[serde(default = "default_address_known")]
    pub address_known: bool,
}

fn default_address_known() -> bool {
    true
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct SyncStatus {
    pub revision: u64,
    pub phase: SyncPhase,
    pub peers: Vec<PeerSyncStatus>,
    #[serde(default)]
    pub log: Vec<SyncLogEntry>,
    #[serde(default = "default_available")]
    pub diagnostics_available: bool,
    #[serde(default)]
    pub relay: RelayState,
    /// The relay address a paired device uses, token included, while this
    /// device has no relay. Same exposure as the relay setting itself.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub relay_offer: Option<String>,
}
fn default_available() -> bool {
    true
}
impl Default for SyncStatus {
    fn default() -> Self {
        Self {
            revision: 0,
            phase: SyncPhase::Unavailable,
            peers: Vec::new(),
            log: Vec::new(),
            diagnostics_available: true,
            relay: RelayState::Off,
            relay_offer: None,
        }
    }
}

/// One problem that needed the user: when it began and, once it cleared, when
/// it ended. Retained independently of the current connection state.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct SyncLogEntry {
    pub pairing_id: String,
    pub timestamp_ms: i64,
    pub kind: SyncLogKind,
    pub error: Option<String>,
    pub sent: u64,
    pub received: u64,
    #[serde(default)]
    pub issue_code: Option<crate::sync_issue::SyncIssueCode>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub resolved_ms: Option<i64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum SyncLogKind {
    Offline,
    Online,
    Failed,
    Recovered,
    Transferred,
    ProblemDetected,
    ProblemResolved,
}
