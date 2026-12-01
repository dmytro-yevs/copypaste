import '../../../l10n/l10n.dart';
import '../../../platform/security/device_authenticator.dart';
import 'history_spoiler_controller.dart';

/// Asks the device owner before a secret clip is revealed or used, as the
/// secret unlock setting decides. The runtime records a verification, so it
/// holds for every surface of this device.
class SecretAccess {
  SecretAccess({
    required DeviceAuthenticator authenticator,
    required SecretAccessRepository repository,
  }) : _authenticator = authenticator,
       _repository = repository;

  final DeviceAuthenticator _authenticator;
  final SecretAccessRepository _repository;

  /// Whether [clipId], or secret clips in general without one, may be
  /// revealed or used. Asks the device owner when secrets are locked; where
  /// the device cannot verify its owner, [confirmInApp] asks in the app, and
  /// without it the request is refused.
  Future<bool> request({
    String? clipId,
    DeviceAuthPurpose purpose = DeviceAuthPurpose.unlockSecrets,
    Future<bool> Function()? confirmInApp,
  }) async {
    if (await allows(clipId)) return true;
    final availability = await _authenticator.availability();
    if (availability == DeviceAuthAvailability.available) {
      final result = await _authenticator.authenticate(
        reason: deviceAuthReason(AppStrings.current, purpose),
      );
      if (result != DeviceAuthResult.success) return false;
    } else if (confirmInApp == null || !await confirmInApp()) {
      return false;
    }
    try {
      await _repository.unlockSecrets();
    } catch (_) {
      // This use goes ahead; the next one asks again.
    }
    return true;
  }

  /// Whether [clipId] may be revealed or used without asking. An unreadable
  /// state counts as locked.
  Future<bool> allows(String? clipId) async {
    try {
      return (await _repository.readSpoilers()).allows(clipId);
    } catch (_) {
      return false;
    }
  }
}
