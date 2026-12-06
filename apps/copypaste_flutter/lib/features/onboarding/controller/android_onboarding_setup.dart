import 'dart:async';

import '../../../platform/android/android_access_companion_gateway.dart';
import '../../../platform/android/android_capture_setup_gateway.dart';
import '../../../platform/android/screenshot_capture.dart';
import '../../../platform/clipboard/clipboard_writer.dart';
import '../../../l10n/l10n.dart';
import '../repository/android_onboarding_store.dart';
import 'onboarding_setup.dart';

/// Full or Limited clipboard capture setup for Android.
class AndroidOnboardingSetup extends OnboardingSetup {
  AndroidOnboardingSetup({
    required AndroidOnboardingStore store,
    required AndroidCaptureSetupGateway setup,
    ClipboardWriter clipboard = const SystemClipboardWriter(),
    ScreenshotCapture? screenshots,
    AndroidAccessCompanionGateway access =
        const MethodChannelAndroidAccessCompanionGateway(),
  }) : _store = store,
       _setup = setup,
       _clipboard = clipboard,
       _screenshotCapture = screenshots,
       _access = access;

  static String get _stateReadFailure =>
      AppStrings.current.onboardingAndroidStateReadFailed;
  static String get _stateRefreshFailure =>
      AppStrings.current.onboardingAndroidStateRefreshFailed;

  final AndroidOnboardingStore _store;
  final AndroidCaptureSetupGateway _setup;
  final ClipboardWriter _clipboard;
  final ScreenshotCapture? _screenshotCapture;
  ScreenshotCaptureStatus? _screenshots;
  final AndroidAccessCompanionGateway _access;

  bool _current = false;
  AndroidCaptureMode _selectedMode = AndroidCaptureMode.full;
  AndroidCaptureSetupMethod _method = AndroidCaptureSetupMethod.shizuku;
  AndroidCaptureSetupState? _setupState;
  bool _verifying = false;
  bool _verified = false;
  int? _verificationBaseline;
  StreamSubscription<AndroidCaptureSetupState>? _stateSubscription;
  bool _automaticGrantsAttempted = false;
  bool _grantError = false;

  @override
  String get platformLabel => 'Android';
  @override
  bool get monitorsChanges => true;
  @override
  bool get reopenable => true;
  AndroidCaptureMode get mode => _setupState?.backgroundCaptureRunning == true
      ? AndroidCaptureMode.full
      : AndroidCaptureMode.limited;
  AndroidCaptureMode get selectedMode => _selectedMode;
  AndroidCaptureSetupMethod get method => _method;
  AndroidCaptureSetupState? get setupState => _setupState;

  /// Screenshot saving, whose photo access is asked here, not on first launch.
  ScreenshotCaptureStatus? get screenshots => _screenshots;
  bool get verifying => _verifying;
  bool get verified => _verified;
  String get adbCommandText => _setupState?.adbCommands.join('\n') ?? '';

  Future<bool> copyAdbCommands() async {
    if (adbCommandText.isEmpty) return false;
    try {
      await _clipboard.writeText(adbCommandText);
      return true;
    } catch (_) {
      errorMessage = AppStrings.current.sharedSetupCommandsCopyFailed;
      notifyIfActive();
      return false;
    }
  }

  @override
  bool get canContinue =>
      !busy && (_selectedMode == AndroidCaptureMode.limited || _verified);

  /// Observe Android only while the setup step is visible and resumed.
  @override
  void setMonitoring(bool enabled) {
    if (disposed) return;
    if (!enabled) {
      unawaited(_stateSubscription?.cancel());
      _stateSubscription = null;
      return;
    }
    if (_stateSubscription != null) return;
    _stateSubscription = _setup.changes.listen(
      (state) {
        _acceptState(state);
        notifyIfActive();
        _applyAuthorizedSetup();
      },
      onError: (Object error) {
        errorMessage =
            AppStrings.current.onboardingAndroidMonitoringUnavailable;
        notifyIfActive();
      },
    );
    unawaited(refresh());
  }

  @override
  Future<OnboardingResume> restore() async {
    busy = true;
    notifyIfActive();
    // Saved progress decides the resume step; a later failure must not reset it.
    var resume = OnboardingResume.start;
    try {
      final progress = await _store.read();
      _method = progress.method;
      _current = !progress.complete && progress.captureStarted;
      resume = progress.complete
          ? OnboardingResume.complete
          : _current
          ? OnboardingResume.setup
          : OnboardingResume.start;
      _verificationBaseline = progress.verificationBaseline;
      _verifying = _verificationBaseline != null;
      _acceptState(await _setup.state());
      await _readScreenshots();
      _selectedMode = progress.complete || mode == AndroidCaptureMode.full
          ? mode
          : progress.mode;
      if (progress.complete &&
          !await _setup.setForegroundCaptureEnabled(true)) {
        errorMessage = AppStrings.current.onboardingAndroidIntakeFailed;
      } else {
        errorMessage = null;
      }
    } catch (_) {
      errorMessage = _stateReadFailure;
    } finally {
      busy = false;
      notifyIfActive();
    }
    return resume;
  }

  @override
  Future<void> enter() async {
    _current = true;
    unawaited(_saveCaptureProgress());
    _applyAuthorizedSetup();
    await super.enter();
  }

  @override
  void leave() => _current = false;

  Future<void> selectMode(AndroidCaptureMode mode) async {
    if (busy || _selectedMode == mode) return;
    if (mode == AndroidCaptureMode.limited &&
        (_setupState?.captureEnabled ?? false)) {
      await _runStateAction(_setup.stopCapture);
      if (_setupState?.captureEnabled ?? true) {
        errorMessage = AppStrings.current.onboardingAndroidStopCaptureFailed;
        notifyIfActive();
        return;
      }
    }
    _selectedMode = mode;
    errorMessage = null;
    notifyIfActive();
    await _saveChoice();
    _applyAuthorizedSetup();
  }

  AndroidBackgroundCaptureMethod get captureMethod =>
      _setupState?.captureMethod ?? AndroidBackgroundCaptureMethod.logTrigger;

  Future<void> selectCaptureMethod(
    AndroidBackgroundCaptureMethod method,
  ) async {
    if (busy || captureMethod == method) return;
    await _runStateAction(() => _setup.setCaptureMethod(method));
    _applyAuthorizedSetup();
  }

  Future<void> requestOverlayPermission() async {
    if (busy) return;
    try {
      if (!await _setup.requestOverlayPermission()) {
        errorMessage =
            AppStrings.current.onboardingAndroidOverlaySettingsFailed;
        notifyIfActive();
      }
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidOverlaySettingsFailed;
      notifyIfActive();
    }
  }

  /// Opens the CopyPaste Access download; Android installs it from there.
  Future<void> installAccessApp() => _openAccess(
    _access.install,
    () => AppStrings.current.onboardingAndroidAccessDownloadFailed,
  );

  Future<void> openAccessAppInfo() => _openAccess(
    _access.openAppInfo,
    () => AppStrings.current.onboardingAndroidAccessSettingsFailed,
  );

  /// Call only after the user accepted the CopyPaste Access disclosure.
  Future<void> openAccessibilitySettings() => _openAccess(
    _access.openServiceSettings,
    () => AppStrings.current.onboardingAndroidAccessSettingsFailed,
  );

  Future<void> _openAccess(
    Future<bool> Function() open,
    String Function() failure,
  ) async {
    if (busy) return;
    var opened = false;
    try {
      opened = await open();
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      errorMessage = failure();
      notifyIfActive();
    }
  }

  Future<void> selectMethod(AndroidCaptureSetupMethod method) async {
    if (busy || _method == method) return;
    _method = method;
    errorMessage = null;
    notifyIfActive();
    await _saveChoice();
    _applyAuthorizedSetup();
  }

  @override
  Future<void> refresh() async {
    if (disposed) return;
    try {
      _acceptState(await _setup.state());
      await _readScreenshots();
      notifyIfActive();
      _applyAuthorizedSetup();
    } catch (_) {
      errorMessage = _stateRefreshFailure;
      notifyIfActive();
    }
  }

  /// A failed read leaves the row out; Settings offers the same access.
  Future<void> _readScreenshots() async {
    final capture = _screenshotCapture;
    if (capture == null || !capture.supported) return;
    try {
      _screenshots = await capture.status();
    } catch (_) {
      _screenshots = null;
    }
  }

  Future<void> requestScreenshotAccess() async {
    final capture = _screenshotCapture;
    if (busy || capture == null) return;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      _screenshots = await capture.requestPermission();
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidScreenshotAccessFailed;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  /// Clears a declined log access answer; Android asks again while visible.
  Future<void> retryLogAccess() => _runStateAction(_setup.retryLogAccess);

  Future<void> openAppInfo() async {
    if (busy) return;
    try {
      if (!await _setup.openAppInfo()) {
        errorMessage = AppStrings.current.onboardingAndroidAppInfoFailed;
        notifyIfActive();
      }
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidAppInfoFailed;
      notifyIfActive();
    }
  }

  Future<void> requestNotifications() =>
      _runStateAction(_setup.requestNotifications);

  Future<void> requestBatteryExemption() async {
    if (busy) return;
    try {
      if (!await _setup.requestBatteryExemption()) {
        errorMessage =
            AppStrings.current.onboardingAndroidBatterySettingsFailed;
        notifyIfActive();
      }
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidBatterySettingsFailed;
      notifyIfActive();
    }
  }

  Future<void> openShizuku() async {
    if (busy) return;
    try {
      if (!await _setup.openShizuku()) {
        errorMessage = AppStrings.current.sharedShizukuOpenFailed;
        notifyIfActive();
      }
    } catch (_) {
      errorMessage = AppStrings.current.sharedShizukuOpenFailed;
      notifyIfActive();
    }
  }

  Future<void> applyShizukuGrants() async {
    if (busy || disposed) return;
    _automaticGrantsAttempted = true;
    _grantError = false;
    await _runStateAction(_setup.applyShizukuGrants);
    if (_setupState?.privilegedGrants != true && errorMessage == null) {
      _grantError = true;
      errorMessage = _setupState?.shizuku.permission == true
          ? AppStrings.current.onboardingAndroidGrantsFailed
          : AppStrings.current.onboardingAndroidAllowInShizuku;
      notifyIfActive();
    }
  }

  void _applyAuthorizedSetup() {
    final state = _setupState;
    if (disposed ||
        busy ||
        _automaticGrantsAttempted ||
        !_current ||
        _selectedMode != AndroidCaptureMode.full ||
        _method != AndroidCaptureSetupMethod.shizuku ||
        state == null ||
        state.captureMethod != AndroidBackgroundCaptureMethod.logTrigger ||
        state.privilegedGrants ||
        !state.shizuku.running ||
        !state.shizuku.permission) {
      return;
    }
    unawaited(applyShizukuGrants());
  }

  void _acceptState(AndroidCaptureSetupState state) {
    if (disposed) return;
    _setupState = state;
    if (errorMessage == _stateReadFailure ||
        errorMessage == _stateRefreshFailure) {
      errorMessage = null;
    }
    if (state.privilegedGrants && _grantError) {
      _grantError = false;
      errorMessage = null;
    }
    if (!state.shizuku.running || !state.shizuku.permission) {
      _automaticGrantsAttempted = false;
    }
    final baseline = _verificationBaseline;
    _verified =
        state.backgroundCaptureRunning &&
        state.lastCaptureAtMs > (baseline ?? 0);
    _verifying =
        !_verified &&
        baseline != null &&
        state.captureReady &&
        state.notificationGranted &&
        state.captureEnabled;
    if (state.backgroundCaptureRunning) {
      _selectedMode = AndroidCaptureMode.full;
    }
  }

  Future<void> beginVerification() async {
    if (busy) return;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      final before = await _setup.state();
      if (!before.captureReady) {
        errorMessage = AppStrings.current.onboardingAndroidGrantAccessFirst;
        return;
      }
      if (!before.notificationGranted) {
        errorMessage =
            AppStrings.current.onboardingAndroidAllowNotificationsFirst;
        return;
      }
      _verificationBaseline = before.observedAtMs > before.lastCaptureAtMs
          ? before.observedAtMs
          : before.lastCaptureAtMs;
      await _store.writeCaptureProgress(
        verificationBaseline: _verificationBaseline,
      );
      _acceptState(await _setup.startCapture());
      if (!_setupState!.captureEnabled) {
        errorMessage = AppStrings.current.onboardingAndroidStartCaptureFailed;
        return;
      }
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidStartCaptureFailed;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  @override
  Future<bool> apply() async {
    if (!canContinue) return false;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      if (!await _setup.setForegroundCaptureEnabled(true)) {
        errorMessage = AppStrings.current.onboardingAndroidIntakeFailed;
        return false;
      }
      // Capture setup is complete before the optional pairing screen. A process
      // restart must not require the user to repeat verified permissions.
      await _store.markComplete(mode: _selectedMode, method: _method);
      return true;
    } catch (_) {
      errorMessage = AppStrings.current.onboardingSaveProgressFailed;
      return false;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  @override
  Future<void> persistCompletion() =>
      _store.markComplete(mode: _selectedMode, method: _method);

  @override
  Future<bool> reopen() async {
    if (busy) return false;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      _acceptState(await _setup.state());
      await _store.writeCaptureProgress();
      _current = true;
      _selectedMode = mode;
      _automaticGrantsAttempted = false;
      return true;
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidSetupOpenFailed;
      return false;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  Future<void> _runStateAction(
    Future<AndroidCaptureSetupState> Function() action,
  ) async {
    if (busy) return;
    busy = true;
    errorMessage = null;
    notifyIfActive();
    try {
      _acceptState(await action());
    } catch (_) {
      errorMessage = _stateRefreshFailure;
    } finally {
      busy = false;
      notifyIfActive();
    }
  }

  Future<void> _saveChoice() async {
    try {
      await _store.writeChoice(mode: _selectedMode, method: _method);
    } catch (_) {
      errorMessage = AppStrings.current.onboardingAndroidChoiceSaveFailed;
      notifyIfActive();
    }
  }

  Future<void> _saveCaptureProgress() async {
    try {
      await _store.writeCaptureProgress();
    } catch (_) {
      errorMessage = AppStrings.current.onboardingSaveProgressFailed;
      notifyIfActive();
    }
  }

  @override
  void dispose() {
    unawaited(_stateSubscription?.cancel());
    super.dispose();
  }
}
