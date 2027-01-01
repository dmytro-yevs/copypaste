import 'package:copypaste_flutter/features/onboarding/controller/android_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/controller/linux_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/controller/macos_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/controller/onboarding_controller.dart';
import 'package:copypaste_flutter/features/onboarding/controller/onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/controller/windows_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/repository/android_onboarding_store.dart';
import 'package:copypaste_flutter/features/onboarding/repository/onboarding_store.dart';
import 'package:copypaste_flutter/platform/android/android_capture_setup_gateway.dart';
import 'package:copypaste_flutter/platform/macos/macos_setup_gateway.dart';
import 'package:copypaste_flutter/platform/permissions/linux_integration.dart';
import 'package:copypaste_flutter/platform/startup/launch_at_login.dart';
import 'package:flutter/foundation.dart';

OnboardingController macosOnboarding({
  required OnboardingStore store,
  required MacosSetupGateway setup,
  bool offersSpace = false,
  QuickPasteShortcutReader? quickPasteShortcut,
}) => OnboardingController(
  setup: MacosOnboardingSetup(
    store: store,
    setup: setup,
    startup: MacosLaunchAtLoginGateway(setup),
    quickPasteShortcut: quickPasteShortcut,
  ),
  offersSpace: offersSpace,
);

OnboardingController windowsOnboarding({
  required OnboardingStore store,
  required LaunchAtLoginGateway startup,
  bool offersSpace = false,
}) => OnboardingController(
  setup: WindowsOnboardingSetup(store: store, startup: startup),
  offersSpace: offersSpace,
);

OnboardingController linuxOnboarding({
  required OnboardingStore store,
  required LinuxIntegrationPort integration,
  bool offersSpace = false,
  QuickPasteShortcutReader? quickPasteShortcut,
  Stream<void>? runtimeChanges,
}) => OnboardingController(
  runtimeChanges: runtimeChanges,
  setup: LinuxOnboardingSetup(
    store: store,
    integration: integration,
    startup: LinuxLaunchAtLoginGateway(integration),
    quickPasteShortcut: quickPasteShortcut,
  ),
  offersSpace: offersSpace,
);

OnboardingController androidOnboarding({
  required AndroidOnboardingStore store,
  required AndroidCaptureSetupGateway setup,
  bool offersSpace = false,
}) => OnboardingController(
  setup: AndroidOnboardingSetup(store: store, setup: setup),
  offersSpace: offersSpace,
);

/// A pairing ceremony that tests drive by hand.
class FakeOnboardingPairing extends ChangeNotifier
    implements OnboardingPairing {
  int opened = 0;
  bool opens = true;
  int closes = 0;

  @override
  OnboardingPairingPhase phase = OnboardingPairingPhase.idle;
  @override
  OnboardingJoinMethod? joinMethod;
  @override
  String? errorMessage;

  @override
  Future<bool> open() async {
    opened++;
    if (!opens) return false;
    phase = OnboardingPairingPhase.inProgress;
    joinMethod = OnboardingJoinMethod.code;
    return true;
  }

  @override
  Future<void> useJoinMethod(OnboardingJoinMethod method) async {
    joinMethod = method;
    notifyListeners();
  }

  @override
  Future<void> close() async {
    closes++;
    phase = OnboardingPairingPhase.idle;
    notifyListeners();
  }

  void emit(OnboardingPairingPhase next) {
    phase = next;
    notifyListeners();
  }
}
