import 'package:flutter/services.dart';

import '../../features/devices/devices_gateway.dart';

const _pairingPresentationHostChannel = MethodChannel(
  'com.copypaste.app/pairing_presentation_host',
);

class MethodChannelPairingCaptureProtection
    implements PairingCaptureProtection {
  // Pairing lifecycle requests reconcile the saved screenshot policy. They
  // never override the user's Security setting, including for QR and SAS.
  MethodChannelPairingCaptureProtection({MethodChannel? channel})
    : _channel = channel ?? _pairingPresentationHostChannel;

  final MethodChannel _channel;

  @override
  Future<bool> setEnabled(bool enabled) async {
    try {
      return await _channel.invokeMethod<bool>(
            'setCaptureProtection',
            <String, Object>{'enabled': enabled},
          ) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
