import '../l10n/l10n.dart';
import '../platform/permissions/linux_integration.dart';

/// One line naming why Linux capture cannot run and what fixes it, shared by
/// setup and Settings.
String linuxCaptureBlockerText(
  AppLocalizations l10n,
  LinuxCaptureBlocker blocker,
) => switch (blocker) {
  LinuxCaptureBlocker.noDisplay => l10n.onboardingLinuxSessionRequired,
  LinuxCaptureBlocker.waylandUnreachable =>
    l10n.sharedLinuxCaptureWaylandUnreachable,
  LinuxCaptureBlocker.xwaylandOnly => l10n.sharedLinuxCaptureXwaylandOnly,
  LinuxCaptureBlocker.dataControlMissing =>
    l10n.sharedLinuxCaptureDataControlMissing,
  LinuxCaptureBlocker.companionRequired =>
    l10n.sharedLinuxCaptureCompanionRequired,
  LinuxCaptureBlocker.companionOutdated =>
    l10n.sharedLinuxCaptureCompanionOutdated,
  LinuxCaptureBlocker.noSeat => l10n.sharedLinuxCaptureNoSeat,
  LinuxCaptureBlocker.sandboxed => l10n.sharedLinuxCaptureSandboxed,
  LinuxCaptureBlocker.x11Unreachable => l10n.sharedLinuxCaptureX11Unreachable,
  LinuxCaptureBlocker.xfixesMissing => l10n.sharedLinuxCaptureXfixesMissing,
  LinuxCaptureBlocker.disconnected => l10n.sharedLinuxCaptureReconnecting,
  LinuxCaptureBlocker.exclusionsNeedCompanion =>
    l10n.onboardingLinuxCompanionCapturePaused,
  LinuxCaptureBlocker.exclusionsUnsupported =>
    l10n.sharedLinuxCaptureExclusionsUnsupported,
  LinuxCaptureBlocker.gnomeVersionUnsupported =>
    l10n.sharedLinuxCaptureGnomeUnsupported,
  LinuxCaptureBlocker.unknown => l10n.sharedLinuxCaptureUnavailable,
};
