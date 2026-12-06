import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/services.dart';

import '../android/android_capture_setup_gateway.dart';
import '../../shared/error_text.dart';
import '../../features/modules/models/module_models.dart';
import '../../features/modules/repository/module_access_repository.dart';

class AndroidModuleAccess implements ModuleAccessRepository {
  const AndroidModuleAccess({
    MethodChannel channel = const MethodChannel(
      'com.copypaste.app/sms_modules',
    ),
    EventChannel events = const EventChannel(
      'com.copypaste.app/sms_modules/state',
    ),
    AndroidCaptureSetupGateway? setup,
  }) : _channel = channel,
       _events = events,
       _setup = setup;
  final MethodChannel _channel;
  final EventChannel _events;
  final AndroidCaptureSetupGateway? _setup;
  static final _defaultSetup = MethodChannelAndroidCaptureSetupGateway();

  @override
  Future<bool> openShizuku() => (_setup ?? _defaultSetup).openShizuku();

  @override
  Future<SmsModuleAccessState> requestSmsNotifications() async {
    await (_setup ?? _defaultSetup).requestNotifications();
    return smsState();
  }

  @override
  Future<SmsModuleAccessState> smsState() => _state('state');
  @override
  Stream<SmsModuleAccessState> get smsChanges => _events
      .receiveBroadcastStream()
      .map((event) => _decode(Map<String, Object?>.from(event as Map)));

  @override
  Future<SmsModuleAccessState> configureSms() => _state('configure');

  @override
  Future<SmsModuleAccessState> waitForSmsCode() async {
    try {
      return _decode(
        await _channel.invokeMapMethod<String, Object?>('waitForCode'),
      );
    } on PlatformException {
      throw ModulesException(AppStrings.current.modulesSmsConsentFailed);
    }
  }

  @override
  Future<void> installSmsApp() async {
    try {
      await _channel.invokeMethod<void>('installCompanion');
    } on PlatformException catch (error) {
      throw ModulesException(
        ErrorText.reason(error) ??
            AppStrings.current.platformSmsAccessConfigureFailed,
      );
    }
  }

  Future<SmsModuleAccessState> _state(String method) async {
    try {
      return _decode(await _channel.invokeMapMethod<String, Object?>(method));
    } on PlatformException catch (error) {
      throw ModulesException(
        ErrorText.reason(error) ??
            AppStrings.current.platformSmsAccessConfigureFailed,
      );
    }
  }

  static SmsModuleAccessState _decode(Map<String, Object?>? value) {
    final shizuku = value?['shizuku'];
    if (value == null ||
        value['smsAppInstalled'] is! bool ||
        value['smsGranted'] is! bool ||
        value['notificationGranted'] is! bool ||
        value['adbCommands'] is! String ||
        shizuku is! Map ||
        [
          'supported',
          'installed',
          'running',
          'permission',
        ].any((key) => shizuku[key] is! bool)) {
      throw ModulesException(AppStrings.current.platformSmsAccessVerifyFailed);
    }
    return SmsModuleAccessState(
      smsAppInstalled: value['smsAppInstalled'] as bool,
      smsGranted: value['smsGranted'] as bool,
      notificationGranted: value['notificationGranted'] as bool,
      shizuku: AndroidShizukuState(
        supported: shizuku['supported'] as bool,
        installed: shizuku['installed'] as bool,
        running: shizuku['running'] as bool,
        permission: shizuku['permission'] as bool,
      ),
      adbCommands: value['adbCommands'] as String,
      consentAvailable: value['consentAvailable'] as bool? ?? false,
      consentEnabled: value['consentEnabled'] as bool? ?? false,
      consentListening: value['consentListening'] as bool? ?? false,
    );
  }

  @override
  Future<SmsMonitoringStatus> synchronize() async =>
      switch (await _channel.invokeMethod<Object?>('synchronize')) {
        'ok' || true => SmsMonitoringStatus.ready,
        'access_missing' => SmsMonitoringStatus.accessMissing,
        'service_refused' => SmsMonitoringStatus.serviceRefused,
        _ => SmsMonitoringStatus.unavailable,
      };
}
