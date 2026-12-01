import 'package:copypaste_flutter/features/onboarding/controller/onboarding_controller.dart';
import 'dart:async';

import 'package:copypaste_flutter/features/onboarding/controller/macos_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/repository/onboarding_store.dart';
import 'package:copypaste_flutter/platform/macos/macos_setup_gateway.dart';
import 'package:copypaste_flutter/platform/startup/launch_at_login.dart';
import 'package:flutter_test/flutter_test.dart';

import 'onboarding_test_support.dart';

void main() {
  test(
    'missing Login Item records remain available for registration',
    () async {
      final setup = _FakeMacosSetupGateway(
        status: MacosLoginItemStatus.notFound,
      );
      final controller = _controller(setup: setup);
      addTearDown(controller.dispose);
      await controller.initialize();

      expect(controller.macos.launchAtLoginAvailable, isTrue);
      expect(controller.macos.launchAtLogin, isTrue);
      await controller.macos.refresh();
      expect(controller.macos.launchAtLogin, isTrue);
      await controller.showSetup();
      await controller.continueFromSetup();

      expect(setup.launchAtLoginValues, [true]);
      expect(controller.macos.startupStatus, LaunchAtLoginStatus.enabled);
      expect(controller.noticeMessage, isNull);
    },
  );

  test('switch applies changes before Continue and survives refresh', () async {
    final setup = _FakeMacosSetupGateway(status: MacosLoginItemStatus.enabled);
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    await controller.macos.setLaunchAtLogin(false);
    expect(setup.launchAtLoginValues, [false]);
    expect(controller.macos.launchAtLogin, isFalse);
    await controller.macos.refresh();
    expect(controller.macos.launchAtLogin, isFalse);

    await controller.macos.setLaunchAtLogin(true);
    expect(setup.launchAtLoginValues, [false, true]);
    expect(controller.macos.launchAtLogin, isTrue);
    expect(controller.step, OnboardingStep.setup);
  });

  test('completed onboarding reflects a missing Login Item record', () async {
    final controller = _controller(
      store: MemoryOnboardingStore(complete: true),
      setup: _FakeMacosSetupGateway(status: MacosLoginItemStatus.notFound),
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(controller.macos.launchAtLogin, isFalse);
    expect(controller.macos.launchAtLoginAvailable, isTrue);
    await controller.macos.setLaunchAtLogin(true);
    expect(controller.macos.launchAtLogin, isTrue);
  });

  test('completed onboarding stays complete when system reads fail', () async {
    final controller = _controller(
      store: MemoryOnboardingStore(complete: true),
      setup: _FakeMacosSetupGateway(failAccessibilityRead: true),
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(controller.complete, isTrue);
    expect(controller.errorMessage, isNotNull);
  });

  test('refresh reflects a Login Item disabled outside CopyPaste', () async {
    final setup = _FakeMacosSetupGateway(status: MacosLoginItemStatus.enabled);
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    setup.status = MacosLoginItemStatus.notRegistered;

    await controller.macos.refresh();

    expect(controller.macos.launchAtLogin, isFalse);
  });

  test('failed switch update restores the confirmed system state', () async {
    final setup = _FakeMacosSetupGateway(
      status: MacosLoginItemStatus.notFound,
      failLaunchAtLoginUpdate: true,
    );
    final controller = _controller(
      store: MemoryOnboardingStore(complete: true),
      setup: setup,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    await controller.macos.setLaunchAtLogin(true);

    expect(controller.macos.launchAtLogin, isFalse);
    expect(controller.busy, isFalse);
    expect(controller.noticeMessage, contains('could not be updated'));
  });

  test(
    'switch reports required approval and locks concurrent actions',
    () async {
      final setup = _FakeMacosSetupGateway();
      final controller = _controller(
        store: MemoryOnboardingStore(complete: true),
        setup: setup,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      final update = Completer<MacosLoginItemStatus>();
      setup.pendingUpdate = update.future;

      final enabling = controller.macos.setLaunchAtLogin(true);
      expect(controller.busy, isTrue);
      expect(await controller.continueFromSetup(), isFalse);
      await controller.macos.setLaunchAtLogin(false);
      expect(setup.launchAtLoginValues, [true]);
      update.complete(MacosLoginItemStatus.requiresApproval);
      await enabling;

      expect(controller.busy, isFalse);
      expect(controller.macos.launchAtLogin, isTrue);
      expect(controller.macos.loginItemNeedsAttention, isTrue);
      expect(controller.noticeMessage, contains('requires approval'));
    },
  );

  test(
    'fresh onboarding starts at Welcome with Start at login enabled',
    () async {
      final controller = _controller();
      addTearDown(controller.dispose);

      await controller.initialize();

      expect(controller.initialized, isTrue);
      expect(controller.complete, isFalse);
      expect(controller.step, OnboardingStep.welcome);
      expect(controller.macos.launchAtLogin, isTrue);
    },
  );

  test('Accessibility can still be enabled from Setup', () async {
    final setup = _FakeMacosSetupGateway();
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    setup.accessibility = true;
    await controller.macos.requestAccessibility();

    expect(controller.macos.accessibilityGranted, isTrue);
  });

  test('development builds do not block on Start at login', () async {
    final setup = _FakeMacosSetupGateway(
      status: MacosLoginItemStatus.developmentUnavailable,
    );
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    expect(controller.macos.launchAtLogin, isFalse);
    expect(controller.macos.launchAtLoginAvailable, isFalse);
    expect(await controller.continueFromSetup(), isTrue);
    expect(controller.step, OnboardingStep.ready);
  });

  test(
    'Accessibility is optional while Start at login still applies',
    () async {
      final setup = _FakeMacosSetupGateway();
      final controller = _controller(setup: setup);
      addTearDown(controller.dispose);
      await controller.initialize();
      unawaited(controller.showSetup());

      expect(controller.canContinue, isTrue);
      expect(await controller.continueFromSetup(), isTrue);
      expect(controller.step, OnboardingStep.ready);
      expect(setup.launchAtLoginValues, [true]);
    },
  );

  test(
    'completed onboarding stays complete when Accessibility is revoked',
    () async {
      final store = MemoryOnboardingStore(complete: true);
      final controller = _controller(store: store);
      addTearDown(controller.dispose);

      await controller.initialize();

      expect(controller.complete, isTrue);
    },
  );

  test('finish persists completion after the Sync step', () async {
    final store = MemoryOnboardingStore();
    final setup = _FakeMacosSetupGateway(accessibility: true);
    final controller = _controller(store: store, setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());
    await controller.continueFromSetup();

    expect(await controller.finish(), isTrue);
    expect(store.complete, isTrue);
    expect(controller.complete, isTrue);
  });

  test('Login Item approval is reported without blocking onboarding', () async {
    final setup = _FakeMacosSetupGateway(
      accessibility: true,
      statusAfterUpdate: MacosLoginItemStatus.requiresApproval,
    );
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    expect(await controller.continueFromSetup(), isTrue);
    expect(controller.step, OnboardingStep.ready);
    expect(controller.errorMessage, isNull);
    expect(controller.noticeMessage, contains('requires approval'));
  });

  test('Login Item update errors do not block onboarding', () async {
    final setup = _FakeMacosSetupGateway(
      accessibility: true,
      failLaunchAtLoginUpdate: true,
    );
    final controller = _controller(setup: setup);
    addTearDown(controller.dispose);
    await controller.initialize();
    unawaited(controller.showSetup());

    expect(await controller.continueFromSetup(), isTrue);
    expect(controller.step, OnboardingStep.ready);
    expect(controller.errorMessage, isNull);
    expect(controller.noticeMessage, contains('continue without it'));
  });
}

OnboardingController _controller({
  OnboardingStore? store,
  _FakeMacosSetupGateway? setup,
}) {
  return macosOnboarding(
    store: store ?? MemoryOnboardingStore(),
    setup: setup ?? _FakeMacosSetupGateway(),
  );
}

class _FakeMacosSetupGateway implements MacosSetupGateway {
  _FakeMacosSetupGateway({
    this.accessibility = false,
    this.status = MacosLoginItemStatus.notRegistered,
    this.statusAfterUpdate = MacosLoginItemStatus.enabled,
    this.failLaunchAtLoginUpdate = false,
    this.failAccessibilityRead = false,
  });

  bool accessibility;
  MacosLoginItemStatus status;
  MacosLoginItemStatus statusAfterUpdate;
  bool failLaunchAtLoginUpdate;
  bool failAccessibilityRead;
  final List<bool> launchAtLoginValues = [];
  int openSettingsCalls = 0;
  Future<MacosLoginItemStatus>? pendingUpdate;

  @override
  Future<bool> accessibilityGranted() async {
    if (failAccessibilityRead) throw StateError('Accessibility read failed.');
    return accessibility;
  }

  @override
  Future<MacosLoginItemStatus> loginItemStatus() async => status;

  @override
  Future<void> openLoginItemsSettings() async {
    openSettingsCalls += 1;
  }

  @override
  Future<bool> requestAccessibility() async => accessibility;

  @override
  Future<MacosLoginItemStatus> setLaunchAtLogin(bool enabled) async {
    if (failLaunchAtLoginUpdate) {
      throw StateError('Login Item update failed.');
    }
    launchAtLoginValues.add(enabled);
    if (pendingUpdate case final update?) return status = await update;
    if (status == MacosLoginItemStatus.developmentUnavailable) return status;
    status = enabled ? statusAfterUpdate : MacosLoginItemStatus.notRegistered;
    return status;
  }
}

extension on OnboardingController {
  MacosOnboardingSetup get macos => setup as MacosOnboardingSetup;
}
