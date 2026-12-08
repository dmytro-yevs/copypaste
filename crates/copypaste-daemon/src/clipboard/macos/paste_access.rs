//! "Paste from Other Apps": `NSPasteboard.accessBehavior` (macOS 15.4+).
//!
//! A content read of the general pasteboard can raise a system alert unless
//! the user set CopyPaste to Allow. `changeCount` and type probes request no
//! contents, so the poll asks this gate only after a fresh change. Ask alerts
//! on every read and Deny refuses silently, so both skip the read and report
//! `NeedsPermission`; the app guides the user to Allow.

use std::collections::BTreeMap;

use copypaste_ipc::{CapabilityGuarantee, CapabilityState, CapabilityStatus, PlatformCapability};
use objc2::runtime::NSObjectProtocol;
use objc2::{msg_send, sel};
use objc2_app_kit::NSPasteboard;

/// The permission name clients map to their guidance.
pub(super) const PERMISSION: &str = "paste_from_other_apps";

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum PasteAccess {
    /// Before macOS 15.4: there is no per-app setting to honour.
    Unrestricted,
    /// No alert was ever shown; the first read may raise one.
    NotAsked,
    Ask,
    Allowed,
    Denied,
}

impl PasteAccess {
    /// `NSPasteboardAccessBehavior` raw values from the macOS 15.4 SDK. A
    /// value added later is read as `NotAsked`: capture continues and the
    /// system, not a guess here, decides whether to ask.
    pub(super) fn from_raw(raw: isize) -> Self {
        match raw {
            1 => Self::Ask,
            2 => Self::Allowed,
            3 => Self::Denied,
            _ => Self::NotAsked,
        }
    }

    pub(super) fn reads_allowed(self) -> bool {
        !matches!(self, Self::Ask | Self::Denied)
    }

    pub(super) fn capability(self, backend: &str) -> CapabilityStatus {
        let (state, guarantee, reason) = match self {
            Self::Unrestricted | Self::Allowed => (
                CapabilityState::Available,
                CapabilityGuarantee::Verified,
                None,
            ),
            Self::NotAsked => (
                CapabilityState::Available,
                CapabilityGuarantee::BestEffort,
                Some("macOS may ask once before CopyPaste reads a copy; choose Allow."),
            ),
            Self::Ask => (
                CapabilityState::NeedsPermission,
                CapabilityGuarantee::None,
                Some("Paste from Other Apps is set to Ask; copies are not read."),
            ),
            Self::Denied => (
                CapabilityState::NeedsPermission,
                CapabilityGuarantee::None,
                Some("Paste from Other Apps is set to Deny; copies are not read."),
            ),
        };
        CapabilityStatus {
            state,
            backend: Some(backend.to_owned()),
            reason: reason.map(str::to_owned),
            permissions: if state == CapabilityState::NeedsPermission {
                vec![PERMISSION.to_owned()]
            } else {
                Vec::new()
            },
            guarantee,
            mime_types: Vec::new(),
            max_bytes: None,
        }
    }
}

/// Reads the per-app behaviour. Only a property read: it never alerts.
pub(super) fn current(pb: &NSPasteboard) -> PasteAccess {
    if !pb.respondsToSelector(sel!(accessBehavior)) {
        return PasteAccess::Unrestricted;
    }
    let raw: isize = unsafe { msg_send![pb, accessBehavior] };
    let access = PasteAccess::from_raw(raw);
    note_transition(access);
    access
}

pub(super) fn capabilities(
    access: PasteAccess,
    backend: &str,
) -> BTreeMap<PlatformCapability, CapabilityStatus> {
    BTreeMap::from([(
        PlatformCapability::ClipboardCapture,
        access.capability(backend),
    )])
}

/// Logs a change of the setting once instead of once per skipped copy.
fn note_transition(access: PasteAccess) {
    use std::sync::Mutex;
    static LAST: Mutex<Option<PasteAccess>> = Mutex::new(None);
    let mut last = LAST.lock().unwrap_or_else(|held| held.into_inner());
    if *last == Some(access) {
        return;
    }
    *last = Some(access);
    if access.reads_allowed() {
        tracing::info!(?access, "pasteboard access allows capture");
    } else {
        tracing::warn!(
            ?access,
            "pasteboard access blocks capture until set to Allow"
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ask_and_deny_skip_reads_and_ask_for_permission() {
        for (raw, reads) in [(0, true), (1, false), (2, true), (3, false), (9, true)] {
            let access = PasteAccess::from_raw(raw);
            assert_eq!(access.reads_allowed(), reads, "raw {raw}");
            let status = access.capability("nspasteboard");
            let blocked = status.state == CapabilityState::NeedsPermission;
            assert_eq!(blocked, !reads, "raw {raw}");
            assert_eq!(status.permissions.contains(&PERMISSION.to_owned()), blocked);
        }
        assert!(PasteAccess::Unrestricted.reads_allowed());
    }
}
