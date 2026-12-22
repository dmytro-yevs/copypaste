import 'dart:async';
import 'dart:convert';

import 'package:copypaste_flutter/features/devices/devices.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/app/navigation/navigation.dart';
import 'package:copypaste_flutter/app/shell/app_shell.dart';
import 'package:copypaste_flutter/app/shell/header_fit.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart'
    show RenderBox, RenderClipRect, RenderObject, SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets(
    'device cards use the shared typed icons on every shipped platform',
    (tester) async {
      final now = DateTime.utc(2026, 10, 3, 12);
      final controller = DevicesController(
        gateway: _ScreenGateway(
          peers: [
            DevicePeer(
              id: 'windows',
              name: 'Windows laptop',
              lastSeen: now,
              online: true,
              details: _details(
                name: 'Windows laptop',
                platform: DevicePlatform.windows,
                deviceClass: DeviceClass.laptop,
                osName: 'Windows',
                osVersion: '11',
                presence: DevicePresence.online,
              ),
            ),
            DevicePeer(
              id: 'android',
              name: 'Android phone',
              lastSeen: now,
              online: true,
              details: _details(
                name: 'Android phone',
                platform: DevicePlatform.android,
                deviceClass: DeviceClass.phone,
                osName: 'Android',
                osVersion: '16',
                presence: DevicePresence.online,
              ),
            ),
          ],
          discovered: const [],
        ),
        captureProtection: _CaptureProtection(),
        now: () => now,
      );
      try {
        await _pumpDevices(tester, controller);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('this-device-card')),
            matching: find.byIcon(LucideIcons.monitor),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('peer-device-card-windows')),
            matching: find.byIcon(LucideIcons.laptop),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('peer-device-card-android')),
            matching: find.byIcon(LucideIcons.smartphone),
          ),
          findsOneWidget,
        );
        expect(find.byIcon(LucideIcons.circleHelp), findsNothing);
      } finally {
        controller.dispose();
      }
    },
  );

  for (final dark in [false, true]) {
    for (final width in [320.0, 1100.0]) {
      testWidgets(
        'device cards show trusted status and online ping at $width, dark=$dark',
        (tester) async {
          final now = DateTime.utc(2026, 10, 3, 12);
          final fresh = now.add(const Duration(seconds: 5));
          final cases = [
            (
              'online device with a very long name that must stay on one line',
              DevicePresence.online,
              true,
              fresh,
              'Online',
              AppStatusTone.success,
              'Ping: 24 ms',
            ),
            (
              'offline',
              DevicePresence.offline,
              true,
              fresh,
              'Offline',
              AppStatusTone.error,
              null,
            ),
            (
              'visible',
              DevicePresence.online,
              false,
              fresh,
              'Visible',
              AppStatusTone.info,
              null,
            ),
            (
              'unknown',
              DevicePresence.unknown,
              true,
              fresh,
              'Unknown',
              AppStatusTone.muted,
              null,
            ),
            (
              'expired',
              DevicePresence.online,
              true,
              now,
              'Unknown',
              AppStatusTone.muted,
              null,
            ),
          ];
          final peers = [
            for (final (id, presence, authenticated, deadline, _, _, _)
                in cases)
              _statusPeer(
                id,
                now,
                deadline,
                presence: presence,
                authenticated: authenticated,
              ),
            _statusPeer('missing-ping', now, fresh, latency: null),
            _statusPeer('expired-ping', now, fresh, latencyDeadline: now),
            _statusPeer('sub-ms', now, fresh, latency: Duration.zero),
            DevicePeer(
              id: 'legacy-visible',
              name: 'Legacy visible',
              lastSeen: now,
              online: true,
            ),
            DevicePeer(
              id: 'legacy-unseen',
              name: 'Legacy unseen',
              lastSeen: now,
              online: false,
            ),
          ];
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final controller = DevicesController(
            gateway: _ScreenGateway(peers: peers, discovered: const []),
            captureProtection: _CaptureProtection(),
            now: () => now,
          );
          try {
            await _pumpDevices(
              tester,
              controller,
              size: Size(width, 900),
              dark: dark,
            );
            await tester.pumpAndSettle();
            final local = find.byKey(const ValueKey('this-device-card'));
            final cardSize = tester.getSize(local);
            for (final peer in peers) {
              expect(
                tester.getSize(
                  find.byKey(ValueKey('peer-device-card-${peer.id}')),
                ),
                cardSize,
              );
            }
            for (final (id, _, _, _, label, tone, ping) in cases) {
              final card = find.byKey(ValueKey('peer-device-card-$id'));
              expect(
                find.descendant(of: card, matching: find.text(label)),
                findsNothing,
              );
              final dot = find.descendant(
                of: card,
                matching: find.byType(AvatarBadge),
              );
              final indicator = tester.widget<AvatarBadge>(dot);
              expect(
                indicator.color,
                AppTheme.statusColor(tester.element(card), tone),
              );
              final name = find.descendant(of: card, matching: find.text(id));
              expect(
                tester.widget<Text>(name).style?.fontSize,
                Theme.of(tester.element(card)).typography.xSmall.fontSize,
              );
              expect(
                tester.getRect(dot).right,
                lessThan(tester.getRect(name).left),
              );
              expect(tester.getCenter(dot).dy, tester.getCenter(name).dy);
              expect(
                find.descendant(
                  of: card,
                  matching: find.textContaining('Ping:'),
                ),
                ping == null ? findsNothing : findsOneWidget,
              );
              if (ping != null) {
                final pingText = find.descendant(
                  of: card,
                  matching: find.textContaining('Ping:'),
                );
                expect(pingText, findsOneWidget);
                expect(
                  tester.widget<Text>(pingText).data!.replaceAll('\n', ' '),
                  ping,
                );
                expect(
                  tester.getRect(pingText).left,
                  greaterThan(tester.getRect(name).right),
                );
                expect(
                  tester.getCenter(pingText).dy,
                  tester.getCenter(card).dy,
                );
              }
            }
            for (final id in ['missing-ping', 'expired-ping']) {
              expect(
                find.descendant(
                  of: find.byKey(ValueKey('peer-device-card-$id')),
                  matching: find.textContaining('— ms'),
                ),
                findsOneWidget,
              );
            }
            expect(find.textContaining('<1 ms'), findsOneWidget);
            for (final (id, label) in [
              ('legacy-visible', 'Visible'),
              ('legacy-unseen', 'Not seen'),
            ]) {
              final card = find.byKey(ValueKey('peer-device-card-$id'));
              expect(
                find.descendant(of: card, matching: find.text(label)),
                findsNothing,
              );
              expect(
                find.descendant(
                  of: card,
                  matching: find.textContaining('Ping:'),
                ),
                findsNothing,
              );
            }
            expect(
              find.descendant(of: local, matching: find.byType(AvatarBadge)),
              findsNothing,
            );
            expect(
              find.descendant(of: local, matching: find.text('This device')),
              findsOneWidget,
            );
            expect(
              find.descendant(
                of: local,
                matching: find.textContaining('Ping:'),
              ),
              findsNothing,
            );
            expect(tester.takeException(), isNull);
          } finally {
            controller.dispose();
          }
        },
        variant: TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.macOS,
          TargetPlatform.windows,
        }),
      );
    }
  }

  testWidgets('device card expires online status and ping without polling', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 10, 3, 12);
    final gateway = _ScreenGateway(
      peers: [_statusPeer('peer', now, now.add(const Duration(seconds: 5)))],
      discovered: const [],
    );
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
      now: () => now,
    );
    try {
      await _pumpDevices(tester, controller);
      final card = find.byKey(const ValueKey('peer-device-card-peer'));
      final dot = find.descendant(of: card, matching: find.byType(AvatarBadge));
      expect(
        tester.widget<AvatarBadge>(dot).color,
        AppTheme.statusColor(tester.element(card), AppStatusTone.success),
      );
      expect(find.text('Online'), findsNothing);
      expect(find.text('Ping: 24 ms'), findsOneWidget);
      final loads = gateway.loadCalls;
      now = now.add(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Online'), findsNothing);
      expect(find.text('Unknown'), findsNothing);
      expect(
        tester.widget<AvatarBadge>(dot).color,
        AppTheme.statusColor(tester.element(card), AppStatusTone.muted),
      );
      expect(find.textContaining('Ping:'), findsNothing);
      expect(gateway.loadCalls, loads);
    } finally {
      controller.dispose();
    }
  });

  testWidgets('nearby discovery exposes a distinct accessible heading', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    try {
      await _pumpDevices(tester, controller, size: const Size(1100, 760));
      await tester.pumpAndSettle();
      final heading = find.semantics.byLabel('Nearby devices');
      expect(heading, findsOneWidget);
      final data = heading.evaluate().single.getSemanticsData();
      expect(data.flagsCollection.isHeader, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isFalse);
    } finally {
      semantics.dispose();
    }
  });

  for (final width in [320.0, 1100.0, 1400.0]) {
    testWidgets(
      'pairing commands expose named semantic actions at $width',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final controller = DevicesController(
          gateway: _ScreenGateway(discovered: const []),
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        try {
          await _pumpDevices(tester, controller, size: Size(width, 760));
          await tester.pumpAndSettle();
          for (final label in ['Add device', 'Scan QR', 'Enter code']) {
            final command = find.semantics.byPredicate(
              (node) =>
                  node.label == label &&
                  node.getSemanticsData().hasAction(SemanticsAction.tap),
            );
            expect(command, findsOneWidget);
          }
          tester.semantics.tap(find.semantics.byLabel('Enter code'));
          await tester.pumpAndSettle();
          expect(controller.pairingEntryMode, PairingEntryMode.enterCode);
        } finally {
          semantics.dispose();
        }
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      }),
    );
  }

  testWidgets(
    'desktop QR scanner exposes its native qualification controls',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final controller = DevicesController(
        gateway: _ScreenGateway(),
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);
      try {
        await _pumpDevices(tester, controller, size: const Size(1100, 760));
        await tester.pumpAndSettle();
        tester.semantics.tap(find.semantics.byLabel('Scan QR'));
        await tester.pumpAndSettle();
        expect(find.semantics.byLabel('Scan QR code'), findsOneWidget);
        expect(
          find.semantics.byPredicate(
            (node) =>
                node.label == 'Start scanner' &&
                node.getSemanticsData().hasAction(SemanticsAction.tap),
          ),
          findsOneWidget,
        );
      } finally {
        semantics.dispose();
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
    }),
  );

  testWidgets('pairing confirmation exposes a distinct accessible state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final gateway = _ScreenGateway();
    gateway.session.ceremony = const PairingCeremony(
      state: PairingState.awaitingConfirmation,
    );
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    try {
      await _pumpDevices(tester, controller, size: const Size(1100, 760));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => controller.joinPairingUri('copypaste://pair/v1?test=invitation'),
      );
      await tester.pumpAndSettle();
      expect(find.semantics.byLabel('Confirm on both devices'), findsOneWidget);
    } finally {
      semantics.dispose();
    }
  });

  for (final (size, scale) in [
    (const Size(320, 640), 1.6),
    (const Size(640, 480), 1.0),
  ]) {
    for (final thisDevice in [true, false]) {
      testWidgets(
        'device drawer pins all actions while metadata scrolls at $size/$scale, local=$thisDevice',
        (tester) async {
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final controller = DevicesController(
            gateway: _ScreenGateway(
              localEndpoint: '192.0.2.20:47654',
              // Deliberately multiline metadata must overflow even when the
              // compact inspector font makes the ordinary local profile fit.
              localModel:
                  'Mac Studio (2025)\nApple M4 Max\n'
                  '16-core CPU / 40-core GPU\n128 GB unified memory',
            ),
            captureProtection: _CaptureProtection(),
          );
          addTearDown(controller.dispose);
          await _pumpDevices(tester, controller, size: size);
          if (thisDevice) {
            controller.openThisDeviceDetails();
          } else {
            controller.openPeerDetails('peer');
          }
          await tester.pumpAndSettle();
          final actions = find.byKey(const ValueKey('device-details-actions'));
          final body = find.byKey(
            const ValueKey('device-details-scroll-content'),
          );
          final card = find.byKey(
            const ValueKey('devices-details-drawer-card'),
          );
          final actionsRect = tester.getRect(actions);
          expect(actionsRect.bottom, lessThan(tester.getRect(card).bottom));
          expect(tester.getRect(body).bottom, lessThan(actionsRect.top));
          for (final label
              in thisDevice
                  ? ['Rename device']
                  : ['Sync now', 'Remove from space']) {
            expect(
              find.widgetWithText(Button, label).hitTestable(),
              findsOneWidget,
            );
          }
          final position = tester
              .state<ScrollableState>(
                find
                    .descendant(of: body, matching: find.byType(Scrollable))
                    .first,
              )
              .position;
          expect(position.maxScrollExtent, greaterThan(0));
          await tester.drag(body, const Offset(0, -300));
          await tester.pumpAndSettle();
          expect(position.pixels, greaterThan(0));
          expect(tester.getRect(actions), actionsRect);
          expect(tester.takeException(), isNull);
        },
        variant: TargetPlatformVariant({
          TargetPlatform.android,
          TargetPlatform.macOS,
          TargetPlatform.windows,
        }),
      );
    }
  }

  for (final confirm in [false, true]) {
    testWidgets(
      'pairing drawer pins ${confirm ? 'confirmation' : 'join'} actions while scrolling',
      (tester) async {
        if (confirm) {
          tester.platformDispatcher.textScaleFactorTestValue = 2.0;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        final gateway = _ScreenGateway();
        if (confirm) {
          gateway.session.ceremony = const PairingCeremony(
            state: PairingState.awaitingConfirmation,
          );
        }
        final controller = DevicesController(
          gateway: gateway,
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        // Keep the body taller than the viewport to exercise footer pinning
        // with the shared control heights.
        await _pumpDevices(tester, controller, size: const Size(320, 400));
        if (confirm) {
          await tester.runAsync(
            () => controller.joinPairingUri(
              'copypaste://pair/v1?test=invitation',
            ),
          );
        } else {
          await controller.openCodeEntry();
        }
        await tester.pumpAndSettle();
        final body = find.byKey(const ValueKey('pairing-scroll-content'));
        final actions = confirm
            ? find.byKey(const ValueKey('pairing-actions'))
            : find.byKey(const ValueKey('submit-pairing-code'));
        final actionsRect = tester.getRect(actions);
        expect(tester.getRect(body).bottom, lessThan(actionsRect.top));
        expect(actionsRect.bottom, lessThan(400));
        final position = tester
            .state<ScrollableState>(
              find
                  .descendant(of: body, matching: find.byType(Scrollable))
                  .first,
            )
            .position;
        expect(position.maxScrollExtent, greaterThan(0));
        await tester.drag(body, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(0));
        expect(tester.getRect(actions), actionsRect);
        if (confirm) {
          await tester.tap(find.widgetWithText(Button, 'Confirm'));
        } else {
          await tester.tap(actions);
          await tester.pumpAndSettle();
          expect(find.text('Check pairing details'), findsOneWidget);
        }
        await tester.runAsync(controller.closePairing);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }),
    );
  }

  testWidgets(
    'last nearby device remains actionable above floating navigation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final gateway = _ScreenGateway(
        discovered: [
          for (var index = 0; index < 8; index++)
            _discoveredDevice('Nearby $index'),
        ],
      );
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      final navigation = AppNavigationController(
        initialDestination: AppDestination.devices,
      );
      addTearDown(controller.dispose);
      addTearDown(navigation.dispose);
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: (context, child) => AppTheme.builder(
            context,
            MediaQuery(
              data: MediaQuery.of(context).copyWith(
                padding: const EdgeInsets.only(bottom: 24),
                viewPadding: const EdgeInsets.only(bottom: 24),
                textScaler: const TextScaler.linear(2),
              ),
              child: child!,
            ),
          ),
          home: AppShell(
            controller: navigation,
            destinations: {
              AppDestination.history: const SizedBox.expand(),
              AppDestination.devices: DevicesScreen(
                controller: controller,
                onDrawerVisibilityChanged: navigation.setBottomOverlayOpen,
              ),
              AppDestination.settings: const SizedBox.expand(),
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      final pair = find.descendant(
        of: find.byKey(const ValueKey('discovered-device-row-Nearby 7')),
        matching: find.widgetWithText(Button, 'Pair'),
      );
      expect(
        tester.getRect(pair).bottom,
        lessThan(
          tester
              .getRect(find.byKey(const ValueKey('mobile-navigation-dock')))
              .top,
        ),
      );
      await tester.tap(pair);
      await tester.pumpAndSettle();
      expect(controller.pairingEntryMode, PairingEntryMode.nearby);
      await tester.runAsync(controller.closePairing);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('header commands keep keyboard focus when their labels leave', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(peers: const [], discovered: const []),
      captureProtection: _CaptureProtection(),
    );
    final navigation = AppNavigationController(
      initialDestination: AppDestination.devices,
    );
    addTearDown(controller.dispose);
    addTearDown(navigation.dispose);
    await controller.refresh();
    await tester.binding.setSurfaceSize(const Size(1900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: AppShell(
          controller: navigation,
          headerActions: {
            AppDestination.devices: [
              DevicesHeaderActions(controller: controller),
            ],
          },
          destinations: const {
            AppDestination.history: SizedBox.expand(),
            AppDestination.devices: SizedBox.expand(),
            AppDestination.settings: SizedBox.expand(),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    HeaderStage stage() => HeaderFit.stageOf(
      tester.element(find.byKey(const ValueKey<String>('pair-device'))),
    );
    expect(stage(), HeaderStage.detailed);
    for (var step = 0; step < 12 && _focusedKey() != 'pair-device'; step++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    expect(_focusedKey(), 'pair-device');

    await tester.binding.setSurfaceSize(const Size(1000, 800));
    await tester.pumpAndSettle();
    expect(stage(), isNot(HeaderStage.detailed));
    expect(_focusedKey(), 'pair-device');
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets(
    'unmounting a screen preserves its app-owned devices controller',
    (tester) async {
      final gateway = _ScreenGateway(peers: const [], discovered: const []);
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);
      await _pumpDevices(tester, controller);
      await tester.pumpWidget(const SizedBox.shrink());
      await controller.refresh();
      await _pumpDevices(tester, controller);
      await controller.openCodeEntry();
      expect(controller.pairingEntryMode, PairingEntryMode.enterCode);
      await controller.closePairing();
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );

  for (final size in [const Size(320, 640), const Size(1400, 900)]) {
    testWidgets(
      'keeps nearby discovery compact and excludes paired devices at $size',
      (tester) async {
        final discovered = [
          _discoveredDevice('Paired tablet', paired: true),
          _discoveredDevice('Nearby laptop'),
        ];
        final gateway = _ScreenGateway(discovered: discovered);
        final controller = DevicesController(
          gateway: gateway,
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);

        final section = find.byKey(const ValueKey('nearby-devices'));
        final row = find.byKey(
          const ValueKey('discovered-device-row-Nearby laptop'),
        );
        final scan = find.byKey(const ValueKey('rescan-devices'));
        expect(find.text('Paired tablet'), findsNothing);
        expect(find.text('Already paired'), findsNothing);
        expect(find.text('Found on this network'), findsNothing);
        expect(row, findsOneWidget);
        expect(
          find.descendant(of: row, matching: find.text('Windows 11')),
          findsOneWidget,
        );
        expect(tester.widget(row), isA<Basic>());
        expect(
          find.descendant(of: section, matching: find.byType(Divider)),
          findsNothing,
        );
        final scanButton = tester.widget<Button>(scan);
        final scanContext = tester.element(scan);
        expect(
          scanButton.style.padding(scanContext, const {}),
          EdgeInsets.zero,
        );
        final decoration = scanButton.style.decoration(scanContext, const {});
        expect(decoration, isA<BoxDecoration>());
        expect((decoration as BoxDecoration).border, isNull);
        expect(decoration.color, anyOf(isNull, Colors.transparent));
        expect(
          tester.getCenter(scan).dy,
          closeTo(tester.getCenter(find.text('Nearby devices')).dy, 1),
        );

        final pair = find.descendant(of: row, matching: find.text('Pair'));
        await tester.ensureVisible(pair);
        await tester.tap(pair);
        await tester.pumpAndSettle();
        expect(controller.pairingEntryMode, PairingEntryMode.nearby);
        expect(gateway.nearbyAddress, '192.0.2.30:47654');
        await tester.runAsync(controller.closePairing);
        await tester.pumpAndSettle();

        discovered[1] = _discoveredDevice('Nearby laptop', paired: true);
        await controller.refresh();
        await tester.pumpAndSettle();
        expect(find.text('Nearby laptop'), findsNothing);
        expect(find.text('No devices nearby'), findsOneWidget);
        expect(scan, findsOneWidget);
        expect(find.text('Rescan'), findsNothing);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }),
    );
  }

  testWidgets('scans from the nearby header and restores it after failure', (
    tester,
  ) async {
    final gateway = _ScreenGateway(discovered: const []);
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller);
    final pending = Completer<void>();
    gateway.rescanPending = pending;
    final scan = find.byKey(const ValueKey('rescan-devices'));
    expect(
      find.descendant(of: scan, matching: find.byIcon(LucideIcons.radar)),
      findsOneWidget,
    );
    await tester.tap(scan);
    await tester.pump();
    expect(gateway.rescanCalls, 1);
    expect(controller.rescanInFlight, isTrue);
    expect(find.text('Scanning…'), findsOneWidget);
    expect(tester.widget<Button>(scan).onPressed, isNull);
    expect(find.text('No devices nearby'), findsOneWidget);
    pending.completeError(StateError('Discovery unavailable'));
    await tester.pumpAndSettle();
    expect(controller.rescanInFlight, isFalse);
    expect(find.text('Scan'), findsOneWidget);
    expect(tester.widget<Button>(scan).onPressed, isNotNull);
    expect(find.text('Something went wrong. Try again.'), findsOneWidget);
    expect(find.textContaining('Discovery unavailable'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets(
    'keeps nearby rows and scanning usable with enlarged text at 320 pixels',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final gateway = _ScreenGateway(
        peers: const [],
        discovered: [
          _discoveredDevice('A nearby laptop with a long device name'),
          _discoveredDevice('Another laptop'),
        ],
      );
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);
      await _pumpDevices(tester, controller, size: const Size(320, 640));
      expect(tester.takeException(), isNull);
      final nearby = find.byKey(const ValueKey('nearby-devices'));
      final scan = find.byKey(const ValueKey('rescan-devices'));
      final pending = Completer<void>();
      gateway.rescanPending = pending;
      await tester.scrollUntilVisible(scan, AppControlSize.touch * 3);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: nearby, matching: find.byType(Divider)),
        findsOneWidget,
      );
      await tester.tap(scan);
      await tester.pump();
      expect(find.text('Scanning…'), findsOneWidget);
      expect(tester.takeException(), isNull);
      pending.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  for (final size in [const Size(320, 640), const Size(1400, 900)]) {
    testWidgets(
      'shows selectable invitation details before QR at $size',
      (tester) async {
        final gateway = _ScreenGateway();
        gateway.session.ceremony = const PairingCeremony(
          state: PairingState.waitingForPeer,
          expiresIn: Duration(seconds: 95),
        );
        final controller = DevicesController(
          gateway: gateway,
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);
        await tester.runAsync(controller.openInvitation);
        await tester.pumpAndSettle();
        final qr = find.byKey(const ValueKey('pairing-invite-qr'));
        final code = find.byKey(const ValueKey('pairing-invite-code'));
        final address = find.byKey(const ValueKey('pairing-invite-address'));
        expect(qr, findsOneWidget);
        expect(controller.invitation!.code.length, 8);
        expect(
          tester.widget<SelectableText>(code).data,
          controller.invitation!.code,
        );
        expect(
          tester.widget<SelectableText>(address).data,
          '192.168.50.232:62951',
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('pairing-invite-expiry')),
            matching: find.text('Expires in 95s'),
          ),
          findsOneWidget,
        );
        expect(tester.getTopLeft(code).dy, lessThan(tester.getTopLeft(qr).dy));
        expect(
          tester.getTopLeft(address).dy,
          greaterThan(tester.getTopLeft(code).dy),
        );
        expect(tester.takeException(), isNull);
        await tester.runAsync(controller.closePairing);
        await tester.pumpAndSettle();
        expect(code, findsNothing);
        expect(address, findsNothing);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }),
    );
  }

  testWidgets('drops the invitation QR from the image cache on close', (
    tester,
  ) async {
    final gateway = _ScreenGateway();
    gateway.session.ceremony = const PairingCeremony(
      state: PairingState.waitingForPeer,
    );
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller);
    await tester.runAsync(controller.openInvitation);
    await tester.pumpAndSettle();
    final qr = MemoryImage(controller.invitation!.qrPng);
    expect(PaintingBinding.instance.imageCache.containsKey(qr), isTrue);

    await tester.runAsync(controller.closePairing);
    await tester.pumpAndSettle();

    expect(PaintingBinding.instance.imageCache.containsKey(qr), isFalse);
  });

  for (final accept in [true, false]) {
    testWidgets(
      'shows the joined SAS immediately with Accept and Reject: $accept',
      (tester) async {
        final gateway = _ScreenGateway();
        gateway.session.ceremony = const PairingCeremony(
          state: PairingState.awaitingConfirmation,
        );
        final controller = DevicesController(
          gateway: gateway,
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller);
        await tester.runAsync(
          () =>
              controller.joinPairingUri('copypaste://pair/v1?test=invitation'),
        );
        await tester.pumpAndSettle();
        expect(find.text('123456'), findsOneWidget);
        expect(find.text('Show verification code'), findsNothing);
        // The step indicator also names the Confirm step.
        expect(find.widgetWithText(Button, 'Confirm'), findsOneWidget);
        expect(find.widgetWithText(Button, 'Reject'), findsOneWidget);
        expect(gateway.session.confirmations, isEmpty);
        await tester.tap(
          find.widgetWithText(Button, accept ? 'Confirm' : 'Reject'),
        );
        await tester.pumpAndSettle();
        expect(gateway.session.confirmations, [accept]);
        await tester.runAsync(controller.closePairing);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.android,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }),
    );
  }

  testWidgets('warns when confirming replaces an earlier pairing', (
    tester,
  ) async {
    final gateway = _ScreenGateway();
    gateway.session.ceremony = const PairingCeremony(
      state: PairingState.awaitingConfirmation,
      replacesPairing: true,
    );
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller);
    await tester.runAsync(
      () => controller.joinPairingUri('copypaste://pair/v1?test=invitation'),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Already paired. Accepting replaces the old pairing.'),
      findsOneWidget,
    );
    await tester.runAsync(controller.closePairing);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final platform in [TargetPlatform.macOS, TargetPlatform.windows]) {
    for (final size in [const Size(390, 844), const Size(1400, 900)]) {
      testWidgets('keeps the embedded QR scanner on $platform at $size', (
        tester,
      ) async {
        final controller = DevicesController(
          gateway: _ScreenGateway(),
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);
        await tester.tap(find.byKey(const ValueKey('scan-pairing-qr')));
        await tester.pumpAndSettle();
        expect(controller.usesSystemScanner, isFalse);
        expect(controller.pairingInspectorOpen, isTrue);
        expect(
          find.byKey(
            ValueKey(
              size.width < 800
                  ? 'devices-pairing-drawer'
                  : 'devices-pairing-inspector',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('start-pairing-scanner')),
          findsOneWidget,
        );
        await controller.closePairing();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }, variant: TargetPlatformVariant({platform}));
    }
  }

  for (final size in [const Size(390, 844), const Size(1000, 900)]) {
    for (final outcome in [
      'cancel',
      'success',
      'unavailable',
      'invalid',
      'join failure',
    ]) {
      testWidgets('system QR scanner $outcome at $size', (tester) async {
        const channel = MethodChannel('com.copypaste.app/qr_scanner');
        final result = Completer<String?>();
        var scanCalls = 0;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            if (call.method == 'scan') {
              scanCalls++;
              return result.future;
            }
            return null;
          },
        );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          ),
        );
        final gateway = _ScreenGateway();
        if (outcome == 'join failure') {
          gateway.joinError = StateError('Join failed');
        }
        final controller = DevicesController(
          gateway: gateway,
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);
        await tester.tap(find.byKey(const ValueKey('scan-pairing-qr')));
        await tester.pumpAndSettle();

        expect(scanCalls, 1);
        expect(controller.systemScanInFlight, isTrue);
        expect(
          find.byKey(const ValueKey('devices-pairing-drawer')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('devices-pairing-inspector')),
          findsNothing,
        );
        expect(find.text('Opening Google scanner…'), findsNothing);

        switch (outcome) {
          case 'success':
          case 'join failure':
            result.complete('copypaste://pair/v1?test=invitation');
          case 'unavailable':
            result.completeError(
              PlatformException(code: 'scanner_unavailable'),
            );
          case 'invalid':
            result.completeError(PlatformException(code: 'invalid_pairing_qr'));
          default:
            result.complete(null);
        }
        await tester.pumpAndSettle();

        expect(controller.systemScanInFlight, isFalse);
        if (outcome == 'success' || outcome == 'join failure') {
          expect(
            find.byKey(
              ValueKey(
                size.width < 800
                    ? 'devices-pairing-drawer'
                    : 'devices-pairing-inspector',
              ),
            ),
            findsOneWidget,
          );
          if (outcome == 'join failure') {
            expect(find.text('Pairing action failed'), findsOneWidget);
            expect(find.text('Pairing device…'), findsNothing);
          }
          await tester.runAsync(controller.closePairing);
          await tester.pumpAndSettle();
        } else {
          expect(controller.pairingEntryMode, isNull);
          expect(
            find.byKey(const ValueKey('devices-pairing-drawer')),
            findsNothing,
          );
          expect(
            find.byKey(const ValueKey('devices-pairing-inspector')),
            findsNothing,
          );
          if (outcome == 'cancel') {
            expect(controller.errorMessage, isNull);
            expect(find.byType(Alert), findsNothing);
            await tester.tap(find.byKey(const ValueKey('this-device-card')));
            await tester.pumpAndSettle();
            expect(controller.deviceDetailsOpen, isTrue);
            controller.closeDeviceDetails();
            await tester.pumpAndSettle();
          } else {
            expect(
              find.text(
                outcome == 'invalid' ? 'Wrong QR code' : 'Scanner unavailable',
              ),
              findsOneWidget,
            );
            expect(controller.canChangePairingMode, isTrue);
          }
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 10));
      }, variant: TargetPlatformVariant({TargetPlatform.android}));
    }
  }

  testWidgets('a focused pairing code cell shows whole with its ring', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(peers: const [], discovered: const []),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller, size: const Size(390, 844));
    await tester.runAsync(controller.openCodeEntry);
    await tester.pumpAndSettle();

    final code = find.byKey(const ValueKey<String>('pairing-code-input'));
    final scroll = find.byKey(const ValueKey<String>('pairing-code-scroll'));
    final position = tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
        )
        .position;
    // The row is wider than its viewport, so each end can be scrolled off.
    expect(position.maxScrollExtent, greaterThan(0));
    // Revealing a cell scrolls the row; it never moves the layout.
    expect(
      tester.getRect(code).left,
      tester.getRect(find.text('Pairing code').first).left,
    );

    final cells = find.descendant(
      of: code,
      matching: find.byType(EditableText),
    );
    // Typing and arrows move focus cell by cell; each focused cell must show.
    for (final cell in [cells.last, cells.first]) {
      tester.widget<EditableText>(cell).focusNode.requestFocus();
      await tester.pumpAndSettle();
      final box = tester.renderObject<RenderBox>(
        find.ancestor(of: cell, matching: find.byType(FocusOutline)).first,
      );
      // FocusOutline paints its ring 3 px outside the cell.
      final ring = MatrixUtils.transformRect(
        box.getTransformTo(null),
        (Offset.zero & box.size).inflate(3),
      );
      var visible = ring;
      RenderObject child = box;
      for (var parent = box.parent; parent != null; parent = parent.parent) {
        final clip = parent.describeApproximatePaintClip(child);
        if (clip != null) {
          visible = visible.intersect(
            MatrixUtils.transformRect(parent.getTransformTo(null), clip),
          );
        }
        child = parent;
      }
      expect(visible, ring);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  for (final (platform, size) in [
    (TargetPlatform.macOS, const Size(1000, 900)),
    (TargetPlatform.windows, const Size(1400, 900)),
  ]) {
    testWidgets(
      'switches header actions within the open inspector on $platform',
      (tester) async {
        final gateway = _ScreenGateway(peers: const [], discovered: const []);
        final controller = DevicesController(
          gateway: gateway,
          captureProtection: _CaptureProtection(),
        );
        expect(controller.usesSystemScanner, isFalse);
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);

        for (final (action, content) in [
          ('enter-pairing-code', 'pairing-code-input'),
          ('scan-pairing-qr', 'start-pairing-scanner'),
          ('pair-device', 'pairing-invite-qr'),
          ('enter-pairing-code', 'pairing-code-input'),
        ]) {
          final command = tester
              .widget<Button>(find.byKey(ValueKey<String>(action)))
              .onPressed;
          expect(command, isNotNull);
          await tester.runAsync(command as Future<void> Function());
          await tester.pumpAndSettle();
          expect(
            find.byKey(ValueKey<String>(content)),
            findsOneWidget,
            reason:
                '$action: mode=${controller.pairingEntryMode}, '
                'enabled=${controller.canChangePairingMode}, '
                'error=${controller.errorMessage}',
          );
          expect(
            find.byKey(const ValueKey<String>('devices-pairing-inspector')),
            findsOneWidget,
          );
          for (final key in [
            'pair-device',
            'scan-pairing-qr',
            'enter-pairing-code',
          ]) {
            expect(
              tester
                  .widget<Button>(find.byKey(ValueKey<String>(key)))
                  .onPressed,
              isNotNull,
              reason: '$key after $action',
            );
          }
          expect(tester.takeException(), isNull);
        }
        expect(gateway.session.cancelCalls, 1);
      },
      variant: TargetPlatformVariant({platform}),
    );
  }

  testWidgets(
    'refreshes cannot restart drawer dismissal or leave a touch barrier',
    (tester) async {
      final controller = DevicesController(
        gateway: _ScreenGateway(),
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);
      await _pumpDevices(tester, controller, size: const Size(390, 844));
      await tester.tap(find.byKey(const ValueKey<String>('this-device-card')));
      await tester.pumpAndSettle();
      controller.closeDeviceDetails();
      for (var frame = 0; frame < 10; frame++) {
        await controller.refresh();
        await tester.pump(const Duration(milliseconds: 60));
      }
      expect(
        find.byKey(const ValueKey<String>('devices-details-drawer')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey<String>('this-device-card')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('devices-details-drawer')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('switches from the right inspector below 800 logical pixels', (
    tester,
  ) async {
    final gateway = _ScreenGateway(peers: const [], discovered: const []);
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller, size: const Size(800, 900));
    await tester.tap(find.byKey(const ValueKey<String>('enter-pairing-code')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('devices-pairing-inspector')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('devices-pairing-drawer')),
      findsNothing,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('close-pairing-inspector')),
    );
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(799, 900));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('enter-pairing-code')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('devices-pairing-inspector')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey<String>('devices-pairing-drawer')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses compact surfaced cards for current and trusted devices', (
    tester,
  ) async {
    final gateway = _ScreenGateway();
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller);

    expect(
      find.byKey(const ValueKey<String>('devices-empty-state')),
      findsNothing,
    );
    for (final key in [
      'pair-device',
      'scan-pairing-qr',
      'enter-pairing-code',
    ]) {
      expect(
        find.ancestor(
          of: find.byKey(ValueKey<String>(key)),
          matching: find.byType(AppBar),
        ),
        findsOneWidget,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('pair-device')),
        matching: find.byIcon(LucideIcons.plus),
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('this-device-card')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('peer-device-card-peer')),
      findsOneWidget,
    );
    for (final name in ['Desktop', 'Phone']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('Desktop · macOS 15.6'), findsOneWidget);
    expect(find.text('Phone · Android 16'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Trusted'), findsNothing);
    expect(find.text('Online'), findsNothing);
    expect(find.text('24 ms'), findsNothing);
    expect(find.text('Tablet'), findsNothing);
    expect(find.text('Already paired'), findsNothing);
    expect(find.text('No devices nearby'), findsOneWidget);
    expect(find.text('Your devices'), findsNothing);
    expect(find.text('Trusted devices'), findsNothing);

    final thisDeviceFinder = find.byKey(
      const ValueKey<String>('this-device-card'),
    );
    final thisDevice = tester.widget<Button>(thisDeviceFinder);
    final thisDeviceContext = tester.element(thisDeviceFinder);
    final decoration = thisDevice.style.decoration(thisDeviceContext, const {});
    expect(decoration, isA<BoxDecoration>());
    expect(
      (decoration as BoxDecoration).color,
      Theme.of(thisDeviceContext).colorScheme.card,
    );
    expect(decoration.border, isNotNull);

    final iconTile = find.descendant(
      of: thisDeviceFinder,
      matching: find.byType(Card),
    );
    expect(iconTile, findsOneWidget);
    expect(tester.getSize(iconTile), const Size.square(48));

    await tester.tap(find.byKey(const ValueKey<String>('pair-device')));
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('rescan-devices')),
      findsOneWidget,
    );
    expect(find.text('Ready to pair'), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('pairing-invite-qr')),
      findsOneWidget,
    );
    expect(gateway.session.revealInviteCalls, 1);
  });

  testWidgets('opens trusted device details in the shared inspector', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller);
    await tester.tap(
      find.byKey(const ValueKey<String>('peer-device-card-peer')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('devices-details-inspector')),
      findsOneWidget,
    );
    expect(find.text('Android 16'), findsOneWidget);
    // Only the card carries the summary; the details rows say the rest.
    expect(find.text('Phone · Android 16'), findsOneWidget);
    // Technical details wait behind Advanced.
    expect(find.text('192.0.2.20:47654'), findsNothing);
    expect(find.text('Sync now'), findsOneWidget);
    expect(find.text('Remove from space'), findsOneWidget);
    expect(find.text('Trusted'), findsOneWidget);
    final metadata = find.byKey(
      const ValueKey<String>('device-details-metadata'),
    );
    expect(metadata, findsOneWidget);
    final table = tester.widget<Table>(metadata);
    final tableContext = tester.element(metadata);
    expect(table.theme, isNull);
    for (final row in table.rows!) {
      final border = row
          .buildDefaultTheme(tableContext)
          .border!
          .resolve(const <WidgetState>{})!;
      expect(border.top.style, BorderStyle.none);
      expect(border.left.style, BorderStyle.none);
      expect(border.right.style, BorderStyle.none);
      expect(border.bottom.width, 1);
    }
    for (final label in ['Status', 'Ping']) {
      expect(
        find.descendant(of: metadata, matching: find.text(label)),
        findsOneWidget,
      );
    }
    final advancedToggle = find.byKey(
      const ValueKey<String>('device-details-advanced-toggle'),
    );
    await tester.ensureVisible(advancedToggle);
    await tester.tap(advancedToggle);
    await tester.pumpAndSettle();
    final advanced = find.byKey(
      const ValueKey<String>('device-details-advanced'),
    );
    for (final label in ['Profile trust', 'LAN endpoint']) {
      expect(
        find.descendant(of: advanced, matching: find.text(label)),
        findsOneWidget,
      );
    }
    expect(find.text('192.0.2.20:47654'), findsOneWidget);
    final selectedCardFinder = find.byKey(
      const ValueKey<String>('peer-device-card-peer'),
    );
    final selectedCard = tester.widget<Button>(selectedCardFinder);
    final selectedCardContext = tester.element(selectedCardFinder);
    final cardDecoration =
        selectedCard.style.decoration(selectedCardContext, const {})
            as BoxDecoration;
    expect(cardDecoration.border, isNotNull);
    expect(
      cardDecoration.color,
      Theme.of(selectedCardContext).colorScheme.border,
    );
  });

  testWidgets('removal with a cloud account rekeys and ends other sessions', (
    tester,
  ) async {
    final gateway = _SpaceScreenGateway();
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller);
    await tester.tap(
      find.byKey(const ValueKey<String>('peer-device-card-peer')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Button, 'Remove from space'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    final confirm = find.descendant(
      of: dialog,
      matching: find.widgetWithText(Button, 'Remove from space'),
    );
    expect(
      tester
          .widget<Checkbox>(
            find.descendant(of: dialog, matching: find.byType(Checkbox)),
          )
          .state,
      CheckboxState.checked,
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(gateway.calls, isEmpty);

    await tester.enterText(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      'four random words here',
    );
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(gateway.calls, ['revoke', 'sign-out-others', 'passphrase']);
  });

  testWidgets('sets what a device syncs from its details', (tester) async {
    final gateway = _ScreenGateway(
      peers: [
        DevicePeer(
          id: 'known',
          deviceId: 'phone-device',
          name: 'Phone',
          lastSeen: DateTime.utc(2026, 10, 3),
          online: true,
        ),
        DevicePeer(
          id: 'new',
          name: 'Tablet',
          lastSeen: DateTime.utc(2026, 10, 3),
          online: false,
        ),
      ],
    );
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller);

    controller.openPeerDetails('known');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('device-sync-images')));
    await tester.pumpAndSettle();
    expect(gateway.syncPolicyWrites.single.$1, 'phone-device');
    expect(gateway.syncPolicyWrites.single.$2.images, isFalse);
    await tester.tap(find.byKey(const ValueKey<String>('device-sync-paused')));
    await tester.pumpAndSettle();
    expect(gateway.syncPolicyWrites.last.$2.paused, isTrue);
    expect(gateway.syncPolicyWrites.last.$2.images, isFalse);
    await tester.tap(find.byKey(const ValueKey<String>('device-sync-enabled')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Switch>(
            find.byKey(const ValueKey<String>('device-sync-text')),
          )
          .onChanged,
      isNull,
    );

    controller.openThisDeviceDetails();
    await tester.pumpAndSettle();
    expect(find.text('Sync this device'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('device-sync-files')));
    await tester.pumpAndSettle();
    expect(gateway.syncPolicyWrites.last.$1, isNull);
    expect(gateway.syncPolicyWrites.last.$2.files, isFalse);

    controller.openPeerDetails('new');
    await tester.pumpAndSettle();
    expect(
      find.text('Sync settings for this device appear after its first sync.'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('device-sync-enabled')),
      findsNothing,
    );
  });

  testWidgets('uses two device columns only when each card has enough width', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller, size: const Size(800, 900));
    final thisDevice = find.byKey(const ValueKey<String>('this-device-card'));
    final peer = find.byKey(const ValueKey<String>('peer-device-card-peer'));
    expect(tester.getTopLeft(thisDevice).dy, tester.getTopLeft(peer).dy);

    await tester.binding.setSurfaceSize(const Size(727, 900));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(peer).dy,
      greaterThan(tester.getTopLeft(thisDevice).dy),
    );
  });

  testWidgets('opens device details in a bottom drawer on compact layouts', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller, size: const Size(390, 844));
    await tester.tap(find.byKey(const ValueKey<String>('this-device-card')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('devices-details-drawer')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('devices-details-drawer')),
        matching: find.text('This device'),
      ),
      findsOneWidget,
    );
    expect(find.text('Local'), findsNothing);
    final metadata = find.byKey(
      const ValueKey<String>('device-details-metadata'),
    );
    expect(metadata, findsOneWidget);
    for (final label in ['Status', 'Ping', 'Profile trust']) {
      expect(
        find.descendant(of: metadata, matching: find.text(label)),
        findsNothing,
      );
    }
    for (final label in [
      'Device type',
      'Operating system',
      'CopyPaste version',
    ]) {
      expect(
        find.descendant(of: metadata, matching: find.text(label)),
        findsOneWidget,
      );
    }
    final advanced = find.byKey(
      const ValueKey<String>('device-details-advanced'),
    );
    expect(advanced, findsNothing);
    final advancedToggle = find.byKey(
      const ValueKey<String>('device-details-advanced-toggle'),
    );
    await tester.ensureVisible(advancedToggle);
    await tester.tap(advancedToggle);
    await tester.pumpAndSettle();
    for (final label in [
      'Protocol version',
      'Device ID',
      'Profile provenance',
      'Profile updated',
    ]) {
      expect(
        find.descendant(of: advanced, matching: find.text(label)),
        findsOneWidget,
      );
    }

    final renameButton = find.byKey(const ValueKey<String>('rename-device'));
    await tester.ensureVisible(renameButton);
    await tester.pumpAndSettle();
    final buttonRect = tester.getRect(renameButton);
    final cardRect = tester.getRect(
      find.byKey(const ValueKey<String>('devices-details-drawer-card')),
    );
    expect(buttonRect.width, lessThan(cardRect.width));

    final renameIcon = find.descendant(
      of: renameButton,
      matching: find.byIcon(LucideIcons.pencil),
    );
    final renameLabel = find.descendant(
      of: renameButton,
      matching: find.text('Rename device'),
    );
    expect(renameIcon, findsOneWidget);
    expect(renameLabel, findsOneWidget);
    expect(
      tester.getRect(renameIcon).center.dy,
      closeTo(buttonRect.center.dy, 0.5),
    );
    expect(
      tester.getRect(renameLabel).center.dy,
      closeTo(buttonRect.center.dy, 0.5),
    );
  });

  testWidgets('escape closes pre-session pairing and wide device details', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller);
    await tester.tap(find.byKey(const ValueKey<String>('enter-pairing-code')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('devices-pairing-inspector')),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('devices-pairing-inspector')),
      findsNothing,
    );

    await tester.tap(
      find.byKey(const ValueKey<String>('peer-device-card-peer')),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('devices-details-inspector')),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('devices-details-inspector')),
      findsNothing,
    );
  });

  testWidgets('escape closes the compact device details drawer', (
    tester,
  ) async {
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller, size: const Size(390, 844));
    await tester.tap(find.byKey(const ValueKey<String>('this-device-card')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('devices-details-drawer')),
      findsOneWidget,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('devices-details-drawer')),
      findsNothing,
    );
  });

  testWidgets(
    'shows a device action failure as a toast without technical text',
    (tester) async {
      final gateway = _ScreenGateway()
        ..syncError = StateError('sync unavailable');
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);

      await _pumpDevices(tester, controller, size: const Size(390, 844));
      await tester.tap(
        find.byKey(const ValueKey<String>('peer-device-card-peer')),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sync now'));
      await tester.tap(find.text('Sync now'));
      await tester.pumpAndSettle();

      expect(find.text('Action failed'), findsOneWidget);
      expect(find.text('Something went wrong. Try again.'), findsOneWidget);
      expect(find.textContaining('sync unavailable'), findsNothing);
      expect(find.textContaining('StateError'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
    },
  );

  testWidgets('omits obsolete unavailable states and section headings', (
    tester,
  ) async {
    final gateway = _ScreenGateway(peers: const [], discovered: const []);
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller);

    expect(find.text('Your devices'), findsNothing);
    expect(
      find.text('Manage trusted devices and local discovery.'),
      findsNothing,
    );
    expect(
      find.text('Protected pairing is not ready on this device'),
      findsNothing,
    );
    expect(
      find.text('Protected pairing is not ready on this device.'),
      findsNothing,
    );
    expect(find.text('Trusted devices'), findsNothing);
    expect(find.text('Nearby devices'), findsOneWidget);
    expect(find.text('No devices nearby'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('this-device-card')),
      findsOneWidget,
    );
  });

  testWidgets(
    'explains pairing while no other device is paired',
    (tester) async {
      final gateway = _ScreenGateway(
        peers: const [],
        discovered: [_discoveredDevice('Nearby laptop')],
      );
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);
      await _pumpDevices(tester, controller, size: const Size(360, 1400));
      await tester.pumpAndSettle();

      final emptyState = find.byKey(
        const ValueKey<String>('devices-empty-state'),
      );
      expect(emptyState, findsOneWidget);
      expect(
        find.descendant(
          of: emptyState,
          matching: find.text('No other devices paired yet'),
        ),
        findsOneWidget,
      );
      // It sits between this device and discovery and hides neither.
      final emptyRect = tester.getRect(emptyState);
      expect(
        tester
            .getRect(find.byKey(const ValueKey<String>('this-device-card')))
            .bottom,
        lessThan(emptyRect.top),
      );
      expect(
        tester
            .getRect(find.byKey(const ValueKey<String>('nearby-devices')))
            .top,
        greaterThan(emptyRect.bottom),
      );
      expect(find.widgetWithText(Button, 'Pair'), findsOneWidget);
      for (final label in ['Add device', 'Scan QR', 'Enter code']) {
        expect(
          find.descendant(of: emptyState, matching: find.text(label)),
          findsOneWidget,
        );
      }

      // A discovery pass in flight must not replace or remove it.
      gateway.rescanPending = Completer<void>();
      await tester.tap(find.byKey(const ValueKey<String>('rescan-devices')));
      await tester.pump();
      expect(find.text('Scanning…'), findsOneWidget);
      expect(tester.getRect(emptyState), emptyRect);
      gateway.rescanPending!.complete();
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('empty-enter-pairing-code')),
      );
      await tester.pumpAndSettle();
      expect(controller.pairingEntryMode, PairingEntryMode.enterCode);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('shows the pairing explanation only for a loaded empty group', (
    tester,
  ) async {
    final emptyState = find.byKey(
      const ValueKey<String>('devices-empty-state'),
    );
    final gateway = _ScreenGateway(peers: const [], discovered: const [])
      ..loadPending = Completer<void>()
      ..loadError = StateError('runtime unavailable');
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller);
    expect(find.text('Loading'), findsOneWidget);
    expect(emptyState, findsNothing);

    gateway.loadPending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Devices are unavailable'), findsOneWidget);
    expect(emptyState, findsNothing);

    gateway
      ..loadPending = null
      ..loadError = null;
    await tester.tap(find.widgetWithText(Button, 'Try again'));
    await tester.pumpAndSettle();
    expect(emptyState, findsOneWidget);

    // A failed later refresh is a toast that keeps the explanation, and an
    // open pairing pane owns the entry points.
    gateway.loadError = StateError('runtime unavailable');
    await tester.runAsync(controller.refresh);
    await tester.pumpAndSettle();
    expect(find.text('Device refresh failed'), findsOneWidget);
    expect(emptyState, findsOneWidget);
    await tester.runAsync(controller.openInvitation);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Button>(
            find.byKey(const ValueKey<String>('empty-pair-device')),
          )
          .onPressed,
      isNull,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('empty state commands wait while the system scanner is open', (
    tester,
  ) async {
    const channel = MethodChannel('com.copypaste.app/qr_scanner');
    final result = Completer<String?>();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'scan' ? result.future : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final controller = DevicesController(
      gateway: _ScreenGateway(peers: const [], discovered: const []),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);
    await _pumpDevices(tester, controller, size: const Size(390, 1200));
    await tester.pumpAndSettle();
    const commands = [
      'empty-pair-device',
      'empty-scan-pairing-qr',
      'empty-enter-pairing-code',
    ];
    VoidCallback? action(String key) =>
        tester.widget<Button>(find.byKey(ValueKey<String>(key))).onPressed;
    for (final key in commands) {
      expect(action(key), isNotNull, reason: key);
    }

    // No pane is open while the system scanner is up, yet no other
    // pairing may start.
    await tester.tap(find.byKey(const ValueKey('empty-scan-pairing-qr')));
    await tester.pumpAndSettle();
    expect(controller.systemScanInFlight, isTrue);
    expect(controller.pairingInspectorOpen, isFalse);
    for (final key in commands) {
      expect(action(key), isNull, reason: key);
    }

    result.complete(null);
    await tester.pumpAndSettle();
    for (final key in commands) {
      expect(action(key), isNotNull, reason: key);
    }
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
    'pairing names its step and both decisions at 360 pixels and doubled text',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      final gateway = _ScreenGateway();
      gateway.session.ceremony = const PairingCeremony(
        state: PairingState.awaitingConfirmation,
        peerName: 'Pixel 8',
      );
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);
      try {
        await _pumpDevices(tester, controller, size: const Size(360, 640));
        await tester.runAsync(
          () =>
              controller.joinPairingUri('copypaste://pair/v1?test=invitation'),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey<String>('devices-pairing-drawer')),
          findsOneWidget,
        );
        final indicator = find.byKey(
          const ValueKey<String>('pairing-step-indicator'),
        );
        // Too narrow for every name, so one line names the current step.
        expect(
          find.descendant(
            of: indicator,
            matching: find.textContaining('Confirm'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: indicator, matching: find.text('Connect')),
          findsNothing,
        );
        expect(find.semantics.byLabel('Step 3 of 4: Confirm'), findsOneWidget);
        String decision(String key) => tester
            .widget<Text>(
              find
                  .descendant(
                    of: find.byKey(ValueKey<String>(key)),
                    matching: find.byType(Text),
                  )
                  .last,
            )
            .data!;
        expect(decision('pairing-decision-local'), 'Not confirmed yet');
        // The runtime does not report the other answer at this point.
        expect(decision('pairing-decision-peer'), 'Shown after you confirm');
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<String>('pairing-decision-peer')),
            matching: find.text('Pixel 8'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.widgetWithText(Button, 'Confirm'));
        await tester.pumpAndSettle();
        expect(decision('pairing-decision-local'), 'Confirmed');
        expect(decision('pairing-decision-peer'), 'Waiting for confirmation');

        // The runtime does not say whether the other device rejected or
        // closed its pane, so neither the title nor its row claims either.
        gateway.session.ceremony = const PairingCeremony(
          state: PairingState.rejected,
          peerName: 'Pixel 8',
        );
        await tester.runAsync(controller.closePairing);
        await tester.pumpAndSettle();
        await tester.runAsync(
          () =>
              controller.joinPairingUri('copypaste://pair/v1?test=invitation'),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pairing not completed'), findsOneWidget);
        expect(find.text('Pairing rejected'), findsNothing);
        expect(find.text('Rejected'), findsNothing);
        expect(decision('pairing-decision-peer'), 'Answer not known');
        expect(tester.takeException(), isNull);
      } finally {
        semantics.dispose();
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  for (final size in [const Size(1400, 900), const Size(360, 480)]) {
    testWidgets(
      'Tab walks the pairing pane in order with a visible focus ring at $size',
      (tester) async {
        final controller = DevicesController(
          gateway: _ScreenGateway(),
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);
        await tester.pumpAndSettle();
        await controller.openCodeEntry();
        await tester.pumpAndSettle();

        Future<String?> tab({bool back = false}) async {
          if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
          await tester.pumpAndSettle();
          _expectFocusRingUnclipped(tester);
          return _focusedKey();
        }

        var key = await tab();
        for (
          var step = 0;
          key != 'close-pairing-inspector' && step < 12;
          step++
        ) {
          key = await tab();
        }
        expect(key, 'close-pairing-inspector');
        // The eight code cells are one stop, not a trap or hidden stops.
        expect(await tab(), 'pairing-code-input');
        tester.testTextInput.enterText('A');
        await tester.pumpAndSettle();
        expect(_focusedKey(), 'pairing-code-input');
        expect(await tab(), 'pairing-address-input');
        expect(await tab(), 'submit-pairing-code');
        expect(await tab(back: true), 'pairing-address-input');
        expect(await tab(back: true), 'pairing-code-input');
        expect(await tab(back: true), 'close-pairing-inspector');
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'every Tab stop in the list and device details shows its focus ring at $size',
      (tester) async {
        final controller = DevicesController(
          gateway: _ScreenGateway(
            discovered: [_discoveredDevice('Nearby laptop')],
          ),
          captureProtection: _CaptureProtection(),
        );
        addTearDown(controller.dispose);
        await _pumpDevices(tester, controller, size: size);
        await tester.pumpAndSettle();
        controller.openPeerDetails('peer');
        await tester.pumpAndSettle();

        final stops = <String?>[];
        for (var step = 0; step < 14; step++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          // A stop without a ring would be an invisible one.
          _expectFocusRingUnclipped(tester);
          stops.add(_focusedKey());
        }
        final close = stops.indexOf('close-device-details');
        expect(close, isNonNegative);
        // Advanced scrolls with the details, so it comes before the actions
        // only while it is in view.
        const advanced = 'device-details-advanced-toggle';
        expect(stops.skip(close + 1).take(3), contains(advanced));
        expect(
          stops.skip(close + 1).where((stop) => stop != advanced).take(2),
          ['device-details-actions', 'remove-from-space'],
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('keeps header commands usable at narrow widths', (tester) async {
    final gateway = _ScreenGateway(peers: const [], discovered: const []);
    final controller = DevicesController(
      gateway: gateway,
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller, size: const Size(320, 640));

    for (final key in [
      'pair-device',
      'scan-pairing-qr',
      'enter-pairing-code',
    ]) {
      expect(find.byKey(ValueKey<String>(key)), findsOneWidget);
      final size = tester.getSize(find.byKey(ValueKey<String>(key)));
      expect(
        size.width,
        closeTo(size.height, 0.01),
        reason: '$key must be square',
      );
    }
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Add device'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey<String>('pair-device')),
        matching: find.byIcon(LucideIcons.plus),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey<String>('enter-pairing-code')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey<String>('devices-pairing-drawer')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('pairing-code-input')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'opens a resizable pairing inspector from every pairing command',
    (tester) async {
      final gateway = _ScreenGateway(peers: const [], discovered: const []);
      final controller = DevicesController(
        gateway: gateway,
        captureProtection: _CaptureProtection(),
      );
      addTearDown(controller.dispose);

      await _pumpDevices(tester, controller);

      await tester.tap(
        find.byKey(const ValueKey<String>('enter-pairing-code')),
      );
      await tester.pump();

      expect(
        tester
            .widget<Button>(
              find.byKey(const ValueKey<String>('this-device-card')),
            )
            .enabled,
        isFalse,
      );

      expect(
        find.byKey(const ValueKey<String>('devices-pairing-inspector')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('pairing-code-input')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('pairing-address-input')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('close-pairing-inspector')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('scan-pairing-qr')));
      await tester.pump();

      expect(
        find.byKey(const ValueKey<String>('start-pairing-scanner')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('pairing-address-input')),
        findsNothing,
      );
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('hidden devices do not intercept escape', (tester) async {
    var active = true;
    final controller = DevicesController(
      gateway: _ScreenGateway(),
      captureProtection: _CaptureProtection(),
    );
    addTearDown(controller.dispose);

    await _pumpDevices(tester, controller, isActive: () => active);
    await tester.tap(find.byKey(const ValueKey<String>('this-device-card')));
    await tester.pumpAndSettle();
    expect(controller.deviceDetailsOpen, isTrue);

    active = false;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(controller.deviceDetailsOpen, isTrue);

    active = true;
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(controller.deviceDetailsOpen, isFalse);
  });
}

Future<void> _pumpDevices(
  WidgetTester tester,
  DevicesController controller, {
  Size size = const Size(1400, 900),
  bool Function()? isActive,
  bool dark = false,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ShadcnApp(
      theme: dark ? AppTheme.dark : AppTheme.light,
      builder: AppTheme.builder,
      home: Scaffold(
        headers: [
          AppBar(
            title: const Text('Devices'),
            trailing: [DevicesHeaderActions(controller: controller)],
          ),
          const Divider(),
        ],
        child: DevicesScreen(controller: controller, isActive: isActive),
      ),
    ),
  );
  await tester.pump();
}

String? _focusedKey() {
  String? key;
  FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
    final widgetKey = element.widget.key;
    if (widgetKey is! ValueKey<String>) return true;
    key = widgetKey.value;
    return false;
  });
  return key;
}

/// The library paints the ring three pixels outside the focused control, so
/// every clip between that control and the root must leave it that room.
void _expectFocusRingUnclipped(WidgetTester tester) {
  final focused = find.byWidgetPredicate(
    (widget) => widget is FocusOutline && widget.focused,
  );
  expect(focused, findsWidgets, reason: 'no ring on ${_focusedKey()}');
  for (final element in focused.evaluate()) {
    final box = element.renderObject! as RenderBox;
    final ring = (Offset.zero & box.size).inflate(3);
    RenderObject child = box;
    for (
      var parent = box.parent;
      parent != null;
      child = parent, parent = parent.parent
    ) {
      final clip = parent is RenderClipRect && parent.clipper != null
          ? parent.clipper!.getClip(parent.size)
          : parent.describeApproximatePaintClip(child);
      if (clip == null) continue;
      final painted = MatrixUtils.transformRect(
        box.getTransformTo(parent),
        ring,
      );
      expect(
        clip.inflate(0.01).expandToInclude(painted),
        clip.inflate(0.01),
        reason:
            '${parent.runtimeType} clips the focus ring of ${_focusedKey()}',
      );
    }
  }
}

class _ScreenGateway implements DevicesGateway, NearbyPairingGateway {
  String? nearbyAddress;
  @override
  Future<DevicesPairingSession?> incomingPairing() async => null;
  @override
  Future<DevicesPairingSession> requestNearbyPairing(String address) async {
    nearbyAddress = address;
    session.ceremony = const PairingCeremony(
      state: PairingState.awaitingConfirmation,
      id: 'nearby',
      peerName: 'Nearby laptop',
    );
    return session;
  }

  _ScreenGateway({
    List<DevicePeer>? peers,
    List<DiscoveredDevice>? discovered,
    this.localEndpoint,
    this.localModel,
  }) : peers =
           peers ??
           [
             DevicePeer(
               id: 'peer',
               name: 'Phone',
               lastSeen: DateTime.utc(2026, 10, 3),
               online: true,
               details: _details(
                 name: 'Phone',
                 platform: DevicePlatform.android,
                 deviceClass: DeviceClass.phone,
                 osName: 'Android',
                 osVersion: '16',
                 presence: DevicePresence.online,
                 latency: const Duration(milliseconds: 24),
                 endpoint: '192.0.2.20:47654',
               ),
             ),
           ],
       discovered =
           discovered ??
           [
             DiscoveredDevice(
               id: 'paired',
               name: 'Tablet',
               address: '192.0.2.20:47654',
               paired: true,
               lastSeen: DateTime.utc(2026, 10, 3),
               details: _details(
                 name: 'Tablet',
                 platform: DevicePlatform.android,
                 deviceClass: DeviceClass.tablet,
                 osName: 'Android',
                 osVersion: '16',
                 presence: DevicePresence.online,
               ),
             ),
           ];

  final _ScreenSession session = _ScreenSession();
  final List<DevicePeer> peers;
  final List<DiscoveredDevice> discovered;
  final String? localEndpoint;
  final String? localModel;
  Completer<void>? rescanPending;
  int rescanCalls = 0;
  int loadCalls = 0;
  Object? syncError;
  Object? joinError;
  Completer<void>? loadPending;
  Object? loadError;
  DeviceSyncPreferences syncPreferences = const DeviceSyncPreferences();
  final List<(String?, DeviceSyncPolicy)> syncPolicyWrites = [];

  @override
  Stream<void> get changes => const Stream<void>.empty();

  @override
  Future<DevicesPairingSession> createInvitation() async => session;

  @override
  Future<DevicesPairingSession> joinFromProtectedInput({
    required String code,
    required String address,
  }) async => session;

  @override
  Future<DevicesPairingSession> joinPairingUri(String uri) async {
    if (joinError case final error?) throw error;
    return session;
  }

  @override
  Future<DevicesSnapshot> load() async {
    loadCalls++;
    await loadPending?.future;
    if (loadError case final error?) throw error;
    return DevicesSnapshot(
      thisDevice: ThisDevice(
        id: 'this-device-id',
        name: 'Desktop',
        appVersion: '1.0.0',
        protocolVersion: 1,
        details: _details(
          name: 'Desktop',
          platform: DevicePlatform.macos,
          deviceClass: DeviceClass.desktop,
          osName: 'macOS',
          osVersion: '15.6',
          presence: DevicePresence.online,
          endpoint: localEndpoint,
          model: localModel,
        ),
      ),
      peers: peers,
      discovered: discovered,
      sync: syncPreferences,
    );
  }

  @override
  Future<void> setSyncPolicy(String? deviceId, DeviceSyncPolicy policy) async {
    syncPolicyWrites.add((deviceId, policy));
    syncPreferences = deviceId == null
        ? DeviceSyncPreferences(
            thisDevice: policy,
            devices: syncPreferences.devices,
          )
        : DeviceSyncPreferences(
            thisDevice: syncPreferences.thisDevice,
            devices: {...syncPreferences.devices, deviceId: policy},
          );
  }

  @override
  Future<void> rescan() async {
    rescanCalls++;
    await rescanPending?.future;
  }

  @override
  Future<void> revoke(String peerId, {List<String> keep = const []}) async {}

  @override
  Future<void> setThisDeviceName(String name) async {}

  @override
  Future<void> sync({String? peerId}) async {
    if (syncError case final error?) throw error;
  }

  @override
  Future<void> unpair(String peerId) async {}
}

DevicePeer _statusPeer(
  String id,
  DateTime now,
  DateTime deadline, {
  DevicePresence presence = DevicePresence.online,
  bool authenticated = true,
  Duration? latency = const Duration(milliseconds: 24),
  DateTime? latencyDeadline,
}) => DevicePeer(
  id: id,
  name: id,
  lastSeen: now,
  online: true,
  details: DeviceDetails(
    presence: DevicePresenceObservation(
      state: presence,
      lastSeen: now,
      provenance: authenticated
          ? DeviceObservationProvenance.measured
          : DeviceObservationProvenance.observed,
      trust: authenticated
          ? DeviceObservationTrust.authenticated
          : DeviceObservationTrust.unverified,
      observedAt: now,
      freshUntil: deadline,
    ),
    latency: latency == null
        ? null
        : DeviceLatency(
            roundTripLatency: latency,
            provenance: DeviceObservationProvenance.measured,
            trust: DeviceObservationTrust.authenticated,
            observedAt: now,
            freshUntil: latencyDeadline ?? deadline,
          ),
  ),
);

DiscoveredDevice _discoveredDevice(String name, {bool paired = false}) =>
    DiscoveredDevice(
      id: name,
      name: name,
      address: '192.0.2.30:47654',
      paired: paired,
      lastSeen: DateTime.utc(2026, 10, 3),
      details: _details(
        name: name,
        platform: DevicePlatform.windows,
        deviceClass: DeviceClass.laptop,
        osName: 'Windows',
        osVersion: '11',
        presence: DevicePresence.online,
      ),
    );

DeviceDetails _details({
  required String name,
  required DevicePlatform platform,
  required DeviceClass deviceClass,
  required String osName,
  required String osVersion,
  required DevicePresence presence,
  Duration? latency,
  String? endpoint,
  String? model,
}) {
  final observedAt = DateTime.utc(2026, 10, 3, 12);
  return DeviceDetails(
    profile: DeviceProfile(
      model: model,
      displayName: name,
      appVersion: '1.0.0',
      protocolVersion: 1,
      platform: platform,
      deviceClass: deviceClass,
      osName: osName,
      osVersion: osVersion,
      provenance: DeviceObservationProvenance.selfReported,
      trust: DeviceObservationTrust.authenticated,
      observedAt: observedAt,
      freshUntil: observedAt.add(const Duration(hours: 1)),
    ),
    endpoint: endpoint == null
        ? null
        : DeviceEndpoint(
            lanEndpoint: endpoint,
            provenance: DeviceObservationProvenance.observed,
            trust: DeviceObservationTrust.authenticated,
            observedAt: observedAt,
            freshUntil: observedAt.add(const Duration(hours: 1)),
          ),
    latency: latency == null
        ? null
        : DeviceLatency(
            roundTripLatency: latency,
            provenance: DeviceObservationProvenance.measured,
            trust: DeviceObservationTrust.authenticated,
            observedAt: observedAt,
            freshUntil: DateTime.utc(2026, 10, 5),
          ),
    presence: DevicePresenceObservation(
      state: presence,
      lastSeen: observedAt,
      provenance: DeviceObservationProvenance.measured,
      trust: DeviceObservationTrust.authenticated,
      observedAt: observedAt,
      freshUntil: DateTime.utc(2026, 10, 5),
    ),
  );
}

class _ScreenSession implements DevicesPairingSession {
  final List<bool> confirmations = [];
  int revealInviteCalls = 0;
  int cancelCalls = 0;

  @override
  PairingCeremony ceremony = const PairingCeremony(
    state: PairingState.waitingForPeer,
  );

  @override
  Stream<PairingCeremony> get updates => const Stream<PairingCeremony>.empty();

  @override
  Future<void> cancel() async {
    cancelCalls += 1;
  }

  @override
  Future<void> confirm({required bool accept}) async {
    confirmations.add(accept);
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<PairingInvitation> revealInvitation() async {
    revealInviteCalls += 1;
    return PairingInvitation(
      qrPng: _testPng(),
      code: 'A1B2C3D4',
      address: '192.168.50.232:62951',
    );
  }

  @override
  Future<String> revealSas() async => '123456';
}

Uint8List _testPng() => base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _CaptureProtection implements PairingCaptureProtection {
  @override
  Future<bool> setEnabled(bool enabled) async => true;
}

class _SpaceScreenGateway extends _ScreenGateway implements SpaceGateway {
  final List<String> calls = [];

  @override
  Future<void> revoke(String peerId, {List<String> keep = const []}) async =>
      calls.add('revoke');

  @override
  Future<bool> cloudSignedIn() async => true;

  @override
  Future<void> changeSyncPassphrase(String passphrase) async =>
      calls.add('passphrase');

  @override
  Future<void> signOutOtherDevices() async => calls.add('sign-out-others');

  @override
  Future<void> leaveSpace() async => calls.add('leave');
}
