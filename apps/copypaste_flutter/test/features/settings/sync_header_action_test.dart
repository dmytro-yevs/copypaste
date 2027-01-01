import 'dart:async';

import 'package:copypaste_flutter/app/navigation/navigation.dart';
import 'package:copypaste_flutter/app/shell/app_shell.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/shared/inspector_table.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/features/devices/devices.dart';
import 'package:copypaste_flutter/features/devices/device_label.dart';
import 'package:copypaste_flutter/features/settings/controller/settings_controller.dart';
import 'package:copypaste_flutter/features/settings/controller/settled_sync_status.dart';
import 'package:copypaste_flutter/features/settings/models/settings_models.dart';
import 'package:copypaste_flutter/features/settings/models/sync_status.dart';
import 'package:copypaste_flutter/features/settings/view/sync_header_action.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'settings_test_support.dart';

void main() {
  for (final layout in [
    (
      name: 'macOS title bar',
      platform: TargetPlatform.macOS,
      unified: true,
      size: const Size(1200, 720),
    ),
    (
      name: 'Windows header',
      platform: TargetPlatform.windows,
      unified: false,
      size: const Size(1200, 720),
    ),
    (
      name: 'Android header',
      platform: TargetPlatform.android,
      unified: false,
      size: const Size(390, 844),
    ),
  ]) {
    testWidgets('sync drawer opens and closes from ${layout.name}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(layout.size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _controller(FakeSettingsRepository());
      final navigation = AppNavigationController();
      addTearDown(controller.dispose);
      addTearDown(navigation.dispose);
      await controller.initialize();
      navigation.selectDestination(AppDestination.settings);
      final visibility = <bool>[];
      await tester.pumpWidget(
        _app(
          controller,
          navigation: navigation,
          unifiedTitleBar: layout.unified,
          onVisibility: (open) {
            visibility.add(open);
            navigation.setBottomOverlayOpen(open);
          },
        ),
      );

      final open = find.byKey(const ValueKey<String>('sync-header-open'));
      final drawer = find.byKey(const ValueKey<String>('sync-details-drawer'));
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(drawer, findsOneWidget);
      expect(navigation.bottomOverlayOpen, isTrue);
      final drawerRect = tester.getRect(drawer);
      if (layout.size.width >= 800) {
        expect(drawerRect.width, closeTo(AppOverlaySize.drawerPanelWidth, 2));
        expect(drawerRect.right, closeTo(layout.size.width, 2));
        final bodyRect = tester.getRect(
          find.byKey(const ValueKey('app-body-drawer-overlay')),
        );
        expect(drawerRect.top, closeTo(bodyRect.top, 2));
        expect(drawerRect.height, closeTo(bodyRect.height, 2));
        expect(open.hitTestable(), findsOneWidget);
      } else {
        expect(drawerRect.width, closeTo(layout.size.width, 2));
        expect(drawerRect.bottom, closeTo(layout.size.height, 2));
      }

      await tester.tap(
        find.byKey(const ValueKey<String>('close-sync-details')),
      );
      await tester.pumpAndSettle();
      expect(drawer, findsNothing);
      expect(navigation.bottomOverlayOpen, isFalse);

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(drawer, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(drawer, findsNothing);
      expect(navigation.bottomOverlayOpen, isFalse);
      expect(visibility, [true, false, true, false]);
    }, variant: TargetPlatformVariant.only(layout.platform));
  }

  testWidgets('a reconnect does not flash its passing states in the header', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakeSettingsRepository();
    final controller = _controller(repository);
    final navigation = AppNavigationController();
    addTearDown(controller.dispose);
    addTearDown(navigation.dispose);
    await controller.initialize();
    navigation.selectDestination(AppDestination.settings);
    await tester.pumpWidget(_app(controller, navigation: navigation));
    var revision = 10;
    Future<void> report(DeviceConnectionState connection, SyncPhase phase) {
      repository.syncChanges.add(
        SyncStatus(
          revision: ++revision,
          phase: phase,
          peers: [
            PeerSyncStatus(
              id: 'phone',
              name: 'Phone',
              phase: phase,
              connection: connection,
            ),
          ],
        ),
      );
      return tester.pump(const Duration(milliseconds: 80));
    }

    double width() => tester
        .getSize(find.byKey(const ValueKey<String>('sync-header-open')))
        .width;
    await report(DeviceConnectionState.offline, SyncPhase.waiting);
    await tester.pump();
    final offline = width();
    expect(find.text('Devices offline'), findsOneWidget);

    for (var burst = 0; burst < 5; burst++) {
      await report(DeviceConnectionState.unknown, SyncPhase.waiting);
      await report(DeviceConnectionState.online, SyncPhase.syncing);
      await report(DeviceConnectionState.online, SyncPhase.synced);
      expect(find.text('Devices offline'), findsOneWidget);
      expect(width(), offline);
    }
    await tester.pump(SettledSyncStatus.settleAfter);
    expect(find.text('Up to date'), findsOneWidget);

    // States that keep changing do not hold back the current one forever.
    final step = SettledSyncStatus.settleAfter ~/ 2;
    for (var at = Duration.zero; at < SettledSyncStatus.showAfter; at += step) {
      await report(
        DeviceConnectionState.online,
        at.inSeconds.isEven ? SyncPhase.syncing : SyncPhase.waiting,
      );
      await tester.pump(step);
    }
    expect(find.text('Up to date'), findsNothing);
    await tester.pump(SettledSyncStatus.showAfter);
  });

  testWidgets('header reflects backend sync phases and rejects stale updates', (
    tester,
  ) async {
    final repository = FakeSettingsRepository();
    final controller = _controller(repository);
    addTearDown(controller.dispose);
    await controller.initialize();
    await tester.pumpWidget(_app(controller));
    var revision = 10;
    for (final phase in [
      SyncPhase.waiting,
      SyncPhase.syncing,
      SyncPhase.synced,
      SyncPhase.failed,
      SyncPhase.disabled,
    ]) {
      revision++;
      repository.syncChanges.add(
        SyncStatus(
          revision: revision,
          phase: phase,
          peers: [
            PeerSyncStatus(
              id: 'phone',
              name: 'Phone',
              phase: phase,
              connection: DeviceConnectionState.online,
              issues: phase == SyncPhase.failed ? [_versionIssue()] : const [],
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(SettledSyncStatus.settleAfter);
      final buttonContext = tester.element(
        find.byKey(const ValueKey<String>('sync-header-open')),
      );
      final icon = tester.widget<Icon>(find.byIcon(LucideIcons.network));
      final tone = switch (phase) {
        SyncPhase.syncing => AppStatusTone.info,
        SyncPhase.synced => AppStatusTone.success,
        SyncPhase.failed => AppStatusTone.error,
        _ => AppStatusTone.muted,
      };
      expect(icon.color, AppTheme.statusColor(buttonContext, tone));
      expect(controller.syncStatus.phase, phase);
    }
    repository.syncChanges.add(
      const SyncStatus(revision: 1, phase: SyncPhase.synced),
    );
    await tester.pumpAndSettle();
    expect(controller.syncStatus.phase, SyncPhase.disabled);
  });

  testWidgets(
    'pending items keep the completed phase and show an item warning',
    (tester) async {
      final repository = FakeSettingsRepository()
        ..capture = CaptureSettingsState(
          running: true,
          paused: false,
          epoch: 0,
          syncStatus: SyncStatus(
            revision: 1,
            phase: SyncPhase.synced,
            peers: [
              PeerSyncStatus(
                id: 'phone',
                name: 'Android phone',
                phase: SyncPhase.synced,
                connection: DeviceConnectionState.online,
                issues: [
                  SyncIssue(
                    code: SyncIssueCode.itemsUnavailable,
                    severity: 'warning',
                    blocking: false,
                    pending: true,
                    since: DateTime(2026, 10, 25),
                    count: 5,
                  ),
                ],
              ),
            ],
          ),
        );
      final controller = _controller(repository);
      addTearDown(controller.dispose);
      await controller.initialize();
      await tester.pumpWidget(_app(controller));
      await tester.tap(find.byKey(const ValueKey<String>('sync-header-open')));
      await tester.pumpAndSettle();
      expect(controller.syncStatus.phase, SyncPhase.synced);
      expect(
        find.text('Partially synced', findRichText: true),
        findsNWidgets(2),
      );
      expect(find.text('Up to date'), findsNothing);
      expect(find.text('Some clips are unavailable (5)'), findsOneWidget);
      expect(find.text('Some requested clips weren\'t sent.'), findsOneWidget);
      expect(find.text('Synchronization needs attention'), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'drawer shows active devices and offline peers without stale errors',
    (tester) async {
      final now = DateTime(2026, 10, 7, 20);
      final repository = FakeSettingsRepository()
        ..capture = const CaptureSettingsState(
          running: true,
          paused: false,
          epoch: 0,
          syncStatus: SyncStatus(
            revision: 1,
            phase: SyncPhase.syncing,
            peers: [
              PeerSyncStatus(
                connection: DeviceConnectionState.online,
                id: 'phone',
                name: 'Android phone',
                phase: SyncPhase.syncing,
              ),
              PeerSyncStatus(
                connection: DeviceConnectionState.offline,
                id: 'windows',
                name: 'Windows desktop',
                phase: SyncPhase.waiting,
              ),
            ],
          ),
        );
      final controller = _controller(repository);
      final devices = DevicesController(
        gateway: _Devices(now),
        captureProtection: _Protection(),
        now: () => now,
      );
      addTearDown(controller.dispose);

      await controller.initialize();
      final visibility = <bool>[];
      await tester.pumpWidget(
        _app(controller, devices: devices, onVisibility: visibility.add),
      );
      await tester.tap(find.byKey(const ValueKey<String>('sync-header-open')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('sync-details-drawer')),
        findsOneWidget,
      );
      final phoneLabel = find.byWidgetPredicate(
        (widget) => widget is DeviceLabel && widget.name == 'Android phone',
      );
      expect(phoneLabel, findsOneWidget);
      expect(
        tester.widget<DeviceLabel>(phoneLabel).deviceClass,
        DeviceClass.phone,
      );
      expect(
        find.descendant(
          of: phoneLabel,
          matching: find.byIcon(LucideIcons.smartphone),
        ),
        findsOneWidget,
      );
      expect(find.text('17 ms'), findsNothing);
      expect(find.text('192.168.1.2:47654'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('sync-peer-details-phone')));
      await tester.pumpAndSettle();
      expect(find.text('17 ms'), findsOneWidget);
      expect(find.byType(InspectorTable), findsWidgets);
      expect(find.text('Clips sent'), findsNothing);
      expect(find.text('Clips received'), findsNothing);
      expect(find.text('192.168.1.2:47654'), findsOneWidget);
      final desktopLabel = find.byWidgetPredicate(
        (widget) => widget is DeviceLabel && widget.name == 'Windows desktop',
      );
      await tester.scrollUntilVisible(
        desktopLabel,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('sync-details-drawer')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(desktopLabel, findsOneWidget);
      expect(
        tester.widget<DeviceLabel>(desktopLabel).deviceClass,
        DeviceClass.desktop,
      );
      expect(
        find.descendant(
          of: desktopLabel,
          matching: find.byIcon(LucideIcons.monitor),
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('Offline', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('Waiting for sync'), findsNothing);
      expect(find.text('Needs attention'), findsNothing);
      expect(find.text('Synchronization needs attention'), findsNothing);
      expect(find.text('The device stopped responding.'), findsNothing);
      expect(find.text('Syncing'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(
        find.byKey(const ValueKey<String>('close-sync-details')),
      );
      await tester.pumpAndSettle();
      devices.dispose();
      expect(visibility, [true, false]);
      expect(
        find.byKey(const ValueKey<String>('sync-details-drawer')),
        findsNothing,
      );
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );

  testWidgets(
    'version blockers remain current while offline and disappear only after compatible evidence',
    (tester) async {
      final repository = FakeSettingsRepository();
      final controller = _controller(repository);
      addTearDown(controller.dispose);
      await controller.initialize();
      final history = [
        SyncLogEntry(
          peerId: 'phone',
          timestamp: DateTime(2026, 10, 25, 10, 10),
          kind: 'problem_detected',
          issueCode: SyncIssueCode.versionMismatch,
          issueSeverity: 'error',
        ),
      ];
      void publish(
        int revision, {
        required DeviceConnectionState connection,
        required bool blocked,
        SyncPhase phase = SyncPhase.failed,
      }) {
        repository.syncChanges.add(
          SyncStatus(
            revision: revision,
            phase: phase,
            log: history,
            peers: [
              PeerSyncStatus(
                id: 'phone',
                name: 'Phone',
                phase: phase,
                connection: connection,
                issues: blocked ? [_versionIssue()] : const [],
              ),
            ],
          ),
        );
      }

      publish(1, connection: DeviceConnectionState.online, blocked: true);
      await tester.pumpWidget(_app(controller));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('sync-header-open')));
      await tester.pumpAndSettle();
      expect(
        find.text('Incompatible versions'),
        findsNWidgets(2),
      ); // Current condition and its historical event.
      expect(find.text('Update CopyPaste on both devices.'), findsOneWidget);
      publish(2, connection: DeviceConnectionState.offline, blocked: true);
      await tester.pumpAndSettle();
      expect(find.text('Incompatible versions'), findsNWidgets(2));
      expect(
        find.textContaining('Offline', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('1 device needs attention'), findsOneWidget);
      publish(
        3,
        connection: DeviceConnectionState.online,
        blocked: false,
        phase: SyncPhase.waiting,
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Incompatible versions'),
        findsOneWidget,
      ); // History alone remains after resolution.
      expect(find.text('Update CopyPaste on both devices.'), findsNothing);
      expect(find.text('Up to date'), findsNothing);
      publish(
        4,
        connection: DeviceConnectionState.online,
        blocked: false,
        phase: SyncPhase.synced,
      );
      await tester.pumpAndSettle();
      expect(find.text('Up to date', findRichText: true), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('close-sync-details')));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a cleared problem is one activity row with its period', (
    tester,
  ) async {
    final repository = FakeSettingsRepository()
      ..capture = CaptureSettingsState(
        running: true,
        paused: false,
        epoch: 0,
        syncStatus: SyncStatus(
          revision: 1,
          phase: SyncPhase.synced,
          peers: const [
            PeerSyncStatus(
              id: 'phone',
              name: 'Android phone',
              phase: SyncPhase.synced,
              connection: DeviceConnectionState.online,
            ),
          ],
          log: [
            SyncLogEntry(
              peerId: 'phone',
              timestamp: DateTime(2026, 10, 25, 10, 10),
              resolved: DateTime(2026, 10, 25, 10, 18),
              kind: 'problem_detected',
              issueCode: SyncIssueCode.storageFull,
              issueSeverity: 'error',
            ),
          ],
        ),
      );
    final controller = _controller(repository);
    addTearDown(controller.dispose);
    await controller.initialize();
    await tester.pumpWidget(_app(controller));
    await tester.tap(find.byKey(const ValueKey<String>('sync-header-open')));
    await tester.pumpAndSettle();
    expect(find.text('Storage full'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'10:10.* – .*10:18.* · Android phone$')),
      findsOneWidget,
    );
  });

  testWidgets('only the activity list scrolls; devices stay in view', (
    tester,
  ) async {
    final repository = FakeSettingsRepository()
      ..capture = CaptureSettingsState(
        running: true,
        paused: false,
        epoch: 0,
        syncStatus: SyncStatus(
          revision: 1,
          phase: SyncPhase.synced,
          peers: const [
            PeerSyncStatus(
              id: 'phone',
              name: 'Android phone',
              phase: SyncPhase.synced,
              connection: DeviceConnectionState.online,
            ),
          ],
          log: [
            for (var index = 0; index < 40; index++)
              SyncLogEntry(
                peerId: 'phone',
                timestamp: DateTime(2026, 10, 25, 10, index),
                kind: 'problem_detected',
                issueCode: index == 0
                    ? SyncIssueCode.storageFull
                    : SyncIssueCode.historyLocked,
              ),
          ],
        ),
      );
    final controller = _controller(repository);
    addTearDown(controller.dispose);
    await controller.initialize();
    await tester.pumpWidget(_app(controller));
    await tester.tap(find.byKey(const ValueKey<String>('sync-header-open')));
    await tester.pumpAndSettle();
    final device = find.byWidgetPredicate(
      (widget) => widget is DeviceLabel && widget.name == 'Android phone',
    );
    final before = tester.getTopLeft(device);
    expect(find.text('Storage full'), findsOneWidget);
    await tester.drag(
      find.byKey(const ValueKey<String>('sync-details-activity')),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(find.text('Storage full'), findsNothing);
    expect(tester.getTopLeft(device), before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty sync drawer starts pairing on the Devices screen', (
    tester,
  ) async {
    final repository = FakeSettingsRepository()
      ..capture = const CaptureSettingsState(
        running: true,
        paused: false,
        epoch: 0,
        syncStatus: SyncStatus(revision: 1, phase: SyncPhase.waiting),
      );
    final controller = _controller(repository);
    final devices = _InvitingDevices();
    addTearDown(controller.dispose);
    addTearDown(devices.dispose);
    await controller.initialize();
    var opened = 0;
    await tester.pumpWidget(
      _app(controller, devices: devices, onOpenDevices: () => opened++),
    );
    await tester.tap(find.byKey(const ValueKey<String>('sync-header-open')));
    await tester.pumpAndSettle();
    expect(
      find.text('Pair a device to sync clipboard history.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Pair a device'));
    await tester.pumpAndSettle();
    expect(opened, 1);
    expect(devices.invitations, 1);
    expect(
      find.byKey(const ValueKey<String>('sync-details-drawer')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('sync details fit a narrow phone with enlarged text', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    final repository = FakeSettingsRepository()
      ..capture = const CaptureSettingsState(
        running: true,
        paused: false,
        epoch: 0,
        syncStatus: SyncStatus(
          phase: SyncPhase.failed,
          peers: [
            PeerSyncStatus(
              id: 'phone',
              name: 'Android phone',
              phase: SyncPhase.failed,
              error: 'The device stopped responding.',
            ),
          ],
        ),
      );
    final controller = _controller(repository);
    addTearDown(controller.dispose);
    await controller.initialize();
    await tester.pumpWidget(_app(controller));
    await tester.tap(find.byKey(const ValueKey<String>('sync-header-open')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey<String>('close-sync-details')));
    await tester.pumpAndSettle();
  });
}

SyncIssue _versionIssue() => SyncIssue(
  code: SyncIssueCode.versionMismatch,
  severity: 'error',
  blocking: true,
  pending: false,
  since: DateTime(2026, 10, 25, 10, 10),
);

SettingsController _controller(FakeSettingsRepository repository) =>
    SettingsController(
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      screenshotProtection: FakeScreenshotProtection(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );

Widget _app(
  SettingsController controller, {
  DevicesController? devices,
  VoidCallback? onOpenDevices,
  ValueChanged<bool>? onVisibility,
  AppNavigationController? navigation,
  bool unifiedTitleBar = false,
}) => ShadcnApp(
  theme: AppTheme.light,
  builder: AppTheme.builder,
  home: navigation != null
      ? AppShell(
          controller: navigation,
          unifiedTitleBar: unifiedTitleBar,
          headerActions: {
            AppDestination.settings: [
              SyncHeaderAction(
                controller: controller,
                devices: devices,
                onOpenDevices: onOpenDevices,
                onDrawerVisibilityChanged: onVisibility,
              ),
            ],
          },
          destinations: const {
            AppDestination.history: Text('History body'),
            AppDestination.devices: Text('Devices body'),
            AppDestination.settings: Text('Settings body'),
          },
        )
      : Scaffold(
          child: Center(
            child: SyncHeaderAction(
              controller: controller,
              devices: devices,
              onOpenDevices: onOpenDevices,
              onDrawerVisibilityChanged: onVisibility,
            ),
          ),
        ),
);

class _InvitingDevices extends DevicesController {
  _InvitingDevices()
    : super(gateway: _NoPeers(), captureProtection: _Protection());
  int invitations = 0;
  @override
  Future<void> openInvitation() async {
    invitations++;
  }
}

class _NoPeers implements DevicesGateway {
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<DevicesSnapshot> load() async => const DevicesSnapshot(
    thisDevice: ThisDevice(
      name: 'Mac',
      appVersion: '1.0.6',
      protocolVersion: 6,
    ),
    discovered: [],
    peers: [],
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Devices implements DevicesGateway {
  _Devices(this.now);
  final DateTime now;
  bool windowsOnline = false;
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  Future<DevicesSnapshot> load() async => DevicesSnapshot(
    thisDevice: const ThisDevice(
      name: 'Mac',
      appVersion: '1.0.6',
      protocolVersion: 6,
    ),
    discovered: const [],
    peers: [
      DevicePeer(
        id: 'phone',
        name: 'Android phone',
        lastSeen: now,
        online: true,
        details: DeviceDetails(
          profile: DeviceProfile(
            displayName: 'Android phone',
            platform: DevicePlatform.android,
            deviceClass: DeviceClass.phone,
            provenance: DeviceObservationProvenance.selfReported,
            trust: DeviceObservationTrust.authenticated,
            observedAt: now,
          ),
          endpoint: DeviceEndpoint(
            lanEndpoint: '192.168.1.2:47654',
            provenance: DeviceObservationProvenance.observed,
            trust: DeviceObservationTrust.authenticated,
            observedAt: now,
          ),
          latency: DeviceLatency(
            roundTripLatency: const Duration(milliseconds: 17),
            provenance: DeviceObservationProvenance.measured,
            trust: DeviceObservationTrust.authenticated,
            observedAt: now,
            freshUntil: now.add(const Duration(minutes: 1)),
          ),
        ),
      ),
      DevicePeer(
        id: 'windows',
        name: 'Windows desktop',
        lastSeen: now,
        online: windowsOnline,
        details: DeviceDetails(
          presence: DevicePresenceObservation(
            state: windowsOnline
                ? DevicePresence.online
                : DevicePresence.offline,
            lastSeen: now,
            provenance: DeviceObservationProvenance.measured,
            trust: DeviceObservationTrust.authenticated,
            observedAt: now,
            freshUntil: now.add(const Duration(minutes: 1)),
          ),
          profile: DeviceProfile(
            displayName: 'Windows desktop',
            platform: DevicePlatform.windows,
            deviceClass: DeviceClass.desktop,
            provenance: DeviceObservationProvenance.selfReported,
            trust: DeviceObservationTrust.authenticated,
            observedAt: now,
          ),
        ),
      ),
    ],
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Protection implements PairingCaptureProtection {
  @override
  Future<bool> setEnabled(bool enabled) async => true;
}
