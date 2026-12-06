import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A platform-owned scanner returns one QR result or a user cancellation.
abstract interface class SystemPairingScanner {
  Future<String?> scan();
  Future<void> cancel();

  /// The scanner for `copypaste://<link>` QR codes: `pair` or `relay`.
  static SystemPairingScanner? forPlatform({String link = 'pair'}) =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? GooglePairingScanner(link: link)
      : null;
}

class GooglePairingScanner implements SystemPairingScanner {
  const GooglePairingScanner({
    MethodChannel channel = const MethodChannel('com.copypaste.app/qr_scanner'),
    this.link = 'pair',
  }) : _channel = channel;

  final MethodChannel _channel;

  /// The link host a scanned code must name.
  final String link;

  @override
  Future<String?> scan() => _channel.invokeMethod<String>(
    'scan',
    link == 'pair' ? null : {'link': link},
  );

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}
