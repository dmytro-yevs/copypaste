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

  void _sync() {
    if (_spoilers.hasRevealed != _blocked) _apply(!_blocked);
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
    _spoilers.removeListener(_sync);
    if (_blocked) _apply(false);
  }
}
