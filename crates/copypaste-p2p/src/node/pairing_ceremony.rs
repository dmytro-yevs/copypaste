use std::sync::Arc;
use std::time::Duration;

use rand::{rngs::OsRng, RngCore};
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use subtle::ConstantTimeEq;
use tokio::sync::watch;
use tracing::{debug, info};
use zeroize::Zeroizing;

use super::dial::resolve;
use super::pairing::{
    LocalDecision, PairingInvite, PairingPeer, PairingPhase, PairingRole, PairingStatus,
    PAIRING_CONFIRM_TIMEOUT,
};
use super::{placeholder_name, Node, NodeError};
use crate::group::PairAdmissions;
use crate::peers::{Peer, MAX_PAIRINGS};
use crate::protocol::{MAX_DEVICE_NAME_BYTES, MAX_ID_BYTES, MAX_LISTEN_ADDR_BYTES};
use crate::sync::SyncSource;
use crate::transport::{Endpoint, PairingToken, Session, TransportError, TOKEN_LEN};
use crate::transport::{PairingCandidate, PairingCode};
use crate::DeviceProfile;

#[derive(Debug, Serialize, Deserialize)]
#[serde(tag = "type", rename_all = "snake_case")]
enum PairingMessage {
    Hello {
        protocol_version: u32,
        device_id: String,
        device_name: String,
        profile: DeviceProfile,
        listen_addr: Option<String>,
        /// SHA-256 of the nonce this side reveals after reading the other
        /// Hello. Older versions omit it and skip the reveal.
        #[serde(default, skip_serializing_if = "Option::is_none")]
        sas_commitment: Option<[u8; 32]>,
    },
    /// Sent only when both Hellos carried a commitment.
    Reveal {
        nonce: [u8; 32],
    },
    Decision {
        accept: bool,
        admissions: Option<PairAdmissions>,
    },
    Stored {
        ok: bool,
    },
}

const PAIRING_PROTOCOL_VERSION: u32 = 3;

impl Node {
    pub fn pair_create_invite(&self) -> Result<PairingInvite, NodeError> {
        if self.peers.len() >= MAX_PAIRINGS {
            return Err(NodeError::TooManyPairings);
        }
        let invite = self.pairing.create_invite(self.listen_addr())?;
        self.relay.reset_invitation_failures();
        self.republish();
        Ok(invite)
    }

    pub async fn pair_join<S: SyncSource>(
        self: &Arc<Self>,
        code: &str,
        addr: &str,
        source: &S,
    ) -> Result<PairingStatus, NodeError> {
        self.pair_start(Some(code), addr, source).await
    }

    pub async fn pair_nearby<S: SyncSource>(
        self: &Arc<Self>,
        addr: &str,
        source: &S,
    ) -> Result<PairingStatus, NodeError> {
        self.pair_start(None, addr, source).await
    }

    async fn pair_start<S: SyncSource>(
        self: &Arc<Self>,
        code: Option<&str>,
        addr: &str,
        source: &S,
    ) -> Result<PairingStatus, NodeError> {
        self.prepare_group(source)?;
        let short_code = code.and_then(|code| PairingCode::parse(code).ok());
        let legacy_token = if code.is_some() && short_code.is_none() {
            let code = code.ok_or(NodeError::BadCode)?;
            Some(PairingToken::parse(code).map_err(|_| NodeError::BadCode)?)
        } else {
            None
        };
        let pairing_id = legacy_token
            .as_ref()
            .map(PairingToken::pairing_id)
            .unwrap_or_else(|| uuid::Uuid::new_v4().simple().to_string());
        if self.peers.get(&pairing_id).is_none() && self.peers.len() >= MAX_PAIRINGS {
            return Err(NodeError::TooManyPairings);
        }
        let lan = if addr.trim().is_empty() {
            None
        } else {
            resolve(addr).await
        };
        // A short code can also be redeemed through the relay, for devices
        // that have never shared a network.
        let relay = short_code
            .as_ref()
            .and_then(|code| self.relay.invitation_route(code));
        if lan.is_none() && relay.is_none() {
            return Err(NodeError::BadAddress);
        }
        let control = self.pairing.begin_join(pairing_id.clone())?;
        let connected = match (lan, short_code, legacy_token) {
            (Some(addr), None, None) => Session::connect_nearby(addr).await,
            (lan, Some(code), _) => {
                let direct = match lan {
                    Some(addr) => Session::connect_pairing(&Endpoint::Tcp(addr), &code).await,
                    None => Err(no_route()),
                };
                match (direct, relay) {
                    (Err(refused), Some(route)) => {
                        // A relay that finds nobody does not undo a refusal.
                        Session::connect_pairing(&Endpoint::Relay(route), &code)
                            .await
                            .map_err(|error| match error {
                                TransportError::Io(_) => refused,
                                error => error,
                            })
                    }
                    (direct, _) => direct,
                }
            }
            (Some(addr), None, Some(token)) => Session::connect(addr, &token.psk())
                .await
                .map(|session| (session, token)),
            (None, None, _) => Err(no_route()),
        };
        let (session, token) = connected.map_err(|error| {
            let error = NodeError::of_dial(&error);
            log_pairing_failure(match error {
                NodeError::Unreachable => "the other device could not be reached",
                _ => "the other device did not accept the code; it may be wrong or expired",
            });
            self.pairing
                .finish(&pairing_id, PairingPhase::Failed, Some(error));
            error
        })?;
        let actual_id = token.pairing_id();
        self.pairing.bind_join_id(&pairing_id, &actual_id)?;
        let pairing_id = actual_id;
        let identity = local_identity(self, source, session.local_addr());
        let (session, peer, shown) = match establish(
            session,
            identity,
            pairing_id.clone(),
            token.psk(),
            PairingRole::Initiator,
        )
        .await
        {
            Ok(established) => established,
            Err(error) => {
                log_pairing_failure(establish_failure_reason(error));
                self.pairing
                    .finish(&pairing_id, PairingPhase::Failed, Some(error));
                return Err(error);
            }
        };
        let (shown, replaced) = self.replacement(shown);
        self.pairing
            .awaiting(&pairing_id, session.pairing_sas(), shown);
        let node = Arc::clone(self);
        tokio::spawn(async move {
            node.complete_pairing(session, peer, control, replaced)
                .await;
        });
        Ok(self.pairing.progress())
    }

    pub fn pair_progress(&self) -> PairingStatus {
        let was_active = self.pairing.is_active();
        let status = self.pairing.progress();
        if was_active && !self.pairing.is_active() {
            self.republish();
        }
        status
    }

    /// The transport can advance an inbound ceremony without an IPC request.
    /// Adapters subscribe to this signal and publish their normal peer-change
    /// event so every product reaches the protected confirmation promptly.
    pub fn subscribe_pairing_changes(&self) -> watch::Receiver<()> {
        self.pairing.changes()
    }

    pub fn pair_confirm(&self, accept: bool) -> Result<PairingStatus, NodeError> {
        self.pairing.confirm(accept)
    }

    pub fn pair_cancel(&self) -> PairingStatus {
        let status = self.pairing.cancel();
        self.republish();
        status
    }

    pub(super) fn pairing_candidate(&self) -> Option<PairingCandidate> {
        let was_active = self.pairing.is_active();
        let candidate = self.pairing.invitation_candidate();
        if was_active && candidate.is_none() && !self.pairing.is_active() {
            self.republish();
        }
        candidate
    }

    pub(super) async fn accept_pairing<S: SyncSource>(
        self: &Arc<Self>,
        session: Session,
        pairing_id: &str,
        source: &S,
    ) -> Result<(), NodeError> {
        self.prepare_group(source)?;
        let (psk, control) = self.pairing.begin_responder(pairing_id)?;
        let _abandoned = AbandonedCeremony {
            node: self,
            pairing_id,
        };
        let identity = local_identity(self, source, session.local_addr());
        let established = establish(
            session,
            identity,
            pairing_id.to_string(),
            *psk,
            PairingRole::Responder,
        )
        .await;
        let (session, peer, shown) = match established {
            Ok(established) => established,
            Err(error) => {
                log_pairing_failure(establish_failure_reason(error));
                self.pairing
                    .finish(pairing_id, PairingPhase::Failed, Some(error));
                self.republish();
                return Err(error);
            }
        };
        let (shown, replaced) = self.replacement(shown);
        self.pairing
            .awaiting(pairing_id, session.pairing_sas(), shown);
        self.complete_pairing(session, peer, control, replaced)
            .await;
        Ok(())
    }

    /// A device can still hold a pairing that the other side lost, for
    /// example after an unpair there that never reached it. Refusing would
    /// leave the two unable to pair ever again, so the ceremony goes on: the
    /// confirmation says it replaces the old pairing, and only a commit both
    /// users confirmed retires it.
    fn replacement(&self, shown: PairingPeer) -> (PairingPeer, Option<String>) {
        let replaced = self
            .peers
            .pairing_for_device(&shown.device_id, &shown.pairing_id);
        let shown = PairingPeer {
            replaces_pairing: replaced.is_some(),
            ..shown
        };
        (shown, replaced)
    }

    /// The pairing a committed re-pair replaced: its sessions end and its
    /// cached state goes, as for an unpair, but the device stays in the space.
    fn retire_replaced_pairing(&self, pairing_id: &str) {
        let sessions = {
            let active = self
                .active_syncs
                .lock()
                .unwrap_or_else(|poisoned| poisoned.into_inner());
            Self::cancel_active_syncs_locked(&active, pairing_id)
        };
        for session in &sessions {
            session.cancel();
        }
        self.forget_peer_state(pairing_id);
    }

    async fn complete_pairing(
        &self,
        mut session: Session,
        peer: Peer,
        control: watch::Receiver<LocalDecision>,
        replaced: Option<String>,
    ) {
        let pairing_id = peer.pairing_id.clone();
        let proposal = (|| {
            Ok::<_, NodeError>(PairAdmissions {
                local: self
                    .peers
                    .desired_group_admission(None)
                    .map_err(|_| NodeError::PeerStore)?,
                remote: self
                    .peers
                    .desired_group_admission(peer.device_id.as_deref())
                    .map_err(|_| NodeError::PeerStore)?,
            })
        })();
        let Ok(proposal) = proposal else {
            log_pairing_failure("the pairing could not be saved");
            self.pairing.finish(
                &pairing_id,
                PairingPhase::Failed,
                Some(NodeError::PeerStore),
            );
            let _ = session.close().await;
            return;
        };
        let decision = tokio::time::timeout(
            PAIRING_CONFIRM_TIMEOUT,
            exchange_decisions(&mut session, control, proposal),
        )
        .await;
        let peer_declined = matches!(decision, Ok(Err(DecisionEnd::PeerDeclined)));
        let (phase, error) = match decision {
            Err(_) => (PairingPhase::TimedOut, None),
            Ok(Err(DecisionEnd::Rejected | DecisionEnd::PeerDeclined)) => {
                (PairingPhase::Rejected, None)
            }
            Ok(Err(DecisionEnd::Cancelled)) => (PairingPhase::Cancelled, None),
            Ok(Err(DecisionEnd::TimedOut)) => (PairingPhase::TimedOut, None),
            Ok(Err(DecisionEnd::Failed)) => (PairingPhase::Failed, Some(NodeError::Session)),
            Ok(Ok(_)) if !self.pairing.begin_commit(&pairing_id) => (PairingPhase::Cancelled, None),
            Ok(Ok(admissions)) => {
                match persist_bilaterally(
                    self,
                    &mut session,
                    &peer,
                    admissions,
                    replaced.as_deref(),
                )
                .await
                {
                    Commit::Both => {
                        if let Some(old) = &replaced {
                            self.retire_replaced_pairing(old);
                        }
                        match self.confirm_group_admission(&pairing_id) {
                            Ok(()) => (PairingPhase::Confirmed, None),
                            Err(_) => (PairingPhase::Failed, Some(NodeError::PeerStore)),
                        }
                    }
                    Commit::PeerSilent => (PairingPhase::TimedOut, Commit::PeerSilent.error()),
                    other => (PairingPhase::Failed, other.error()),
                }
            }
        };
        if let Some(reason) = outcome_failure_reason(phase, error, peer_declined) {
            log_pairing_failure(reason);
        }
        self.pairing.finish(&pairing_id, phase, error);
        self.republish();
        let _ = session.close().await;
    }
}

/// One line per pairing that did not complete, naming only its category:
/// codes, keys and device identities never reach the log.
pub(super) fn log_pairing_failure(reason: &'static str) {
    info!("pairing did not complete: {reason}");
}

fn no_route() -> TransportError {
    TransportError::Io(std::io::ErrorKind::NotConnected.into())
}

fn establish_failure_reason(error: NodeError) -> &'static str {
    match error {
        NodeError::Timeout => "the other device stopped responding",
        NodeError::Handshake => "the other device is not compatible",
        _ => "the connection failed",
    }
}

fn outcome_failure_reason(
    phase: PairingPhase,
    error: Option<NodeError>,
    peer_declined: bool,
) -> Option<&'static str> {
    Some(match (phase, error) {
        (PairingPhase::Confirmed, _) => return None,
        (PairingPhase::Rejected, _) if peer_declined => "the other device rejected or cancelled it",
        (PairingPhase::Rejected, _) => "rejected on this device",
        (PairingPhase::Cancelled, _) => "cancelled on this device",
        (PairingPhase::TimedOut, Some(NodeError::Timeout)) => "the other device stopped responding",
        (PairingPhase::TimedOut, _) => "confirmation timed out",
        (_, Some(NodeError::PeerStore)) => "the pairing could not be saved",
        _ => "the connection failed",
    })
}

struct LocalIdentity {
    device_id: String,
    device_name: String,
    profile: DeviceProfile,
    listen_addr: Option<String>,
}

fn local_identity<S: SyncSource>(
    node: &Node,
    source: &S,
    local_addr: Option<std::net::SocketAddr>,
) -> LocalIdentity {
    LocalIdentity {
        device_id: source.device_id(),
        device_name: source.device_name(),
        profile: DeviceProfile::current(),
        listen_addr: node.session_listen_addr(local_addr),
    }
}

async fn establish(
    mut session: Session,
    local: LocalIdentity,
    pairing_id: String,
    psk: [u8; TOKEN_LEN],
    role: PairingRole,
) -> Result<(Session, Peer, PairingPeer), NodeError> {
    // Each side commits to a nonce before reading the other's Hello and
    // reveals it only afterwards, as the nearby bootstrap does. The digits
    // then bind values neither side chose after seeing the other's.
    let mut nonce = Zeroizing::new([0u8; 32]);
    OsRng.fill_bytes(&mut *nonce);
    session
        .send(&PairingMessage::Hello {
            protocol_version: PAIRING_PROTOCOL_VERSION,
            device_id: local.device_id.clone(),
            device_name: local.device_name,
            profile: local.profile,
            listen_addr: local.listen_addr,
            sas_commitment: Some(Sha256::digest(*nonce).into()),
        })
        .await
        .map_err(|_| NodeError::Session)?;
    let hello = tokio::time::timeout(Duration::from_secs(10), session.recv::<PairingMessage>())
        .await
        .map_err(|_| NodeError::Timeout)?
        .map_err(|_| NodeError::Session)?
        .ok_or(NodeError::Session)?;
    let PairingMessage::Hello {
        protocol_version,
        device_id,
        device_name,
        profile,
        listen_addr,
        sas_commitment,
    } = hello
    else {
        return Err(NodeError::Session);
    };
    if protocol_version != PAIRING_PROTOCOL_VERSION
        || device_id.is_empty()
        || device_id.len() > MAX_ID_BYTES
        || device_id == local.device_id
        || device_name.len() > MAX_DEVICE_NAME_BYTES
        || listen_addr
            .as_ref()
            .is_some_and(|addr| addr.len() > MAX_LISTEN_ADDR_BYTES)
        || crate::protocol::validate_device_profile(&profile).is_err()
    {
        return Err(NodeError::Handshake);
    }
    if let Some(commitment) = sas_commitment {
        reveal_committed_sas(&mut session, &nonce, &commitment, role).await?;
    }
    // The peer's own claim about where to dial it, kept only when it is a
    // usable target — see [`crate::netif::is_dialable`]. The initiator falls
    // back to the socket it actually reached, which is an observation rather
    // than a claim.
    let advertised = listen_addr
        .and_then(|addr| addr.parse::<std::net::SocketAddr>().ok())
        .filter(crate::netif::is_dialable);
    let addr = advertised.or_else(|| {
        (role == PairingRole::Initiator)
            .then(|| session.direct_peer_addr())
            .flatten()
    });
    let name = placeholder_name(&device_name);
    let peer = Peer {
        pairing_id: pairing_id.clone(),
        device_id: Some(device_id.clone()),
        name: name.clone(),
        psk,
        last_addr: addr,
        last_seen_ms: crate::now_ms(),
        profile: Some(profile),
        profile_observed_at_ms: crate::now_ms(),
    };
    let shown = PairingPeer {
        pairing_id,
        device_id,
        name,
        addr,
        replaces_pairing: false,
    };
    Ok((session, peer, shown))
}

/// Exchanges the committed nonces and binds the digits to both. A reveal
/// that does not match its commitment ends the ceremony.
async fn reveal_committed_sas(
    session: &mut Session,
    nonce: &[u8; 32],
    commitment: &[u8; 32],
    role: PairingRole,
) -> Result<(), NodeError> {
    session
        .send(&PairingMessage::Reveal { nonce: *nonce })
        .await
        .map_err(|_| NodeError::Session)?;
    let reveal = tokio::time::timeout(Duration::from_secs(10), session.recv::<PairingMessage>())
        .await
        .map_err(|_| NodeError::Timeout)?
        .map_err(|_| NodeError::Session)?
        .ok_or(NodeError::Session)?;
    let PairingMessage::Reveal { nonce: remote } = reveal else {
        return Err(NodeError::Session);
    };
    let revealed: [u8; 32] = Sha256::digest(remote).into();
    if !bool::from(revealed.ct_eq(commitment)) {
        return Err(NodeError::Handshake);
    }
    match role {
        PairingRole::Initiator => session.bind_committed_sas(nonce, &remote),
        PairingRole::Responder => session.bind_committed_sas(&remote, nonce),
    }
    Ok(())
}

enum DecisionEnd {
    Rejected,
    PeerDeclined,
    Cancelled,
    TimedOut,
    Failed,
}

async fn exchange_decisions(
    session: &mut Session,
    mut local: watch::Receiver<LocalDecision>,
    proposal: PairAdmissions,
) -> Result<PairAdmissions, DecisionEnd> {
    let mut agreed = proposal;
    let mut local_accepted = false;
    let mut remote_accepted = false;
    while !local_accepted || !remote_accepted {
        tokio::select! {
            changed = local.changed() => {
                if changed.is_err() {
                    return Err(DecisionEnd::Failed);
                }
                let decision = *local.borrow_and_update();
                match decision {
                    LocalDecision::Pending => {}
                    LocalDecision::Accept => {
                        if !local_accepted {
                            session.send(&PairingMessage::Decision { accept: true, admissions: Some(proposal) })
                                .await.map_err(|_| DecisionEnd::Failed)?;
                            local_accepted = true;
                        }
                    }
                    LocalDecision::Reject => {
                        let _ = session.send(&PairingMessage::Decision { accept: false, admissions: None }).await;
                        return Err(DecisionEnd::Rejected);
                    }
                    LocalDecision::Cancel => {
                        let _ = session.send(&PairingMessage::Decision { accept: false, admissions: None }).await;
                        return Err(DecisionEnd::Cancelled);
                    }
                    LocalDecision::Expire => return Err(DecisionEnd::TimedOut),
                }
            }
            message = session.recv::<PairingMessage>() => {
                match message {
                    Ok(Some(PairingMessage::Decision { accept: true, admissions: Some(remote) })) => {
                        agreed = proposal.agree(remote).map_err(|_| DecisionEnd::Failed)?;
                        remote_accepted = true;
                    }
                    Ok(Some(PairingMessage::Decision { accept: false, .. })) => {
                        return Err(DecisionEnd::PeerDeclined);
                    }
                    _ => return Err(DecisionEnd::Failed),
                }
            }
        }
    }
    Ok(agreed)
}

/// The commit exchange is the one place a silent peer costs more than a
/// session.
///
/// By then the ceremony holds the commit lock, the ceremony slot and (on the
/// responder) an inbound session permit, and [`PAIRING_CONFIRM_TIMEOUT`] covers
/// only the decisions *before* it. With no deadline here a peer that accepted
/// and then stopped writing kept all three for good: no cancel, no new invite,
/// no pairing again without a restart.
///
/// Short on purpose: the far side has already decided.
const PAIRING_COMMIT_TIMEOUT: Duration = Duration::from_secs(15);

/// Store the peer on both devices, or on neither.
///
/// `false` rolls this side back — an unacknowledged pairing is worse than no
/// pairing, because the other device will not answer a key it never kept.
async fn persist_bilaterally(
    node: &Node,
    session: &mut Session,
    peer: &Peer,
    admissions: PairAdmissions,
    replaced: Option<&str>,
) -> Commit {
    let mut slot = node.peers.snapshot(&peer.pairing_id);
    let written = match replaced {
        Some(old) => {
            node.peers
                .replace_from_admission(&mut slot, peer.clone(), Some(admissions), old)
        }
        None => node
            .peers
            .upsert_from_admission(&mut slot, peer.clone(), Some(admissions))
            .map(|()| None),
    };
    let stored = written.is_ok();
    let mut pending = UncommittedSlot {
        node,
        slot: stored.then_some(slot),
        replaced: written.ok().flatten(),
    };
    let acknowledged = tokio::time::timeout(PAIRING_COMMIT_TIMEOUT, async {
        session
            .send(&PairingMessage::Stored { ok: stored })
            .await
            .map_err(|_| ())?;
        match session.recv::<PairingMessage>().await {
            Ok(Some(PairingMessage::Stored { ok })) => Ok(ok),
            _ => Err(()),
        }
    })
    .await;

    let outcome = match (stored, &acknowledged) {
        (true, Ok(Ok(true))) => Commit::Both,
        (_, Err(_)) => Commit::PeerSilent,
        (false, _) => Commit::LocalStoreFailed,
        (true, _) => Commit::PeerRefused,
    };
    if outcome == Commit::PeerSilent {
        debug!(
            pairing_id = %peer.pairing_id,
            "a peer accepted the pairing and then stopped answering; rolling it back"
        );
    }
    // Rolled back on every outcome but agreement, through the conditional
    // restore rather than a bare `remove`: an established pairing this ceremony
    // replaced has to come back (B5), and a concurrent session's write must not
    // be discarded to do it. A rollback that could not be written is a failure
    // of its own — the key is out of the candidate list, but the file still
    // names it, and saying "the peer timed out" would hide that (B4).
    // The new slot goes first, so the device never holds two at once; the
    // pairing it replaced then comes back.
    let slots = [pending.slot.take(), pending.replaced.take()];
    let mut rollback_failed = false;
    for slot in slots.iter().flatten().filter(|_| outcome != Commit::Both) {
        if let Err(e) = node.peers.restore(slot) {
            tracing::warn!(
                pairing_id = %slot.pairing_id(),
                error = ?e,
                "a pairing rollback could not be written"
            );
            rollback_failed = true;
        }
    }
    if rollback_failed {
        return Commit::RollbackFailed;
    }
    outcome
}

/// An inbound ceremony dropped mid-flight, for example by a listener
/// shutdown, ends as cancelled instead of holding the pairing state busy.
/// A ceremony that already finished is left as it ended.
struct AbandonedCeremony<'a> {
    node: &'a Node,
    pairing_id: &'a str,
}

impl Drop for AbandonedCeremony<'_> {
    fn drop(&mut self) {
        if self.node.pairing.is_pending_pairing(self.pairing_id) {
            self.node
                .pairing
                .finish(self.pairing_id, PairingPhase::Cancelled, None);
            self.node.republish();
        }
    }
}

/// A stored pairing whose acknowledgement never arrived is rolled back even
/// when the ceremony is dropped while waiting for it.
struct UncommittedSlot<'a> {
    node: &'a Node,
    slot: Option<crate::peers::PeerSnapshot>,
    /// The device's earlier pairing that this one replaced.
    replaced: Option<crate::peers::PeerSnapshot>,
}

impl Drop for UncommittedSlot<'_> {
    fn drop(&mut self) {
        for slot in [self.slot.take(), self.replaced.take()]
            .into_iter()
            .flatten()
        {
            let _ = self.node.peers.restore(&slot);
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum Commit {
    Both,
    /// The peer accepted and then stopped writing, or the channel broke.
    PeerSilent,
    PeerRefused,
    LocalStoreFailed,
    /// The pairing was rolled back in memory but the file still names it.
    RollbackFailed,
}

impl Commit {
    /// The failure a user is shown. `Timeout` rather than `PeerStore` for a
    /// silent peer: nothing is wrong with this device's storage, and the two
    /// need different sentences on the pairing screen. A rollback that did not
    /// reach the disk *is* this device's storage failing, and reporting the
    /// peer's outcome instead would leave the user with no reason to look.
    fn error(self) -> Option<NodeError> {
        match self {
            Self::Both => None,
            Self::PeerSilent => Some(NodeError::Timeout),
            Self::PeerRefused | Self::LocalStoreFailed | Self::RollbackFailed => {
                Some(NodeError::PeerStore)
            }
        }
    }
}

#[cfg(test)]
mod tests {
    use std::net::SocketAddr;

    use tokio::net::TcpListener;

    use super::*;
    use crate::discovery::Discovery;
    use crate::node::listen;
    use crate::peers::PeerStore;
    use crate::sync::testutil::TestSource;
    use crate::SyncOutcome;

    fn node(dir: &tempfile::TempDir, name: &str) -> Arc<Node> {
        Arc::new(Node::new(
            PeerStore::open(
                &dir.path().join(format!("{name}-peers.json")),
                &crate::peers::testutil::KEY,
            )
            .unwrap(),
            None::<Discovery>,
            0,
            true,
        ))
    }

    async fn start_listener(
        node: Arc<Node>,
        source: Arc<TestSource>,
    ) -> (SocketAddr, watch::Sender<bool>) {
        let listener = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = listener.local_addr().unwrap();
        let (shutdown, receiver) = watch::channel(false);
        tokio::spawn(listen(
            node,
            listener,
            source,
            |_: &str, _: &SyncOutcome| {},
            |_| {},
            receiver,
        ));
        (addr, shutdown)
    }

    #[tokio::test]
    async fn an_unsolicited_nearby_request_raises_no_prompt() {
        let dir = tempfile::tempdir().unwrap();
        let a = node(&dir, "unsolicited-a");
        let b = node(&dir, "unsolicited-b");
        let (addr, shutdown) = start_listener(
            Arc::clone(&b),
            Arc::new(TestSource::new("unsolicited-b", vec![])),
        )
        .await;
        assert!(a
            .pair_nearby(&addr.to_string(), &TestSource::new("unsolicited-a", vec![]))
            .await
            .is_err());
        assert_eq!(b.pair_progress().phase, PairingPhase::Idle);
        let _ = shutdown.send(true);
    }

    #[tokio::test]
    async fn nearby_pairs_with_the_shown_invitation_only_after_both_confirm() {
        let dir = tempfile::tempdir().unwrap();
        let a = node(&dir, "nearby-a");
        let b = node(&dir, "nearby-b");
        let (addr, shutdown) = start_listener(
            Arc::clone(&b),
            Arc::new(TestSource::new("nearby-b", vec![])),
        )
        .await;
        b.pair_create_invite().unwrap();
        let initiated = a
            .pair_nearby(&addr.to_string(), &TestSource::new("nearby-a", vec![]))
            .await
            .unwrap();
        let received = wait_for(&b, PairingPhase::AwaitingConfirmation).await;
        assert_eq!(initiated.sas, received.sas);
        assert_eq!(initiated.pairing_id, received.pairing_id);
        assert_eq!(received.role, Some(PairingRole::Responder));
        assert_eq!(received.peer.as_ref().unwrap().device_id, "nearby-a");
        assert!(a.peers().list().is_empty() && b.peers().list().is_empty());
        a.pair_confirm(true).unwrap();
        tokio::task::yield_now().await;
        assert!(a.peers().list().is_empty() && b.peers().list().is_empty());
        b.pair_confirm(true).unwrap();
        wait_for(&a, PairingPhase::Confirmed).await;
        wait_for(&b, PairingPhase::Confirmed).await;
        let left = a.peers().list().pop().unwrap();
        let right = b.peers().list().pop().unwrap();
        assert_eq!(left.psk, right.psk);
        assert_eq!(left.device_id.as_deref(), Some("nearby-b"));
        assert_eq!(right.device_id.as_deref(), Some("nearby-a"));
        let _ = shutdown.send(true);
    }

    #[tokio::test]
    async fn nearby_rejection_persists_nothing_and_releases_the_ceremony() {
        let dir = tempfile::tempdir().unwrap();
        let a = node(&dir, "reject-a");
        let b = node(&dir, "reject-b");
        let (addr, shutdown) = start_listener(
            Arc::clone(&b),
            Arc::new(TestSource::new("reject-b", vec![])),
        )
        .await;
        b.pair_create_invite().unwrap();
        a.pair_nearby(&addr.to_string(), &TestSource::new("reject-a", vec![]))
            .await
            .unwrap();
        wait_for(&b, PairingPhase::AwaitingConfirmation).await;
        b.pair_confirm(false).unwrap();
        wait_for(&a, PairingPhase::Rejected).await;
        wait_for(&b, PairingPhase::Rejected).await;
        assert!(a.peers().list().is_empty() && b.peers().list().is_empty());
        assert!(
            b.pairing.nearby_candidate().is_none(),
            "unsolicited requests are rate limited"
        );
        b.pair_create_invite().unwrap();
        let _ = shutdown.send(true);
    }

    /// A listener stopped mid-ceremony, as when sync is turned off, leaves
    /// nothing stored and the responder free for the next pairing.
    #[tokio::test]
    async fn a_listener_stop_cancels_an_inbound_ceremony() {
        let dir = tempfile::tempdir().unwrap();
        let a = node(&dir, "stopped-a");
        let b = node(&dir, "stopped-b");
        let (addr, shutdown) = start_listener(
            Arc::clone(&b),
            Arc::new(TestSource::new("stopped-b", vec![])),
        )
        .await;
        b.pair_create_invite().unwrap();
        a.pair_nearby(&addr.to_string(), &TestSource::new("stopped-a", vec![]))
            .await
            .unwrap();
        wait_for(&b, PairingPhase::AwaitingConfirmation).await;
        shutdown.send(true).unwrap();
        wait_for(&b, PairingPhase::Cancelled).await;
        assert!(b.peers().list().is_empty());
        b.pair_create_invite().unwrap();
    }

    /// Sleeps rather than yielding: under `start_paused` the clock only moves
    /// when the runtime has nothing to run, so a `yield_now` spin would keep it
    /// busy and the deadline under test would never arrive.
    async fn wait_for(node: &Node, phase: PairingPhase) -> PairingStatus {
        tokio::time::timeout(PAIRING_CONFIRM_TIMEOUT * 4, async {
            loop {
                let status = node.pair_progress();
                if status.phase == phase {
                    return status;
                }
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .unwrap_or_else(|_| panic!("pairing did not reach {phase:?}"))
    }

    /// The pairing protocol driven by hand, so the far side can be left
    /// waiting at exactly the message this test is about.
    ///
    /// Returns after the hello exchange, which is what puts the responder into
    /// `AwaitingConfirmation`. Nothing here reads the far side's messages: they
    /// are a handful of bytes and sit in the socket buffer, and a read would
    /// make this a peer that is still answering.
    async fn handshake_by_hand(addr: SocketAddr, code: &str) -> Session {
        let code = PairingCode::parse(code).unwrap();
        let (mut session, _) = Session::connect_pairing(&Endpoint::Tcp(addr), &code)
            .await
            .unwrap();
        session
            .send(&PairingMessage::Hello {
                protocol_version: PAIRING_PROTOCOL_VERSION,
                device_id: "silent-device".into(),
                device_name: "silent".into(),
                profile: DeviceProfile::current(),
                listen_addr: None,
                sas_commitment: None,
            })
            .await
            .unwrap();
        session.recv::<PairingMessage>().await.unwrap();
        session
    }

    /// Only a device that answered can have refused the code.
    #[tokio::test]
    async fn a_dial_nobody_answers_is_not_blamed_on_the_code() {
        let dir = tempfile::tempdir().unwrap();
        let joiner = node(&dir, "joiner");
        let source = Arc::new(TestSource::new("joiner-id", Vec::new()));
        let code = joiner.pair_create_invite().unwrap().code;
        joiner.pair_cancel();
        let closed = TcpListener::bind("127.0.0.1:0").await.unwrap();
        let addr = closed.local_addr().unwrap();
        drop(closed);
        assert_eq!(
            joiner.pair_join(&code, &addr.to_string(), &*source).await,
            Err(NodeError::Unreachable)
        );
        assert_eq!(joiner.pair_progress().error, Some(NodeError::Unreachable));

        let other = node(&dir, "other");
        let (addr, shutdown) = start_listener(Arc::clone(&other), Arc::clone(&source)).await;
        other.pair_create_invite().unwrap();
        assert_eq!(
            joiner.pair_join(&code, &addr.to_string(), &*source).await,
            Err(NodeError::Handshake)
        );
        let _ = shutdown.send(true);
    }

    #[tokio::test]
    async fn pairing_rejects_an_oversized_authenticated_profile() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), source).await;
        let invite = responder.pair_create_invite().unwrap();
        let code = PairingCode::parse(&invite.code).unwrap();
        let (mut session, _) = Session::connect_pairing(&Endpoint::Tcp(addr), &code)
            .await
            .unwrap();
        session
            .send(&PairingMessage::Hello {
                protocol_version: PAIRING_PROTOCOL_VERSION,
                device_id: "oversized-device".into(),
                device_name: "oversized".into(),
                profile: DeviceProfile {
                    model: Some("x".repeat(129)),
                    ..DeviceProfile::default()
                },
                listen_addr: None,
                sas_commitment: None,
            })
            .await
            .unwrap();
        let _ = session.recv::<PairingMessage>().await;

        let failed = wait_for(&responder, PairingPhase::Failed).await;
        assert_eq!(failed.error, Some(NodeError::Handshake));
        assert!(responder.peers().is_empty());
        let _ = session.close().await;
        let _ = shutdown.send(true);
    }

    #[tokio::test]
    async fn pairing_fails_when_a_reveal_does_not_match_its_commitment() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), source).await;
        let invite = responder.pair_create_invite().unwrap();
        let code = PairingCode::parse(&invite.code).unwrap();
        let (mut session, _) = Session::connect_pairing(&Endpoint::Tcp(addr), &code)
            .await
            .unwrap();
        session
            .send(&PairingMessage::Hello {
                protocol_version: PAIRING_PROTOCOL_VERSION,
                device_id: "grinding-device".into(),
                device_name: "grinding".into(),
                profile: DeviceProfile::current(),
                listen_addr: None,
                sas_commitment: Some(Sha256::digest([1u8; 32]).into()),
            })
            .await
            .unwrap();
        let _ = session.recv::<PairingMessage>().await;
        session
            .send(&PairingMessage::Reveal { nonce: [2u8; 32] })
            .await
            .unwrap();

        let failed = wait_for(&responder, PairingPhase::Failed).await;
        assert_eq!(failed.error, Some(NodeError::Handshake));
        assert!(responder.peers().is_empty());
        let _ = session.close().await;
        let _ = shutdown.send(true);
    }

    #[tokio::test]
    async fn pairing_a_paired_device_again_replaces_it_only_after_both_accept() {
        let initiator_dir = tempfile::tempdir().unwrap();
        let responder_dir = tempfile::tempdir().unwrap();
        let initiator = node(&initiator_dir, "initiator");
        let responder = node(&responder_dir, "responder");
        let initiator_source = Arc::new(TestSource::new("initiator-device-id", Vec::new()));
        let responder_source = Arc::new(TestSource::new("responder-device-id", Vec::new()));
        let (addr, shutdown) =
            start_listener(Arc::clone(&responder), Arc::clone(&responder_source)).await;

        let first = responder.pair_create_invite().unwrap();
        initiator
            .pair_join(&first.code, &addr.to_string(), initiator_source.as_ref())
            .await
            .unwrap();
        wait_for(&initiator, PairingPhase::AwaitingConfirmation).await;
        wait_for(&responder, PairingPhase::AwaitingConfirmation).await;
        initiator.pair_confirm(true).unwrap();
        responder.pair_confirm(true).unwrap();
        wait_for(&initiator, PairingPhase::Confirmed).await;
        wait_for(&responder, PairingPhase::Confirmed).await;

        let initiator_pairing = initiator.peers().list().pop().expect("initiator peer");
        let responder_pairing = responder.peers().list().pop().expect("responder peer");
        assert_eq!(
            initiator_pairing.device_id.as_deref(),
            Some("responder-device-id")
        );
        assert_eq!(
            responder_pairing.device_id.as_deref(),
            Some("initiator-device-id")
        );

        // A rejected re-pair leaves the established pairing in place.
        let second = responder.pair_create_invite().unwrap();
        let shown = initiator
            .pair_join(&second.code, &addr.to_string(), initiator_source.as_ref())
            .await
            .unwrap();
        assert!(shown
            .peer
            .as_ref()
            .is_some_and(|peer| peer.replaces_pairing));
        let inbound = wait_for(&responder, PairingPhase::AwaitingConfirmation).await;
        assert!(inbound
            .peer
            .as_ref()
            .is_some_and(|peer| peer.replaces_pairing));
        responder.pair_confirm(false).unwrap();
        wait_for(&initiator, PairingPhase::Rejected).await;
        wait_for(&responder, PairingPhase::Rejected).await;
        assert_eq!(initiator.peers().len(), 1);
        assert_eq!(responder.peers().len(), 1);
        assert!(initiator
            .peers()
            .get(&initiator_pairing.pairing_id)
            .is_some());
        assert!(responder
            .peers()
            .get(&responder_pairing.pairing_id)
            .is_some());

        // Accepted on both, the new pairing takes the device's one slot.
        let third = responder.pair_create_invite().unwrap();
        initiator
            .pair_join(&third.code, &addr.to_string(), initiator_source.as_ref())
            .await
            .unwrap();
        wait_for(&responder, PairingPhase::AwaitingConfirmation).await;
        initiator.pair_confirm(true).unwrap();
        responder.pair_confirm(true).unwrap();
        wait_for(&initiator, PairingPhase::Confirmed).await;
        wait_for(&responder, PairingPhase::Confirmed).await;
        for node in [&initiator, &responder] {
            let peers = node.peers().list();
            assert_eq!(peers.len(), 1);
            assert_eq!(peers[0].pairing_id, third.pairing_id);
        }

        let _ = shutdown.send(true);
    }

    /// The reported failure: the PC unpaired the phone, the phone never
    /// heard, and every new pairing between them failed at once.
    #[tokio::test]
    async fn a_device_the_other_side_forgot_pairs_again() {
        let dir = tempfile::tempdir().unwrap();
        let phone = node(&dir, "phone");
        let pc = node(&dir, "pc");
        let phone_source = Arc::new(TestSource::new("phone-id", Vec::new()));
        let pc_source = Arc::new(TestSource::new("pc-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&pc), Arc::clone(&pc_source)).await;
        let pair = |code: String| {
            let phone = Arc::clone(&phone);
            let pc = Arc::clone(&pc);
            let phone_source = Arc::clone(&phone_source);
            async move {
                let shown = phone
                    .pair_join(&code, &addr.to_string(), phone_source.as_ref())
                    .await
                    .unwrap();
                let inbound = wait_for(&pc, PairingPhase::AwaitingConfirmation).await;
                phone.pair_confirm(true).unwrap();
                pc.pair_confirm(true).unwrap();
                wait_for(&phone, PairingPhase::Confirmed).await;
                wait_for(&pc, PairingPhase::Confirmed).await;
                (shown, inbound)
            }
        };

        pair(pc.pair_create_invite().unwrap().code).await;
        let forgotten = pc.peers().list().pop().unwrap();
        assert!(pc.unpair(&forgotten.pairing_id).unwrap());

        let again = pc.pair_create_invite().unwrap();
        let (shown, inbound) = pair(again.code).await;
        assert!(shown.peer.is_some_and(|peer| peer.replaces_pairing));
        assert!(inbound.peer.is_some_and(|peer| !peer.replaces_pairing));
        for node in [&phone, &pc] {
            let peers = node.peers().list();
            assert_eq!(peers.len(), 1);
            assert_eq!(peers[0].pairing_id, again.pairing_id);
        }
        let _ = shutdown.send(true);
    }

    /// An unpaired device is told over the key it still holds, drops this
    /// one, and the two can pair again from scratch.
    #[tokio::test]
    async fn an_unpaired_device_is_told_and_can_pair_again() {
        let dir = tempfile::tempdir().unwrap();
        let phone = node(&dir, "told-phone");
        let pc = node(&dir, "told-pc");
        let phone_source = Arc::new(TestSource::new("phone-id", Vec::new()));
        let pc_source = Arc::new(TestSource::new("pc-id", Vec::new()));
        let (phone_addr, phone_shutdown) =
            start_listener(Arc::clone(&phone), Arc::clone(&phone_source)).await;

        // The PC dials the phone, so it remembers where the phone listens.
        let first = phone.pair_create_invite().unwrap();
        pc.pair_join(&first.code, &phone_addr.to_string(), pc_source.as_ref())
            .await
            .unwrap();
        wait_for(&phone, PairingPhase::AwaitingConfirmation).await;
        pc.pair_confirm(true).unwrap();
        phone.pair_confirm(true).unwrap();
        wait_for(&pc, PairingPhase::Confirmed).await;
        wait_for(&phone, PairingPhase::Confirmed).await;
        // The first roster exchange after a pairing is its admission; a
        // removal can only follow it.
        let removed = pc.peers().list().pop().unwrap();
        pc.sync_one(&removed, pc_source.as_ref()).await.unwrap();

        assert!(pc.unpair(&removed.pairing_id).unwrap());
        pc.notify_removed(&removed).await;
        tokio::time::timeout(Duration::from_secs(3), async {
            while !phone.peers().list().is_empty() {
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .expect("the phone kept the pairing the PC removed");

        let again = phone.pair_create_invite().unwrap();
        let shown = pc
            .pair_join(&again.code, &phone_addr.to_string(), pc_source.as_ref())
            .await
            .unwrap();
        assert!(shown.peer.is_some_and(|peer| !peer.replaces_pairing));
        wait_for(&phone, PairingPhase::AwaitingConfirmation).await;
        pc.pair_confirm(true).unwrap();
        phone.pair_confirm(true).unwrap();
        wait_for(&pc, PairingPhase::Confirmed).await;
        wait_for(&phone, PairingPhase::Confirmed).await;
        assert_eq!(phone.peers().len(), 1);
        assert_eq!(pc.peers().len(), 1);
        let _ = phone_shutdown.send(true);
    }

    /// A device showing an invitation answers a nearby request with it, and
    /// the invitation's own pane follows the ceremony.
    #[tokio::test]
    async fn a_nearby_request_answers_the_invitation_on_screen() {
        let dir = tempfile::tempdir().unwrap();
        let phone = node(&dir, "nearby-phone");
        let pc = node(&dir, "nearby-pc");
        let pc_source = Arc::new(TestSource::new("pc-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&pc), Arc::clone(&pc_source)).await;

        let shown = pc.pair_create_invite().unwrap();
        phone
            .pair_nearby(&addr.to_string(), &TestSource::new("phone-id", vec![]))
            .await
            .unwrap();
        let inbound = wait_for(&pc, PairingPhase::AwaitingConfirmation).await;
        assert_eq!(
            inbound.pairing_id.as_deref(),
            Some(shown.pairing_id.as_str())
        );
        let _ = shutdown.send(true);
    }

    /// Both sides accept, and then this one stops writing before the commit
    /// exchange — the shape that left the responder committing for good.
    async fn accept_then_go_silent(responder: &Node, session: &mut Session) {
        wait_for(responder, PairingPhase::AwaitingConfirmation).await;
        responder.pair_confirm(true).unwrap();
        session
            .send(&PairingMessage::Decision {
                accept: true,
                admissions: Some(PairAdmissions::default()),
            })
            .await
            .unwrap();
        loop {
            match session.recv::<PairingMessage>().await {
                Ok(Some(PairingMessage::Stored { .. })) => break,
                Ok(Some(PairingMessage::Decision { accept: true, .. })) => {}
                other => panic!("the responder never reached the commit exchange: {other:?}"),
            }
        }
        tokio::time::pause();
    }

    #[tokio::test]
    async fn peer_cannot_certify_an_overflowing_local_admission() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "generation-responder");
        let source = Arc::new(TestSource::new("generation-responder", vec![]));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), Arc::clone(&source)).await;
        let invite = responder.pair_create_invite().unwrap();
        let mut peer = handshake_by_hand(addr, &invite.code).await;
        wait_for(&responder, PairingPhase::AwaitingConfirmation).await;
        responder.pair_confirm(true).unwrap();
        peer.send(&PairingMessage::Decision {
            accept: true,
            admissions: Some(PairAdmissions {
                local: 0,
                remote: u64::MAX,
            }),
        })
        .await
        .unwrap();
        wait_for(&responder, PairingPhase::Failed).await;
        assert!(responder.peers().list().is_empty());
        let snapshot = responder.prepare_group(source.as_ref()).unwrap();
        assert_eq!(snapshot.roster.members["generation-responder"].admission, 0);
        assert!(snapshot.roster.removed.is_empty());
        let _ = shutdown.send(true);
    }

    /// The whole of the defect. A peer that accepts and then stops writing had
    /// no deadline against it: the responder sat in `persist_bilaterally`
    /// forever, holding the commit lock (so `pair_cancel` refused), the
    /// ceremony slot (so no new invitation could be minted) and the inbound
    /// session permit. The device could not pair again without a restart.
    #[tokio::test]
    async fn a_peer_that_stops_answering_after_accepting_releases_the_ceremony() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), Arc::clone(&source)).await;

        let invite = responder.pair_create_invite().unwrap();
        let mut peer = handshake_by_hand(addr, &invite.code).await;
        accept_then_go_silent(&responder, &mut peer).await;

        // Bounded, and reported as a peer timeout rather than as this device's
        // storage failing.
        let done = wait_for(&responder, PairingPhase::TimedOut).await;
        assert_eq!(done.error, Some(NodeError::Timeout));

        // Nothing half-written: no peer row, and so no pre-shared key left in
        // the listener's candidates for a pairing the other side never kept.
        assert!(responder.peers().list().is_empty());
        assert!(responder.peers().psks().is_empty());

        // And the device can pair again, without a restart.
        assert_eq!(responder.pair_cancel().phase, PairingPhase::TimedOut);
        let fresh = responder.pair_create_invite().expect("PairingBusy leaked");
        assert_ne!(fresh.pairing_id, invite.pairing_id);

        drop(peer);
        let _ = shutdown.send(true);
    }

    /// The inbound session permit is the second thing the stall held. Four
    /// concurrent sessions is the whole budget, so one stuck ceremony that
    /// never returns is a quarter of the device's ability to serve peers, for
    /// good.
    #[tokio::test]
    async fn a_stalled_ceremony_gives_its_inbound_session_permit_back() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), Arc::clone(&source)).await;

        let invite = responder.pair_create_invite().unwrap();
        let mut peer = handshake_by_hand(addr, &invite.code).await;
        accept_then_go_silent(&responder, &mut peer).await;
        wait_for(&responder, PairingPhase::TimedOut).await;

        let permits = Arc::clone(&responder.sessions);
        tokio::time::timeout(PAIRING_CONFIRM_TIMEOUT, async {
            while permits.available_permits() < crate::node::MAX_CONCURRENT_PEER_SESSIONS {
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .expect("a stalled ceremony kept its inbound session permit");

        drop(peer);
        let _ = shutdown.send(true);
    }

    /// The tentative record is on disk. Until it is, blocking the file would
    /// only fail the write the rollback is meant to undo.
    async fn wait_for_tentative_write(node: &Node) {
        tokio::time::timeout(PAIRING_CONFIRM_TIMEOUT, async {
            while node.peers().psks().is_empty() {
                tokio::time::sleep(Duration::from_millis(10)).await;
            }
        })
        .await
        .expect("the ceremony never wrote its peer");
    }

    #[tokio::test]
    async fn a_tentative_pairing_cannot_admit_a_second_connection_before_stored_acknowledgement() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), source).await;
        let invite = responder.pair_create_invite().unwrap();
        let code = PairingCode::parse(&invite.code).unwrap();
        let (mut session, token) = Session::connect_pairing(&Endpoint::Tcp(addr), &code)
            .await
            .unwrap();
        session
            .send(&PairingMessage::Hello {
                protocol_version: PAIRING_PROTOCOL_VERSION,
                device_id: "silent-device".into(),
                device_name: "silent".into(),
                profile: DeviceProfile::current(),
                listen_addr: None,
                sas_commitment: None,
            })
            .await
            .unwrap();
        session.recv::<PairingMessage>().await.unwrap();
        accept_then_go_silent(&responder, &mut session).await;
        wait_for_tentative_write(&responder).await;
        assert!(Session::connect(addr, &token.psk()).await.is_err());
        assert_eq!(
            responder
                .peers()
                .stored_group()
                .unwrap()
                .roster
                .members
                .len(),
            1
        );
        session
            .send(&PairingMessage::Stored { ok: false })
            .await
            .unwrap();
        wait_for(&responder, PairingPhase::Failed).await;
        assert!(responder.peers().is_empty());
        let _ = shutdown.send(true);
    }

    /// Renaming over a directory fails on every platform, and the parent still
    /// exists, so the write path cannot recreate its way out of it.
    fn block(path: &std::path::Path) {
        let _ = std::fs::remove_file(path);
        std::fs::create_dir(path).expect("block the path");
    }

    /// B4. The rollback could not be written, so the file still names the
    /// pre-shared key this ceremony repudiated. The key is out of the
    /// listener's candidates immediately — that is what fail-closed means here
    /// — but reporting the peer's timeout would leave the user with nothing to
    /// act on while a live credential sat on disk.
    #[tokio::test]
    async fn a_rollback_that_cannot_be_written_fails_the_pairing_rather_than_timing_out() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), Arc::clone(&source)).await;

        let invite = responder.pair_create_invite().unwrap();
        let mut peer = handshake_by_hand(addr, &invite.code).await;
        accept_then_go_silent(&responder, &mut peer).await;
        wait_for_tentative_write(&responder).await;
        block(&dir.path().join("responder-peers.json"));

        let done = wait_for(&responder, PairingPhase::Failed).await;
        assert_eq!(
            done.error,
            Some(NodeError::PeerStore),
            "a rollback that did not reach the disk must not read as a peer timeout"
        );
        assert!(
            responder.peers().psks().is_empty(),
            "the repudiated key is still an authentication candidate"
        );

        drop(peer);
        let _ = shutdown.send(true);
    }

    /// B5. Re-pairing a device that is already stored writes over its record
    /// before the other side has agreed. Losing that exchange used to delete the
    /// pairing outright — the working device, its key and all — which is the
    /// data-loss outcome the privacy contract rules out. The pre-ceremony record must come
    /// back, and the tentative key must not.
    #[tokio::test]
    async fn a_failed_re_pair_restores_the_device_that_was_already_paired() {
        let dir = tempfile::tempdir().unwrap();
        let responder = node(&dir, "responder");
        let source = Arc::new(TestSource::new("responder-id", Vec::new()));
        let (addr, shutdown) = start_listener(Arc::clone(&responder), Arc::clone(&source)).await;

        let invite = responder.pair_create_invite().unwrap();
        let established = Peer {
            pairing_id: invite.pairing_id.clone(),
            device_id: None,
            name: "the device the user already has".to_string(),
            psk: PairingToken::generate().psk(),
            last_addr: None,
            last_seen_ms: crate::now_ms(),
            profile: None,
            profile_observed_at_ms: 0,
        };
        let established_psk = established.psk;
        responder.peers().upsert(established).unwrap();

        let mut peer = handshake_by_hand(addr, &invite.code).await;
        accept_then_go_silent(&responder, &mut peer).await;
        wait_for(&responder, PairingPhase::TimedOut).await;

        let back = responder
            .peers()
            .get(&invite.pairing_id)
            .expect("the established pairing was deleted by a failed re-pair");
        assert_eq!(back.name, "the device the user already has");
        assert!(back.psk_matches(&established_psk));
        let candidates = responder.peers().psks();
        assert_eq!(candidates.len(), 1);
        assert_eq!(candidates[0].psk, established_psk);

        drop(peer);
        let _ = shutdown.send(true);
    }

    /// A peer may claim any `listen_addr` it likes over an authenticated
    /// channel, and the claim is written into the peer file as the address
    /// every later round dials. `0.0.0.0:0` is storable and not dialable.
    #[test]
    fn a_peer_advertised_address_that_cannot_be_dialled_is_not_stored() {
        for hostile in [
            "0.0.0.0:47654",
            "127.0.0.1:0",
            "255.255.255.255:47654",
            "224.0.0.1:47654",
            "169.254.1.1:47654",
            "[::]:47654",
            "[ff02::1]:47654",
        ] {
            let addr: SocketAddr = hostile.parse().unwrap();
            assert!(
                !crate::netif::is_dialable(&addr),
                "{hostile} would have replaced an address that worked"
            );
        }
        assert!(crate::netif::is_dialable(
            &"192.168.1.9:47654".parse().unwrap()
        ));
        // Loopback stays dialable: two daemons on one host is a supported
        // topology and `127.0.0.1` is the address they exchange.
        assert!(crate::netif::is_dialable(
            &"127.0.0.1:47654".parse().unwrap()
        ));
    }
}
