import 'package:copypaste_flutter/features/onboarding/controller/onboarding_controller.dart';
import 'dart:async';

import 'package:copypaste_flutter/features/onboarding/controller/android_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/repository/android_onboarding_store.dart';
import 'package:copypaste_flutter/platform/android/android_capture_setup_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onboarding_test_support.dart';

void main() {
  test('unfinished capture setup resumes after a process restart', () async {
    final store = MemoryAndroidOnboardingStore();
    final first = _controller(store: store);
    await first.initialize();
    unawaited(first.showSetup());
    await Future<void>.delayed(Duration.zero);
    first.dispose();

    final resumed = _controller(store: store);
    addTearDown(resumed.dispose);
    await resumed.initialize();
    expect(resumed.step, OnboardingStep.setup);
    expect(resumed.complete, isFalse);
  });

  test(
    'a fresh background receipt survives a process restart without Shizuku',
    () async {
      final store = MemoryAndroidOnboardingStore();
      final setup = _FakeAndroidCaptureSetupGateway(
        current: _state(
          privilegedGrants: true,
          notificationGranted: true,
          observedAtMs: 20,
          lastCaptureAtMs: 10,
          shizukuInstalled: false,
          shizukuRunning: false,
        ),
      );
      final first = _controller(store: store, setup: setup);
      await first.initialize();
      unawaited(first.showSetup());
      await first.android.beginVerification();
      first.dispose();

      setup.current = _state(
        privilegedGrants: true,
        notificationGranted: true,
        captureEnabled: true,
        serviceRunning: true,
        lastCaptureAtMs: 21,
        shizukuInstalled: false,
        shizukuRunning: false,
      );
      final resumed = _controller(store: store, setup: setup);
      await resumed.initialize();
      expect(resumed.step, OnboardingStep.setup);
      expect(resumed.android.verified, isTrue);
      expect(resumed.android.canContinue, isTrue);
      expect(setup.applyCalls, 0);

      await resumed.continueFromSetup();
      resumed.dispose();
      final completed = _controller(store: store, setup: setup);
      addTearDown(completed.dispose);
      await completed.initialize();
      expect(completed.complete, isTrue);
      expect(setup.applyCalls, 0);
    },
  );

  test(
    'a restored verification baseline still refuses older clipboard saves',
    () async {
      final setup = _FakeAndroidCaptureSetupGateway(
        current: _state(
          privilegedGrants: true,
          notificationGranted: true,
          captureEnabled: true,
          serviceRunning: true,
          lastCaptureAtMs: 15,
        ),
      );
      final controller = _controller(
        store: MemoryAndroidOnboardingStore(
          captureStarted: true,
          verificationBaseline: 20,
        ),
        setup: setup,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      expect(controller.android.verifying, isTrue);
      expect(controller.android.verified, isFalse);
      expect(controller.android.canContinue, isFalse);
    },
  );

  test(
    'completed onboarding stays completed when clipboard intake fails',
    () async {
      final setup = _FakeAndroidCaptureSetupGateway()
        ..foregroundEnabled = false;
      final controller = _controller(
        store: MemoryAndroidOnboardingStore(complete: true),
        setup: setup,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      expect(controller.complete, isTrue);
      expect(controller.errorMessage, contains('could not be enabled'));
    },
  );

  test(
    'saved setup progress survives an unreadable state until it is read',
    () async {
      final setup = _FakeAndroidCaptureSetupGateway()
        ..stateError = StateError('unavailable');
      final controller = _controller(
        store: MemoryAndroidOnboardingStore(captureStarted: true),
        setup: setup,
      );
      addTearDown(controller.dispose);
      addTearDown(setup.events.close);
      await controller.initialize();
      expect(controller.step, OnboardingStep.setup);
      expect(controller.errorMessage, contains('could not read'));

      controller.android.setMonitoring(true);
      await Future<void>.delayed(Duration.zero);
      setup.events.add(_state());
      await Future<void>.delayed(Duration.zero);
      expect(controller.errorMessage, isNull);
    },
  );

  test(
    'a queued older clipboard save cannot verify a new capture attempt',
    () async {
      final setup = _FakeAndroidCaptureSetupGateway(
        current: _state(
          privilegedGrants: true,
          notificationGranted: true,
          lastCaptureAtMs: 10,
          observedAtMs: 20,
        ),
      );
      final controller = _controller(setup: setup);
      addTearDown(controller.dispose);
      await controller.initialize();
      unawaited(controller.showSetup());
      await controller.android.beginVerification();
      setup.current = _state(
        privilegedGrants: true,
        notificationGranted: true,
        captureEnabled: true,
        serviceRunning: true,
        lastCaptureAtMs: 15,
      );
      await controller.android.refresh();
      expect(controller.android.verified, isFalse);
      setup.current = _state(
        privilegedGrants: true,
        notificationGranted: true,
        captureEnabled: true,
        serviceRunning: true,
        lastCaptureAtMs: 21,
      );
      await controller.android.refresh();
      expect(controller.android.verified, isTrue);
    },
  );
  test('observes external permission grants and applies setup once', () async {
    final setup = _FakeAndroidCaptureSetupGateway();
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    addTearDown(setup.events.close);
    await controller.initialize();
    unawaited(controller.showSetup());
    controller.android.setMonitoring(true);
    await Future<void>.delayed(Duration.zero);

    setup.current = _state(shizukuPermission: true);
    setup.events.add(setup.current);
    await Future<void>.delayed(Duration.zero);
    expect(setup.applyCalls, 1);
    expect(controller.android.setupState!.shizuku.permission, isTrue);
    expect(
      controller.errorMessage,
      contains('capture access could not be applied'),
    );

    setup.events.add(setup.current);
    await Future<void>.delayed(Duration.zero);
    expect(setup.applyCalls, 1);
    controller.android.setMonitoring(false);
    expect(setup.events.hasListener, isFalse);
  });

  test(
    'new background receipt verifies automatically and revocation blocks it',
    () async {
      final setup = _FakeAndroidCaptureSetupGateway(
        current: _state(
          privilegedGrants: true,
          notificationGranted: true,
          lastCaptureAtMs: 10,
        ),
      );
      final controller = _controller(setup: setup);
      addTearDown(controller.dispose);
      addTearDown(setup.events.close);
      await controller.initialize();
      unawaited(controller.showSetup());
      controller.android.setMonitoring(true);
      await Future<void>.delayed(Duration.zero);
      await controller.android.beginVerification();

      setup.events.add(
        _state(
          privilegedGrants: true,
          notificationGranted: true,
          captureEnabled: true,
          serviceRunning: true,
          lastCaptureAtMs: 11,
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.android.verified, isTrue);
      expect(controller.android.canContinue, isTrue);

      setup.events.add(_state(lastCaptureAtMs: 11));
      await Future<void>.delayed(Duration.zero);
      expect(controller.android.verified, isFalse);
      expect(controller.android.canContinue, isFalse);
    },
  );
  test(
    'fresh Android onboarding defaults to Full capture with Shizuku',
    () async {
      final controller = _controller();
      addTearDown(controller.dispose);

      await controller.initialize();

      expect(controller.step, OnboardingStep.welcome);
      expect(controller.android.selectedMode, AndroidCaptureMode.full);
      expect(controller.android.mode, AndroidCaptureMode.limited);
      expect(controller.android.method, AndroidCaptureSetupMethod.shizuku);
      expect(controller.android.canContinue, isFalse);
    },
  );

  test('Limited mode can continue without privileged grants', () async {
    final store = MemoryAndroidOnboardingStore();
    final controller = _controller(store: store);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    await controller.android.selectMode(AndroidCaptureMode.limited);
    await controller.continueFromSetup();

    expect(controller.step, OnboardingStep.ready);
    expect(await controller.finish(), isTrue);
    expect(store.complete, isTrue);
    expect(store.mode, AndroidCaptureMode.limited);
  });

  test('Full mode requires a new capture from another app', () async {
    final setup = _FakeAndroidCaptureSetupGateway(
      current: _state(
        privilegedGrants: true,
        notificationGranted: true,
        lastCaptureAtMs: 10,
      ),
    );
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    await controller.android.beginVerification();
    expect(controller.android.verifying, isTrue);
    expect(controller.android.verified, isFalse);
    expect(controller.android.canContinue, isFalse);

    setup.current = _state(
      privilegedGrants: true,
      notificationGranted: true,
      captureEnabled: true,
      serviceRunning: true,
      lastCaptureAtMs: 11,
    );
    await controller.android.refresh();

    expect(controller.android.verified, isTrue);
    expect(controller.android.canContinue, isTrue);
  });

  test('polling verifies a capture with only the overlay permission', () async {
    final setup = _FakeAndroidCaptureSetupGateway(
      current: _state(
        overlayGranted: true,
        notificationGranted: true,
        lastCaptureAtMs: 10,
      ),
    );
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    await controller.android.selectCaptureMethod(
      AndroidBackgroundCaptureMethod.polling,
    );
    await controller.android.beginVerification();
    expect(controller.android.errorMessage, isNull);
    expect(controller.android.verifying, isTrue);

    setup.current = _state(
      captureMethod: AndroidBackgroundCaptureMethod.polling,
      overlayGranted: true,
      notificationGranted: true,
      captureEnabled: true,
      serviceRunning: true,
      lastCaptureAtMs: 11,
    );
    await controller.android.refresh();
    expect(controller.android.verified, isTrue);
  });

  test('Full mode remains blocked when only an older capture exists', () async {
    final setup = _FakeAndroidCaptureSetupGateway(
      current: _state(
        privilegedGrants: true,
        notificationGranted: true,
        lastCaptureAtMs: 10,
      ),
    );
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    await controller.android.beginVerification();
    setup.current = _state(
      privilegedGrants: true,
      notificationGranted: true,
      captureEnabled: true,
      serviceRunning: true,
      lastCaptureAtMs: 10,
    );
    await controller.android.refresh();

    expect(controller.android.verified, isFalse);
    expect(controller.android.canContinue, isFalse);
  });

  test('completed Limited setup can reopen Full capture setup', () async {
    final store = MemoryAndroidOnboardingStore(
      complete: true,
      mode: AndroidCaptureMode.limited,
    );
    final controller = _controller(store: store);
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(await controller.reopenSetup(), isTrue);

    expect(controller.complete, isFalse);
    expect(controller.step, OnboardingStep.setup);
    expect(store.complete, isTrue);
  });

  test('live Full capture overrides a saved Limited choice', () async {
    final setup = _FakeAndroidCaptureSetupGateway(
      current: _state(
        privilegedGrants: true,
        notificationGranted: true,
        captureEnabled: true,
        serviceRunning: true,
        lastCaptureAtMs: 21,
      ),
    );
    final controller = _controller(
      store: MemoryAndroidOnboardingStore(
        complete: true,
        mode: AndroidCaptureMode.limited,
      ),
      setup: setup,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(controller.android.mode, AndroidCaptureMode.full);
    expect(controller.android.selectedMode, AndroidCaptureMode.full);
    expect(controller.android.verified, isTrue);

    setup.current = _state(lastCaptureAtMs: 21);
    await controller.android.refresh();

    expect(controller.android.mode, AndroidCaptureMode.limited);
    expect(controller.android.verified, isFalse);
    expect(controller.android.canContinue, isFalse);
  });

  test('a saved Full choice cannot claim a stopped service is Full', () async {
    final controller = _controller(
      store: MemoryAndroidOnboardingStore(
        complete: true,
        mode: AndroidCaptureMode.full,
      ),
      setup: _FakeAndroidCaptureSetupGateway(
        current: _state(
          privilegedGrants: true,
          notificationGranted: true,
          captureEnabled: true,
          lastCaptureAtMs: 21,
        ),
      ),
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(controller.android.mode, AndroidCaptureMode.limited);
    expect(controller.android.selectedMode, AndroidCaptureMode.limited);
    expect(controller.android.verified, isFalse);
  });

  test('reopening working Full setup preserves completion and proof', () async {
    final store = MemoryAndroidOnboardingStore(
      complete: true,
      verificationBaseline: 20,
    );
    final setup = _FakeAndroidCaptureSetupGateway(
      current: _state(
        privilegedGrants: true,
        notificationGranted: true,
        captureEnabled: true,
        serviceRunning: true,
        lastCaptureAtMs: 21,
      ),
    );
    final controller = _controller(store: store, setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();

    for (var opening = 0; opening < 2; opening++) {
      expect(await controller.reopenSetup(), isTrue);
      expect(controller.step, OnboardingStep.setup);
      expect(controller.android.mode, AndroidCaptureMode.full);
      expect(controller.android.verified, isTrue);
      expect(controller.android.verifying, isFalse);
      expect(controller.android.canContinue, isTrue);
      expect(store.complete, isTrue);
      expect(store.verificationBaseline, 20);
    }
  });

  test('reopening pending setup keeps the fresh receipt requirement', () async {
    final store = MemoryAndroidOnboardingStore(verificationBaseline: 20);
    final setup = _FakeAndroidCaptureSetupGateway(
      current: _state(
        privilegedGrants: true,
        notificationGranted: true,
        captureEnabled: true,
        serviceRunning: true,
        lastCaptureAtMs: 15,
      ),
    );
    final controller = _controller(store: store, setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(await controller.reopenSetup(), isTrue);

    expect(controller.android.verified, isFalse);
    expect(controller.android.verifying, isTrue);
    expect(controller.android.canContinue, isFalse);
    expect(store.verificationBaseline, 20);

    setup.current = _state(
      privilegedGrants: true,
      notificationGranted: true,
      captureEnabled: true,
      serviceRunning: true,
      lastCaptureAtMs: 21,
    );
    await controller.android.refresh();
    expect(controller.android.verified, isTrue);
    expect(controller.android.canContinue, isTrue);
  });
}

OnboardingController _controller({
  AndroidOnboardingStore? store,
  _FakeAndroidCaptureSetupGateway? setup,
}) => androidOnboarding(
  store: store ?? MemoryAndroidOnboardingStore(),
  setup: setup ?? _FakeAndroidCaptureSetupGateway(),
);

AndroidCaptureSetupState _state({
  bool privilegedGrants = false,
  AndroidBackgroundCaptureMethod captureMethod =
      AndroidBackgroundCaptureMethod.logTrigger,
  bool overlayGranted = false,
  bool notificationGranted = false,
  bool batteryExempt = false,
  bool captureEnabled = false,
  bool serviceRunning = false,
  int lastCaptureAtMs = 0,
  int observedAtMs = 0,
  bool shizukuPermission = false,
  bool shizukuInstalled = true,
  bool shizukuRunning = true,
}) => AndroidCaptureSetupState(
  packageName: 'com.copypaste.app',
  privilegedGrants: privilegedGrants,
  captureMethod: captureMethod,
  overlayGranted: overlayGranted,
  notificationGranted: notificationGranted,
  batteryExempt: batteryExempt,
  captureEnabled: captureEnabled,
  serviceRunning: serviceRunning,
  lastCaptureAtMs: lastCaptureAtMs,
  observedAtMs: observedAtMs,
  shizuku: AndroidShizukuState(
    supported: true,
    installed: shizukuInstalled,
    running: shizukuRunning,
    permission: shizukuPermission,
  ),
  adbCommands: const [
    'adb shell pm grant com.copypaste.app android.permission.READ_LOGS',
    'adb shell cmd appops set com.copypaste.app SYSTEM_ALERT_WINDOW allow',
    'adb shell cmd appops set com.copypaste.app RUN_IN_BACKGROUND allow',
    'adb shell cmd appops set com.copypaste.app RUN_ANY_IN_BACKGROUND allow',
    'adb shell am set-inactive com.copypaste.app false',
    'adb shell am set-standby-bucket com.copypaste.app active',
  ],
);

class _FakeAndroidCaptureSetupGateway implements AndroidCaptureSetupGateway {
  _FakeAndroidCaptureSetupGateway({AndroidCaptureSetupState? current})
    : current = current ?? _state();

  AndroidCaptureSetupState current;
  final events = StreamController<AndroidCaptureSetupState>.broadcast();
  int applyCalls = 0;
  bool foregroundEnabled = true;
  Object? stateError;

  @override
  Stream<AndroidCaptureSetupState> get changes => events.stream;

  @override
  Future<AndroidCaptureSetupState> applyShizukuGrants() async {
    applyCalls++;
    return current;
  }

  @override
  Future<bool> openShizuku() async => true;

  @override
  Future<bool> requestBatteryExemption() async => true;

  @override
  Future<AndroidCaptureSetupState> requestNotifications() async => current;

  @override
  Future<bool> setForegroundCaptureEnabled(bool enabled) async =>
      foregroundEnabled;

  @override
  Future<AndroidCaptureSetupState> startCapture() async {
    current = AndroidCaptureSetupState(
      packageName: current.packageName,
      privilegedGrants: current.privilegedGrants,
      captureMethod: current.captureMethod,
      overlayGranted: current.overlayGranted,
      notificationGranted: current.notificationGranted,
      batteryExempt: current.batteryExempt,
      captureEnabled: true,
      serviceRunning: current.serviceRunning,
      lastCaptureAtMs: current.lastCaptureAtMs,
      shizuku: current.shizuku,
      adbCommands: current.adbCommands,
    );
    return current;
  }

  @override
  Future<AndroidCaptureSetupState> state() async {
    final error = stateError;
    if (error != null) throw error;
    return current;
  }

  @override
  Future<AndroidCaptureSetupState> stopCapture() async => current;

  @override
  Future<AndroidCaptureSetupState> setCaptureMethod(
    AndroidBackgroundCaptureMethod method,
  ) async {
    current = _state(
      captureMethod: method,
      privilegedGrants: current.privilegedGrants,
      overlayGranted: current.overlayGranted,
      notificationGranted: current.notificationGranted,
      lastCaptureAtMs: current.lastCaptureAtMs,
    );
    return current;
  }

  @override
  Future<bool> requestOverlayPermission() async => true;
}

extension on OnboardingController {
  AndroidOnboardingSetup get android => setup as AndroidOnboardingSetup;
}
