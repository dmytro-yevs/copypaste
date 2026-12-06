import '../../../platform/macos/macos_paste_access.dart';
import '../../../platform/macos/macos_setup_gateway.dart';
import '../../../platform/startup/launch_at_login.dart';
import '../../../l10n/l10n.dart';
import '../repository/onboarding_store.dart';
import 'onboarding_setup.dart';

/// Accessibility, paste access and Login Item setup for macOS.
class MacosOnboardingSetup extends OnboardingSetup {
  MacosOnboardingSetup({
    required OnboardingStore store,
    required MacosSetupGateway setup,
    required LaunchAtLoginGateway startup,
    MacosPasteAccessGateway? pasteAccess,
    super.quickPasteShortcut,
  }) : _store = store,
       _setup = setup,
       _startup = startup,
       _pasteAccessGateway = pasteAccess;

  final OnboardingStore _store;
  final MacosSetupGateway _setup;
  final LaunchAtLoginGateway _startup;
  final MacosPasteAccessGateway? _pasteAccessGateway;

  /// Null while unknown, so the row stays hidden.
  MacosPasteAccess? _pasteAccess;

  LaunchAtLoginStatus _startupStatus = LaunchAtLoginStatus.disabled;
  bool _accessibilityGranted = false;
  bool _launchAtLogin = true;
  bool _loginDefaultPending = false;
  String? _noticeMessage;

  /// The Login Item waits for approval; the setup step shows that itself.
  String? _approvalNotice;

  @override
  String get platformLabel => 'macOS';
  LaunchAtLoginStatus get startupStatus => _startupStatus;
  bool get accessibilityGranted => _accessibilityGranted;
  MacosPasteAccess? get pasteAccess => _pasteAccess;
  bool get launchAtLogin => _launchAtLogin;
  bool get launchAtLoginAvailable =>
      _startupStatus != LaunchAtLoginStatus.unavailable;
  bool get loginItemNeedsAttention =>
      _launchAtLogin &&
      launchAtLoginAvailable &&
      _startupStatus != LaunchAtLoginStatus.enabled;
  @override
  String? get noticeMessage => switch ((_noticeMessage, _approvalNotice)) {
    (final notice?, final approval?) => '$notice $approval',
    (final notice, final approval) => notice ?? approval,
  };
  @override
  String? get stepNoticeMessage => _noticeMessage;

  @override
  Future<OnboardingResume> restore() async {
    busy = true;
    notifyIfActive();
    // Saved progress decides the resume step; a later failure must not reset it.
    var resume = OnboardingResume.start;
    try {
      final wasComplete = await _store.isComplete();
      resume = wasComplete ? OnboardingResume.complete : OnboardingResume.start;
      _loginDefaultPending = !wasComplete;
      await _refreshSystemState();
      errorMessage = null;
    } catch (_) {
      errorMessage = AppStrings.current.onboardingMacosStateReadFailed;
    } finally {
      busy = false;
      notifyIfActive();
    }
    return resume;
  }

  Future<void> setLaunchAtLogin(bool enabled) async {
    if (busy || !launchAtLoginAvailable || _launchAtLogin == enabled) return;
    busy = true;
    errorMessage = null;
    _noticeMessage = null;
    _approvalNotice = null;
    notifyIfActive();
    try {
      await _updateLaunchAtLogin(enabled);
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  Future<void> requestAccessibility() async {
    if (busy || _accessibilityGranted) return;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      _accessibilityGranted = await _setup.requestAccessibility();
    } catch (_) {
      errorMessage =
          AppStrings.current.onboardingMacosAccessibilityRequestFailed;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  @override
  Future<void> refresh() async {
    if (busy) return;
    busy = true;
    notifyIfActive();
    try {
      await _refreshSystemState();
      errorMessage = null;
    } catch (_) {
      errorMessage = AppStrings.current.onboardingMacosStateRefreshFailed;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  @override
  Future<bool> apply() async {
    if (busy) return false;
    busy = true;
    errorMessage = null;
    _noticeMessage = null;
    _approvalNotice = null;
    notifyIfActive();
    try {
      _accessibilityGranted = await _setup.accessibilityGranted();
    } catch (_) {
      _addNotice(AppStrings.current.onboardingMacosAccessibilityRefreshFailed);
    }
    await _updateLaunchAtLogin(_launchAtLogin);
    busy = false;
    notifyIfActive();
    return true;
  }

  @override
  Future<void> openSystemSettings() async {
    try {
      await _startup.openSystemSettings();
    } catch (_) {
      errorMessage = AppStrings.current.onboardingMacosLoginItemsOpenFailed;
      notifyIfActive();
    }
  }

  Future<void> openPasteAccessSettings() async {
    final gateway = _pasteAccessGateway;
    if (gateway == null) return;
    try {
      if (await gateway.openSettings()) return;
    } catch (_) {
      // Reported below like a refusal.
    }
    errorMessage = AppStrings.current.sharedPasteAccessOpenFailed;
    notifyIfActive();
  }

  @override
  Future<void> persistCompletion() => _store.markComplete();

  bool get _loginItemRegistered =>
      _startupStatus == LaunchAtLoginStatus.enabled ||
      _startupStatus == LaunchAtLoginStatus.requiresApproval;

  Future<void> _refreshSystemState() async {
    _accessibilityGranted = await _setup.accessibilityGranted();
    try {
      _pasteAccess = await _pasteAccessGateway?.read();
    } catch (_) {
      // An unreadable setting hides the row; capture reports its own state.
      _pasteAccess = null;
    }
    _startupStatus = await _startup.read();
    if (_loginItemRegistered) _loginDefaultPending = false;
    _launchAtLogin =
        _loginItemRegistered ||
        (_loginDefaultPending && launchAtLoginAvailable);
  }

  Future<void> _updateLaunchAtLogin(bool enabled) async {
    _loginDefaultPending = false;
    try {
      _startupStatus = await _startup.setEnabled(enabled);
      _launchAtLogin = _loginItemRegistered;
      if (enabled && _startupStatus == LaunchAtLoginStatus.requiresApproval) {
        _approvalNotice =
            AppStrings.current.onboardingMacosStartAtLoginApproval;
      } else if (enabled && _startupStatus != LaunchAtLoginStatus.enabled) {
        _addNotice(AppStrings.current.onboardingStartAtLoginEnableFailed);
      } else if (!enabled && _loginItemRegistered) {
        _addNotice(AppStrings.current.onboardingMacosStartAtLoginDisableFailed);
      }
    } catch (_) {
      // Restore the last confirmed system state after a failed update.
      _launchAtLogin = _loginItemRegistered;
      _addNotice(AppStrings.current.onboardingStartAtLoginUpdateFailed);
    }
  }

  void _addNotice(String message) {
    _noticeMessage = switch (_noticeMessage) {
      null => message,
      final current => '$current $message',
    };
  }
}
