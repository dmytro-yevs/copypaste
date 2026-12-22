import 'dart:async';

import 'package:copypaste_flutter/features/history/controller/history_spoiler_controller.dart';
import 'package:copypaste_flutter/features/history/controller/secret_capture_protection.dart';
import 'package:copypaste_flutter/platform/security/screenshot_protection.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('capture is blocked exactly while any secret is revealed', () async {
    final spoilers = HistorySpoilerController(null);
    addTearDown(spoilers.dispose);
    final protection = _Protection();
    final guard = SecretCaptureProtection(spoilers, protection);

    await spoilers.setRevealed('a', true);
    await spoilers.setRevealed('b', true);
    await spoilers.setRevealed('a', false);
    await spoilers.setRevealed('b', false);
    await spoilers.setRevealed('c', true);
    guard.dispose();

    // A stale block from an earlier engine is cleared first, and disposing
    // never leaves the block behind.
    expect(protection.calls, [false, true, false, true, false]);
  });

  test('a held secret keeps capture blocked until it is closed', () async {
    final spoilers = HistorySpoilerController(null);
    addTearDown(spoilers.dispose);
    final protection = _Protection();
    final guard = SecretCaptureProtection(spoilers, protection);
    addTearDown(guard.dispose);
    final closed = Completer<void>();

    final held = guard.hold(() => closed.future);
    await spoilers.setRevealed('a', true);
    await spoilers.setRevealed('a', false);
    expect(protection.calls, [false, true]);

    closed.complete();
    await held;
    expect(protection.calls, [false, true, false]);
  });
}

class _Protection implements TemporaryScreenshotProtection {
  final calls = <bool>[];

  @override
  Future<void> setTemporarilyBlocked(bool blocked) async => calls.add(blocked);
}
