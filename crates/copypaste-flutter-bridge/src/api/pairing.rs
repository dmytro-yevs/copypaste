//! Pairing ceremonies. Invitation codes, QR payloads and SAS values stay in
//! the protected Rust adapter until capture-protected UI reveals them.

use super::RuntimeError;

/// Safe pairing state for ordinary Flutter UI. It deliberately has no invite
/// code, QR payload, SAS, network address, or peer identity value.
#[derive(Debug, Clone)]
pub struct PairingCeremony {
    pub ceremony_id: String,
    pub state: String,
    pub expires_in_ms: Option<u64>,
    pub peer_name: Option<String>,
    pub failure_message: Option<String>,
    /// Confirming replaces an earlier pairing with this device that only
    /// this side still holds.
    pub replaces_pairing: bool,
}

/// Invitation material for immediate display in the active pairing inspector.
pub struct PairingInvitation {
    pub qr_png: Vec<u8>,
    pub code: String,
    pub address: Option<String>,
}

/// Starts a Rust-held invitation ceremony and returns safe progress only.
pub async fn create_pairing_ceremony() -> Result<PairingCeremony, RuntimeError> {
    crate::protected::create().await
}

/// Sends a Nearby request without a manual invitation code.
pub async fn request_nearby_pairing(address: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::nearby(address).await
}

/// Adopts an inbound request once; returns only non-secret progress.
pub async fn incoming_pairing_ceremony() -> Result<Option<PairingCeremony>, RuntimeError> {
    crate::protected::incoming().await
}

/// Starts the backend `PairJoin { code, addr }` flow and returns safe progress.
pub async fn join_pairing_ceremony(
    code: String,
    address: String,
) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::join(code, address).await
}

/// Starts pairing from the one versioned `copypaste://pair` invite contract.
pub async fn join_pairing_uri(uri: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::join_uri(uri).await
}

/// Reads Rust-owned ceremony state without exposing SAS or invite material.
pub async fn pairing_ceremony_status(ceremony_id: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::status(&ceremony_id).await
}

/// Renders the Rust-held invitation only inside capture-protected Flutter UI.
pub async fn reveal_pairing_invitation(
    ceremony_id: String,
) -> Result<PairingInvitation, RuntimeError> {
    crate::protected::reveal_invitation_for_flutter(&ceremony_id).await
}

/// Returns the bound SAS only for immediate display in capture-protected UI.
pub async fn reveal_pairing_sas(ceremony_id: String) -> Result<String, RuntimeError> {
    crate::protected::reveal_sas_for_flutter(&ceremony_id).await
}

/// Records a decision only when it carries the freshly revealed bound SAS.
pub async fn confirm_pairing_ceremony(
    ceremony_id: String,
    verification_code: String,
    accept: bool,
) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::confirm(&ceremony_id, &verification_code, accept).await
}

pub async fn cancel_pairing_ceremony(ceremony_id: String) -> Result<PairingCeremony, RuntimeError> {
    crate::protected::cancel(&ceremony_id).await
}

pub async fn dispose_pairing_ceremony(ceremony_id: String) -> Result<(), RuntimeError> {
    crate::protected::dispose(&ceremony_id).await
}
