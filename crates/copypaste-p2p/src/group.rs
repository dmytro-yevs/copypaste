//! Personal device membership, independent of the transport carrying it.
//!
//! SAS-confirmed peers and an authenticated cloud account with the sync key
//! are admission authorities. Every active device may admit and remove members,
//! but a member learned from another device's roster needs that admission
//! signed by a current member ([`Endorsement`]); removing the only device that
//! confirmed a member removes it too. Snapshots are individually signed;
//! private device keys never leave this device. Removal wins over a stale
//! admission of the same generation.

use std::collections::BTreeMap;

use ed25519_dalek::{Signature, Signer, SigningKey, VerifyingKey};
use hkdf::Hkdf;
use rand::RngCore;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use x25519_dalek::{PublicKey, StaticSecret};
use zeroize::{Zeroize, ZeroizeOnDrop, Zeroizing};

use crate::{
    peers::{PeerStoreError, MAX_PAIRINGS, MAX_REVOCATIONS},
    DeviceProfile, Peer,
};

mod space;
pub use space::{
    SpaceAnnouncement, SpaceEnvelope, SpaceInfo, SpaceKeyMaterial, SpaceRemovalNotice,
    SpaceVerdict, MAX_ANNOUNCEMENT_BYTES, MAX_ENVELOPE_BYTES,
};

pub const MAX_GROUP_BYTES: usize = 768 * 1024;
pub(crate) const GROUP_PAIRING_PREFIX: &str = "group-";
/// Membership generations certified by one bilateral SAS credential.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]
pub(crate) struct PairAdmissions {
    pub local: u64,
    pub remote: u64,
}
impl PairAdmissions {
    pub(crate) fn agree(self, remote: Self) -> Result<Self, PeerStoreError> {
        // This device participated in every admission of its own identity.
        // A peer can know one later removal while we were offline, but cannot
        // legitimately certify an arbitrary jump in our generation.
        let next_local = self.local.checked_add(1).ok_or_else(invalid)?;
        if remote.remote > next_local {
            return Err(invalid());
        }
        let agreed = Self {
            local: self.local.max(remote.remote),
            remote: self.remote.max(remote.local),
        };
        if agreed.local == u64::MAX || agreed.remote == u64::MAX {
            return Err(invalid());
        }
        Ok(agreed)
    }
}
#[derive(Debug, thiserror::Error)]
pub enum GroupImportError {
    #[error("the device group snapshot was refused")]
    Rejected,
    #[error("the device group could not be saved")]
    Persistence,
}
const DOMAIN: &[u8] = b"copypaste/group/v1/";

#[derive(Clone, Serialize, Deserialize, Zeroize, ZeroizeOnDrop)]
pub(crate) struct Identity {
    signing: [u8; 32],
    exchange: [u8; 32],
}

impl Identity {
    fn new() -> Self {
        let mut result = Self {
            signing: [0; 32],
            exchange: [0; 32],
        };
        rand::rngs::OsRng.fill_bytes(&mut result.signing);
        rand::rngs::OsRng.fill_bytes(&mut result.exchange);
        result
    }
    fn signer(&self) -> SigningKey {
        SigningKey::from_bytes(&self.signing)
    }
    fn dh(&self) -> StaticSecret {
        StaticSecret::from(self.exchange)
    }
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Member {
    pub device_id: String,
    pub name: String,
    pub signing_key: [u8; 32],
    pub exchange_key: [u8; 32],
    /// Advanced only by a new explicitly confirmed admission after removal.
    pub admission: u64,
    pub revision: u64,
    pub profile: DeviceProfile,
    pub listen_addr: Option<std::net::SocketAddr>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Roster {
    pub issuer: String,
    pub members: BTreeMap<String, Member>,
    /// Highest removed admission generation, retained across offline replay.
    pub removed: BTreeMap<String, u64>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct GroupSnapshot {
    pub roster: Roster,
    pub signature: String,
}

impl GroupSnapshot {
    pub fn validate(&self) -> Result<(), PeerStoreError> {
        let roster = &self.roster;
        if roster.members.is_empty()
            || roster.members.len() > MAX_PAIRINGS + 1
            || roster.removed.len() > MAX_REVOCATIONS
            || self.signature.len() != 128
        {
            return Err(invalid());
        }
        for (id, member) in &roster.members {
            validate_id(id)?;
            if id != &member.device_id
                || member.name.len() > crate::protocol::MAX_DEVICE_NAME_BYTES
                || member.exchange_key == [0; 32]
                || member.admission == u64::MAX
            {
                return Err(invalid());
            }
            crate::protocol::validate_device_profile(&member.profile).map_err(|_| invalid())?;
            if member
                .listen_addr
                .is_some_and(|addr| !crate::netif::is_dialable(&addr))
            {
                return Err(invalid());
            }
        }
        for (id, generation) in &roster.removed {
            validate_id(id)?;
            if *generation == u64::MAX {
                return Err(invalid());
            }
        }
        let issuer = roster.members.get(&roster.issuer).ok_or_else(invalid)?;
        let signature = hex::decode(&self.signature).map_err(|_| invalid())?;
        VerifyingKey::from_bytes(&issuer.signing_key)
            .map_err(|_| invalid())?
            .verify_strict(
                &signed_bytes(roster)?,
                &Signature::from_slice(&signature).map_err(|_| invalid())?,
            )
            .map_err(|_| invalid())
    }
    pub fn encode(&self) -> Result<String, PeerStoreError> {
        let json = serde_json::to_string(self).map_err(|_| invalid())?;
        if json.len() > MAX_GROUP_BYTES {
            return Err(invalid());
        }
        Ok(json)
    }
    pub fn decode(json: &str) -> Result<Self, PeerStoreError> {
        if json.len() > MAX_GROUP_BYTES {
            return Err(invalid());
        }
        let result: Self = serde_json::from_str(json).map_err(|_| invalid())?;
        result.validate()?;
        Ok(result)
    }
}

/// Most endorsements one roster exchange carries: one per member and endorser.
pub const MAX_ENDORSEMENTS: usize = (MAX_PAIRINGS + 1) * (MAX_PAIRINGS + 1);
/// Suffix of the cloud row that carries a roster with its endorsements. The
/// plain roster row stays as it was, so older versions keep reading it.
pub const ENDORSED_ROW_SUFFIX: &str = "__endorsed";
const ENDORSEMENT_LABEL: &str = "copypaste/group/endorsement/v1";

/// A device's signed statement that it confirmed one admission of a member:
/// by SAS, by an earlier direct pairing, or through the account.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct Endorsement {
    pub member: String,
    pub admission: u64,
    pub signing_key: [u8; 32],
    pub exchange_key: [u8; 32],
    pub by: String,
    pub signature: String,
}

impl Endorsement {
    fn signed_bytes(&self) -> Result<Vec<u8>, PeerStoreError> {
        let mut bytes = DOMAIN.to_vec();
        bytes.extend(
            serde_json::to_vec(&(
                ENDORSEMENT_LABEL,
                &self.member,
                self.admission,
                self.signing_key,
                self.exchange_key,
                &self.by,
            ))
            .map_err(|_| invalid())?,
        );
        Ok(bytes)
    }
    pub fn validate(&self) -> Result<(), PeerStoreError> {
        validate_id(&self.member)?;
        validate_id(&self.by)?;
        if self.member == self.by
            || self.admission == u64::MAX
            || self.exchange_key == [0; 32]
            || self.signature.len() != 128
        {
            return Err(invalid());
        }
        Ok(())
    }
    fn matches(&self, member: &Member) -> bool {
        self.member == member.device_id
            && self.admission == member.admission
            && self.signing_key == member.signing_key
            && self.exchange_key == member.exchange_key
    }
    fn verify(&self, endorser: &Member) -> bool {
        if self.validate().is_err() || endorser.device_id != self.by {
            return false;
        }
        let (Ok(signature), Ok(key), Ok(bytes)) = (
            hex::decode(&self.signature),
            VerifyingKey::from_bytes(&endorser.signing_key),
            self.signed_bytes(),
        ) else {
            return false;
        };
        Signature::from_slice(&signature)
            .is_ok_and(|signature| key.verify_strict(&bytes, &signature).is_ok())
    }
}

/// A roster with the endorsements its issuer holds, as one cloud row.
#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct EndorsedGroup {
    pub snapshot: GroupSnapshot,
    pub endorsements: Vec<Endorsement>,
}

/// Who confirmed each member, kept on this device only.
#[derive(Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
struct Provenance {
    /// Verified endorsements of current admissions, by member and endorser.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    endorsements: BTreeMap<String, BTreeMap<String, Endorsement>>,
    /// Members this device did not confirm itself, with the device that
    /// admitted them; `None` means they joined through the account.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    admitted_by: BTreeMap<String, Option<String>>,
    /// Members left out here because no current member vouches for them,
    /// while they still hold the space key: the next round rotates it.
    #[serde(default, skip_serializing_if = "std::collections::BTreeSet::is_empty")]
    excluded: std::collections::BTreeSet<String>,
    /// Members seen signing space key announcements, with the admission they
    /// signed under.
    #[serde(default, skip_serializing_if = "BTreeMap::is_empty")]
    signers: BTreeMap<String, u64>,
}

/// How a roster reached this device, which decides whether its issuer is
/// confirmed here.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(crate) enum Channel {
    /// A session keyed by a credential derived from membership.
    Member,
    /// A SAS or older direct pairing with the issuer.
    Paired,
    /// The account, authenticated by the sync key.
    Account,
}

/// A member another device admitted, for the device list.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct AdmittedMember {
    pub admission: u64,
    /// The device that admitted it; `None` when it joined through the account.
    pub by: Option<String>,
    /// That device's name as the roster knows it.
    pub by_name: Option<String>,
}

#[derive(Clone, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub(crate) struct GroupState {
    identity: Identity,
    roster: Roster,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    space: Option<space::SpaceKey>,
    /// `None` only in state written before provenance existed.
    #[serde(default, skip_serializing_if = "Option::is_none")]
    provenance: Option<Provenance>,
}

impl GroupState {
    pub(crate) fn identity_tag(&self, device_id: Option<&str>) -> Option<String> {
        let id = device_id.unwrap_or(&self.roster.issuer);
        self.is_active(id)
            .then(|| self.roster.members.get(id))
            .flatten()
            .map(|member| hex::encode(Sha256::digest(member.exchange_key)))
    }
    pub(crate) fn metadata_key(&self, id: &str) -> Result<Zeroizing<[u8; 32]>, PeerStoreError> {
        if !self.active() || !self.is_active(id) || id == self.roster.issuer {
            return Err(PeerStoreError::Revoked);
        }
        let me = self
            .roster
            .members
            .get(&self.roster.issuer)
            .ok_or_else(invalid)?;
        let peer = self.roster.members.get(id).ok_or_else(invalid)?;
        let shared = self
            .identity
            .dh()
            .diffie_hellman(&PublicKey::from(peer.exchange_key));
        if !shared.was_contributory() {
            return Err(invalid());
        }
        let mut members = [me, peer];
        members.sort_by(|a, b| a.device_id.cmp(&b.device_id));
        let context = serde_json::to_vec(&(
            "copypaste/group/membership-channel/v1",
            members.map(|member| (&member.device_id, member.exchange_key)),
        ))
        .map_err(|_| invalid())?;
        let mut key = Zeroizing::new([0; 32]);
        Hkdf::<Sha256>::new(Some(DOMAIN), shared.as_bytes())
            .expand(&context, key.as_mut())
            .map_err(|_| invalid())?;
        Ok(key)
    }
    pub(crate) fn desired_admission(&self, id: &str) -> Result<u64, PeerStoreError> {
        let current = self
            .roster
            .members
            .get(id)
            .map_or(0, |member| member.admission);
        match self.roster.removed.get(id) {
            Some(removed) if current <= *removed => removed.checked_add(1).ok_or_else(invalid),
            _ => Ok(current),
        }
    }
    pub(crate) fn local_admission(&self) -> Result<u64, PeerStoreError> {
        self.desired_admission(&self.roster.issuer)
    }
    pub(crate) fn check_local_admission(&self, admission: u64) -> Result<(), PeerStoreError> {
        let current = self
            .roster
            .members
            .get(&self.roster.issuer)
            .ok_or_else(invalid)?
            .admission;
        if admission < self.local_admission()?
            || admission == u64::MAX
            || admission > current.checked_add(1).ok_or_else(invalid)?
        {
            return Err(PeerStoreError::Revoked);
        }
        Ok(())
    }
    pub(crate) fn certify_local(&mut self, admission: u64) -> Result<(), PeerStoreError> {
        self.check_local_admission(admission)?;
        self.roster
            .members
            .get_mut(&self.roster.issuer)
            .ok_or_else(invalid)?
            .admission = admission;
        Ok(())
    }
    pub(crate) fn pair_admissions(&self, id: &str) -> Result<PairAdmissions, PeerStoreError> {
        Ok(PairAdmissions {
            local: self
                .roster
                .members
                .get(&self.roster.issuer)
                .ok_or_else(invalid)?
                .admission,
            remote: self.roster.members.get(id).ok_or_else(invalid)?.admission,
        })
    }
    pub(crate) fn local_matches(
        &self,
        id: &str,
        name: &str,
        profile: &DeviceProfile,
        addr: Option<std::net::SocketAddr>,
    ) -> bool {
        id == self.roster.issuer
            && self.roster.members.get(id).is_some_and(|member| {
                member.name == name && &member.profile == profile && member.listen_addr == addr
            })
    }
    pub(crate) fn member_changed(&self, previous: Option<&Self>, id: &str) -> bool {
        self.roster.members.get(id) != previous.and_then(|group| group.roster.members.get(id))
    }
    pub(crate) fn new(
        id: &str,
        name: &str,
        profile: DeviceProfile,
        addr: Option<std::net::SocketAddr>,
    ) -> Result<Self, PeerStoreError> {
        validate_id(id)?;
        let identity = Identity::new();
        let member = Member {
            device_id: id.into(),
            name: name.into(),
            signing_key: identity.signer().verifying_key().to_bytes(),
            exchange_key: PublicKey::from(&identity.dh()).to_bytes(),
            admission: 0,
            revision: 0,
            profile,
            listen_addr: addr,
        };
        let state = Self {
            identity,
            roster: Roster {
                issuer: id.into(),
                members: BTreeMap::from([(id.into(), member)]),
                removed: BTreeMap::new(),
            },
            space: None,
            provenance: Some(Provenance::default()),
        };
        state.snapshot()?.validate()?;
        Ok(state)
    }
    pub(crate) fn validate(&self) -> Result<(), PeerStoreError> {
        let me = self
            .roster
            .members
            .get(&self.roster.issuer)
            .ok_or_else(invalid)?;
        if me.signing_key != self.identity.signer().verifying_key().to_bytes()
            || me.exchange_key != PublicKey::from(&self.identity.dh()).to_bytes()
        {
            return Err(invalid());
        }
        self.validate_space()?;
        if let Some(provenance) = &self.provenance {
            let endorsements: usize = provenance.endorsements.values().map(BTreeMap::len).sum();
            if endorsements > MAX_ENDORSEMENTS
                || provenance.admitted_by.len() > MAX_PAIRINGS + 1
                || provenance.excluded.len() > MAX_PAIRINGS + 1
                || provenance.signers.len() > MAX_PAIRINGS + 1
            {
                return Err(invalid());
            }
        }
        self.snapshot()?.validate()
    }
    pub(crate) fn active(&self) -> bool {
        self.is_active(&self.roster.issuer)
    }
    pub(crate) fn is_active(&self, id: &str) -> bool {
        self.roster.members.get(id).is_some_and(|m| {
            self.roster
                .removed
                .get(id)
                .is_none_or(|removed| m.admission > *removed)
        })
    }
    pub(crate) fn snapshot(&self) -> Result<GroupSnapshot, PeerStoreError> {
        // Removed members' public records are unnecessary; keep only our own
        // so an excluded device can still authenticate its local state on open.
        let mut roster = self.roster.clone();
        roster
            .members
            .retain(|id, _| id == &roster.issuer || self.is_active(id));
        let signature = hex::encode(
            self.identity
                .signer()
                .sign(&signed_bytes(&roster)?)
                .to_bytes(),
        );
        Ok(GroupSnapshot { roster, signature })
    }
    pub(crate) fn update_local(
        &mut self,
        id: &str,
        name: &str,
        profile: DeviceProfile,
        addr: Option<std::net::SocketAddr>,
    ) -> Result<bool, PeerStoreError> {
        if id != self.roster.issuer {
            return Err(invalid());
        }
        let member = self.roster.members.get_mut(id).ok_or_else(invalid)?;
        if member.name == name && member.profile == profile && member.listen_addr == addr {
            return Ok(false);
        }
        member.name = name.into();
        member.profile = profile;
        member.listen_addr = addr;
        member.revision = member.revision.checked_add(1).ok_or_else(invalid)?;
        Ok(true)
    }
    /// Applies another member's roster. `endorsements` are the signatures it
    /// came with; `channel` says whether that roster's issuer is confirmed
    /// here.
    pub(crate) fn merge(
        &mut self,
        incoming: &GroupSnapshot,
        endorsements: &[Endorsement],
        explicit_admission: bool,
        channel: Channel,
    ) -> Result<bool, PeerStoreError> {
        incoming.validate()?;
        let remote = &incoming.roster;
        let issuer = remote.members.get(&remote.issuer).ok_or_else(invalid)?;
        if remote.issuer == self.roster.issuer {
            return Ok(false);
        }
        if let Some(known) = self.roster.members.get(&remote.issuer) {
            if known.signing_key != issuer.signing_key || known.exchange_key != issuer.exchange_key
            {
                return Err(invalid());
            }
        }
        // A member that left signs only its own tombstone. Accept that one
        // fact from a known identity; nothing else in its roster is trusted.
        if !explicit_admission
            && !self.removed_device(&remote.issuer)
            && self.roster.members.contains_key(&remote.issuer)
            && remote
                .removed
                .get(&remote.issuer)
                .is_some_and(|removed| issuer.admission <= *removed)
        {
            return self.record_departure(&remote.issuer, issuer.admission);
        }
        // A removed device cannot use retained cloud credentials to restore
        // itself or sign new group changes. Only fresh SAS admits it again.
        if !explicit_admission
            && (self.removed_device(&remote.issuer)
                || remote
                    .removed
                    .get(&remote.issuer)
                    .is_some_and(|removed| issuer.admission <= *removed)
                || self
                    .roster
                    .removed
                    .get(&remote.issuer)
                    .is_some_and(|removed| issuer.admission <= *removed))
        {
            return Err(PeerStoreError::Revoked);
        }
        // Another member cannot advance our identity without our SAS consent,
        // or claim to have removed an admission we have never participated in.
        let local_admission = self
            .roster
            .members
            .get(&self.roster.issuer)
            .ok_or_else(invalid)?
            .admission;
        if remote
            .members
            .get(&self.roster.issuer)
            .is_some_and(|member| member.admission > local_admission)
            || remote
                .removed
                .get(&self.roster.issuer)
                .is_some_and(|removed| *removed > local_admission)
        {
            return Err(invalid());
        }
        if explicit_admission && self.joins_other_space(remote) {
            return Err(PeerStoreError::OtherSpace);
        }
        let before = self.roster.clone();
        let before_provenance = self.provenance.clone();
        // Only devices this group has had can be removed: a roster cannot
        // fill the table with made-up ids, so what it adds is bounded by the
        // members this device has known.
        let mut unknown = 0usize;
        for (id, generation) in &remote.removed {
            if self.knows(id) {
                self.record_removal(id, *generation);
            } else {
                unknown += 1;
            }
        }
        if unknown > 0 {
            tracing::debug!(unknown, "ignored removals of devices this group never had");
        }
        let confirms_issuer = explicit_admission || channel != Channel::Member;
        let mut pending: Vec<&Member> = Vec::new();
        for (id, member) in &remote.members {
            if id == &self.roster.issuer {
                let local = self.roster.members.get_mut(id).ok_or_else(invalid)?;
                if local.signing_key != member.signing_key
                    || local.exchange_key != member.exchange_key
                {
                    return Err(invalid());
                }
                local.admission = local.admission.max(member.admission);
                continue;
            }
            if self
                .roster
                .removed
                .get(id)
                .is_some_and(|removed| member.admission <= *removed)
            {
                continue;
            }
            let confirmed = confirms_issuer && id == &remote.issuer;
            match self.roster.members.get(id) {
                Some(old)
                    if old.signing_key != member.signing_key
                        || old.exchange_key != member.exchange_key =>
                {
                    // A current member may certify a freshly admitted key
                    // after another device was reset, with its signature.
                    // Self-signed key swaps and equal-generation replacements
                    // remain forbidden.
                    if member.admission <= old.admission || id == &remote.issuer {
                        return Err(invalid());
                    }
                    pending.push(member);
                }
                Some(old)
                    if (old.admission, old.revision) >= (member.admission, member.revision) => {}
                Some(old) if old.admission == member.admission || confirmed => {
                    self.roster.members.insert(id.clone(), member.clone());
                }
                None if confirmed => {
                    self.roster.members.insert(id.clone(), member.clone());
                }
                // A new admission vouched for only by this roster's issuer.
                _ => pending.push(member),
            }
        }
        // An admission is accepted once a current member signed it; members
        // admitted in this roster may vouch for the next ones.
        loop {
            let waiting = pending.len();
            pending.retain(|member| {
                if !self.endorsed(member, endorsements) {
                    return true;
                }
                self.roster
                    .members
                    .insert(member.device_id.clone(), (**member).clone());
                false
            });
            if pending.is_empty() || pending.len() == waiting {
                break;
            }
        }
        if !pending.is_empty() {
            // Routine while older versions relay rosters without signatures.
            tracing::debug!(
                unendorsed = pending.len(),
                "ignored device admissions no member signed"
            );
        }
        if explicit_admission {
            // Both devices have just confirmed this admission, including a
            // deliberate return of a previously removed personal device.
            for id in [&self.roster.issuer.clone(), &remote.issuer] {
                let mut member = if id == &remote.issuer {
                    issuer.clone()
                } else {
                    self.roster.members.get(id).ok_or_else(invalid)?.clone()
                };
                if let Some(removed) = self.roster.removed.get(id) {
                    member.admission = member
                        .admission
                        .max(removed.checked_add(1).ok_or_else(invalid)?);
                }
                self.roster.members.insert(id.clone(), member);
            }
        }
        let removed = &self.roster.removed;
        let own = &self.roster.issuer;
        self.roster.members.retain(|id, member| {
            id == own || removed.get(id).is_none_or(|r| member.admission > *r)
        });
        if !self.active() {
            // Excluded devices retain only their own key identity and removal
            // evidence. Admission metadata is obtained again after fresh SAS.
            let own = self.roster.issuer.clone();
            self.roster.members.retain(|id, _| id == &own);
            self.space = None;
            self.provenance = Some(Provenance::default());
        } else {
            if confirms_issuer && self.is_active(&remote.issuer) {
                self.endorse(&remote.issuer)?;
            }
            self.keep_endorsements(endorsements);
            self.note_admissions(&before, &remote.issuer, explicit_admission, channel);
            self.cascade();
            self.tidy_provenance();
        }
        if self.roster.members.len() > MAX_PAIRINGS + 1 {
            return Err(PeerStoreError::TooManyPairings);
        }
        let changed = before != self.roster || before_provenance != self.provenance;
        if changed {
            self.validate()?;
        }
        Ok(changed)
    }
    /// Two devices that each already share a space with others must not
    /// silently merge both spaces; one leaves its space first.
    fn joins_other_space(&self, remote: &Roster) -> bool {
        let me = &self.roster.issuer;
        let local: std::collections::BTreeSet<&String> = self
            .roster
            .members
            .keys()
            .filter(|id| *id != me && self.is_active(id))
            .collect();
        let theirs: std::collections::BTreeSet<&String> = remote
            .members
            .iter()
            .filter(|(id, member)| {
                **id != remote.issuer
                    && remote
                        .removed
                        .get(*id)
                        .is_none_or(|removed| member.admission > *removed)
            })
            .map(|(id, _)| id)
            .collect();
        !local.is_empty()
            && !theirs.is_empty()
            && local.is_disjoint(&theirs)
            && !local.contains(&remote.issuer)
            && !theirs.contains(me)
    }
    fn record_departure(&mut self, id: &str, admission: u64) -> Result<bool, PeerStoreError> {
        let known = self
            .roster
            .members
            .get(id)
            .map_or(0, |member| member.admission);
        if admission < known {
            return Err(PeerStoreError::Revoked);
        }
        self.record_removal(id, admission);
        self.roster.members.remove(id);
        self.cascade();
        self.tidy_provenance();
        self.validate()?;
        Ok(true)
    }
    /// This device leaves: it records its own removal and keeps the space key
    /// only until a sync provider has published that removal.
    pub(crate) fn leave(&mut self) -> Result<bool, PeerStoreError> {
        let me = self.roster.issuer.clone();
        self.remove(&me)
    }
    pub(crate) fn remove(&mut self, id: &str) -> Result<bool, PeerStoreError> {
        validate_id(id)?;
        // A legacy pairing may be removed before its first upgraded session
        // has supplied a roster. Its stable id must still get a tombstone.
        let generation = self
            .roster
            .members
            .get(id)
            .map_or(0, |member| member.admission);
        if self
            .roster
            .removed
            .get(id)
            .is_some_and(|old| *old >= generation)
        {
            return Ok(false);
        }
        self.record_removal(id, generation);
        if id != self.roster.issuer {
            self.roster.members.remove(id);
        }
        self.cascade();
        self.tidy_provenance();
        Ok(true)
    }
    fn knows(&self, id: &str) -> bool {
        id == self.roster.issuer
            || self.roster.members.contains_key(id)
            || self.roster.removed.contains_key(id)
    }
    /// Records a removal and never fails for lack of room: at capacity the
    /// entry with the lowest generation for a device that is no longer a
    /// member makes way.
    fn record_removal(&mut self, id: &str, generation: u64) {
        if let Some(slot) = self.roster.removed.get_mut(id) {
            *slot = (*slot).max(generation);
            return;
        }
        if self.roster.removed.len() >= MAX_REVOCATIONS {
            let members = &self.roster.members;
            let own = &self.roster.issuer;
            let oldest = self
                .roster
                .removed
                .iter()
                .filter(|(old, _)| *old != own && !members.contains_key(*old))
                .min_by(|a, b| a.1.cmp(b.1).then_with(|| a.0.cmp(b.0)))
                .map(|(old, _)| old.clone());
            if let Some(oldest) = oldest {
                self.roster.removed.remove(&oldest);
            }
        }
        self.roster.removed.insert(id.into(), generation);
    }
    /// Whether a current member other than `member` signed its admission.
    fn endorsed(&self, member: &Member, offered: &[Endorsement]) -> bool {
        let stored = self
            .provenance
            .as_ref()
            .and_then(|provenance| provenance.endorsements.get(&member.device_id))
            .into_iter()
            .flat_map(BTreeMap::values);
        offered
            .iter()
            .filter(|endorsement| endorsement.member == member.device_id)
            .chain(stored)
            .any(|endorsement| {
                endorsement.matches(member)
                    && self.is_active(&endorsement.by)
                    && self
                        .roster
                        .members
                        .get(&endorsement.by)
                        .is_some_and(|endorser| endorsement.verify(endorser))
            })
    }
    /// Whether some current member still vouches for `member`'s admission.
    fn supported(&self, member: &Member) -> bool {
        self.provenance.as_ref().is_none_or(|provenance| {
            provenance
                .endorsements
                .get(&member.device_id)
                .is_some_and(|by| {
                    by.values().any(|endorsement| {
                        endorsement.matches(member) && self.is_active(&endorsement.by)
                    })
                })
        })
    }
    /// Signs this device's own confirmation of `id`'s current admission.
    fn endorse(&mut self, id: &str) -> Result<(), PeerStoreError> {
        let me = self.roster.issuer.clone();
        let member = self
            .roster
            .members
            .get(id)
            .filter(|_| id != me)
            .ok_or_else(invalid)?;
        let mut endorsement = Endorsement {
            member: member.device_id.clone(),
            admission: member.admission,
            signing_key: member.signing_key,
            exchange_key: member.exchange_key,
            by: me.clone(),
            signature: String::new(),
        };
        endorsement.signature = hex::encode(
            self.identity
                .signer()
                .sign(&endorsement.signed_bytes()?)
                .to_bytes(),
        );
        self.provenance
            .get_or_insert_with(Provenance::default)
            .endorsements
            .entry(endorsement.member.clone())
            .or_default()
            .insert(me, endorsement);
        Ok(())
    }
    /// Keeps the valid signatures another member relayed for current members.
    fn keep_endorsements(&mut self, offered: &[Endorsement]) {
        let accepted: Vec<Endorsement> = offered
            .iter()
            .filter(|endorsement| {
                self.roster
                    .members
                    .get(&endorsement.member)
                    .is_some_and(|member| endorsement.matches(member))
                    && self.is_active(&endorsement.by)
                    && self
                        .roster
                        .members
                        .get(&endorsement.by)
                        .is_some_and(|endorser| endorsement.verify(endorser))
            })
            .cloned()
            .collect();
        let provenance = self.provenance.get_or_insert_with(Provenance::default);
        for endorsement in accepted {
            provenance
                .endorsements
                .entry(endorsement.member.clone())
                .or_default()
                .insert(endorsement.by.clone(), endorsement);
        }
    }
    /// Remembers which device admitted members this device did not confirm
    /// itself, so every device can point them out to the user.
    fn note_admissions(&mut self, before: &Roster, issuer: &str, explicit: bool, channel: Channel) {
        let own = self.roster.issuer.clone();
        let mut noted: Vec<(String, Option<Option<String>>)> = Vec::new();
        for (id, member) in &self.roster.members {
            let fresh = before.members.get(id).is_none_or(|old| {
                old.admission != member.admission
                    || old.signing_key != member.signing_key
                    || old.exchange_key != member.exchange_key
            });
            if *id == own || !fresh {
                continue;
            }
            let admitted_by = if id == issuer && (explicit || channel == Channel::Paired) {
                None
            } else if id == issuer && channel == Channel::Account {
                Some(None)
            } else {
                let endorsers = self
                    .provenance
                    .as_ref()
                    .and_then(|provenance| provenance.endorsements.get(id));
                let by = endorsers.and_then(|by| {
                    if by.contains_key(issuer) {
                        Some(issuer.to_string())
                    } else {
                        by.keys().find(|endorser| **endorser != own).cloned()
                    }
                });
                Some(Some(by.unwrap_or_else(|| issuer.to_string())))
            };
            noted.push((id.clone(), admitted_by));
        }
        let provenance = self.provenance.get_or_insert_with(Provenance::default);
        for (id, admitted_by) in noted {
            match admitted_by {
                None => {
                    provenance.admitted_by.remove(&id);
                }
                Some(by) => {
                    provenance.admitted_by.insert(id, by);
                }
            }
        }
    }
    /// Leaves out members no current member vouches for any more, such as
    /// the devices only a just-removed member had admitted. No removal is
    /// recorded: a device that does hold another member's confirmation keeps
    /// them, and a signature arriving later brings them back here.
    fn cascade(&mut self) {
        if !self.active() || self.provenance.is_none() {
            return;
        }
        loop {
            let unsupported: Vec<String> = self
                .roster
                .members
                .values()
                .filter(|member| {
                    member.device_id != self.roster.issuer
                        && self.is_active(&member.device_id)
                        && !self.supported(member)
                })
                .map(|member| member.device_id.clone())
                .collect();
            if unsupported.is_empty() {
                return;
            }
            tracing::info!(
                removed = unsupported.len(),
                "removed devices that only a removed device had admitted"
            );
            let recipients = self.space_recipients();
            for id in unsupported {
                self.roster.members.remove(&id);
                if recipients.contains(&id) {
                    if let Some(provenance) = &mut self.provenance {
                        provenance.excluded.insert(id);
                    }
                }
            }
        }
    }
    /// Drops provenance of members that are gone or were admitted again.
    fn tidy_provenance(&mut self) {
        let Some(mut provenance) = self.provenance.take() else {
            return;
        };
        let own = self.roster.issuer.clone();
        provenance.endorsements.retain(|id, by| {
            let Some(member) = self.roster.members.get(id) else {
                return false;
            };
            by.retain(|endorser, endorsement| {
                endorsement.matches(member) && (*endorser == own || self.is_active(endorser))
            });
            !by.is_empty()
        });
        provenance
            .admitted_by
            .retain(|id, _| *id != own && self.is_active(id));
        provenance.signers.retain(|id, admission| {
            self.is_active(id)
                && self
                    .roster
                    .members
                    .get(id)
                    .is_some_and(|member| member.admission == *admission)
        });
        let recipients = self.space_recipients();
        provenance
            .excluded
            .retain(|id| recipients.contains(id) && !self.is_active(id));
        self.provenance = Some(provenance);
    }
    /// Whether a member left out by [`Self::cascade`] still holds the key.
    pub(crate) fn excluded_holds_space_key(&self) -> bool {
        let recipients = self.space_recipients();
        self.provenance
            .as_ref()
            .is_some_and(|provenance| provenance.excluded.iter().any(|id| recipients.contains(id)))
    }
    /// Confirms every current member once, for state written before
    /// provenance existed: what this device already accepted stays accepted.
    pub(crate) fn adopt_provenance(&mut self) -> Result<bool, PeerStoreError> {
        if self.provenance.is_some() {
            return Ok(false);
        }
        self.provenance = Some(Provenance::default());
        if self.active() {
            let ids: Vec<String> = self
                .roster
                .members
                .keys()
                .filter(|id| **id != self.roster.issuer && self.is_active(id))
                .cloned()
                .collect();
            for id in ids {
                self.endorse(&id)?;
            }
        }
        Ok(true)
    }
    /// The signatures this device holds for current members, sent with its
    /// roster.
    pub(crate) fn endorsements(&self) -> Vec<Endorsement> {
        if !self.active() {
            return Vec::new();
        }
        self.provenance
            .iter()
            .flat_map(|provenance| provenance.endorsements.values())
            .flat_map(BTreeMap::values)
            .filter(|endorsement| {
                self.is_active(&endorsement.member) && self.is_active(&endorsement.by)
            })
            .take(MAX_ENDORSEMENTS)
            .cloned()
            .collect()
    }
    /// Device ids of the members that removing `id` would also remove,
    /// because no other current member confirmed them.
    pub(crate) fn removal_cascade(&self, id: &str) -> Vec<String> {
        let Some(provenance) = &self.provenance else {
            return Vec::new();
        };
        let own = self.roster.issuer.as_str();
        let mut gone: std::collections::BTreeSet<&str> = std::collections::BTreeSet::from([id]);
        loop {
            let next: Vec<&str> = self
                .roster
                .members
                .values()
                .filter(|member| {
                    let device = member.device_id.as_str();
                    device != own && !gone.contains(device) && self.is_active(device)
                })
                .filter(|member| {
                    !provenance
                        .endorsements
                        .get(&member.device_id)
                        .is_some_and(|by| {
                            by.values().any(|endorsement| {
                                endorsement.matches(member)
                                    && !gone.contains(endorsement.by.as_str())
                                    && self.is_active(&endorsement.by)
                            })
                        })
                })
                .map(|member| member.device_id.as_str())
                .collect();
            if next.is_empty() {
                break;
            }
            gone.extend(next);
        }
        gone.remove(id);
        gone.iter()
            .filter(|device| self.roster.members.contains_key(**device))
            .map(|device| (*device).to_owned())
            .collect()
    }
    /// Signs this device's own confirmation of each active member in `ids`,
    /// so a removal of the device that admitted them leaves them in.
    /// Returns whether a signature was added.
    pub(crate) fn keep(&mut self, ids: &[String]) -> Result<bool, PeerStoreError> {
        let own = self.roster.issuer.clone();
        let mut changed = false;
        for id in ids {
            validate_id(id)?;
            let Some(member) = self.roster.members.get(id) else {
                continue;
            };
            let signed = self
                .provenance
                .as_ref()
                .and_then(|provenance| provenance.endorsements.get(id))
                .and_then(|by| by.get(&own))
                .is_some_and(|endorsement| endorsement.matches(member));
            if *id != own && self.is_active(id) && !signed {
                self.endorse(id)?;
                changed = true;
            }
        }
        Ok(changed)
    }
    /// Members that another device or the account admitted, by device id.
    pub(crate) fn admitted_members(&self) -> BTreeMap<String, AdmittedMember> {
        let Some(provenance) = &self.provenance else {
            return BTreeMap::new();
        };
        provenance
            .admitted_by
            .iter()
            .filter(|(id, _)| self.is_active(id))
            .filter_map(|(id, by)| {
                let member = self.roster.members.get(id)?;
                let by_name = by.as_ref().map(|by| {
                    self.roster
                        .members
                        .get(by)
                        .map_or_else(|| by.clone(), |admitter| admitter.name.clone())
                });
                Some((
                    id.clone(),
                    AdmittedMember {
                        admission: member.admission,
                        by: by.clone(),
                        by_name,
                    },
                ))
            })
            .collect()
    }
    pub(crate) fn peers(&self) -> Result<Vec<Peer>, PeerStoreError> {
        if !self.active() {
            return Ok(Vec::new());
        }
        let me = self
            .roster
            .members
            .get(&self.roster.issuer)
            .ok_or_else(invalid)?;
        let dh = self.identity.dh();
        let mut peers = Vec::new();
        for member in
            self.roster.members.values().filter(|member| {
                member.device_id != me.device_id && self.is_active(&member.device_id)
            })
        {
            let shared = dh.diffie_hellman(&PublicKey::from(member.exchange_key));
            if !shared.was_contributory() {
                return Err(invalid());
            }
            let mut endpoints = [me, member];
            endpoints.sort_by(|a, b| a.device_id.cmp(&b.device_id));
            let context = serde_json::to_vec(&(
                "copypaste/group/pair/v1",
                endpoints.map(|m| (&m.device_id, m.exchange_key, m.admission)),
            ))
            .map_err(|_| invalid())?;
            let mut psk = Zeroizing::new([0; 32]);
            Hkdf::<Sha256>::new(Some(DOMAIN), shared.as_bytes())
                .expand(&context, psk.as_mut())
                .map_err(|_| invalid())?;
            let pairing_id = format!(
                "{GROUP_PAIRING_PREFIX}{}",
                data_encoding::BASE32_NOPAD.encode(&Sha256::digest(&context))
            );
            // Preserve the existing mDNS identifier contract; a full hex
            // digest plus the namespace prefix would exceed its 64 bytes.
            if !crate::discovery::is_valid_pairing_id(&pairing_id) {
                return Err(invalid());
            }
            peers.push(Peer {
                pairing_id,
                device_id: Some(member.device_id.clone()),
                name: member.name.clone(),
                psk: *psk,
                last_addr: member.listen_addr,
                last_seen_ms: 0,
                // A relayed descriptor is not a completed direct profile
                // observation. The existing probe/session owner records it.
                profile: None,
                profile_observed_at_ms: 0,
            });
        }
        Ok(peers)
    }
    pub(crate) fn removed_device(&self, id: &str) -> bool {
        self.roster.removed.contains_key(id) && !self.is_active(id)
    }
}

fn signed_bytes(roster: &Roster) -> Result<Vec<u8>, PeerStoreError> {
    let mut bytes = DOMAIN.to_vec();
    bytes.extend(serde_json::to_vec(roster).map_err(|_| invalid())?);
    if bytes.len() > MAX_GROUP_BYTES {
        return Err(invalid());
    }
    Ok(bytes)
}
fn validate_id(id: &str) -> Result<(), PeerStoreError> {
    if id.is_empty()
        || id.len() > crate::protocol::MAX_ID_BYTES
        || !id
            .bytes()
            .all(|b| b.is_ascii_alphanumeric() || b == b'-' || b == b'_')
    {
        return Err(invalid());
    }
    Ok(())
}
fn invalid() -> PeerStoreError {
    PeerStoreError::Invalid("invalid device group")
}

#[cfg(test)]
mod tests {
    use super::*;

    fn group(id: &str) -> GroupState {
        GroupState::new(id, id, DeviceProfile::default(), None).unwrap()
    }

    #[test]
    fn self_excluded_issuer_cannot_mutate_an_offline_member() {
        let mut b = group("b");
        let mut c = group("c");
        c.merge(&b.snapshot().unwrap(), &[], false, Channel::Account)
            .unwrap();
        let before = c.snapshot().unwrap();
        b.remove("b").unwrap();
        b.roster.removed.insert("c".into(), 0);
        let excluded = b.snapshot().unwrap();
        excluded.validate().unwrap();
        // Only the departure of the issuer itself is applied.
        assert!(c.merge(&excluded, &[], false, Channel::Account).unwrap());
        assert!(c.active());
        assert!(c.removed_device("b"));
        assert_eq!(c.snapshot().unwrap().roster.removed.get("c"), None);
        assert_eq!(
            c.snapshot()
                .unwrap()
                .roster
                .members
                .keys()
                .collect::<Vec<_>>(),
            before
                .roster
                .members
                .keys()
                .filter(|id| *id != "b")
                .collect::<Vec<_>>()
        );
        assert!(c.merge(&excluded, &[], false, Channel::Account).is_err());
        // Excluded local state must still authenticate and reopen normally.
        b.validate().unwrap();
    }

    #[test]
    fn relayed_generation_claims_cannot_advance_or_poison_our_identity() {
        let mut a = group("a");
        let mut b = group("b");
        b.merge(&a.snapshot().unwrap(), &[], false, Channel::Account)
            .unwrap();
        let before = a.snapshot().unwrap();
        b.roster.members.get_mut("a").unwrap().admission = 100;
        assert!(a
            .merge(&b.snapshot().unwrap(), &[], false, Channel::Account)
            .is_err());
        assert_eq!(a.snapshot().unwrap(), before);
        b.roster.members.get_mut("a").unwrap().admission = 0;
        b.roster.removed.insert("a".into(), 100);
        assert!(a
            .merge(&b.snapshot().unwrap(), &[], false, Channel::Account)
            .is_err());
        assert_eq!(a.snapshot().unwrap(), before);
        assert!(a.certify_local(100).is_err());
        assert_eq!(a.snapshot().unwrap(), before);
    }

    /// `a` and `l` confirmed each other; only `l` confirmed `g`.
    fn admitted_through_l() -> (GroupState, GroupState, GroupState) {
        let mut a = group("a");
        let mut l = group("l");
        let g = group("g");
        a.merge(&l.snapshot().unwrap(), &[], true, Channel::Paired)
            .unwrap();
        l.merge(&a.snapshot().unwrap(), &[], true, Channel::Paired)
            .unwrap();
        l.merge(&g.snapshot().unwrap(), &[], true, Channel::Paired)
            .unwrap();
        (a, l, g)
    }

    #[test]
    fn a_relayed_admission_needs_a_signature_and_leaves_with_its_admitter() {
        let (mut a, l, _) = admitted_through_l();
        a.merge(&l.snapshot().unwrap(), &[], false, Channel::Member)
            .unwrap();
        assert!(!a.is_active("g"));
        a.merge(
            &l.snapshot().unwrap(),
            &l.endorsements(),
            false,
            Channel::Member,
        )
        .unwrap();
        assert!(a.is_active("g"));
        assert_eq!(a.admitted_members()["g"].by.as_deref(), Some("l"));
        assert_eq!(a.removal_cascade("l"), vec!["g".to_string()]);
        a.remove("l").unwrap();
        assert!(!a.is_active("g"));
        // Leaving it out here records no removal other members would copy.
        assert!(!a.roster.removed.contains_key("g"));
    }

    #[test]
    fn a_device_kept_at_removal_stays_with_this_devices_signature() {
        let (mut a, l, _) = admitted_through_l();
        a.merge(
            &l.snapshot().unwrap(),
            &l.endorsements(),
            false,
            Channel::Member,
        )
        .unwrap();

        assert!(a.keep(&["g".to_string()]).unwrap());
        assert!(!a.keep(&["g".to_string()]).unwrap(), "signed once");
        assert!(a.removal_cascade("l").is_empty());
        a.remove("l").unwrap();

        assert!(a.is_active("g"));
        assert!(a
            .endorsements()
            .iter()
            .any(|endorsement| endorsement.member == "g" && endorsement.by == "a"));
    }

    #[test]
    fn a_device_another_member_confirmed_outlives_its_admitter() {
        let (mut a, l, g) = admitted_through_l();
        let mut b = group("b");
        b.merge(&l.snapshot().unwrap(), &[], true, Channel::Paired)
            .unwrap();
        b.merge(
            &l.snapshot().unwrap(),
            &l.endorsements(),
            false,
            Channel::Member,
        )
        .unwrap();
        // b also confirmed g with its own SAS.
        b.merge(&g.snapshot().unwrap(), &[], true, Channel::Paired)
            .unwrap();
        a.merge(
            &l.snapshot().unwrap(),
            &l.endorsements(),
            false,
            Channel::Member,
        )
        .unwrap();
        a.merge(
            &b.snapshot().unwrap(),
            &b.endorsements(),
            false,
            Channel::Account,
        )
        .unwrap();
        a.remove("l").unwrap();
        assert!(a.is_active("g"));
        assert!(a.is_active("b"));
    }

    #[test]
    fn removals_of_unknown_devices_are_ignored_and_never_block_a_removal() {
        let mut a = group("a");
        let mut b = group("b");
        a.merge(&b.snapshot().unwrap(), &[], false, Channel::Account)
            .unwrap();
        b.merge(&a.snapshot().unwrap(), &[], false, Channel::Account)
            .unwrap();
        for i in 0..MAX_REVOCATIONS {
            b.roster.removed.insert(format!("junk-{i}"), 0);
        }
        a.merge(&b.snapshot().unwrap(), &[], false, Channel::Account)
            .unwrap();
        assert!(a.roster.removed.is_empty());
        // However the table filled, a removal still fits.
        for i in 0..MAX_REVOCATIONS {
            a.roster.removed.insert(format!("old-{i}"), 0);
        }
        assert!(a.remove("b").unwrap());
        assert!(a.removed_device("b"));
        assert_eq!(a.roster.removed.len(), MAX_REVOCATIONS);
    }
}
