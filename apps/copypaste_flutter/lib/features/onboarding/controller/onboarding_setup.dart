import 'package:flutter/foundation.dart';

import '../../../platform/desktop/global_shortcut.dart';

/// Where a restored onboarding flow continues: entering setup for the first
/// time, back in a setup already begun, or nowhere.
enum OnboardingResume { start, setup, complete }

/// Reads the shortcut that opens Quick Paste; null while it is switched off.
typedef QuickPasteShortcutReader = Future<DesktopShortcut?> Function();

/// Platform-specific first step hosted by `OnboardingController`.
///
/// Platforms that publish setup changes override [monitorsChanges] and
/// [setMonitoring]; the others are refreshed when the app resumes.
abstract class OnboardingSetup extends ChangeNotifier {
  OnboardingSetup({QuickPasteShortcutReader? quickPasteShortcut})
    : _readQuickPasteShortcut = quickPasteShortcut;

  final QuickPasteShortcutReader? _readQuickPasteShortcut;
  DesktopShortcut? _quickPasteShortcut;
  bool _busy = false;
  bool _disposed = false;
  String? _errorMessage;

  /// Platform name shown in the step header.
  String get platformLabel;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;

  /// The shortcut that opens Quick Paste, for the step to teach; null where
  /// there is none to show.
  DesktopShortcut? get quickPasteShortcut => _quickPasteShortcut;

  /// Optional setup result shown without blocking onboarding.
  String? get noticeMessage => null;

  /// [noticeMessage] while the setup step is visible: without what the step
  /// already shows as its own alert.
  String? get stepNoticeMessage => noticeMessage;

  /// Setup step action label when continuing skips optional features.
  String? get continueLabel => null;

  bool get canContinue => !busy;
  bool get monitorsChanges => false;

  /// Whether completed onboarding can reopen this setup step.
  bool get reopenable => false;

  @protected
  bool get disposed => _disposed;
  @protected
  set busy(bool value) => _busy = value;
  @protected
  set errorMessage(String? value) => _errorMessage = value;
  @protected
  void notifyIfActive() {
    if (!_disposed) notifyListeners();
  }

  /// Restores persisted progress and reads the current system state.
  Future<OnboardingResume> restore();

  /// Called whenever the flow navigates to this step.
  @mustCallSuper
  Future<void> enter() async {
    final read = _readQuickPasteShortcut;
    if (read == null) return;
    try {
      _quickPasteShortcut = await read();
    } catch (_) {
      _quickPasteShortcut = null;
    }
    notifyIfActive();
  }

  /// Called whenever the flow navigates away from this step.
  void leave() {}

  /// Applies setup choices; returns whether the flow may advance.
  Future<bool> apply();

  /// Persists completion once the last step is left.
  Future<void> persistCompletion();

  /// Re-reads system state that may have changed outside CopyPaste.
  Future<void> refresh();

  /// Starts or stops the platform change stream while setup is visible.
  void setMonitoring(bool enabled) {}

  /// Prepares completed onboarding to show this step again.
  Future<bool> reopen() async => false;

  Future<void> openSystemSettings() async {}

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
