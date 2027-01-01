import '../../../platform/desktop/global_shortcut.dart';
import '../../../platform/permissions/linux_integration.dart';
import '../../../platform/startup/launch_at_login.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/linux_capture_blocker_text.dart';
import '../repository/onboarding_store.dart';
import 'onboarding_setup.dart';

/// Verified desktop integration setup for Linux.
class LinuxOnboardingSetup extends OnboardingSetup {
  LinuxOnboardingSetup({
    required OnboardingStore store,
    required LinuxIntegrationPort integration,
    required LaunchAtLoginGateway startup,
    super.quickPasteShortcut,
  }) : _store = store,
       _integration = integration,
       _startup = startup;

  final OnboardingStore _store;
  final LinuxIntegrationPort _integration;
  final LaunchAtLoginGateway _startup;

  LinuxIntegrationStatus? _status;

  @override
  String get platformLabel => 'Linux';
  LinuxIntegrationStatus? get status => _status;

  /// Whether clipboard capture works, which is all onboarding requires.
  bool get captureReady => _status != null && _status!.captureBlocker == null;

  /// Whether optional Quick Paste input is also ready.
  bool get quickPasteReady => captureReady && _status!.quickPaste;

  /// Taught only once Quick Paste works on this desktop.
  @override
  DesktopShortcut? get quickPasteShortcut =>
      quickPasteReady ? super.quickPasteShortcut : null;

  @override
  String? get continueLabel => captureReady && !quickPasteReady
      ? AppStrings.current.onboardingLinuxContinueBasic
      : null;

  @override
  Future<OnboardingResume> restore() async {
    busy = true;
    notifyIfActive();
    try {
      final complete = await _store.isComplete();
      try {
        await _refresh();
        errorMessage = null;
      } catch (_) {
        errorMessage = AppStrings.current.onboardingLinuxStatusReadFailed;
      }
      return complete ? OnboardingResume.complete : OnboardingResume.start;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  @override
  Future<void> enter() async {
    await super.enter();
    await _run(_refreshSettled);
  }

  @override
  Future<void> refresh() => _run(_refreshSettled);

  Future<void> openCompanionSetup() => _run(() async {
    final setup = await _integration.setUpCompanion();
    _status = setup.status;
    if (!setup.opened) {
      errorMessage = AppStrings.current.onboardingLinuxSetupOpenFailed;
    }
  });

  Future<void> requestRemoteDesktop() => _run(() async {
    if (!await _integration.requestRemoteDesktop()) {
      errorMessage = AppStrings.current.onboardingLinuxKeyboardDenied;
    }
    await _refresh();
  });

  Future<void> setStartAtLogin(bool enabled) => _run(() async {
    try {
      await _startup.setEnabled(enabled);
    } catch (_) {
      errorMessage = AppStrings.current.onboardingLinuxStartAtLoginFailed;
    }
    await _refresh();
  });

  Future<void> registerCopypasteUri() => _run(() async {
    if (!await _integration.registerCopypasteUri()) {
      errorMessage = AppStrings.current.onboardingLinuxLinksFailed;
    }
    await _refresh();
  });

  @override
  Future<bool> apply() async {
    if (busy) return false;
    var refreshed = false;
    await _run(() async {
      await _refreshSettled();
      refreshed = true;
    });
    // A failed probe must not turn a previously ready snapshot into current
    // permission to advance. Preserve the refresh error and allow a retry.
    if (!refreshed || disposed || busy) return false;
    // Nothing in setup can fix an unsupported GNOME version, so it says so and
    // lets the user go on to history and sync.
    if (captureReady ||
        _status?.captureBlocker ==
            LinuxCaptureBlocker.gnomeVersionUnsupported) {
      return true;
    }
    errorMessage = _captureRequirement();
    notifyIfActive();
    return false;
  }

  @override
  Future<void> persistCompletion() => _store.markComplete();

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      await action();
    } catch (_) {
      errorMessage = AppStrings.current.onboardingLinuxStatusRefreshFailed;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  Future<void> _refresh() async {
    _status = await _integration.status();
  }

  Future<void> _refreshSettled() async {
    _status = await _integration.settledStatus();
  }

  /// The daemon's named cause when it reported one, else the session's
  /// general requirement.
  String _captureRequirement() {
    final status = _status;
    final strings = AppStrings.current;
    final blocker = status?.captureBlocker;
    if (status == null) return strings.onboardingLinuxSessionRequired;
    if (status.awaitsNextLogin) {
      return strings.onboardingLinuxCompanionNextLogin;
    }
    if (blocker != null && blocker != LinuxCaptureBlocker.unknown) {
      return linuxCaptureBlockerText(strings, blocker);
    }
    return status.session == LinuxDesktopSession.x11
        ? strings.onboardingLinuxX11ClipboardUnavailable
        : strings.onboardingLinuxWaylandClipboardUnavailable;
  }
}
