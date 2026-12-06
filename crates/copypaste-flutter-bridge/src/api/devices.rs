//! Paired and nearby devices, this device's identity and the sync status
//! shown for them.

use copypaste_ipc::{Method, ResponseData};

use super::runtime::runtime_status;
use super::{empty_response, RuntimeError};
use crate::client;

#[derive(Debug, Clone)]
pub struct Peer {
    pub pairing_id: String,
    pub device_id: Option<String>,
    pub name: String,
    pub last_seen_ms: i64,
    pub online: bool,
    pub details: Option<DeviceDetails>,
    /// Set when another device, or the account, admitted this peer.
    pub admitted_by: Option<PeerAdmission>,
    /// Device ids of the devices that removing this peer also removes.
    pub removes_with: Vec<String>,
}

/// Who admitted a peer this device did not pair with itself.
#[derive(Debug, Clone)]
pub struct PeerAdmission {
    /// The admission generation; a later admission of the device is new.
    pub admission: u64,
    /// The admitting device's name; `None` when it joined through the account.
    pub by: Option<String>,
}

#[derive(Debug, Clone)]
pub struct DiscoveredDevice {
    pub discovery_id: String,
    pub name: String,
    pub address: String,
    pub paired: bool,
    pub last_seen_ms: i64,
    pub details: Option<DeviceDetails>,
}

#[derive(Debug, Clone)]
pub struct SyncOutcome {
    pub pairing_id: String,
    pub name: String,
    pub sent: u32,
    pub received: u32,
    pub error_code: Option<String>,
}

#[derive(Debug, Clone)]
pub struct ThisDevice {
    /// The stable local device identity, never a pairing id.
    pub device_id: Option<String>,
    pub name: String,
    pub app_version: String,
    pub protocol_version: u32,
    pub listen_address: Option<String>,
    pub details: Option<DeviceDetails>,
}

/// Display-safe observations of a device. This intentionally excludes pairing
/// material and any credential-derived values.
#[derive(Debug, Clone)]
pub struct DeviceDetails {
    pub profile: Option<DeviceProfile>,
    pub endpoint: Option<DeviceEndpoint>,
    pub latency: Option<DeviceLatency>,
    pub presence: Option<DevicePresence>,
}

#[derive(Debug, Clone)]
pub struct DeviceProfile {
    pub display_name: String,
    pub app_version: Option<String>,
    pub protocol_version: Option<u32>,
    pub platform: DevicePlatform,
    pub device_class: DeviceClass,
    pub os_name: Option<String>,
    pub os_version: Option<String>,
    pub model: Option<String>,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct DeviceEndpoint {
    pub lan_endpoint: String,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct DeviceLatency {
    /// Encrypted Probe-to-ProbeAck round-trip time after the Noise handshake.
    pub round_trip_latency_ms: u64,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone)]
pub struct DevicePresence {
    pub state: DevicePresenceState,
    pub last_seen_ms: i64,
    pub provenance: DeviceObservationProvenance,
    pub trust: DeviceObservationTrust,
    pub observed_at_ms: i64,
    pub fresh_until_ms: Option<i64>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DevicePlatform {
    Macos,
    Windows,
    Android,
    Unknown,
    Linux,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeviceClass {
    Desktop,
    Laptop,
    Phone,
    Tablet,
    Unknown,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DevicePresenceState {
    Online,
    Offline,
    Unknown,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeviceObservationProvenance {
    SelfReported,
    Observed,
    Measured,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum DeviceObservationTrust {
    Local,
    Unverified,
    Authenticated,
}

#[derive(Debug, Clone)]
pub enum SyncPhase {
    Unavailable,
    Disabled,
    Waiting,
    Syncing,
    Synced,
    Failed,
}

#[derive(Debug, Clone)]
pub struct RuntimePeerSyncStatus {
    pub pairing_id: String,
    pub name: String,
    pub phase: SyncPhase,
    pub started_at_ms: Option<i64>,
    pub last_success_ms: Option<i64>,
    pub sent: u64,
    pub received: u64,
    pub skipped_too_large: u64,
    pub error: Option<String>,
    pub connection: DevicePresenceState,
    pub checking: bool,
    pub address_known: bool,
    pub issues: Vec<RuntimeSyncIssue>,
}

/// A synchronization condition. The interface owns its wording.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum SyncIssueCode {
    VersionMismatch,
    ConnectionLost,
    SecureChannelInterrupted,
    TimedOut,
    HistoryBusy,
    ResourcesUnavailable,
    HistoryUnavailable,
    StorageFull,
    StoragePermissionDenied,
    HistoryLocked,
    HistoryCorrupt,
    HistoryIncompatible,
    LocalPayloadInvalid,
    EncryptionUnavailable,
    MembershipUnavailable,
    MembershipRejected,
    InvalidPeerData,
    ProtocolLimit,
    LocalProtocolError,
    ItemsTooLarge,
    ItemsUnavailable,
    ItemsRejected,
    ClockSkew,
    MorePending,
    UnknownFailure,
}

#[derive(Debug, Clone)]
pub struct RuntimeSyncIssue {
    pub code: SyncIssueCode,
    pub scope: String,
    pub severity: String,
    pub blocking: bool,
    pub pending: bool,
    pub since_ms: i64,
    pub count: u64,
}

#[derive(Debug, Clone)]
pub struct RuntimeSyncStatus {
    pub revision: u64,
    pub phase: SyncPhase,
    pub peers: Vec<RuntimePeerSyncStatus>,
    pub log: Vec<RuntimeSyncLogEntry>,
    pub diagnostics_available: bool,
    pub relay: RelayConnectionState,
    /// The relay address a paired device uses, while this device has none.
    pub relay_offer: Option<String>,
}

/// The relay presence connection, for the sync settings.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum RelayConnectionState {
    Off,
    Connecting,
    Connected,
    Unauthorized,
    Unreachable,
}

#[derive(Debug, Clone)]
pub struct RuntimeSyncLogEntry {
    pub pairing_id: String,
    pub timestamp_ms: i64,
    pub kind: String,
    pub error: Option<String>,
    pub sent: u64,
    pub received: u64,
    pub issue_code: Option<SyncIssueCode>,
    pub issue_severity: Option<String>,
    /// When the problem cleared; absent while it is still active.
    pub resolved_ms: Option<i64>,
}

fn issue_severity(value: copypaste_ipc::sync_issue::SyncIssueSeverity) -> &'static str {
    match value {
        copypaste_ipc::sync_issue::SyncIssueSeverity::Info => "info",
        copypaste_ipc::sync_issue::SyncIssueSeverity::Warning => "warning",
        copypaste_ipc::sync_issue::SyncIssueSeverity::Error => "error",
    }
}
fn sync_issue_code(value: copypaste_ipc::sync_issue::SyncIssueCode) -> SyncIssueCode {
    use copypaste_ipc::sync_issue::SyncIssueCode as Wire;
    match value {
        Wire::VersionMismatch => SyncIssueCode::VersionMismatch,
        Wire::ConnectionLost => SyncIssueCode::ConnectionLost,
        Wire::SecureChannelInterrupted => SyncIssueCode::SecureChannelInterrupted,
        Wire::TimedOut => SyncIssueCode::TimedOut,
        Wire::HistoryBusy => SyncIssueCode::HistoryBusy,
        Wire::ResourcesUnavailable => SyncIssueCode::ResourcesUnavailable,
        Wire::HistoryUnavailable => SyncIssueCode::HistoryUnavailable,
        Wire::StorageFull => SyncIssueCode::StorageFull,
        Wire::StoragePermissionDenied => SyncIssueCode::StoragePermissionDenied,
        Wire::HistoryLocked => SyncIssueCode::HistoryLocked,
        Wire::HistoryCorrupt => SyncIssueCode::HistoryCorrupt,
        Wire::HistoryIncompatible => SyncIssueCode::HistoryIncompatible,
        Wire::LocalPayloadInvalid => SyncIssueCode::LocalPayloadInvalid,
        Wire::EncryptionUnavailable => SyncIssueCode::EncryptionUnavailable,
        Wire::MembershipUnavailable => SyncIssueCode::MembershipUnavailable,
        Wire::MembershipRejected => SyncIssueCode::MembershipRejected,
        Wire::InvalidPeerData => SyncIssueCode::InvalidPeerData,
        Wire::ProtocolLimit => SyncIssueCode::ProtocolLimit,
        Wire::LocalProtocolError => SyncIssueCode::LocalProtocolError,
        Wire::ItemsTooLarge => SyncIssueCode::ItemsTooLarge,
        Wire::ItemsUnavailable => SyncIssueCode::ItemsUnavailable,
        Wire::ItemsRejected => SyncIssueCode::ItemsRejected,
        Wire::ClockSkew => SyncIssueCode::ClockSkew,
        Wire::MorePending => SyncIssueCode::MorePending,
        Wire::UnknownFailure => SyncIssueCode::UnknownFailure,
    }
}
fn device_presence_state(value: copypaste_ipc::DevicePresence) -> DevicePresenceState {
    match value {
        copypaste_ipc::DevicePresence::Online => DevicePresenceState::Online,
        copypaste_ipc::DevicePresence::Offline => DevicePresenceState::Offline,
        copypaste_ipc::DevicePresence::Unknown => DevicePresenceState::Unknown,
    }
}

pub(crate) fn runtime_sync_status(status: copypaste_ipc::SyncStatus) -> RuntimeSyncStatus {
    fn phase(value: copypaste_ipc::SyncPhase) -> SyncPhase {
        match value {
            copypaste_ipc::SyncPhase::Unavailable => SyncPhase::Unavailable,
            copypaste_ipc::SyncPhase::Disabled => SyncPhase::Disabled,
            copypaste_ipc::SyncPhase::Waiting => SyncPhase::Waiting,
            copypaste_ipc::SyncPhase::Syncing => SyncPhase::Syncing,
            copypaste_ipc::SyncPhase::Synced => SyncPhase::Synced,
            copypaste_ipc::SyncPhase::Failed => SyncPhase::Failed,
        }
    }
    RuntimeSyncStatus {
        relay: match status.relay {
            copypaste_ipc::RelayState::Off => RelayConnectionState::Off,
            copypaste_ipc::RelayState::Connecting => RelayConnectionState::Connecting,
            copypaste_ipc::RelayState::Connected => RelayConnectionState::Connected,
            copypaste_ipc::RelayState::Unauthorized => RelayConnectionState::Unauthorized,
            copypaste_ipc::RelayState::Unreachable => RelayConnectionState::Unreachable,
        },
        diagnostics_available: status.diagnostics_available,
        relay_offer: status.relay_offer,
        log: status
            .log
            .into_iter()
            .map(|entry| RuntimeSyncLogEntry {
                pairing_id: entry.pairing_id,
                timestamp_ms: entry.timestamp_ms,
                kind: match entry.kind {
                    copypaste_ipc::sync_status::SyncLogKind::Offline => "offline",
                    copypaste_ipc::sync_status::SyncLogKind::Online => "online",
                    copypaste_ipc::sync_status::SyncLogKind::Failed => "failed",
                    copypaste_ipc::sync_status::SyncLogKind::Recovered => "recovered",
                    copypaste_ipc::sync_status::SyncLogKind::Transferred => "transferred",
                    copypaste_ipc::sync_status::SyncLogKind::ProblemDetected => "problem_detected",
                    copypaste_ipc::sync_status::SyncLogKind::ProblemResolved => "problem_resolved",
                }
                .into(),
                issue_code: entry.issue_code.map(sync_issue_code),
                issue_severity: entry
                    .issue_code
                    .map(|code| issue_severity(code.severity()).into()),
                error: entry.error,
                sent: entry.sent,
                received: entry.received,
                resolved_ms: entry.resolved_ms,
            })
            .collect(),
        revision: status.revision,
        phase: phase(status.phase),
        peers: status
            .peers
            .into_iter()
            .map(|peer| RuntimePeerSyncStatus {
                connection: device_presence_state(peer.connection),
                checking: peer.checking,
                address_known: peer.address_known,
                issues: peer
                    .issues
                    .into_iter()
                    .map(|issue| RuntimeSyncIssue {
                        code: sync_issue_code(issue.code),
                        scope: issue.code.scope().into(),
                        severity: issue_severity(issue.code.severity()).into(),
                        blocking: issue.code.blocking(),
                        pending: issue.code.pending(),
                        since_ms: issue.since_ms,
                        count: issue.count,
                    })
                    .collect(),
                pairing_id: peer.pairing_id,
                name: peer.name,
                phase: phase(peer.phase),
                started_at_ms: peer.started_at_ms,
                last_success_ms: peer.last_success_ms,
                sent: peer.sent,
                received: peer.received,
                skipped_too_large: peer.skipped_too_large,
                error: peer.error,
            })
            .collect(),
    }
}

pub async fn list_peers() -> Result<Vec<Peer>, RuntimeError> {
    let response = client::request(Method::Peers).await?;
    match response.data {
        Some(ResponseData::Peers(peers)) => Ok(peers
            .into_iter()
            .map(|peer| Peer {
                pairing_id: peer.pairing_id,
                device_id: peer.device_id,
                name: peer.name,
                last_seen_ms: peer.last_seen_ms,
                online: peer.online,
                details: peer.details.map(device_details),
                admitted_by: peer.admitted_by.map(|admitted| PeerAdmission {
                    admission: admitted.admission,
                    by: admitted.by,
                }),
                removes_with: peer.removes_with,
            })
            .collect()),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn list_discovered_devices() -> Result<Vec<DiscoveredDevice>, RuntimeError> {
    discovered_response(Method::Discovered).await
}

pub async fn rescan_devices() -> Result<Vec<DiscoveredDevice>, RuntimeError> {
    discovered_response(Method::Rescan).await
}

pub async fn sync_devices(pairing_id: Option<String>) -> Result<Vec<SyncOutcome>, RuntimeError> {
    sync_outcomes(Method::SyncNow { pairing_id }).await
}

/// Send clips to paired devices now, even while automatic sync is paused.
/// A device that took nothing it lacked reports zero sent and no error.
pub async fn send_clips_to_devices(
    item_ids: Vec<String>,
    pairing_ids: Vec<String>,
) -> Result<Vec<SyncOutcome>, RuntimeError> {
    sync_outcomes(Method::SendClips {
        pairing_ids,
        item_ids,
    })
    .await
}

async fn sync_outcomes(method: Method) -> Result<Vec<SyncOutcome>, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Sync(outcomes)) => Ok(outcomes
            .into_iter()
            .map(|outcome| SyncOutcome {
                pairing_id: outcome.pairing_id,
                name: outcome.name,
                sent: outcome.sent,
                received: outcome.received,
                error_code: outcome.error_code.map(|code| code.as_str().to_string()),
            })
            .collect()),
        _ => Err(RuntimeError::internal()),
    }
}

pub async fn unpair_device(pairing_id: String) -> Result<(), RuntimeError> {
    empty_response(Method::Unpair { pairing_id }).await
}

/// Removes a device; `keep` names devices that would leave with it which
/// this device confirms itself, so they stay.
pub async fn revoke_device(pairing_id: String, keep: Vec<String>) -> Result<(), RuntimeError> {
    empty_response(Method::Revoke { pairing_id, keep }).await
}

pub async fn this_device_name() -> Result<ThisDevice, RuntimeError> {
    runtime_status().await
}

pub async fn set_this_device_name(name: String) -> Result<(), RuntimeError> {
    empty_response(Method::SetDeviceName { name }).await
}

async fn discovered_response(method: Method) -> Result<Vec<DiscoveredDevice>, RuntimeError> {
    let response = client::request(method).await?;
    match response.data {
        Some(ResponseData::Discovered(discovered)) => Ok(discovered
            .devices
            .into_iter()
            .map(|device| DiscoveredDevice {
                discovery_id: device.discovery_id,
                name: device.name,
                address: device.addr,
                paired: device.paired,
                last_seen_ms: device.last_seen_ms,
                details: device.details.map(device_details),
            })
            .collect()),
        _ => Err(RuntimeError::internal()),
    }
}

fn device_details(details: copypaste_ipc::DeviceDetails) -> DeviceDetails {
    DeviceDetails {
        profile: details.profile.map(device_profile),
        endpoint: details.endpoint.map(device_endpoint),
        latency: details.latency.map(device_latency),
        presence: details.presence.map(device_presence),
    }
}

pub(super) fn this_device(status: copypaste_ipc::StatusData) -> ThisDevice {
    ThisDevice {
        device_id: status.device_id,
        name: status.device_name,
        app_version: status.version,
        protocol_version: status.protocol_version,
        listen_address: status.listen_addr,
        details: status.device_details.map(device_details),
    }
}

fn device_profile(profile: copypaste_ipc::DeviceProfileObservation) -> DeviceProfile {
    DeviceProfile {
        display_name: profile.display_name,
        app_version: profile.app_version,
        protocol_version: profile.protocol_version,
        platform: device_platform(profile.platform),
        device_class: device_class(profile.device_class),
        os_name: profile.os_name,
        os_version: profile.os_version,
        model: profile.model,
        provenance: device_observation_provenance(profile.provenance),
        trust: device_observation_trust(profile.trust),
        observed_at_ms: profile.observed_at_ms,
        fresh_until_ms: profile.fresh_until_ms,
    }
}

fn device_endpoint(endpoint: copypaste_ipc::DeviceEndpointObservation) -> DeviceEndpoint {
    DeviceEndpoint {
        lan_endpoint: endpoint.lan_endpoint,
        provenance: device_observation_provenance(endpoint.provenance),
        trust: device_observation_trust(endpoint.trust),
        observed_at_ms: endpoint.observed_at_ms,
        fresh_until_ms: endpoint.fresh_until_ms,
    }
}

fn device_latency(latency: copypaste_ipc::DeviceLatencyObservation) -> DeviceLatency {
    DeviceLatency {
        round_trip_latency_ms: latency.round_trip_latency_ms,
        provenance: device_observation_provenance(latency.provenance),
        trust: device_observation_trust(latency.trust),
        observed_at_ms: latency.observed_at_ms,
        fresh_until_ms: latency.fresh_until_ms,
    }
}

fn device_presence(presence: copypaste_ipc::DevicePresenceObservation) -> DevicePresence {
    DevicePresence {
        state: match presence.state {
            copypaste_ipc::DevicePresence::Online => DevicePresenceState::Online,
            copypaste_ipc::DevicePresence::Offline => DevicePresenceState::Offline,
            copypaste_ipc::DevicePresence::Unknown => DevicePresenceState::Unknown,
        },
        last_seen_ms: presence.last_seen_ms,
        provenance: device_observation_provenance(presence.provenance),
        trust: device_observation_trust(presence.trust),
        observed_at_ms: presence.observed_at_ms,
        fresh_until_ms: presence.fresh_until_ms,
    }
}

fn device_platform(platform: copypaste_ipc::DevicePlatform) -> DevicePlatform {
    match platform {
        copypaste_ipc::DevicePlatform::Macos => DevicePlatform::Macos,
        copypaste_ipc::DevicePlatform::Windows => DevicePlatform::Windows,
        copypaste_ipc::DevicePlatform::Android => DevicePlatform::Android,
        copypaste_ipc::DevicePlatform::Unknown => DevicePlatform::Unknown,
        copypaste_ipc::DevicePlatform::Linux => DevicePlatform::Linux,
    }
}

pub(super) fn device_class(device_class: copypaste_ipc::DeviceClass) -> DeviceClass {
    match device_class {
        copypaste_ipc::DeviceClass::Desktop => DeviceClass::Desktop,
        copypaste_ipc::DeviceClass::Laptop => DeviceClass::Laptop,
        copypaste_ipc::DeviceClass::Phone => DeviceClass::Phone,
        copypaste_ipc::DeviceClass::Tablet => DeviceClass::Tablet,
        copypaste_ipc::DeviceClass::Unknown => DeviceClass::Unknown,
    }
}

fn device_observation_provenance(
    provenance: copypaste_ipc::DeviceObservationProvenance,
) -> DeviceObservationProvenance {
    match provenance {
        copypaste_ipc::DeviceObservationProvenance::SelfReported => {
            DeviceObservationProvenance::SelfReported
        }
        copypaste_ipc::DeviceObservationProvenance::Observed => {
            DeviceObservationProvenance::Observed
        }
        copypaste_ipc::DeviceObservationProvenance::Measured => {
            DeviceObservationProvenance::Measured
        }
    }
}

fn device_observation_trust(
    trust: copypaste_ipc::DeviceObservationTrust,
) -> DeviceObservationTrust {
    match trust {
        copypaste_ipc::DeviceObservationTrust::Local => DeviceObservationTrust::Local,
        copypaste_ipc::DeviceObservationTrust::Unverified => DeviceObservationTrust::Unverified,
        copypaste_ipc::DeviceObservationTrust::Authenticated => {
            DeviceObservationTrust::Authenticated
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn this_device_maps_the_explicit_local_identity() {
        let device = this_device(copypaste_ipc::StatusData {
            runtime_watch: false,
            capture_watch: false,
            capture_revision: 0,
            platform_capabilities: Default::default(),
            sync_status: Default::default(),
            device_name: "Desktop".into(),
            device_id: Some("local-device-id".into()),
            version: "1.2.3".into(),
            protocol_version: 7,
            listen_addr: Some("192.0.2.10:47654".into()),
            device_details: None,
            item_count: 0,
            capture_running: false,
            clipboard_available: true,
            clipboard_backend: "fake".into(),
            private_mode: false,
            private_mode_epoch: 0,
            counters: Default::default(),
            settings_health: None,
        });

        assert_eq!(device.device_id.as_deref(), Some("local-device-id"));
        assert_eq!(device.name, "Desktop");
    }

    #[test]
    fn device_details_maps_safe_observations_without_pairing_material() {
        let details = device_details(copypaste_ipc::DeviceDetails {
            profile: Some(copypaste_ipc::DeviceProfileObservation {
                display_name: "Pixel 9".into(),
                app_version: Some("1.2.3".into()),
                protocol_version: Some(7),
                platform: copypaste_ipc::DevicePlatform::Android,
                device_class: copypaste_ipc::DeviceClass::Phone,
                os_name: Some("Android".into()),
                os_version: Some("16".into()),
                model: Some("Pixel 9".into()),
                provenance: copypaste_ipc::DeviceObservationProvenance::SelfReported,
                trust: copypaste_ipc::DeviceObservationTrust::Authenticated,
                observed_at_ms: 10,
                fresh_until_ms: Some(20),
            }),
            endpoint: Some(copypaste_ipc::DeviceEndpointObservation {
                lan_endpoint: "192.0.2.10:47654".into(),
                provenance: copypaste_ipc::DeviceObservationProvenance::Observed,
                trust: copypaste_ipc::DeviceObservationTrust::Authenticated,
                observed_at_ms: 11,
                fresh_until_ms: Some(21),
            }),
            latency: Some(copypaste_ipc::DeviceLatencyObservation {
                round_trip_latency_ms: 24,
                provenance: copypaste_ipc::DeviceObservationProvenance::Measured,
                trust: copypaste_ipc::DeviceObservationTrust::Authenticated,
                observed_at_ms: 12,
                fresh_until_ms: Some(22),
            }),
            presence: Some(copypaste_ipc::DevicePresenceObservation {
                state: copypaste_ipc::DevicePresence::Online,
                last_seen_ms: 13,
                provenance: copypaste_ipc::DeviceObservationProvenance::Observed,
                trust: copypaste_ipc::DeviceObservationTrust::Local,
                observed_at_ms: 14,
                fresh_until_ms: Some(24),
            }),
            ..copypaste_ipc::DeviceDetails::default()
        });

        let profile = details.profile.expect("profile");
        assert_eq!(profile.platform, DevicePlatform::Android);
        assert_eq!(profile.device_class, DeviceClass::Phone);
        assert_eq!(profile.os_name.as_deref(), Some("Android"));
        assert_eq!(profile.model.as_deref(), Some("Pixel 9"));
        assert_eq!(profile.trust, DeviceObservationTrust::Authenticated);
        assert_eq!(
            details.endpoint.expect("endpoint").lan_endpoint,
            "192.0.2.10:47654"
        );
        assert_eq!(details.latency.expect("latency").round_trip_latency_ms, 24);
        assert_eq!(
            details.presence.expect("presence").state,
            DevicePresenceState::Online
        );
    }

    #[test]
    fn maps_linux_device_platform() {
        assert_eq!(
            device_platform(copypaste_ipc::DevicePlatform::Linux),
            DevicePlatform::Linux
        );
    }
}
