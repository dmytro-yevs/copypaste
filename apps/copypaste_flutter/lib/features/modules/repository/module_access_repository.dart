import '../../../platform/android/android_shizuku_state.dart';

/// Platform access is separate from signed module installation and execution.
class SmsModuleAccessState {
  const SmsModuleAccessState({
    required this.smsAppInstalled,
    required this.smsGranted,
    required this.notificationGranted,
    required this.shizuku,
    required this.adbCommands,
    this.consentAvailable = false,
    this.consentEnabled = false,
    this.consentListening = false,
  });

  /// The separate CopyPaste SMS app, the only holder of SMS access.
  final bool smsAppInstalled;
  final bool smsGranted;
  final bool notificationGranted;
  final AndroidShizukuState shizuku;
  final String adbCommands;

  /// SMS User Consent through Google Play services: one tap and one Allow per
  /// code, with no SMS permission. The default way to get codes.
  final bool consentAvailable;

  /// An SMS module is enabled, so waiting for a code can start.
  final bool consentEnabled;

  /// Android is waiting for the next code, for up to five minutes.
  final bool consentListening;

  /// The CopyPaste SMS companion copies every new code without a tap.
  bool get granted => smsGranted && notificationGranted;

  /// SMS Codes can run: through the companion, or one consented code at a time.
  bool get ready => notificationGranted && (smsGranted || consentAvailable);
}

/// The outcome of applying the enabled SMS modules to native monitoring.
enum SmsMonitoringStatus {
  /// Monitoring matches the enabled SMS modules.
  ready,

  /// The runtime has not reported whether an SMS module is enabled yet.
  unavailable,

  /// An SMS module is enabled, but SMS access is not granted.
  accessMissing,

  /// The system refused to start the monitoring service.
  serviceRefused,
}

abstract interface class ModuleAccessRepository {
  Future<SmsModuleAccessState> smsState();

  /// Native setup changes, published only while a listener is attached.
  Stream<SmsModuleAccessState> get smsChanges;
  Future<SmsModuleAccessState> configureSms();
  Future<SmsModuleAccessState> requestSmsNotifications();

  /// Waits five minutes for the next code; Android asks before sharing it.
  Future<SmsModuleAccessState> waitForSmsCode();
  Future<bool> openShizuku();
  Future<void> installSmsApp();
  Future<SmsMonitoringStatus> synchronize();
}
