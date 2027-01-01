import 'dart:async';

import 'package:copypaste_flutter/features/onboarding/controller/onboarding_controller.dart';
import 'package:copypaste_flutter/features/onboarding/controller/linux_onboarding_setup.dart';
import 'package:copypaste_flutter/features/onboarding/repository/onboarding_store.dart';
import 'package:copypaste_flutter/features/onboarding/view/onboarding_screen.dart';
import 'package:copypaste_flutter/platform/desktop/global_shortcut.dart';
import 'package:copypaste_flutter/platform/permissions/linux_integration.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'onboarding_test_support.dart';

void main() {
  test('failed readiness refresh cannot advance using stale success', () async {
    final integration = _Integration(
      const LinuxIntegrationStatus(
        session: LinuxDesktopSession.x11,
        globalShortcuts: true,
        remoteDesktop: LinuxRemoteDesktopState.unsupported,
        companion: LinuxCompanionState.unavailable,
        clipboard: true,
        quickPaste: true,
        screenshotProtection: false,
      ),
    );
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: integration,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(controller.linux.captureReady, isTrue);

    integration.failStatus = true;
    expect(await controller.continueFromSetup(), isFalse);
    expect(controller.step, OnboardingStep.setup);
    expect(controller.errorMessage, contains("Couldn't refresh"));
    expect(await controller.finish(), isFalse);
    expect(controller.complete, isFalse);

    integration.failStatus = false;
    expect(await controller.continueFromSetup(), isTrue);
    expect(controller.complete, isTrue);
    expect(controller.errorMessage, isNull);
  });

  test('setup read before the runtime started is read again', () async {
    const starting = LinuxIntegrationStatus(
      session: LinuxDesktopSession.x11,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.unsupported,
      companion: LinuxCompanionState.unavailable,
      clipboard: false,
      quickPaste: false,
      screenshotProtection: false,
    );
    final integration = _Integration(starting);
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: integration,
      offersSpace: true,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(controller.linux.quickPasteReady, isFalse);

    integration.statusValue = const LinuxIntegrationStatus(
      session: LinuxDesktopSession.x11,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.unsupported,
      companion: LinuxCompanionState.unavailable,
      clipboard: true,
      quickPaste: true,
      screenshotProtection: false,
    );
    controller.attachPairing(FakeOnboardingPairing());
    await pumpEventQueue();

    expect(controller.linux.quickPasteReady, isTrue);
  });

  test('a cause that ends while setup is read does not stay shown', () async {
    const blocked = LinuxIntegrationStatus(
      session: LinuxDesktopSession.x11,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.unsupported,
      companion: LinuxCompanionState.unavailable,
      clipboard: false,
      quickPaste: false,
      screenshotProtection: false,
    );
    final integration = _Integration(blocked);
    final changes = StreamController<void>.broadcast(sync: true);
    addTearDown(changes.close);
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: integration,
      runtimeChanges: changes.stream,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    controller.attachPairing(FakeOnboardingPairing());
    expect(controller.linux.busy, isTrue);
    integration.statusValue = const LinuxIntegrationStatus(
      session: LinuxDesktopSession.x11,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.unsupported,
      companion: LinuxCompanionState.unavailable,
      clipboard: true,
      quickPaste: true,
      screenshotProtection: false,
    );
    changes.add(null);
    await pumpEventQueue();

    expect(controller.linux.captureReady, isTrue);
  });

  test('Wayland setup requires clipboard access from the companion', () async {
    final integration = _Integration(
      const LinuxIntegrationStatus(
        session: LinuxDesktopSession.wayland,
        globalShortcuts: true,
        remoteDesktop: LinuxRemoteDesktopState.consentRequired,
        companion: LinuxCompanionState.unavailable,
        clipboard: false,
        quickPaste: false,
        screenshotProtection: false,
        startAtLogin: false,
        uriRegistered: false,
      ),
    );
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: integration,
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.continueFromSetup();
    expect(controller.step, OnboardingStep.setup);
    expect(controller.complete, isFalse);
    expect(controller.errorMessage, contains('signed GNOME or KDE companion'));

    integration.statusValue = const LinuxIntegrationStatus(
      session: LinuxDesktopSession.wayland,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.active,
      companion: LinuxCompanionState.active,
      clipboard: true,
      quickPaste: true,
      screenshotProtection: false,
      startAtLogin: false,
      uriRegistered: false,
    );
    await controller.continueFromSetup();
    expect(controller.complete, isTrue);
  });

  test('X11 setup requires clipboard availability', () async {
    final integration = _Integration(
      const LinuxIntegrationStatus(
        session: LinuxDesktopSession.x11,
        globalShortcuts: true,
        remoteDesktop: LinuxRemoteDesktopState.unsupported,
        companion: LinuxCompanionState.unavailable,
        clipboard: false,
        quickPaste: true,
        screenshotProtection: false,
      ),
    );
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: integration,
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    await controller.continueFromSetup();

    expect(controller.step, OnboardingStep.setup);
    expect(controller.complete, isFalse);
    expect(
      controller.errorMessage,
      contains('Clipboard access is unavailable'),
    );

    integration.statusValue = const LinuxIntegrationStatus(
      session: LinuxDesktopSession.x11,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.unsupported,
      companion: LinuxCompanionState.unavailable,
      clipboard: true,
      quickPaste: true,
      screenshotProtection: false,
    );
    await controller.continueFromSetup();

    expect(controller.complete, isTrue);
  });

  test(
    'Wayland setup keeps clipboard and Quick Paste readiness separate',
    () async {
      final integration = _Integration(
        const LinuxIntegrationStatus(
          session: LinuxDesktopSession.wayland,
          globalShortcuts: true,
          remoteDesktop: LinuxRemoteDesktopState.active,
          companion: LinuxCompanionState.active,
          clipboard: true,
          quickPaste: false,
          screenshotProtection: false,
        ),
      );
      final controller = linuxOnboarding(
        store: MemoryOnboardingStore(),
        integration: integration,
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      expect(controller.linux.captureReady, isTrue);
      expect(controller.linux.quickPasteReady, isFalse);

      integration.statusValue = const LinuxIntegrationStatus(
        session: LinuxDesktopSession.wayland,
        globalShortcuts: true,
        remoteDesktop: LinuxRemoteDesktopState.active,
        companion: LinuxCompanionState.active,
        clipboard: false,
        quickPaste: true,
        screenshotProtection: false,
      );
      await controller.linux.refresh();

      expect(controller.linux.captureReady, isFalse);
      expect(controller.linux.quickPasteReady, isFalse);
    },
  );

  test(
    'source exclusions cannot pass setup while capture needs a companion',
    () async {
      final integration = _Integration(
        const LinuxIntegrationStatus(
          session: LinuxDesktopSession.wayland,
          globalShortcuts: true,
          remoteDesktop: LinuxRemoteDesktopState.active,
          companion: LinuxCompanionState.active,
          clipboard: true,
          quickPaste: true,
          screenshotProtection: false,
          capabilities: {
            LinuxCapabilityKind.clipboardCapture: LinuxCapabilityStatus(
              state: LinuxCapabilityState.needsCompanion,
              backend: 'linux-wayland-data-control',
              guarantee: LinuxCapabilityGuarantee.none,
            ),
          },
        ),
      );
      final controller = linuxOnboarding(
        store: MemoryOnboardingStore(),
        integration: integration,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      expect(controller.linux.captureReady, isFalse);
    },
  );

  test('refreshes Linux readiness when setup is shown again', () async {
    final integration = _Integration(
      const LinuxIntegrationStatus(
        session: LinuxDesktopSession.wayland,
        globalShortcuts: true,
        remoteDesktop: LinuxRemoteDesktopState.active,
        companion: LinuxCompanionState.active,
        clipboard: true,
        quickPaste: true,
        screenshotProtection: false,
      ),
    );
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: integration,
      offersSpace: true,
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    expect(await controller.continueFromSetup(), isTrue);
    expect(controller.step, OnboardingStep.space);

    integration.statusValue = const LinuxIntegrationStatus(
      session: LinuxDesktopSession.wayland,
      globalShortcuts: true,
      remoteDesktop: LinuxRemoteDesktopState.consentRequired,
      companion: LinuxCompanionState.active,
      clipboard: false,
      quickPaste: false,
      screenshotProtection: false,
    );
    controller.showPreviousStep();
    await pumpEventQueue();

    expect(controller.step, OnboardingStep.setup);
    expect(controller.linux.captureReady, isFalse);
  });

  test(
    'teaches the Quick Paste shortcut only once Quick Paste works',
    () async {
      const shortcut = DesktopShortcut(
        key: PhysicalKeyboardKey.f6,
        modifiers: [DesktopShortcutModifier.meta],
      );
      final integration = _Integration(
        const LinuxIntegrationStatus(
          session: LinuxDesktopSession.wayland,
          globalShortcuts: true,
          remoteDesktop: LinuxRemoteDesktopState.consentRequired,
          companion: LinuxCompanionState.active,
          clipboard: true,
          quickPaste: false,
          screenshotProtection: false,
        ),
      );
      final controller = linuxOnboarding(
        store: MemoryOnboardingStore(),
        integration: integration,
        quickPasteShortcut: () async => shortcut,
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      expect(controller.linux.quickPasteShortcut, isNull);

      integration.statusValue = const LinuxIntegrationStatus(
        session: LinuxDesktopSession.wayland,
        globalShortcuts: true,
        remoteDesktop: LinuxRemoteDesktopState.active,
        companion: LinuxCompanionState.active,
        clipboard: true,
        quickPaste: true,
        screenshotProtection: false,
      );
      await controller.linux.refresh();
      expect(controller.linux.quickPasteShortcut, shortcut);
    },
  );

  testWidgets('Linux setup states the screenshot protection exception', (
    tester,
  ) async {
    final controller = linuxOnboarding(
      store: MemoryOnboardingStore(),
      integration: _Integration(
        const LinuxIntegrationStatus(
          session: LinuxDesktopSession.wayland,
          globalShortcuts: true,
          remoteDesktop: LinuxRemoteDesktopState.consentRequired,
          companion: LinuxCompanionState.unavailable,
          clipboard: false,
          quickPaste: false,
          screenshotProtection: false,
          startAtLogin: false,
          uriRegistered: false,
        ),
      ),
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(controller: controller, onFinished: () async {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Screenshot blocking'), findsOneWidget);
    expect(find.textContaining('Unavailable on Linux.'), findsOneWidget);
    expect(find.widgetWithText(Button, 'Open setup'), findsOneWidget);
    expect(find.widgetWithText(Button, 'Register links'), findsOneWidget);
  });

  for (final (companion, reason, message, finishes) in [
    (
      LinuxCompanionState.disabled,
      'linux-companion-required',
      'Sign out and back in',
      false,
    ),
    // An update replaced the files, but GNOME still runs the old version.
    (
      LinuxCompanionState.disabled,
      'linux-companion-outdated',
      'Sign out and back in',
      false,
    ),
    (
      LinuxCompanionState.unsupported,
      'linux-companion-required',
      'this version of GNOME',
      true,
    ),
  ]) {
    testWidgets('${companion.name}, $reason: names the cause, not a setup', (
      tester,
    ) async {
      final controller = linuxOnboarding(
        store: MemoryOnboardingStore(),
        integration: _Integration(
          LinuxIntegrationStatus(
            session: LinuxDesktopSession.wayland,
            globalShortcuts: false,
            remoteDesktop: LinuxRemoteDesktopState.consentRequired,
            companion: companion,
            clipboard: false,
            quickPaste: false,
            screenshotProtection: false,
            capabilities: {
              LinuxCapabilityKind.clipboardCapture: LinuxCapabilityStatus(
                state: LinuxCapabilityState.needsCompanion,
                backend: null,
                guarantee: LinuxCapabilityGuarantee.none,
                reason: reason,
              ),
            },
          ),
        ),
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await tester.pumpWidget(
        ShadcnApp(
          home: OnboardingScreen(
            controller: controller,
            onFinished: () async {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(message), findsOneWidget);
      expect(find.widgetWithText(Button, 'Open setup'), findsNothing);

      expect(await controller.continueFromSetup(), finishes);
      expect(controller.errorMessage, finishes ? isNull : contains(message));
    });
  }

  testWidgets('missing companion continues with basic capture', (tester) async {
    final store = MemoryOnboardingStore();
    final integration = _Integration(
      const LinuxIntegrationStatus(
        session: LinuxDesktopSession.wayland,
        globalShortcuts: false,
        remoteDesktop: LinuxRemoteDesktopState.consentRequired,
        companion: LinuxCompanionState.unavailable,
        clipboard: true,
        quickPaste: false,
        screenshotProtection: false,
        capabilities: {
          LinuxCapabilityKind.clipboardCapture: LinuxCapabilityStatus(
            state: LinuxCapabilityState.available,
            backend: 'linux-wayland-data-control',
            guarantee: LinuxCapabilityGuarantee.bestEffort,
          ),
          LinuxCapabilityKind.sourceAttribution: LinuxCapabilityStatus(
            state: LinuxCapabilityState.unsupported,
            backend: 'daemonClipboard',
            guarantee: LinuxCapabilityGuarantee.none,
          ),
        },
      ),
    );
    final controller = linuxOnboarding(store: store, integration: integration);
    addTearDown(controller.dispose);
    await controller.initialize();

    var finished = false;
    await tester.pumpWidget(
      ShadcnApp(
        home: OnboardingScreen(
          controller: controller,
          onFinished: () async => finished = controller.complete,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Basic capture is on.'), findsOneWidget);
    expect(
      find.text('Optional. Needed for Quick Paste and source app exclusions.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(Button, 'Open setup'), findsOneWidget);
    expect(
      find.widgetWithText(Button, 'Allow keyboard control'),
      findsOneWidget,
    );
    final continueButton = find.widgetWithText(
      Button,
      'Continue with basic capture',
    );
    expect(tester.widget<Button>(continueButton).onPressed, isNotNull);

    expect(find.text('Open Quick Paste'), findsNothing);

    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(finished, isTrue);

    final resumed = linuxOnboarding(store: store, integration: integration);
    addTearDown(resumed.dispose);
    await resumed.initialize();
    expect(resumed.complete, isTrue);
  });

  test(
    'updates optional startup and URI integration through the typed port',
    () async {
      final integration = _Integration(
        const LinuxIntegrationStatus(
          session: LinuxDesktopSession.x11,
          globalShortcuts: true,
          remoteDesktop: LinuxRemoteDesktopState.unsupported,
          companion: LinuxCompanionState.unavailable,
          clipboard: true,
          quickPaste: true,
          screenshotProtection: false,
        ),
      );
      final controller = linuxOnboarding(
        store: MemoryOnboardingStore(),
        integration: integration,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      await controller.linux.setStartAtLogin(true);
      await controller.linux.registerCopypasteUri();

      expect(integration.startAtLoginUpdates, [true]);
      expect(integration.uriRegistrations, 1);
    },
  );
}

class _Integration implements LinuxIntegrationPort {
  _Integration(this.statusValue);

  LinuxIntegrationStatus statusValue;
  final List<bool> startAtLoginUpdates = <bool>[];
  int uriRegistrations = 0;
  bool failStatus = false;

  @override
  Future<bool> openCompanionSetup() async => true;

  @override
  Future<bool> requestRemoteDesktop() async => true;

  @override
  Future<bool> registerCopypasteUri() async {
    uriRegistrations += 1;
    return true;
  }

  @override
  Future<bool> startAtLogin() async => statusValue.startAtLogin;

  @override
  Future<bool> setStartAtLogin(bool enabled) async {
    startAtLoginUpdates.add(enabled);
    return true;
  }

  @override
  Future<LinuxIntegrationStatus> status() async {
    if (failStatus) throw StateError('Desktop disconnected');
    return statusValue;
  }
}

extension on OnboardingController {
  LinuxOnboardingSetup get linux => setup as LinuxOnboardingSetup;
}
