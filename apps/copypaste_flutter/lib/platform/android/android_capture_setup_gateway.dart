import 'package:flutter/services.dart';

import 'android_access_companion_gateway.dart';
import 'android_shizuku_state.dart';
export 'android_access_companion_gateway.dart' show AndroidAccessCompanionState;
export 'android_shizuku_state.dart';

/// How Android background capture notices copies in other apps.
enum AndroidBackgroundCaptureMethod {
  /// Reacts to the system log; needs Shizuku or ADB access.
  logTrigger('logTrigger'),

  /// Checks the clipboard every second; needs only the overlay permission.
  polling('polling'),

  /// The separate CopyPaste Access app reports each copy and its app.
  accessibility('accessibility');

  const AndroidBackgroundCaptureMethod(this.wireName);
  final String wireName;

  static AndroidBackgroundCaptureMethod fromWire(String? value) =>
      values.firstWhere(
        (method) => method.wireName == value,
        orElse: () => logTrigger,
      );
}

class AndroidCaptureSetupState {
  const AndroidCaptureSetupState({
    required this.packageName,
    required this.privilegedGrants,
    this.captureMethod = AndroidBackgroundCaptureMethod.logTrigger,
    this.overlayGranted = false,
    required this.notificationGranted,
    required this.batteryExempt,
    required this.captureEnabled,
    required this.serviceRunning,
    required this.lastCaptureAtMs,
    this.observedAtMs = 0,
    required this.shizuku,
    required this.adbCommands,
    this.access = const AndroidAccessCompanionState(),
  });

  final String packageName;
  final bool privilegedGrants;
  final AndroidBackgroundCaptureMethod captureMethod;
  final bool overlayGranted;
  final bool notificationGranted;
  final bool batteryExempt;
  final bool captureEnabled;
  final bool serviceRunning;
  final int lastCaptureAtMs;
  final int observedAtMs;
  final AndroidShizukuState shizuku;
  final List<String> adbCommands;
  final AndroidAccessCompanionState access;

  /// The selected method has the access it needs.
  bool get captureReady => switch (captureMethod) {
    AndroidBackgroundCaptureMethod.logTrigger => privilegedGrants,
    AndroidBackgroundCaptureMethod.polling => overlayGranted,
    AndroidBackgroundCaptureMethod.accessibility => access.ready,
  };

  bool get backgroundCaptureRunning =>
      captureReady && notificationGranted && captureEnabled && serviceRunning;
}

abstract interface class AndroidCaptureSetupGateway {
  Stream<AndroidCaptureSetupState> get changes;

  Future<AndroidCaptureSetupState> state();

  Future<AndroidCaptureSetupState> requestNotifications();

  Future<bool> requestBatteryExemption();

  Future<bool> openShizuku();

  Future<AndroidCaptureSetupState> applyShizukuGrants();

  Future<AndroidCaptureSetupState> startCapture();

  Future<AndroidCaptureSetupState> stopCapture();

  Future<bool> setForegroundCaptureEnabled(bool enabled);

  Future<AndroidCaptureSetupState> setCaptureMethod(
    AndroidBackgroundCaptureMethod method,
  );

  Future<bool> requestOverlayPermission();
}

class MethodChannelAndroidCaptureSetupGateway
    implements AndroidCaptureSetupGateway {
  MethodChannelAndroidCaptureSetupGateway({
    MethodChannel? channel,
    EventChannel? events,
  }) : _channel =
           channel ?? const MethodChannel('com.copypaste.app/android_capture'),
       _events =
           events ??
           const EventChannel('com.copypaste.app/android_capture/state');

  final MethodChannel _channel;
  final EventChannel _events;

  @override
  late final Stream<AndroidCaptureSetupState> changes = _events
      .receiveBroadcastStream()
      .map((event) => _decode(Map<String, Object?>.from(event as Map)));

  @override
  Future<AndroidCaptureSetupState> state() => _state('state');

  @override
  Future<AndroidCaptureSetupState> requestNotifications() =>
      _state('requestNotifications');

  @override
  Future<bool> requestBatteryExemption() async =>
      await _channel.invokeMethod<bool>('requestBatteryExemption') ?? false;

  @override
  Future<bool> openShizuku() async =>
      await _channel.invokeMethod<bool>('openShizuku') ?? false;

  @override
  Future<AndroidCaptureSetupState> applyShizukuGrants() =>
      _state('applyShizukuGrants');

  @override
  Future<AndroidCaptureSetupState> startCapture() => _state('startCapture');

  @override
  Future<AndroidCaptureSetupState> stopCapture() => _state('stopCapture');

  @override
  Future<AndroidCaptureSetupState> setCaptureMethod(
    AndroidBackgroundCaptureMethod method,
  ) async {
    final raw = await _channel.invokeMapMethod<String, Object?>(
      'setCaptureMethod',
      {'method': method.wireName},
    );
    if (raw == null) throw StateError('Android capture state is unavailable.');
    return _decode(raw);
  }

  @override
  Future<bool> requestOverlayPermission() async =>
      await _channel.invokeMethod<bool>('requestOverlayPermission') ?? false;

  // Android reports an unsettled intake change as an error, not a false result.
  static const _intakeRefusals = {
    'capture_admission_refused',
    'capture_drain_failed',
  };

  @override
  Future<bool> setForegroundCaptureEnabled(bool enabled) async {
    try {
      return await _channel.invokeMethod<bool>('setForegroundCaptureEnabled', {
            'enabled': enabled,
          }) ??
          false;
    } on PlatformException catch (error) {
      if (_intakeRefusals.contains(error.code)) return false;
      rethrow;
    }
  }

  Future<AndroidCaptureSetupState> _state(String method) async {
    final raw = await _channel.invokeMapMethod<String, Object?>(method);
    if (raw == null) throw StateError('Android capture state is unavailable.');
    return _decode(raw);
  }

  static AndroidCaptureSetupState _decode(Map<String, Object?> raw) {
    final shizuku = Map<String, Object?>.from(
      raw['shizuku'] as Map<Object?, Object?>? ?? const {},
    );
    return AndroidCaptureSetupState(
      packageName: raw['packageName'] as String? ?? '',
      privilegedGrants: raw['privilegedGrants'] as bool? ?? false,
      captureMethod: AndroidBackgroundCaptureMethod.fromWire(
        raw['captureMethod'] as String?,
      ),
      overlayGranted: raw['overlayGranted'] as bool? ?? false,
      notificationGranted: raw['notificationGranted'] as bool? ?? false,
      batteryExempt: raw['batteryExempt'] as bool? ?? false,
      captureEnabled: raw['captureEnabled'] as bool? ?? false,
      serviceRunning: raw['serviceRunning'] as bool? ?? false,
      lastCaptureAtMs: (raw['lastCaptureAtMs'] as num?)?.toInt() ?? 0,
      observedAtMs: (raw['observedAtMs'] as num?)?.toInt() ?? 0,
      shizuku: AndroidShizukuState(
        supported: shizuku['supported'] as bool? ?? false,
        installed: shizuku['installed'] as bool? ?? false,
        running: shizuku['running'] as bool? ?? false,
        permission: shizuku['permission'] as bool? ?? false,
      ),
      adbCommands: List<String>.unmodifiable(
        (raw['adbCommands'] as List<Object?>? ?? const []).whereType<String>(),
      ),
      access: AndroidAccessCompanionState.fromWire(raw['access']),
    );
  }
}
