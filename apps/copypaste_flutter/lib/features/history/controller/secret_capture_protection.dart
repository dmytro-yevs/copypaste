import 'dart:async';

import '../../../platform/security/screenshot_protection.dart';
import '../../../shared/ignored_failure.dart';
import 'history_spoiler_controller.dart';

/// Blocks screen capture, including app-switcher snapshots, while any secret
/// clip is revealed. The saved screenshot setting still applies on its own.
class SecretCaptureProtection {
  /// Starts unblocked, which also clears a block an earlier engine of this
  /// process left behind.
  SecretCaptureProtection(this._spoilers, this._protection) {
    _spoilers.addListener(_sync);
    _apply(_spoilers.hasRevealed);
  }

  final HistorySpoilerController _spoilers;
  final TemporaryScreenshotProtection _protection;
  bool _blocked = false;
  bool _disposed = false;
  int _holds = 0;

  void _sync() {
    final blocked = _spoilers.hasRevealed || _holds > 0;
    if (blocked != _blocked) _apply(blocked);
  }

  /// Keeps capture blocked until [shown] completes, for a secret shown
  /// outside its spoiler.
  Future<T> hold<T>(Future<T> Function() shown) async {
    _holds++;
    if (!_disposed) _sync();
    try {
      return await shown();
    } finally {
      _holds--;
      if (!_disposed) _sync();
    }
  }

  void _apply(bool blocked) {
    _blocked = blocked;
    unawaited(
      _protection
          .setTemporarilyBlocked(blocked)
          .ignoreFailure('updating secret capture protection'),
    );
  }

  void dispose() {
    _disposed = true;
    _spoilers.removeListener(_sync);
    if (_blocked) _apply(false);
  }
}
