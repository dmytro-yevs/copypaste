import 'dart:async';

import 'package:copypaste_flutter/features/onboarding/controller/onboarding_controller.dart';
import 'package:copypaste_flutter/features/onboarding/controller/onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/repository/onboarding_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'onboarding_test_support.dart';

void main() {
  test(
    'versioned store preserves every existing desktop preference key',
    () async {
      final preferences = _Preferences();
      for (final platform in OnboardingPlatform.values) {
        final key = 'onboarding.${platform.name}.version';
        final store = SharedPreferencesOnboardingStore(
          platform: platform,
          preferences: preferences,
        );
        expect(await store.isComplete(), isFalse);
        await store.markComplete();
        expect(preferences.values[key], 1);
        expect(await store.isComplete(), isTrue);
        final next = SharedPreferencesOnboardingStore(
          platform: platform,
          currentVersion: 2,
          preferences: preferences,
        );
        expect(await next.isComplete(), isFalse);
        await next.markComplete();
        expect(preferences.values[key], 2);
      }
      expect(
        preferences.values.keys,
        unorderedEquals([
          'onboarding.macos.version',
          'onboarding.windows.version',
          'onboarding.linux.version',
        ]),
      );
    },
  );

  test(
    'completion serializes persistence and retries only after an actual failure',
    () async {
      final setup = _Setup();
      final controller = await _atSpace(setup: setup);
      final pending = Completer<void>();
      setup.persist = () => pending.future;
      final first = controller.finish();
      expect(controller.busy, isTrue);
      setup.persist = () async => fail('duplicate persistence');
      expect(await controller.finish(), isFalse);
      pending.completeError(StateError('storage failed'));
      expect(await first, isFalse);
      expect(controller.complete, isFalse);
      expect(controller.errorMessage, isNotNull);
      setup.persist = () async {};
      expect(await controller.finish(), isTrue);
      expect(controller.complete, isTrue);
      expect(controller.errorMessage, isNull);
      controller.dispose();
    },
  );

  test(
    'late completion after disposal never completes the setup flow',
    () async {
      final setup = _Setup();
      final controller = await _atSpace(setup: setup);
      final pending = Completer<void>();
      setup.persist = () => pending.future;
      final result = controller.finish();
      controller.dispose();
      pending.complete();
      expect(await result, isFalse);
      expect(controller.complete, isFalse);
    },
  );

  test(
    'without a space step, continuing from setup completes onboarding',
    () async {
      final setup = _Setup();
      final controller = OnboardingController(setup: setup);
      addTearDown(controller.dispose);
      await controller.initialize();
      expect(controller.step, OnboardingStep.setup);
      expect(await controller.finish(), isFalse);

      setup.persist = () async => throw StateError('storage failed');
      expect(await controller.continueFromSetup(), isFalse);
      expect(controller.complete, isFalse);
      expect(controller.errorMessage, isNotNull);

      setup.persist = () async {};
      expect(await controller.continueFromSetup(), isTrue);
      expect(controller.complete, isTrue);
    },
  );

  test(
    'visible setup refreshes on resume or follows the change stream',
    () async {
      final refreshing = _Setup();
      final flow = OnboardingController(setup: refreshing, offersSpace: true);
      addTearDown(flow.dispose);
      await flow.initialize();
      flow.setAttached(true);
      flow.setForeground(false);
      flow.setForeground(true);
      expect(refreshing.refreshes, 1);
      await flow.continueFromSetup();
      flow.setForeground(false);
      flow.setForeground(true);
      expect(refreshing.refreshes, 1, reason: 'Devices is not the setup step.');

      final streaming = _Setup(monitorsChanges: true);
      final monitored = OnboardingController(
        setup: streaming,
        offersSpace: true,
      );
      addTearDown(monitored.dispose);
      await monitored.initialize();
      monitored.setAttached(true);
      expect(streaming.monitoring, isTrue);
      monitored.setForeground(false);
      expect(streaming.monitoring, isFalse);
      monitored.setForeground(true);
      expect(streaming.monitoring, isTrue);
      expect(streaming.refreshes, 0);
      await monitored.continueFromSetup();
      expect(streaming.monitoring, isFalse);
      monitored.showPreviousStep();
      await pumpEventQueue();
      expect(streaming.monitoring, isTrue);
    },
  );

  test('the space step goes back to setup and completes when left', () async {
    final controller = await _atSpace();
    addTearDown(controller.dispose);
    expect(controller.canGoBack, isTrue);
    controller.showPreviousStep();
    expect(controller.step, OnboardingStep.setup);
    expect(controller.canGoBack, isFalse);
    expect(await controller.continueFromSetup(), isTrue);
    expect(controller.step, OnboardingStep.space);
    expect(await controller.finish(), isTrue);
    expect(controller.complete, isTrue);
    expect(controller.handsOffPairing, isFalse);
  });

  test('pairing without a ceremony in the tour is handed to Devices', () async {
    final controller = await _atSpace();
    addTearDown(controller.dispose);
    await controller.pair();
    expect(controller.complete, isTrue);
    expect(controller.handsOffPairing, isTrue);
  });

  group('inline pairing', () {
    late FakeOnboardingPairing pairing;
    late OnboardingController controller;

    setUp(() async {
      pairing = FakeOnboardingPairing();
      controller = await _atSpace(pairing: pairing);
    });
    tearDown(() => controller.dispose());

    test('pairing in the tour completes onboarding', () async {
      await controller.pair();
      expect(pairing.opened, 1);
      expect(controller.step, OnboardingStep.space);
      expect(controller.pairingOpen, isTrue);

      await controller.useJoinMethod(OnboardingJoinMethod.qr);
      expect(controller.joinMethod, OnboardingJoinMethod.qr);

      pairing.emit(OnboardingPairingPhase.paired);
      await pumpEventQueue();
      expect(controller.pairingOpen, isFalse);
      expect(controller.complete, isTrue);
      expect(controller.handsOffPairing, isFalse);
      expect(pairing.closes, 1);
    });

    test('a failed or unavailable ceremony returns with a notice', () async {
      await controller.pair();
      pairing.emit(OnboardingPairingPhase.failed);
      expect(controller.pairingOpen, isTrue);

      await controller.leavePairing();
      expect(controller.pairingOpen, isFalse);
      expect(controller.step, OnboardingStep.space);
      expect(controller.pairingInterrupted, isTrue);
      expect(pairing.closes, 1);

      pairing
        ..opens = false
        ..errorMessage = 'Protection unavailable';
      await controller.pair();
      expect(controller.pairingOpen, isFalse);
      expect(controller.pairingIssue, 'Protection unavailable');

      expect(await controller.finish(), isTrue);
    });

    test('Back leaves the ceremony and Later completes without it', () async {
      await controller.pair();
      controller.showPreviousStep();
      await pumpEventQueue();
      expect(controller.pairingOpen, isFalse);
      expect(controller.step, OnboardingStep.space);
      expect(controller.pairingInterrupted, isFalse);
      expect(controller.complete, isFalse);

      await controller.pair();
      expect(controller.pairingOpen, isTrue);
      await controller.skipPairing();
      expect(controller.complete, isTrue);
      expect(controller.handsOffPairing, isFalse);
      expect(pairing.closes, 2);
    });
  });
}

Future<OnboardingController> _atSpace({
  _Setup? setup,
  FakeOnboardingPairing? pairing,
}) async {
  final controller = OnboardingController(
    setup: setup ?? _Setup(),
    offersSpace: true,
  )..attachPairing(pairing);
  await controller.initialize();
  expect(await controller.continueFromSetup(), isTrue);
  expect(controller.step, OnboardingStep.space);
  return controller;
}

class _Setup extends OnboardingSetup {
  _Setup({this.monitorsChanges = false});

  @override
  final bool monitorsChanges;
  Future<void> Function() persist = () async {};
  int refreshes = 0;
  bool monitoring = false;

  @override
  String get platformLabel => 'Test';

  @override
  Future<OnboardingResume> restore() async => OnboardingResume.start;

  @override
  Future<bool> apply() async => true;

  @override
  Future<void> persistCompletion() => persist();

  @override
  Future<void> refresh() async => refreshes++;

  @override
  void setMonitoring(bool enabled) => monitoring = enabled;
}

class _Preferences implements SharedPreferencesAsync {
  final values = <String, int>{};
  @override
  Future<int?> getInt(String key) async => values[key];
  @override
  Future<void> setInt(String key, int value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
