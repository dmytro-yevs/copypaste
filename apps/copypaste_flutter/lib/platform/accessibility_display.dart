import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Display settings the operating system asks applications to follow and
/// the Flutter engine does not pass on.
@immutable
class AccessibilityDisplay {
  const AccessibilityDisplay({
    this.reduceMotion = false,
    this.increaseContrast = false,
  });

  final bool reduceMotion;
  final bool increaseContrast;

  static AccessibilityDisplay decode(Object? value) {
    if (value is! Map) return const AccessibilityDisplay();
    return AccessibilityDisplay(
      reduceMotion: value['reduceMotion'] == true,
      increaseContrast: value['increaseContrast'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AccessibilityDisplay &&
      other.reduceMotion == reduceMotion &&
      other.increaseContrast == increaseContrast;

  @override
  int get hashCode => Object.hash(reduceMotion, increaseContrast);
}

/// Channel contract: `read` answers `{reduceMotion: bool, increaseContrast:
/// bool}`. The host sends `changed` with the same map when either changes.
/// macOS and Windows implement it; elsewhere the engine reports both.
abstract interface class AccessibilityDisplayHost {
  Future<AccessibilityDisplay> read();

  set onChanged(ValueChanged<AccessibilityDisplay>? listener);
}

class MethodChannelAccessibilityDisplayHost
    implements AccessibilityDisplayHost {
  MethodChannelAccessibilityDisplayHost({
    MethodChannel channel = const MethodChannel(
      'com.copypaste.app/accessibility_display',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<AccessibilityDisplay> read() async {
    try {
      return AccessibilityDisplay.decode(
        await _channel.invokeMethod<Object?>('read'),
      );
    } on MissingPluginException {
      return const AccessibilityDisplay();
    } on PlatformException {
      return const AccessibilityDisplay();
    }
  }

  @override
  set onChanged(ValueChanged<AccessibilityDisplay>? listener) {
    _channel.setMethodCallHandler(
      listener == null
          ? null
          : (call) async {
              if (call.method == 'changed') {
                listener(AccessibilityDisplay.decode(call.arguments));
              }
            },
    );
  }
}
