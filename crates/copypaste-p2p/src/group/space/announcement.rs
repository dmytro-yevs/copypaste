//! Signed announcements that a member holds a space key epoch.
//!
//! Any session of the cloud account can write a row naming a later epoch, and
//! a device stops uploading while the space holds a key newer than its own. A
//! member signs, with its device-group key, which epoch it holds; a device
//! that has seen every other member of its group sign waits only for epochs a
//! current member signed. Older versions never sign, so a group that still has
//! one keeps waiting for any later epoch, and nothing deadlocks.
use std::collections::{BTreeMap, BTreeSet};

use ed25519_dalek::{Signature, Signer, VerifyingKey};
use serde::{Deserialize, Serialize};

use crate::group::{invalid, validate_id, GroupState, DOMAIN};
use crate::peers::{PeerStoreError, MAX_PAIRINGS};

/// Longest encoded statement: every possible recipient at the longest id.
pub const MAX_ANNOUNCEMENT_BYTES: usize = 4096;
const ANNOUNCEMENT_LABEL: &str = "copypaste/space/announcement/v1";

/// What a member signs: in the space of `account`, it holds `epoch`, which
/// `creator` generated and sealed to `recipients`, as of `issued_at` (Unix ms).
#[derive(Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
struct Statement {
    account: String,
    epoch: u64,
    creator: String,
    signer: String,
    recipients: BTreeSet<String>,
    issued_at: i64,
    signature: String,
}

impl Statement {
    fn signed_bytes(&self) -> Result<Vec<u8>, PeerStoreError> {
        let mut bytes = DOMAIN.to_vec();
        bytes.extend(
            serde_json::to_vec(&(
                ANNOUNCEMENT_LABEL,
                &self.account,
                self.epoch,
                &self.creator,
                &self.signer,
                &self.recipients,
                self.issued_at,
            ))
            .map_err(|_| invalid())?,
        );
        Ok(bytes)
    }
}

/// One member's signed statement of the epoch it holds, as a provider stores
/// it. `statement` is opaque outside this module.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
#[serde(deny_unknown_fields)]
pub struct SpaceAnnouncement {
    pub epoch: u64,
    pub signer: String,
    pub statement: String,
}

/// What this device makes of the announcements of its epoch and later ones.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct SpaceVerdict {
    /// This device shares its space and has seen every other active member
    /// sign, so an epoch no member signed does not stop its uploads.
    pub required: bool,
    /// The highest epoch another active member signed.
    pub verified: Option<u64>,
}

impl GroupState {
    /// This device's signed announcement of the key it holds, or `None`
    /// without a key or while it is not an active member.
    pub(crate) fn announce_space(&self, account: &str, now_ms: i64) -> Option<SpaceAnnouncement> {
        validate_id(account).ok()?;
        let space = self.space.as_ref().filter(|_| self.active())?;
        let mut statement = Statement {
            account: account.into(),
            epoch: space.epoch,
            creator: space.creator.clone(),
            signer: self.roster.issuer.clone(),
            recipients: space.recipients.clone(),
            issued_at: now_ms,
            signature: String::new(),
        };
        statement.signature = hex::encode(
            self.identity
                .signer()
                .sign(&statement.signed_bytes().ok()?)
                .to_bytes(),
        );
        let encoded = serde_json::to_string(&statement).ok()?;
        if encoded.len() > MAX_ANNOUNCEMENT_BYTES {
            return None;
        }
        Some(SpaceAnnouncement {
            epoch: statement.epoch,
            signer: statement.signer,
            statement: encoded,
        })
    }

    /// Checks announcements against the roster and remembers which members
    /// sign them. Returns whether that record changed.
    pub(crate) fn verify_space_announcements(
        &mut self,
        account: &str,
        announcements: &[SpaceAnnouncement],
        now_ms: i64,
    ) -> Result<(SpaceVerdict, bool), PeerStoreError> {
        validate_id(account)?;
        if !self.active() || self.space.is_none() {
            return Ok((SpaceVerdict::default(), false));
        }
        let mut verified = None;
        let mut signers = Vec::new();
        for announcement in announcements {
            if let Some((epoch, signer, admission)) =
                self.verified_announcement(account, announcement, now_ms)
            {
                verified = verified.max(Some(epoch));
                signers.push((signer, admission));
            }
        }
        let current: BTreeMap<String, u64> = self
            .roster
            .members
            .values()
            .filter(|member| self.is_active(&member.device_id))
            .map(|member| (member.device_id.clone(), member.admission))
            .collect();
        let mut changed = false;
        // State from before provenance records nothing: it has no signers.
        if let Some(provenance) = &mut self.provenance {
            let before = provenance.signers.clone();
            provenance
                .signers
                .retain(|id, admission| current.get(id) == Some(admission));
            provenance.signers.extend(signers);
            changed = provenance.signers != before;
        }
        Ok((
            SpaceVerdict {
                required: self.signatures_required(),
                verified,
            },
            changed,
        ))
    }

    /// The epoch, signer and signer admission of a valid announcement by
    /// another active member for this account.
    fn verified_announcement(
        &self,
        account: &str,
        announcement: &SpaceAnnouncement,
        now_ms: i64,
    ) -> Option<(u64, String, u64)> {
        if announcement.statement.len() > MAX_ANNOUNCEMENT_BYTES {
            return None;
        }
        let statement: Statement = serde_json::from_str(&announcement.statement).ok()?;
        let signer = self
            .active_member(&statement.signer)
            .filter(|member| member.device_id != self.roster.issuer)?;
        if statement.account != account
            || statement.epoch != announcement.epoch
            || statement.signer != announcement.signer
            || statement.epoch == u64::MAX
            || statement.issued_at > now_ms.saturating_add(crate::sync::MAX_FUTURE_SKEW_MS)
            || statement.recipients.len() > MAX_PAIRINGS + 1
            || validate_id(&statement.creator).is_err()
        {
            return None;
        }
        let signature = Signature::from_slice(&hex::decode(&statement.signature).ok()?).ok()?;
        VerifyingKey::from_bytes(&signer.signing_key)
            .ok()?
            .verify_strict(&statement.signed_bytes().ok()?, &signature)
            .ok()?;
        Some((statement.epoch, statement.signer, signer.admission))
    }

    /// A device alone in its space cannot tell a forged epoch from one it
    /// was left out of, so only a shared space whose other members all sign
    /// requires signatures.
    fn signatures_required(&self) -> bool {
        let Some(provenance) = &self.provenance else {
            return false;
        };
        let me = &self.roster.issuer;
        let mut others = self
            .roster
            .members
            .values()
            .filter(|member| &member.device_id != me && self.is_active(&member.device_id))
            .peekable();
        others.peek().is_some()
            && others
                .all(|member| provenance.signers.get(&member.device_id) == Some(&member.admission))
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::{group::Channel, DeviceProfile};

    const ACCOUNT: &str = "user-1";
    const NOW: i64 = 1_800_000_000_000;

    fn device(id: &str) -> GroupState {
        GroupState::new(id, id, DeviceProfile::default(), None).unwrap()
    }
    /// Three members that know each other, each holding epoch 0.
    fn group() -> [GroupState; 3] {
        let mut all = [device("a"), device("b"), device("c")];
        for _ in 0..2 {
            for i in 0..3 {
                for j in 0..3 {
                    if i != j {
                        let snapshot = all[j].snapshot().unwrap();
                        all[i]
                            .merge(&snapshot, &[], false, Channel::Account)
                            .unwrap();
                    }
                }
            }
        }
        for member in &mut all {
            member.register_space_key(&[7; 32]).unwrap();
        }
        all
    }
    fn verdict(on: &mut GroupState, announcements: &[SpaceAnnouncement]) -> SpaceVerdict {
        on.verify_space_announcements(ACCOUNT, announcements, NOW)
            .unwrap()
            .0
    }

    #[test]
    fn signatures_count_once_every_other_member_is_seen_signing() {
        let [mut a, mut b, c] = group();
        let from_a = a.announce_space(ACCOUNT, NOW).unwrap();
        assert_eq!(
            verdict(&mut b, std::slice::from_ref(&from_a)),
            SpaceVerdict {
                required: false,
                verified: Some(0)
            }
        );
        let from_c = c.announce_space(ACCOUNT, NOW).unwrap();
        assert!(verdict(&mut b, &[from_c]).required);
        // The record outlives the rows: a deleted announcement changes nothing.
        assert!(verdict(&mut b, &[]).required);

        // A later epoch that a member signed is the one the device waits for.
        a.allow_space_recovery().unwrap();
        let later = a.announce_space(ACCOUNT, NOW).unwrap();
        assert_eq!(verdict(&mut b, &[later]).verified, Some(1));
    }

    #[test]
    fn forged_replayed_or_removed_signers_never_verify() {
        let [a, mut b, mut c] = group();
        let genuine = a.announce_space(ACCOUNT, NOW).unwrap();

        let mut raised = genuine.clone();
        raised.epoch = 999;
        let mut forged = genuine.clone();
        forged.statement = forged.statement.replace("\"epoch\":0", "\"epoch\":999");
        forged.epoch = 999;
        let unsigned = SpaceAnnouncement {
            epoch: 999,
            signer: "ghost".into(),
            statement: "{}".into(),
        };
        let future = a.announce_space(ACCOUNT, NOW + 2 * crate::sync::MAX_FUTURE_SKEW_MS);
        let elsewhere = a.announce_space("user-2", NOW).unwrap();
        for announcement in [raised, forged, unsigned, future.unwrap(), elsewhere] {
            assert_eq!(verdict(&mut b, &[announcement]).verified, None);
        }

        // Signed by c's own key while it was a member, then c is removed.
        c.allow_space_recovery().unwrap();
        let from_c = c.announce_space(ACCOUNT, NOW).unwrap();
        b.remove("c").unwrap();
        assert_eq!(verdict(&mut b, &[from_c]).verified, None);
        assert_eq!(verdict(&mut b, &[genuine]).verified, Some(0));
    }

    #[test]
    fn a_device_alone_in_its_space_keeps_waiting_for_any_epoch() {
        let mut alone = device("x");
        alone.register_space_key(&[7; 32]).unwrap();
        assert!(alone.announce_space(ACCOUNT, NOW).is_some());
        assert!(!verdict(&mut alone, &[]).required);
    }
}
