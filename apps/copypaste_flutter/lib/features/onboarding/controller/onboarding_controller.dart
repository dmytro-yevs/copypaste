import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../l10n/l10n.dart';
import 'onboarding_pairing.dart';
import 'onboarding_setup.dart';

export 'onboarding_pairing.dart';

enum OnboardingStep { setup, space }

/// Platform setup → space flow shared by every platform. The space step,
/// where this device pairs with others, is offered only where a sync runtime
/// exists. Leaving the last step completes onboarding.
class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required OnboardingSetup setup,
    this.offersSpace = false,
    Stream<void>? runtimeChanges,
  }) : _setup = setup,
       _runtimeChanges = runtimeChanges {
    _setup.addListener(_setupChanged);
  }

  final OnboardingSetup _setup;

  /// Signals that state the runtime reports to the setup step may differ.
  final Stream<void>? _runtimeChanges;
  StreamSubscription<void>? _runtimeSubscription;
  bool _setupStale = false;
  final bool offersSpace;
  OnboardingStep _step = OnboardingStep.setup;
  bool _initialized = false;
  Future<void>? _initialization;
  bool _busy = false;
  bool _complete = false;
  bool _disposed = false;
  bool _attached = false;
  bool _foreground = true;
  bool _monitoring = false;
  String? _errorMessage;
  OnboardingPairing? _pairing;
  bool _pairingOpen = false;
  bool _pairingOpening = false;
  bool _handsOffPairing = false;
  bool _pairingInterrupted = false;
  String? _pairingIssue;

  OnboardingSetup get setup => _setup;
  OnboardingStep get step => _step;
  bool get initialized => _initialized;
  bool get complete => _complete;
  bool get busy => _busy || _pairingOpening || _setup.busy;
  String? get errorMessage => _errorMessage ?? _setup.errorMessage;

  /// The setup notice; on the setup step, without what that step shows itself.
  String? get noticeMessage => _step == OnboardingStep.setup
      ? _setup.stepNoticeMessage
      : _setup.noticeMessage;

  /// Whether the pairing ceremony is shown in the space step.
  bool get pairingOpen => _pairingOpen;
  OnboardingJoinMethod get joinMethod =>
      _pairing?.joinMethod ?? OnboardingJoinMethod.code;

  /// Whether onboarding completed with pairing left for Devices to run,
  /// because the tour could not pair inline.
  bool get handsOffPairing => _handsOffPairing;

  /// Set after a ceremony failed or could not start, until the next one.
  bool get pairingInterrupted => _pairingInterrupted;
  String? get pairingIssue => _pairingIssue;

  bool get canGoBack => !busy && _step == OnboardingStep.space;
  bool get canContinue => switch (_step) {
    OnboardingStep.setup => _setup.canContinue && !_busy,
    OnboardingStep.space => !busy,
  };

  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_disposed) return;
    _busy = true;
    notifyIfActive();
    try {
      OnboardingResume resume;
      try {
        resume = await _setup.restore();
      } catch (_) {
        // Unreadable progress starts over at the setup step.
        resume = OnboardingResume.start;
        _errorMessage = _stateReadFailure;
      }
      _complete = resume == OnboardingResume.complete;
      if (resume == OnboardingResume.start && !_disposed) await _setup.enter();
    } catch (_) {
      _errorMessage = _stateReadFailure;
    } finally {
      _initialized = true;
      _busy = false;
      _syncMonitoring();
      _setupChanged();
    }
  }

  String get _stateReadFailure =>
      AppStrings.current.onboardingStateReadFailed(_setup.platformLabel);

  void showPreviousStep() {
    if (busy || _complete || _disposed || _step != OnboardingStep.space) {
      return;
    }
    unawaited(_pairingOpen ? leavePairing() : _enterSetup());
  }

  /// Applies the setup step, then shows the space step or, where there is
  /// none, completes onboarding. Returns whether the flow moved on.
  Future<bool> continueFromSetup() async {
    if (busy ||
        _complete ||
        _disposed ||
        _step != OnboardingStep.setup ||
        !_setup.canContinue) {
      return false;
    }
    final advanced = await _setup.apply();
    if (!advanced || _disposed || _step != OnboardingStep.setup) return false;
    if (offersSpace) {
      _step = OnboardingStep.space;
    } else if (!await _persistCompletion()) {
      return false;
    }
    _setup.leave();
    _syncMonitoring();
    notifyIfActive();
    return true;
  }

  /// Completes onboarding from the space step without pairing.
  Future<bool> finish() async => _choosing && await _persistCompletion();

  /// Pairs with another device: in the tour when a ceremony is attached,
  /// otherwise by completing onboarding so that Devices takes over.
  Future<void> pair() async {
    if (!_choosing) return;
    final pairing = _pairing;
    if (pairing == null) {
      _handsOffPairing = true;
      if (!await _persistCompletion()) _handsOffPairing = false;
      return;
    }
    _clearPairingIssue();
    _pairingOpen = true;
    _pairingOpening = true;
    notifyIfActive();
    final opened = await pairing.open();
    if (_disposed || !_pairingOpen || !identical(_pairing, pairing)) return;
    _pairingOpening = false;
    if (opened) {
      _pairingChanged();
    } else {
      _returnFromPairing(interrupted: true, issue: pairing.errorMessage);
      notifyIfActive();
    }
  }

  /// Connects the Devices pairing ceremony once the sync runtime is ready,
  /// or disconnects it when the runtime stops.
  void attachPairing(OnboardingPairing? pairing) {
    if (identical(pairing, _pairing) || _disposed) return;
    _pairing?.removeListener(_pairingChanged);
    _pairing = pairing;
    pairing?.addListener(_pairingChanged);
    if (_pairingOpen) {
      // The previous ceremony ended with its owner.
      _pairingOpening = false;
      _returnFromPairing(interrupted: true);
    }
    notifyIfActive();
    unawaited(_runtimeSubscription?.cancel());
    _runtimeSubscription = null;
    if (pairing == null) return;
    _runtimeSubscription = _runtimeChanges?.listen(
      (_) => _runtimeChanged(),
      onError: (Object _) {}, // A reconnect signals another change.
    );
    _runtimeChanged();
  }

  /// The setup step is first read while the runtime it reports on is still
  /// starting; platforms without a change stream read it again once it is up
  /// and whenever it changes.
  void _runtimeChanged() {
    _setupStale = true;
    _refreshStaleSetup();
  }

  void _refreshStaleSetup() {
    if (!_setupStale ||
        !_initialized ||
        _disposed ||
        _complete ||
        _step != OnboardingStep.setup ||
        _setup.monitorsChanges ||
        _setup.busy) {
      return;
    }
    _setupStale = false;
    unawaited(_setup.refresh());
  }

  void _setupChanged() {
    notifyIfActive();
    // Later, so that a step being applied gets to leave the setup first.
    if (_setupStale) Timer.run(_refreshStaleSetup);
  }

  /// Switches between code entry and QR scanning during the ceremony.
  Future<void> useJoinMethod(OnboardingJoinMethod method) async {
    final pairing = _pairing;
    if (pairing == null ||
        !_pairingOpen ||
        _pairingOpening ||
        method == joinMethod) {
      return;
    }
    await pairing.useJoinMethod(method);
    if (!_disposed && identical(_pairing, pairing)) _pairingChanged();
  }

  /// Leaves the ceremony for the choices of the space step. A failed
  /// ceremony leaves a notice there.
  Future<void> leavePairing() async {
    final pairing = _pairing;
    if (!_pairingOpen || _pairingOpening || pairing == null) return;
    final failed = pairing.phase == OnboardingPairingPhase.failed;
    _returnFromPairing(interrupted: failed);
    notifyIfActive();
    await pairing.close();
  }

  /// Ends the ceremony and completes onboarding without pairing.
  Future<void> skipPairing() async {
    final pairing = _pairing;
    if (!_pairingOpen || _pairingOpening || pairing == null) return;
    _returnFromPairing(interrupted: false);
    notifyIfActive();
    final completed = _persistCompletion();
    await pairing.close();
    await completed;
  }

  void _pairingChanged() {
    final pairing = _pairing;
    if (pairing == null || !_pairingOpen || _pairingOpening || _disposed) {
      return;
    }
    switch (pairing.phase) {
      case OnboardingPairingPhase.paired:
        _pairingOpen = false;
        notifyIfActive();
        unawaited(_persistCompletion());
        // Releases the protected surface the ceremony no longer needs.
        unawaited(pairing.close());
      case OnboardingPairingPhase.idle:
        // Closed outside the tour, such as by a scanner that failed to open.
        final issue = pairing.errorMessage;
        _returnFromPairing(interrupted: issue != null, issue: issue);
        notifyIfActive();
      case OnboardingPairingPhase.inProgress || OnboardingPairingPhase.failed:
        notifyIfActive();
    }
  }

  void _returnFromPairing({required bool interrupted, String? issue}) {
    _pairingOpen = false;
    _pairingInterrupted = interrupted;
    _pairingIssue = interrupted ? issue : null;
  }

  void _clearPairingIssue() {
    _pairingInterrupted = false;
    _pairingIssue = null;
  }

  /// Whether the space step is waiting for a choice.
  bool get _choosing =>
      !busy &&
      !_complete &&
      !_disposed &&
      _step == OnboardingStep.space &&
      !_pairingOpen;

  Future<bool> _persistCompletion() async {
    if (_disposed || busy || _complete) return false;
    _busy = true;
    _errorMessage = null;
    notifyIfActive();
    try {
      await _setup.persistCompletion();
      if (_disposed) return false;
      _complete = true;
      return true;
    } catch (_) {
      if (!_disposed) {
        _errorMessage = AppStrings.current.onboardingSaveProgressFailed;
      }
      return false;
    } finally {
      _busy = false;
      notifyIfActive();
    }
  }

  /// Shows the whole tour again from its first step. Completion stays
  /// stored, so leaving the tour midway does not bring it back at launch.
  bool replay() {
    if (busy || _disposed || !_initialized) return false;
    if (_pairingOpen) unawaited(_pairing?.close());
    _pairingOpen = false;
    _handsOffPairing = false;
    _clearPairingIssue();
    _complete = false;
    _errorMessage = null;
    unawaited(_enterSetup());
    return true;
  }

  /// Returns completed onboarding to the setup step, when supported.
  Future<bool> reopenSetup() async {
    if (busy || _disposed || !_setup.reopenable) return false;
    if (!await _setup.reopen() || _disposed) return false;
    _complete = false;
    _handsOffPairing = false;
    _step = OnboardingStep.setup;
    _syncMonitoring();
    notifyIfActive();
    return true;
  }

  /// Tracks whether the onboarding screen is mounted.
  void setAttached(bool attached) {
    _attached = attached;
    _syncMonitoring();
  }

  /// Follows the app lifecycle; resuming refreshes platforms without streams.
  void setForeground(bool foreground) {
    final resumed = foreground && !_foreground;
    _foreground = foreground;
    _syncMonitoring();
    if (resumed && _setupVisible && !_setup.monitorsChanges) {
      unawaited(_setup.refresh());
    }
  }

  bool get _setupVisible =>
      !_disposed &&
      _initialized &&
      _attached &&
      _foreground &&
      !_complete &&
      _step == OnboardingStep.setup;

  Future<void> _enterSetup() async {
    _step = OnboardingStep.setup;
    notifyIfActive();
    await _setup.enter();
    _syncMonitoring();
  }

  void _syncMonitoring() {
    if (!_setup.monitorsChanges) return;
    final active = _setupVisible;
    if (active == _monitoring) return;
    _monitoring = active;
    _setup.setMonitoring(active);
  }

  @protected
  void notifyIfActive() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _pairing?.removeListener(_pairingChanged);
    if (_pairingOpen) unawaited(_pairing?.close());
    unawaited(_runtimeSubscription?.cancel());
    _setup.removeListener(_setupChanged);
    if (_monitoring) _setup.setMonitoring(false);
    _setup.dispose();
    super.dispose();
  }
}
