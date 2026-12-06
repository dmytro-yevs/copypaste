import 'package:flutter/services.dart';

/// The separate CopyPaste Access app, which alone holds the accessibility
/// service that reports copies and the app they came from.
class AndroidAccessCompanionState {
  const AndroidAccessCompanionState({
    this.installed = false,
    this.enabled = false,
    this.restrictedSettings = false,
  });

  /// Installed and signed with the CopyPaste key.
  final bool installed;

  /// Its accessibility service is turned on.
  final bool enabled;

  /// Android 13+ may ask to allow restricted settings for an app installed
  /// from a file before its accessibility service can be turned on.
  final bool restrictedSettings;

  bool get ready => installed && enabled;

  static AndroidAccessCompanionState fromWire(Object? value) {
    final raw = value is Map ? value : const <Object?, Object?>{};
    return AndroidAccessCompanionState(
      installed: raw['installed'] == true,
      enabled: raw['enabled'] == true,
      restrictedSettings: raw['restrictedSettings'] == true,
    );
  }
}

abstract interface class AndroidAccessCompanionGateway {
  /// Opens the CopyPaste Access download for this version.
  Future<bool> install();

  /// Opens App info for CopyPaste Access, where restricted settings are allowed.
  Future<bool> openAppInfo();

  /// Opens the system Accessibility settings.
  Future<bool> openServiceSettings();
}

class MethodChannelAndroidAccessCompanionGateway
    implements AndroidAccessCompanionGateway {
  const MethodChannelAndroidAccessCompanionGateway({
    MethodChannel channel = const MethodChannel(
      'com.copypaste.app/access_companion',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<bool> install() => _open('install');

  @override
  Future<bool> openAppInfo() => _open('openAppInfo');

  @override
  Future<bool> openServiceSettings() => _open('openServiceSettings');

  Future<bool> _open(String method) async =>
      await _channel.invokeMethod<bool>(method) ?? false;
}
