import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../l10n/l10n.dart';
import '../../../platform/security/device_authenticator.dart';
import '../../settings/models/settings_models.dart';
import '../repository/app_lock_repository.dart';

/// Keeps history out of sight until the device owner verifies, as the app
/// lock setting decides. The runtime holds the lock, so one verification
/// opens every window, and sleep or a screen lock closes them all.
///
/// Holds no timer: the runtime wakes this window when an idle lock runs
/// out, and use is reported at most once per [activityInterval].
class AppLockController extends ChangeNotifier {
  AppLockController({
    required AppLockRepository repository,
    required DeviceAuthenticator authenticator,
    required ValueListenable<bool> visible,
  }) : _repository = repository,
       _authenticator = authenticator,
       _visible = visible {
    _visible.addListener(_visibilityChanged);
    HardwareKeyboard.instance.addHandler(_onKey);
    // Read while hidden too, so the first show knows whether to wait.
    unawaited(refresh());
  }

  static const activityInterval = Duration(minutes: 1);

  final AppLockRepository _repository;
  final DeviceAuthenticator _authenticator;
  final ValueListenable<bool> _visible;
  AppLock _mode = AppLock.off;
  bool _locked = false;

  /// Starts true so history never shows before the first read.
  bool _checking = true;
  bool _unlocking = false;
  bool _disposed = false;
  DateTime? _reported;
  StreamSubscription<void>? _changes;
  int _reads = 0;

  bool get locked => _locked;
  bool get unlocking => _unlocking;

  /// History stays hidden while the lock holds or is being read again.
  bool get hidesContent => _locked || _checking;

  /// Read the setting and the lock again.
  Future<void> refresh() async {
    final read = ++_reads;
    try {
      final mode = await _repository.mode();
      final locked = mode != AppLock.off && await _repository.locked();
      if (_disposed || read != _reads) return;
      _mode = mode;
      _locked = locked;
    } catch (_) {
      // An unreadable lock keeps its last known state.
    } finally {
      if (!_disposed && read == _reads) {
        _checking = false;
        _watch();
        notifyListeners();
      }
    }
  }

  /// Asks the device owner, then opens every window. Where the device cannot
  /// verify its owner, pressing Unlock in the app is the confirmation, as for
  /// secret clips.
  Future<void> unlock() async {
    if (_unlocking || !_locked) return;
    _unlocking = true;
    notifyListeners();
    try {
      final availability = await _authenticator.availability();
      if (availability == DeviceAuthAvailability.available) {
        final result = await _authenticator.authenticate(
          reason: deviceAuthReason(
            AppStrings.current,
            DeviceAuthPurpose.unlockApp,
          ),
        );
        if (result != DeviceAuthResult.success) return;
      }
      final locked = await _repository.unlock();
      if (_disposed) return;
      _locked = locked;
      _reported = DateTime.now();
    } catch (_) {
      // Stays locked; the next press asks again.
    } finally {
      if (!_disposed) {
        _unlocking = false;
        _watch();
        notifyListeners();
      }
    }
  }

  /// The user touched or typed, which keeps an open lock from running out.
  void noteActivity() {
    if (_mode == AppLock.off || _locked || !_visible.value) return;
    final now = DateTime.now();
    if (_reported case final at? when now.difference(at) < activityInterval) {
      return;
    }
    _reported = now;
    unawaited(_repository.activity().catchError((Object _) {}));
  }

  bool _onKey(KeyEvent event) {
    noteActivity();
    return false;
  }

  void _visibilityChanged() {
    if (_disposed) return;
    if (_visible.value) {
      if (_mode != AppLock.off) {
        _checking = true;
        notifyListeners();
      }
      unawaited(refresh());
    } else {
      unawaited(_hidden());
    }
    _watch();
  }

  /// "Immediately" locks as the app hides; a timed lock starts counting.
  Future<void> _hidden() async {
    try {
      _mode = await _repository.mode();
      if (_disposed || _mode == AppLock.off || _locked) return;
      if (_mode == AppLock.immediately) {
        _locked = true;
        notifyListeners();
        await _repository.lock();
      } else {
        await _repository.activity();
      }
      _reported = null;
    } catch (_) {
      // The runtime keeps its own lock; the next show reads it.
    }
  }

  /// Follows runtime changes only while an open lock could close under it.
  void _watch() {
    final wanted =
        !_disposed && _mode != AppLock.off && !_locked && _visible.value;
    if (wanted) {
      _changes ??= _repository.changes().listen(
        (_) => unawaited(_relock()),
        onError: (Object _) {},
      );
    } else {
      unawaited(_changes?.cancel());
      _changes = null;
    }
  }

  Future<void> _relock() async {
    try {
      final locked = await _repository.locked();
      if (_disposed || locked == _locked) return;
      _locked = locked;
      _watch();
      notifyListeners();
    } catch (_) {
      // The next change or show reads it again.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _visible.removeListener(_visibilityChanged);
    HardwareKeyboard.instance.removeHandler(_onKey);
    unawaited(_changes?.cancel());
    _changes = null;
    super.dispose();
  }
}
