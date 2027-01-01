import 'package:copypaste_flutter/app/shell/macos_window_header.dart';
import 'package:copypaste_flutter/features/devices/devices.dart';
import 'package:copypaste_flutter/features/onboarding/controller/devices_onboarding_pairing.dart';
import 'package:copypaste_flutter/features/onboarding/controller/macos_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/controller/onboarding_controller.dart';
import 'package:copypaste_flutter/features/onboarding/repository/onboarding_store.dart';
import 'package:copypaste_flutter/features/onboarding/view/onboarding_screen.dart';
import 'package:copypaste_flutter/platform/desktop/global_shortcut.dart';
import 'package:copypaste_flutter/platform/macos/macos_setup_gateway.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'onboarding_test_support.dart';

const _firstDevice = ValueKey<String>('onboarding-first-device');
const _pairDevice = ValueKey<String>('onboarding-pair-device');
const _shortcut = DesktopShortcut(
  key: PhysicalKeyboardKey.f6,
  modifiers: [DesktopShortcutModifier.meta],
);

void main() {
  testWidgets('missing Login Item record can be enabled from the switch', (
    tester,
  ) async {
    final setup = _ScreenMacosSetupGateway()
      ..status = MacosLoginItemStatus.notFound;
    final controller = macosOnboarding(
      store: MemoryOnboardingStore(),
      setup: setup,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final macos = controller.setup as MacosOnboardingSetup;
    await macos.setLaunchAtLogin(false);
    setup.status = MacosLoginItemStatus.notFound;
    await macos.refresh();
    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(controller: controller, onFinished: () async {}),
      ),
    );

    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNotNull);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(setup.status, MacosLoginItemStatus.enabled);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(controller.step, OnboardingStep.setup);
  });

  testWidgets('runs Setup, then Devices, and finishes on Later', (
    tester,
  ) async {
    final controller = macosOnboarding(
      store: MemoryOnboardingStore(),
      setup: _ScreenMacosSetupGateway(),
      offersSpace: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    var finishCalls = 0;

    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(
          controller: controller,
          onFinished: () async {
            finishCalls += 1;
          },
        ),
      ),
    );

    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('Set up your Mac'), findsOneWidget);
    // Step 1 says how copies are kept and why the permission is asked.
    expect(
      find.byKey(const ValueKey<String>('onboarding-trust-line')),
      findsOneWidget,
    );
    expect(find.text('Accessibility'), findsOneWidget);
    expect(
      find.text('Optional. Pastes into the app you were using.'),
      findsOneWidget,
    );
    expect(find.text('Start at login'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.text('Open Quick Paste'), findsNothing);
    expect(find.widgetWithText(Button, 'Back'), findsNothing);
    await tester.tap(find.widgetWithText(Button, 'Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Your devices'), findsOneWidget);
    expect(
      find.text(
        'Sync your clipboard between your own devices. '
        'Everything stays encrypted.',
      ),
      findsOneWidget,
    );
    expect(find.text('This is my first device'), findsOneWidget);
    expect(find.text('Pair others later from Devices.'), findsOneWidget);
    expect(find.text('Pair with another device'), findsOneWidget);
    expect(find.text('CopyPaste is already on it.'), findsOneWidget);
    expect(find.widgetWithText(Button, 'Back'), findsOneWidget);
    expect(finishCalls, 0);
    await tester.tap(find.widgetWithText(Button, 'Later'));
    await tester.pumpAndSettle();

    expect(finishCalls, 1);
    expect(controller.complete, isTrue);
  });

  testWidgets('the first device choice finishes without pairing', (
    tester,
  ) async {
    final events = <String>[];
    final controller = await _pumpDevicesStep(tester, events);

    await tester.ensureVisible(find.byKey(_firstDevice));
    await tester.tap(find.byKey(_firstDevice));
    await tester.pumpAndSettle();

    expect(controller.complete, isTrue);
    expect(events, ['finished']);
  });

  testWidgets('the pair choice finishes and hands pairing to Devices', (
    tester,
  ) async {
    final events = <String>[];
    final controller = await _pumpDevicesStep(tester, events);

    await tester.ensureVisible(find.byKey(_pairDevice));
    await tester.tap(find.byKey(_pairDevice));
    await tester.pumpAndSettle();

    expect(controller.complete, isTrue);
    expect(events, ['finished', 'handOff']);
  });

  testWidgets('pairing in the tour finishes it without a press', (
    tester,
  ) async {
    final events = <String>[];
    final pairing = FakeOnboardingPairing();
    final controller = await _pumpDevicesStep(tester, events, pairing: pairing);

    await tester.ensureVisible(find.byKey(_pairDevice));
    await tester.tap(find.byKey(_pairDevice));
    await tester.pumpAndSettle();
    expect(controller.pairingOpen, isTrue);
    expect(events, isEmpty);

    pairing.emit(OnboardingPairingPhase.paired);
    await tester.pumpAndSettle();

    expect(controller.complete, isTrue);
    expect(events, ['finished']);
  });

  testWidgets('a refused join is reported in the tour', (tester) async {
    final devices = DevicesController(
      gateway: _RefusingDevicesGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(devices.dispose);
    await _pumpDevicesStep(
      tester,
      [],
      pairing: DevicesOnboardingPairing(devices),
      devices: devices,
    );
    await tester.ensureVisible(find.byKey(_pairDevice));
    await tester.tap(find.byKey(_pairDevice));
    await tester.pumpAndSettle();

    await devices.joinFromProtectedInput(code: 'A1B2C3D4', address: '');
    await tester.pumpAndSettle();

    expect(find.text('Pairing failed'), findsOneWidget);
    expect(find.text(devices.errorMessage!), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('submit-pairing-code')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle(const Duration(seconds: 30));
  });

  testWidgets('the pairing decision opens in view', (tester) async {
    final devices = DevicesController(
      gateway: _ConfirmingDevicesGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(devices.dispose);
    await _pumpDevicesStep(
      tester,
      [],
      pairing: DevicesOnboardingPairing(devices),
      devices: devices,
    );
    await tester.ensureVisible(find.byKey(_pairDevice));
    await tester.tap(find.byKey(_pairDevice));
    await tester.pumpAndSettle();

    await devices.joinFromProtectedInput(code: 'A1B2C3D4', address: 'a:1');
    await tester.pumpAndSettle();

    expect(find.text('Confirm').hitTestable(), findsOneWidget);
  });

  testWidgets('Setup teaches the Quick Paste shortcut', (tester) async {
    final controller = macosOnboarding(
      store: MemoryOnboardingStore(),
      setup: _ScreenMacosSetupGateway(),
      quickPasteShortcut: () async => _shortcut,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(controller: controller, onFinished: () async {}),
      ),
    );

    expect(find.text('Open Quick Paste'), findsOneWidget);
    expect(find.text('From any app'), findsOneWidget);
    expect(find.byType(KeyboardDisplay), findsOneWidget);
    expect(find.byType(KeyboardKeyDisplay), findsNWidgets(2));
  });

  testWidgets('fits the minimum desktop size with enlarged text', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(const Size(360, 480));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    final setup = _ScreenMacosSetupGateway(accessibility: true);
    final controller = macosOnboarding(
      store: MemoryOnboardingStore(),
      setup: setup,
      offersSpace: true,
      quickPasteShortcut: () async => _shortcut,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(controller: controller, onFinished: () async {}),
      ),
    );
    expect(find.byType(KeyboardDisplay), findsOneWidget);
    expect(tester.takeException(), isNull);

    await controller.continueFromSetup();
    await tester.pump();
    expect(controller.step, OnboardingStep.space);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Setup shows pending Login Item approval once', (tester) async {
    final setup = _ScreenMacosSetupGateway(
      accessibility: true,
      statusAfterUpdate: MacosLoginItemStatus.requiresApproval,
    );
    final controller = macosOnboarding(
      store: MemoryOnboardingStore(),
      setup: setup,
      offersSpace: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(controller: controller, onFinished: () async {}),
      ),
    );
    await tester.tap(find.widgetWithText(Button, 'Continue'));
    await tester.pumpAndSettle();

    expect(controller.step, OnboardingStep.space);
    expect(find.text('Optional setup needs attention'), findsOneWidget);
    expect(find.widgetWithText(Button, 'Open Settings'), findsNothing);
    await tester.tap(find.widgetWithText(Button, 'Back'));
    await tester.pumpAndSettle();

    expect(controller.step, OnboardingStep.setup);
    expect(find.byType(Alert), findsOneWidget);
    expect(find.text('Login Item approval is required'), findsOneWidget);
    expect(find.widgetWithText(Button, 'Open Settings'), findsOneWidget);
  });

  testWidgets('uses the unified header when macOS owns the title bar', (
    tester,
  ) async {
    final controller = macosOnboarding(
      store: MemoryOnboardingStore(),
      setup: _ScreenMacosSetupGateway(),
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(
          controller: controller,
          onFinished: () async {},
          unifiedTitleBar: true,
        ),
      ),
    );

    expect(find.byType(MacosWindowHeader), findsOneWidget);
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('Set up CopyPaste'), findsOneWidget);
  });
}

/// Shows the tour on its Devices step; [events] records how it was left.
Future<OnboardingController> _pumpDevicesStep(
  WidgetTester tester,
  List<String> events, {
  OnboardingPairing? pairing,
  DevicesController? devices,
}) async {
  final controller = macosOnboarding(
    store: MemoryOnboardingStore(),
    setup: _ScreenMacosSetupGateway(),
    offersSpace: true,
  )..attachPairing(pairing);
  addTearDown(controller.dispose);
  await controller.initialize();
  expect(await controller.continueFromSetup(), isTrue);
  await tester.pumpWidget(
    ShadcnApp(
      home: OnboardingScreen(
        controller: controller,
        onFinished: () async => events.add('finished'),
        onPairingHandOff: () => events.add('handOff'),
        devices: devices,
      ),
    ),
  );
  expect(find.text('Your devices'), findsOneWidget);
  return controller;
}

class _RefusingDevicesGateway extends Fake implements DevicesGateway {
  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<DevicesPairingSession> joinFromProtectedInput({
    required String code,
    required String address,
  }) async => throw StateError('refused');
}

class _ConfirmingDevicesGateway extends Fake implements DevicesGateway {
  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<DevicesPairingSession> joinFromProtectedInput({
    required String code,
    required String address,
  }) async => _ConfirmingSession();
}

class _ConfirmingSession extends Fake implements DevicesPairingSession {
  @override
  PairingCeremony get ceremony => const PairingCeremony(
    state: PairingState.awaitingConfirmation,
    id: 'join',
    peerName: 'Laptop',
  );

  @override
  Stream<PairingCeremony> get updates => const Stream.empty();

  @override
  Future<String> revealSas() async => '104749';

  @override
  Future<void> cancel() async {}

  @override
  Future<void> dispose() async {}
}

class _CaptureProtection implements PairingCaptureProtection {
  @override
  Future<bool> setEnabled(bool enabled) async => true;
}

class _ScreenMacosSetupGateway implements MacosSetupGateway {
  _ScreenMacosSetupGateway({
    this.accessibility = false,
    this.statusAfterUpdate = MacosLoginItemStatus.enabled,
  });

  bool accessibility;
  MacosLoginItemStatus status = MacosLoginItemStatus.notRegistered;
  MacosLoginItemStatus statusAfterUpdate;

  @override
  Future<bool> accessibilityGranted() async => accessibility;

  @override
  Future<MacosLoginItemStatus> loginItemStatus() async => status;

  @override
  Future<void> openLoginItemsSettings() async {}

  @override
  Future<bool> requestAccessibility() async => accessibility;

  @override
  Future<MacosLoginItemStatus> setLaunchAtLogin(bool enabled) async {
    status = enabled ? statusAfterUpdate : MacosLoginItemStatus.notRegistered;
    return status;
  }
}
