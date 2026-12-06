import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android 17 blocks local network traffic for apps that target it until the
/// user allows Nearby devices; pairing and LAN sync need that access.
class LocalNetworkStatus {
  const LocalNetworkStatus({required this.required, required this.granted});

  static const unrestricted = LocalNetworkStatus(
    required: false,
    granted: true,
  );

  final bool required;
  final bool granted;

  bool get blocked => required && !granted;
}

abstract interface class LocalNetworkPermission {
  Future<LocalNetworkStatus> status();

  /// Shows Android's prompt, or opens the app's permissions once Android has
  /// stopped prompting.
  Future<LocalNetworkStatus> request();

  static LocalNetworkPermission? forPlatform() =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? const MethodChannelLocalNetworkPermission()
      : null;
}

class MethodChannelLocalNetworkPermission implements LocalNetworkPermission {
  const MethodChannelLocalNetworkPermission({
    MethodChannel channel = const MethodChannel(
      'com.copypaste.app/android_capture',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<LocalNetworkStatus> status() => _invoke('localNetworkState');

  @override
  Future<LocalNetworkStatus> request() => _invoke('requestLocalNetwork');

  Future<LocalNetworkStatus> _invoke(String method) async {
    final raw = await _channel.invokeMapMethod<String, Object?>(method);
    return LocalNetworkStatus(
      required: raw?['required'] as bool? ?? false,
      granted: raw?['granted'] as bool? ?? true,
    );
  }
}
