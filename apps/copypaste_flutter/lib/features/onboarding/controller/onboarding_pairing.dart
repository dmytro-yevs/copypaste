import 'package:flutter/foundation.dart';

/// How this device enters the pairing: a typed code or a scanned QR.
enum OnboardingJoinMethod { code, qr }

/// Lifecycle of the pairing ceremony as the tour sees it.
enum OnboardingPairingPhase { idle, inProgress, paired, failed }

/// The pairing ceremony the tour runs inline. The Devices feature owns the
/// ceremony and its protected surface; the tour only drives and observes it.
abstract interface class OnboardingPairing implements Listenable {
  OnboardingPairingPhase get phase;

  /// How this device currently enters the pairing, while a ceremony is open.
  OnboardingJoinMethod? get joinMethod;

  /// Why the ceremony could not start or stopped, when known.
  String? get errorMessage;

  /// Opens the ceremony with code entry; false when it could not start.
  Future<bool> open();

  /// Switches how this device enters the pairing.
  Future<void> useJoinMethod(OnboardingJoinMethod method);

  /// Cancels an unfinished ceremony and releases its protected surface.
  Future<void> close();
}
