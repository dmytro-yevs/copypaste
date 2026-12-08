//! Why Linux clipboard capture cannot run, as stable reason codes.
//!
//! The daemon sends a code, never prose, in `reason` of a blocked clipboard
//! capability; clients localize it and offer the fix. Supported paths are
//! listed in `packaging/linux/clipboard-capture.md`.

use copypaste_ipc::{CapabilityGuarantee, CapabilityState, CapabilityStatus};

/// The desktop named by `XDG_CURRENT_DESKTOP`.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(super) enum Desktop {
    #[default]
    Other,
    Gnome,
    Kde,
}

/// The environment the daemon runs in. It does not change while it runs.
#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub(super) struct SessionFacts {
    pub(super) wayland_session: bool,
    pub(super) x11_display: bool,
    pub(super) desktop: Desktop,
    pub(super) sandboxed: bool,
}

impl SessionFacts {
    #[cfg(target_os = "linux")]
    pub(super) fn current(wayland_session: bool) -> Self {
        Self {
            wayland_session,
            x11_display: std::env::var_os("DISPLAY").is_some_and(|value| !value.is_empty()),
            desktop: desktop_from(std::env::var("XDG_CURRENT_DESKTOP").ok().as_deref()),
            sandboxed: sandboxed(
                std::path::Path::new("/.flatpak-info").exists(),
                std::env::var_os("SNAP").is_some(),
                std::env::var("container").ok().as_deref(),
            ),
        }
    }
}

pub(super) fn desktop_from(value: Option<&str>) -> Desktop {
    let names = value.unwrap_or_default().split(':');
    let mut desktop = Desktop::Other;
    for name in names {
        if name.eq_ignore_ascii_case("GNOME") {
            return Desktop::Gnome;
        }
        if name.eq_ignore_ascii_case("KDE") {
            desktop = Desktop::Kde;
        }
    }
    desktop
}

pub(super) fn sandboxed(flatpak_info: bool, snap: bool, container: Option<&str>) -> bool {
    flatpak_info || snap || container == Some("flatpak")
}

/// What the Wayland data-control worker learned on its last connection.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum WaylandFailure {
    Unreachable,
    NoDataControl,
    NoSeat,
}

/// What the last probe of a compositor bridge learned.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum BridgeProbe {
    Absent,
    VersionMismatch,
    Ready,
}

impl BridgeProbe {
    /// The more useful of two probes: a bridge that answers beats one that
    /// does not, so an outdated companion is reported as outdated.
    pub(super) fn or(self, other: Self) -> Self {
        match (self, other) {
            (Self::Ready, _) | (_, Self::Ready) => Self::Ready,
            (Self::VersionMismatch, _) | (_, Self::VersionMismatch) => Self::VersionMismatch,
            _ => Self::Absent,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum X11Failure {
    Unreachable,
    XfixesMissing,
    Lost,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub(super) enum CaptureBlocker {
    NoDisplay,
    WaylandUnreachable,
    XwaylandOnly,
    DataControlMissing,
    CompanionRequired,
    CompanionOutdated,
    NoSeat,
    Sandboxed,
    X11Unreachable,
    XfixesMissing,
    Disconnected,
}

impl CaptureBlocker {
    pub(super) fn code(self) -> &'static str {
        match self {
            Self::NoDisplay => "linux-no-display",
            Self::WaylandUnreachable => "linux-wayland-unreachable",
            Self::XwaylandOnly => "linux-xwayland-only",
            Self::DataControlMissing => "linux-data-control-missing",
            Self::CompanionRequired => "linux-companion-required",
            Self::CompanionOutdated => "linux-companion-outdated",
            Self::NoSeat => "linux-no-seat",
            Self::Sandboxed => "linux-sandboxed",
            Self::X11Unreachable => "linux-x11-unreachable",
            Self::XfixesMissing => "linux-xfixes-missing",
            Self::Disconnected => "linux-disconnected",
        }
    }

    fn state(self) -> CapabilityState {
        match self {
            Self::CompanionRequired | Self::CompanionOutdated => CapabilityState::NeedsCompanion,
            Self::WaylandUnreachable | Self::X11Unreachable | Self::Disconnected => {
                CapabilityState::Error
            }
            _ => CapabilityState::Unsupported,
        }
    }

    /// Marks a clipboard capability as blocked by this cause.
    pub(super) fn apply(self, status: &mut CapabilityStatus) {
        status.state = self.state();
        status.guarantee = CapabilityGuarantee::None;
        status.reason = Some(self.code().to_owned());
    }
}

/// Why the data-control adapter is not capturing. `failure` is `None` while
/// the worker has not connected yet or after it lost a working connection.
pub(super) fn wayland_blocker(
    facts: SessionFacts,
    failure: Option<WaylandFailure>,
    bridge: Option<BridgeProbe>,
) -> CaptureBlocker {
    match failure {
        None => CaptureBlocker::Disconnected,
        Some(WaylandFailure::NoSeat) => CaptureBlocker::NoSeat,
        Some(WaylandFailure::Unreachable) if facts.sandboxed => CaptureBlocker::Sandboxed,
        Some(WaylandFailure::Unreachable) if facts.wayland_session && facts.x11_display => {
            CaptureBlocker::XwaylandOnly
        }
        Some(WaylandFailure::Unreachable) if facts.wayland_session => {
            CaptureBlocker::WaylandUnreachable
        }
        Some(WaylandFailure::Unreachable) => CaptureBlocker::NoDisplay,
        Some(WaylandFailure::NoDataControl) => match bridge {
            Some(BridgeProbe::VersionMismatch) => CaptureBlocker::CompanionOutdated,
            // A running bridge replaces this adapter on the next probe.
            Some(BridgeProbe::Ready) => CaptureBlocker::Disconnected,
            _ if facts.sandboxed => CaptureBlocker::Sandboxed,
            _ if facts.desktop == Desktop::Gnome => CaptureBlocker::CompanionRequired,
            _ => CaptureBlocker::DataControlMissing,
        },
    }
}

/// Why an authenticated compositor bridge adapter is not capturing.
pub(super) fn bridge_blocker(bridge: BridgeProbe) -> CaptureBlocker {
    match bridge {
        BridgeProbe::VersionMismatch => CaptureBlocker::CompanionOutdated,
        BridgeProbe::Absent => CaptureBlocker::CompanionRequired,
        BridgeProbe::Ready => CaptureBlocker::Disconnected,
    }
}

/// Why the X11 adapter is not capturing. It does not reconnect, so a lost
/// display needs a restart just like one that never opened.
pub(super) fn x11_blocker(failure: Option<X11Failure>) -> CaptureBlocker {
    match failure {
        Some(X11Failure::Unreachable | X11Failure::Lost) => CaptureBlocker::X11Unreachable,
        Some(X11Failure::XfixesMissing) => CaptureBlocker::XfixesMissing,
        None => CaptureBlocker::Disconnected,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn facts(desktop: Desktop) -> SessionFacts {
        SessionFacts {
            wayland_session: true,
            x11_display: false,
            desktop,
            sandboxed: false,
        }
    }

    #[test]
    fn desktop_names_follow_xdg_lists() {
        assert_eq!(desktop_from(Some("ubuntu:GNOME")), Desktop::Gnome);
        assert_eq!(desktop_from(Some("KDE")), Desktop::Kde);
        assert_eq!(desktop_from(Some("sway")), Desktop::Other);
        assert_eq!(desktop_from(None), Desktop::Other);
        assert!(sandboxed(false, false, Some("flatpak")));
        assert!(!sandboxed(false, false, Some("oci")));
    }

    #[test]
    fn gnome_without_data_control_asks_for_the_companion() {
        let gnome = facts(Desktop::Gnome);
        let missing = Some(WaylandFailure::NoDataControl);
        assert_eq!(
            wayland_blocker(gnome, missing, None),
            CaptureBlocker::CompanionRequired
        );
        assert_eq!(
            wayland_blocker(gnome, missing, Some(BridgeProbe::VersionMismatch)),
            CaptureBlocker::CompanionOutdated
        );
        assert_eq!(
            wayland_blocker(facts(Desktop::Other), missing, Some(BridgeProbe::Absent)),
            CaptureBlocker::DataControlMissing
        );
    }

    #[test]
    fn unreachable_wayland_names_the_missing_display() {
        let mut session = facts(Desktop::Other);
        let unreachable = Some(WaylandFailure::Unreachable);
        assert_eq!(
            wayland_blocker(session, unreachable, None),
            CaptureBlocker::WaylandUnreachable
        );
        session.x11_display = true;
        assert_eq!(
            wayland_blocker(session, unreachable, None),
            CaptureBlocker::XwaylandOnly
        );
        session.sandboxed = true;
        assert_eq!(
            wayland_blocker(session, unreachable, None),
            CaptureBlocker::Sandboxed
        );
        assert_eq!(
            wayland_blocker(SessionFacts::default(), unreachable, None),
            CaptureBlocker::NoDisplay
        );
        assert_eq!(
            wayland_blocker(session, Some(WaylandFailure::NoSeat), None),
            CaptureBlocker::NoSeat
        );
        assert_eq!(
            x11_blocker(Some(X11Failure::Lost)),
            CaptureBlocker::X11Unreachable
        );
        assert_eq!(
            x11_blocker(Some(X11Failure::Unreachable)),
            CaptureBlocker::X11Unreachable
        );
    }

    #[test]
    fn blocked_capability_carries_a_code_and_no_guarantee() {
        let mut status = CapabilityStatus {
            state: CapabilityState::Available,
            backend: Some("linux-wayland-data-control".into()),
            reason: None,
            permissions: Vec::new(),
            guarantee: CapabilityGuarantee::Verified,
            mime_types: Vec::new(),
            max_bytes: None,
        };
        bridge_blocker(BridgeProbe::Absent).apply(&mut status);
        assert_eq!(status.state, CapabilityState::NeedsCompanion);
        assert_eq!(status.guarantee, CapabilityGuarantee::None);
        assert_eq!(status.reason.as_deref(), Some("linux-companion-required"));
        x11_blocker(Some(X11Failure::XfixesMissing)).apply(&mut status);
        assert_eq!(status.state, CapabilityState::Unsupported);
        assert_eq!(
            BridgeProbe::Absent.or(BridgeProbe::VersionMismatch),
            BridgeProbe::VersionMismatch
        );
    }
}
