import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The native policy owns persistence and every application window/activity.
abstract interface class ScreenshotProtection {
  bool get supported;
  Future<bool> blocked();
  Future<void> setBlocked(bool blocked);
}

/// Blocks capture while the app shows sensitive content, on top of the saved
/// setting, which it neither reads nor changes. Unsupported platforms ignore it.
abstract interface class TemporaryScreenshotProtection {
  Future<void> setTemporarilyBlocked(bool blocked);
}

class MethodChannelScreenshotProtection
    implements ScreenshotProtection, TemporaryScreenshotProtection {
  const MethodChannelScreenshotProtection({
    MethodChannel channel = const MethodChannel('com.copypaste.app/security'),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  bool get supported =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.macOS ||
        TargetPlatform.windows => true,
        _ => false,
      };

  @override
  Future<bool> blocked() async {
    if (!supported) return false;
    try {
      return await _channel.invokeMethod<bool>('getBlockScreenshots') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> setBlocked(bool blocked) async {
    if (!supported) {
      throw PlatformException(code: 'screenshot_protection_unavailable');
    }
    final applied = await _channel.invokeMethod<bool>('setBlockScreenshots', {
      'enabled': blocked,
    });
    if (applied != true) {
      throw PlatformException(code: 'screenshot_protection_failed');
    }
  }

  @override
  Future<void> setTemporarilyBlocked(bool blocked) async {
    if (!supported) return;
    await _channel.invokeMethod<bool>('setTemporaryBlockScreenshots', {
      'enabled': blocked,
    });
  }
}
