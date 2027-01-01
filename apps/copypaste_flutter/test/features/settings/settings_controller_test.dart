import 'dart:async';

import 'package:copypaste_flutter/generated/api/error.dart' as runtime;
import 'package:copypaste_flutter/app/navigation/navigation.dart';
import 'package:copypaste_flutter/app/shell/app_shell.dart';
import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/features/settings/controller/settings_controller.dart';
import 'package:copypaste_flutter/features/settings/models/settings_models.dart';
import 'package:copypaste_flutter/features/settings/models/sync_status.dart';
import 'package:copypaste_flutter/features/settings/controller/settings_navigation_state.dart';
import 'package:copypaste_flutter/features/settings/repository/settings_repository.dart';
import 'package:copypaste_flutter/platform/android/screenshot_capture.dart';
import 'package:copypaste_flutter/features/settings/view/settings_screen.dart';
import 'package:copypaste_flutter/features/settings/view/capture_header_action.dart';
import 'package:copypaste_flutter/features/transfers/file_operations_button_progress.dart';
import 'package:copypaste_flutter/platform/capture/capture_control_state.dart';
import 'package:copypaste_flutter/features/update/update.dart';
import 'package:copypaste_flutter/platform/capture/capture_service_control.dart';
import 'package:copypaste_flutter/platform/update/app_update_platform.dart';
import 'package:copypaste_flutter/platform/notifications/capture_notification_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:pub_semver/pub_semver.dart';

import 'settings_test_support.dart';
import '../modules/modules_test_support.dart';

import 'package:copypaste_flutter/features/modules/controller/modules_controller.dart';
import 'package:copypaste_flutter/features/modules/view/modules_settings_view.dart';

void main() {
  testWidgets(
    'stopped capture offers recovery in the shared header',
    (tester) async {
      final repository = FakeSettingsRepository()
        ..capture = const CaptureSettingsState(
          running: false,
          paused: false,
          epoch: 1,
        );
      final controller = SettingsController(
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        screenshotProtection: FakeScreenshotProtection(),
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      var causeShown = 0;
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: Scaffold(
            child: CaptureHeaderAction(
              controller: controller,
              onShowCause: () => causeShown++,
            ),
          ),
        ),
      );
      expect(controller.capture!.controlState, CaptureControlState.stopped);
      expect(find.bySemanticsLabel('Resume capture'), findsOneWidget);
      expect(find.byIcon(LucideIcons.circleAlert), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('capture-header-toggle')));
      await tester.pumpAndSettle();
      expect(controller.capture!.running, isTrue);
      expect(repository.capture.paused, isFalse);
      expect(find.bySemanticsLabel('Pause capture'), findsOneWidget);
      // Resuming cannot help while something holds capture back.
      repository.capture = const CaptureSettingsState(
        running: true,
        held: true,
        paused: false,
        epoch: 3,
      );
      await controller.retry();
      await tester.pumpAndSettle();
      expect(
        find.bySemanticsLabel('Show why capture is blocked'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Resume capture'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('capture-header-toggle')));
      expect(causeShown, 1);
      await controller.toggleCapture();
      expect(repository.capture.paused, isTrue);
      // The settings switch can still explicitly disable an enabled, stopped service.
      repository.capture = const CaptureSettingsState(
        running: false,
        paused: false,
        epoch: 5,
      );
      await controller.retry();
      expect(await controller.setCapturePaused(true), isTrue);
      expect(repository.capture.paused, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    variant: TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.android,
    }),
  );

  testWidgets('capture polling notifies only for exposed value changes', (
    tester,
  ) async {
    final repository = _PollingSettingsRepository();
    final screenshot = _PollingScreenshotCapture();
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      screenshotCapture: screenshot,
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: const Duration(seconds: 3),
    );
    try {
      await controller.initialize();
      var notifications = 0;
      controller.addListener(() => notifications++);
      Future<void> poll() async {
        await tester.pump(const Duration(seconds: 3));
        await tester.pump();
      }

      await poll();
      expect(notifications, 0);

      final start = DateTime.utc(2024);
      final success = DateTime.utc(2025);
      PeerSyncStatus peer({
        String id = 'id',
        String name = 'name',
        SyncPhase phase = SyncPhase.syncing,
        DateTime? startedAt,
        DateTime? lastSuccess,
        int sent = 1,
        int received = 2,
        int skippedTooLarge = 3,
        String? error,
      }) => PeerSyncStatus(
        id: id,
        name: name,
        phase: phase,
        startedAt: startedAt,
        lastSuccess: lastSuccess,
        sent: sent,
        received: received,
        skippedTooLarge: skippedTooLarge,
        error: error,
      );
      CaptureSettingsState capture({
        bool running = true,
        bool paused = false,
        int epoch = 0,
        SyncStatus sync = const SyncStatus(),
        RuntimeSettingsHealth? health,
      }) => CaptureSettingsState(
        running: running,
        paused: paused,
        epoch: epoch,
        syncStatus: sync,
        settingsHealth: health,
      );
      Future<void> transition(CaptureSettingsState value) async {
        repository.capture = value;
        final previous = notifications;
        await poll();
        expect(notifications, previous + 1);
        await poll();
        expect(notifications, previous + 1);
      }

      await transition(capture(running: false));
      await transition(capture(paused: true));
      await transition(capture(epoch: 1));
      final peerVariants = [
        peer(),
        peer(id: 'other'),
        peer(name: 'other'),
        peer(phase: SyncPhase.failed),
        peer(startedAt: start),
        peer(lastSuccess: success),
        peer(sent: 4),
        peer(received: 4),
        peer(skippedTooLarge: 4),
        peer(error: 'error'),
      ];
      for (final value in peerVariants) {
        await transition(
          capture(
            epoch: 1,
            sync: SyncStatus(
              revision: 1,
              phase: SyncPhase.syncing,
              peers: [value],
            ),
          ),
        );
      }
      await transition(
        capture(
          epoch: 1,
          sync: const SyncStatus(revision: 2, phase: SyncPhase.syncing),
        ),
      );
      await transition(
        capture(
          epoch: 1,
          sync: const SyncStatus(revision: 2, phase: SyncPhase.synced),
        ),
      );
      await transition(
        capture(
          epoch: 1,
          sync: SyncStatus(
            revision: 2,
            phase: SyncPhase.synced,
            peers: [
              peer(),
              peer(id: 'b'),
            ],
          ),
        ),
      );
      await transition(
        capture(
          epoch: 1,
          sync: SyncStatus(
            revision: 2,
            phase: SyncPhase.synced,
            peers: [
              peer(id: 'b'),
              peer(),
            ],
          ),
        ),
      );
      final fields = <String>['field'];
      await transition(
        capture(
          epoch: 1,
          sync: SyncStatus(
            revision: 2,
            phase: SyncPhase.synced,
            peers: [
              peer(id: 'b'),
              peer(),
            ],
          ),
          health: RuntimeSettingsHealth(
            recordUnreadable: false,
            unreadableFields: fields,
          ),
        ),
      );
      fields.add('another');
      final beforeMutation = notifications;
      await poll();
      expect(notifications, beforeMutation + 1);
      expect(controller.capture!.settingsHealth!.unreadableFields, fields);
      await transition(
        capture(
          epoch: 1,
          sync: SyncStatus(
            revision: 2,
            phase: SyncPhase.synced,
            peers: [
              peer(id: 'b'),
              peer(),
            ],
          ),
          health: const RuntimeSettingsHealth(
            recordUnreadable: true,
            unreadableFields: ['field', 'another'],
          ),
        ),
      );
      expect(controller.errorMessage, contains("Couldn't read saved settings"));
      await transition(
        capture(
          epoch: 1,
          sync: SyncStatus(
            revision: 2,
            phase: SyncPhase.synced,
            peers: [
              peer(id: 'b'),
              peer(),
            ],
          ),
        ),
      );
      expect(controller.errorMessage, isNull);

      for (final status in const [
        ScreenshotCaptureStatus(enabled: false),
        ScreenshotCaptureStatus(mediaGranted: true),
        ScreenshotCaptureStatus(notificationGranted: true),
        ScreenshotCaptureStatus(running: true),
      ]) {
        screenshot.current = status;
        final previous = notifications;
        await poll();
        expect(notifications, previous + 1);
        await poll();
        expect(notifications, previous + 1);
      }

      repository.fail = true;
      final beforeError = notifications;
      await poll();
      expect(notifications, beforeError + 1);
      expect(controller.syncStatus.phase, SyncPhase.unavailable);
      repository.fail = false;
      await poll();
      expect(notifications, beforeError + 2);
      expect(controller.syncStatus.phase, SyncPhase.synced);

      repository.syncChanges.add(
        const SyncStatus(revision: 3, phase: SyncPhase.waiting),
      );
      await tester.pump();
      final beforeStale = notifications;
      await poll();
      expect(notifications, beforeStale);
      expect(controller.syncStatus.phase, SyncPhase.waiting);
      final peers = <PeerSyncStatus>[peer()];
      repository.capture = capture(
        epoch: 1,
        sync: SyncStatus(revision: 2, phase: SyncPhase.synced, peers: peers),
      );
      await poll();
      expect(notifications, beforeStale + 1);
      expect(controller.syncStatus.phase, SyncPhase.waiting);
      peers.add(peer(id: 'new'));
      await poll();
      expect(notifications, beforeStale + 2);
      expect(controller.capture!.syncStatus.peers, hasLength(2));
      expect(controller.syncStatus.phase, SyncPhase.waiting);
    } finally {
      controller.dispose();
    }
  });

  testWidgets(
    'restore confirmation survives cancellation and failure until restoration succeeds',
    (tester) async {
      final repository = _DialogRestoreRepository();
      final picker = FakeSettingsFilePicker()..restorePath = null;
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: picker,
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: SettingsScreen(controller: controller),
        ),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey<String>('settings-section-data')),
          matching: find.text('Data'),
        ),
      );
      await tester.pump();
      await tester.pump(AppMotion.emphasized);
      // The portable backup has a Restore of its own.
      final restore = find.descendant(
        of: find.byKey(const ValueKey<String>('settings-row-Restore backup')),
        matching: find.text('Restore'),
      );
      await tester.ensureVisible(restore);
      await tester.tap(restore);
      await tester.pump();
      await tester.pump(AppMotion.emphasized);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Restore'),
        ),
      );
      await tester.pump();
      await tester.pump(AppMotion.emphasized);
      expect(find.text('Replace local history?'), findsOneWidget);
      expect(find.text('Action failed'), findsNothing);
      expect(repository.restoreCalls, 0);

      picker.restorePath = '/selected.copypaste-backup';
      repository.failRestore = true;
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Restore'),
        ),
      );
      await tester.pump();
      await tester.pump(AppMotion.emphasized);
      expect(find.text('Replace local history?'), findsOneWidget);
      expect(find.text('Action failed'), findsOneWidget);
      // The failure toast closes on its own before the retry.
      await tester.pump(AppMotion.toastFailureHold);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Replace local history?'), findsOneWidget);

      repository.failRestore = false;
      repository.pending = Completer<void>();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Restore'),
        ),
      );
      await tester.pump();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Action failed'),
        ),
        findsNothing,
      );
      expect(find.text('Replace local history?'), findsOneWidget);
      expect(
        tester.widget<Button>(find.widgetWithText(Button, 'Cancel')).onPressed,
        isNull,
      );
      repository.pending!.complete();
      await tester.pump();
      await tester.pump(AppMotion.emphasized);
      expect(repository.restoreCalls, 1);
      expect(find.text('Replace local history?'), findsNothing);
      expect(find.text('History restored'), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Let the toast close on its own.
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'mobile settings categories clear the floating navigation at every text scale',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final textScale in [1.0, 2.0]) {
        await tester.binding.setSurfaceSize(const Size(320, 720));
        final controller = SettingsController(
          screenshotProtection: FakeScreenshotProtection(),
          repository: FakeSettingsRepository(),
          filePicker: FakeSettingsFilePicker(),
          notifications: FakeCaptureNotificationPort(),
          captureRefreshInterval: Duration.zero,
        );
        final navigation = AppNavigationController(
          initialDestination: AppDestination.settings,
        );
        final modules = ModulesController(
          repository: MemoryModulesRepository(),
          marketplace: MemoryModuleMarketplace(),
        );
        addTearDown(controller.dispose);
        addTearDown(navigation.dispose);
        addTearDown(modules.dispose);
        await Future.wait([controller.initialize(), modules.initialize()]);
        await tester.pumpWidget(
          ShadcnApp(
            theme: AppTheme.light,
            builder: (context, child) => AppTheme.builder(
              context,
              MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: const EdgeInsets.only(bottom: 24),
                  viewPadding: const EdgeInsets.only(bottom: 24),
                  textScaler: TextScaler.linear(textScale),
                ),
                child: child!,
              ),
            ),
            home: AppShell(
              controller: navigation,
              destinations: {
                AppDestination.history: const SizedBox.expand(),
                AppDestination.devices: const SizedBox.expand(),
                AppDestination.settings: SettingsScreen(
                  controller: controller,
                  modules: modules,
                ),
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final slug in [
          'clipboard',
          'modules',
          'privacy',
          'sync',
          'notifications',
          'data',
          'about',
        ]) {
          final category = find.byKey(
            ValueKey('mobile-settings-section-$slug'),
          );
          final categoryList = find.byKey(
            const ValueKey('settings-category-list'),
          );
          final categoryPosition = tester
              .state<ScrollableState>(
                find.descendant(
                  of: categoryList,
                  matching: find.byType(Scrollable),
                ),
              )
              .position;
          categoryPosition.jumpTo(0);
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            category,
            150,
            scrollable: find.descendant(
              of: categoryList,
              matching: find.byType(Scrollable),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(category);
          await tester.pumpAndSettle();
          final section = find.byKey(PageStorageKey('settings-$slug-scroll'));
          final position = tester
              .state<ScrollableState>(
                find
                    .descendant(of: section, matching: find.byType(Scrollable))
                    .first,
              )
              .position;
          position.jumpTo(position.maxScrollExtent);
          await tester.pumpAndSettle();
          final lastText = find
              .descendant(of: section, matching: find.byType(Text))
              .last;
          expect(
            tester.getRect(lastText).bottom,
            lessThan(
              tester
                  .getRect(find.byKey(const ValueKey('mobile-navigation-dock')))
                  .top,
            ),
            reason: '$slug at $textScale text scale must clear navigation.',
          );
          if (slug == 'data') {
            // The encrypted backup's Restore; the portable one has its own.
            final restore = find.descendant(
              of: find.byKey(
                const ValueKey<String>('settings-row-Restore backup'),
              ),
              matching: find.widgetWithText(Button, 'Restore'),
            );
            await tester.ensureVisible(restore);
            await tester.pumpAndSettle();
            await tester.tap(restore);
            await tester.pumpAndSettle();
            expect(
              find.descendant(
                of: find.byType(AlertDialog),
                matching: find.text('Restore'),
              ),
              findsOneWidget,
            );
            await tester.tap(find.widgetWithText(Button, 'Cancel'));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.byKey(const ValueKey('settings-back')));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  test('export and backup publish their progress while busy', () async {
    final repository = FakeSettingsRepository()
      ..transferSteps = const [(1, 4), (2, 4), (3, 4), (4, 4)];
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final seen = <(DataTransferKind?, double?, bool)>[];
    controller.dataTransfer.addListener(() {
      final transfer = controller.dataTransfer.value;
      seen.add((transfer?.kind, transfer?.fraction, controller.busy));
    });
    // Progress ticks reach only the progress; the controller notifies when
    // the operation starts and ends.
    var notified = 0;
    controller.addListener(() => notified++);

    expect((await controller.exportTextHistory())?.exported, 4);
    expect(notified, 2);
    final exported = seen.where((entry) => entry.$1 != null).toList();
    expect(exported, [
      (DataTransferKind.textExport, null, true),
      (DataTransferKind.textExport, 0.25, true),
      (DataTransferKind.textExport, 0.5, true),
      (DataTransferKind.textExport, 0.75, true),
      (DataTransferKind.textExport, 1.0, true),
    ]);
    expect(controller.dataTransfer.value, isNull);
    expect(controller.busy, isFalse);

    seen.clear();
    repository.transferSteps = const [(0, 0)];
    expect((await controller.createBackup())?.sizeBytes, 2048);
    expect(seen.where((entry) => entry.$1 != null).map((entry) => entry.$2), [
      null,
      1.0,
    ]);
    expect(
      seen.every((entry) => entry.$1 != DataTransferKind.textExport),
      isTrue,
    );
    expect(controller.dataTransfer.value, isNull);
  });

  test('loads and applies the selected backend settings', () async {
    final repository = FakeSettingsRepository();
    final picker = FakeSettingsFilePicker();
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: picker,
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);

    await controller.initialize();
    expect(controller.loadState, SettingsLoadState.ready);
    expect(controller.capture?.paused, isFalse);

    expect(await controller.toggleCapture(), isTrue);
    expect(controller.capture?.paused, isTrue);
    expect(await controller.setRetentionDays(30), isTrue);
    expect(controller.settings?.retentionDays, 30);
    expect(await controller.setMaxFileSizeBytes(256 * 1024 * 1024), isTrue);
    expect(controller.settings?.maxFileSizeBytes, 256 * 1024 * 1024);
    expect(repository.currentSettings.maxFileSizeBytes, 256 * 1024 * 1024);
    expect(await controller.addExcludedApp('com.example.private'), isTrue);
    expect(controller.settings?.excludedAppIds, ['com.example.private']);

    final export = await controller.exportTextHistory();
    expect(export?.exported, 4);
    expect(export?.skippedNonText, 1);
    expect((await controller.createBackup())?.sizeBytes, 2048);
    expect(await controller.restoreBackup(), isTrue);
    expect(repository.exportCalls, 1);
    expect(repository.backupCalls, 1);
    expect(repository.restoreCalls, 1);
    expect(picker.presentedPaths, [picker.exportPath, picker.backupPath]);
  });

  testWidgets(
    'warns when protected settings were recovered after a read failure',
    (tester) async {
      final repository = FakeSettingsRepository()
        ..capture = const CaptureSettingsState(
          running: true,
          paused: false,
          epoch: 0,
          settingsHealth: RuntimeSettingsHealth(
            recordUnreadable: false,
            unreadableFields: ['skip_secret'],
          ),
        );
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);

      await controller.initialize();

      expect(
        controller.errorMessage,
        contains('recovered unreadable settings'),
      );
      await tester.pumpWidget(
        ShadcnApp(home: SettingsScreen(controller: controller)),
      );
      await tester.pump();
      expect(find.text('Settings need attention'), findsOneWidget);
      expect(
        find.textContaining('recovered unreadable settings'),
        findsOneWidget,
      );
    },
  );

  test(
    'reports a persisted pause when the native capture service does not drain',
    () async {
      final repository = FakeSettingsRepository();
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureControl: _FailingStopCaptureControl(),
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      expect(await controller.toggleCapture(), isFalse);
      expect(controller.capture?.paused, isTrue);
      expect(
        controller.errorMessage,
        'Clipboard capture is paused. The Android capture service did not confirm that it stopped.',
      );
    },
  );

  test(
    'rereads capture state when resume compensation cannot be persisted',
    () async {
      final repository = _ResumeCompensationFailsRepository()
        ..capture = const CaptureSettingsState(
          running: false,
          paused: true,
          epoch: 0,
        );
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureControl: _UnavailableCaptureControl(),
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      expect(await controller.toggleCapture(), isFalse);
      expect(controller.capture?.paused, isFalse);
      expect(
        controller.errorMessage,
        'Clipboard capture permissions must be completed before capture can resume.',
      );
    },
  );

  test('posts capture feedback only after notification opt-in', () async {
    final repository = FakeSettingsRepository();
    final notifications = FakeCaptureNotificationPort();
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: notifications,
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    repository.captures.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(notifications.notifications, 0);

    expect(await controller.setNotifyOnCopy(true), isTrue);
    repository.captures.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(notifications.notifications, 1);
  });

  test('does not persist notifications when permission is denied', () async {
    final repository = FakeSettingsRepository();
    final notifications = FakeCaptureNotificationPort()
      ..permissionGranted = false;
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: notifications,
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(await controller.setNotifyOnCopy(true), isFalse);
    expect(repository.currentSettings.notifyOnCopy, isFalse);
    expect(controller.errorMessage, contains('permission'));
  });

  test(
    'uses the captured clip ID and independently hides its content',
    () async {
      final repository = FakeSettingsRepository();
      const preview = CaptureNotificationPreview(text: 'Copied text');
      repository.readPreview = (id) async {
        expect(id, 'captured-clip');
        return preview;
      };
      final notifications = FakeCaptureNotificationPort();
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: notifications,
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await controller.setNotifyOnCopy(true);
      repository.captures.add('captured-clip');
      await Future<void>.delayed(Duration.zero);
      expect(notifications.previews, [preview]);

      await controller.setNotificationPreview(false);
      repository.captures.add('another-clip');
      await Future<void>.delayed(Duration.zero);
      expect(repository.previewReads, 1);
      expect(notifications.previews, [preview, null]);
      expect(controller.settings?.notifyOnCopy, isTrue);
    },
  );

  test('does not expose a pending preview after it is disabled', () async {
    final result = Completer<CaptureNotificationPreview?>();
    final repository = FakeSettingsRepository()
      ..readPreview = (_) => result.future;
    final notifications = FakeCaptureNotificationPort();
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: notifications,
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.setNotifyOnCopy(true);
    repository.captures.add('clip');
    await Future<void>.delayed(Duration.zero);
    await controller.setNotificationPreview(false);
    result.complete(const CaptureNotificationPreview(text: 'Private text'));
    await Future<void>.delayed(Duration.zero);
    expect(notifications.previews, [null]);
  });

  test('keeps feedback working when a captured clip is unavailable', () async {
    final repository = FakeSettingsRepository()
      ..readPreview = (_) async => throw StateError('Deleted clip');
    final notifications = FakeCaptureNotificationPort();
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: notifications,
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await controller.setNotifyOnCopy(true);
    repository.captures.add('deleted-clip');
    await Future<void>.delayed(Duration.zero);
    repository.captures.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(notifications.previews, [null, null]);
    expect(controller.errorMessage, isNull);
  });

  test('notification text preserves Unicode and normalizes whitespace', () {
    expect(CaptureNotificationPreview.textPreview('a\r\nb\tc'), 'a⏎b⇥c');
    final preview = CaptureNotificationPreview.textPreview('😀' * 1001);
    expect(preview, '${'😀' * 1000}…');
  });

  test(
    'presents exclusion validation without exposing its backend field',
    () async {
      final repository = _RejectedExclusionRepository()
        ..currentSettings = const RuntimeSettings(
          retentionDays: 0,
          storageQuotaBytes: 10 * 1024 * 1024 * 1024,
          excludedAppIds: ['com.example.existing'],
          lanVisibility: true,
          syncEnabled: true,
          notifyOnCopy: false,
          soundOnCopy: false,
        );
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      addTearDown(controller.dispose);
      await controller.initialize();

      expect(await controller.addExcludedApp('a' * 257), isFalse);
      expect(
        controller.errorMessage,
        'App identifiers must be non-empty and 256 bytes or fewer.',
      );
      expect(
        controller.errorMessage,
        isNot(contains('excluded_app_bundle_ids')),
      );
      expect(controller.settings?.excludedAppIds, ['com.example.existing']);
      expect(repository.currentSettings.excludedAppIds, [
        'com.example.existing',
      ]);
    },
  );

  for (final entry in <TargetPlatform, String>{
    TargetPlatform.macOS: 'Skip automatic capture from these apps.',
    TargetPlatform.windows: 'Skip automatic capture from these apps.',
    TargetPlatform.android:
        'Accessibility capture skips these apps; other methods pause.',
    TargetPlatform.iOS: 'Available on macOS, Windows, Android, and Linux.',
    TargetPlatform.linux: 'Skip automatic capture from these apps.',
    TargetPlatform.fuchsia: 'Available on macOS, Windows, Android, and Linux.',
  }.entries) {
    testWidgets('describes exclusions on ${entry.key.name}', (tester) async {
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: FakeSettingsRepository(),
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      await controller.initialize();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ShadcnApp(
          home: Scaffold(child: SettingsScreen(controller: controller)),
        ),
      );
      await tester.pump();

      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey<String>('settings-section-privacy')),
          matching: find.text('Privacy'),
        ),
      );
      await tester.pump();
      expect(find.text(entry.value), findsOneWidget);
      expect(
        find.text(
          'Clipboard changes from these application identifiers are never captured.',
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(entry.key));
  }

  testWidgets('renders desktop settings navigation with separate sections', (
    tester,
  ) async {
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: AppTheme.mode,
        builder: AppTheme.builder,
        home: Scaffold(child: SettingsScreen(controller: controller)),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('settings-navigation-sidebar')),
      findsOneWidget,
    );
    for (final section in [
      'settings-section-clipboard',
      'settings-section-data',
      'settings-section-sync',
      'settings-section-notifications',
      'settings-section-privacy',
      'settings-section-about',
    ]) {
      expect(find.byKey(ValueKey<String>(section)), findsOneWidget);
    }
    expect(find.text('Clipboard capture'), findsOneWidget);
    // The capture row already names its state, so it shows no generic word.
    final captureRow = find.byKey(
      const ValueKey<String>('settings-row-Clipboard capture'),
    );
    expect(
      find.descendant(of: captureRow, matching: find.byType(Switch)),
      findsOneWidget,
    );
    for (final word in ['On', 'Off']) {
      expect(
        find.descendant(of: captureRow, matching: find.text(word)),
        findsNothing,
      );
    }
    expect(find.text('Storage quota'), findsOneWidget);
    expect(find.text('Excluded apps'), findsNothing);
    expect(find.byType(Card), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(
          const ValueKey<String>('settings-section-notifications'),
        ),
        matching: find.text('Notifications'),
      ),
    );
    await tester.pump();
    expect(find.text('Notification on copy'), findsOneWidget);
    expect(find.text('Clipboard capture'), findsNothing);

    final previewSwitch = find.descendant(
      of: find.ancestor(
        of: find.text('Show clipboard content'),
        matching: find.byKey(
          const ValueKey<String>('settings-row-Show clipboard content'),
        ),
      ),
      matching: find.byType(Switch),
    );
    expect(tester.widget<Switch>(previewSwitch).enabled, isFalse);
    final notifyRow = find.byKey(
      const ValueKey<String>('settings-row-Notification on copy'),
    );
    Finder notifyState(String word) =>
        find.descendant(of: notifyRow, matching: find.text(word)).hitTestable();
    expect(notifyState('Off'), findsOneWidget);
    await tester.tap(
      find.descendant(of: notifyRow, matching: find.byType(Switch)),
    );
    await tester.pump();
    expect(notifyState('On'), findsOneWidget);
    expect(notifyState('Off'), findsNothing);
    expect(tester.widget<Switch>(previewSwitch).enabled, isTrue);
    await tester.tap(previewSwitch);
    await tester.pump();
    expect(controller.settings?.notificationPreview, isFalse);

    final soundCard = find.ancestor(
      of: find.text('Sound on copy'),
      matching: find.byKey(
        const ValueKey<String>('settings-row-Sound on copy'),
      ),
    );
    await tester.tap(
      find.descendant(of: soundCard, matching: find.byType(Switch)),
    );
    await tester.pump();

    expect(find.text('Done'), findsNothing);
    expect(find.text('Settings saved.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('searches, categorizes, scrolls to, and highlights a setting', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(800, 280));
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ShadcnApp(home: SettingsScreen(controller: controller)),
    );
    await tester.pump();

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'backup',
    );
    await tester.pump();

    final result = find.byKey(
      const ValueKey<String>('settings-result-history-files'),
    );
    expect(result, findsOneWidget);
    expect(
      find.descendant(of: result, matching: find.text('Data')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('settings-result-retention')),
      findsNothing,
    );

    await tester.tap(
      find.descendant(of: result, matching: find.text('History files')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(AppMotion.standard);
    await tester.pump();

    expect(find.text('History files'), findsWidgets);
    expect(find.text('Clipboard capture'), findsNothing);
    final contentScroll = find.descendant(
      of: find.byKey(const PageStorageKey<String>('settings-data-scroll')),
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(contentScroll).position.pixels,
      greaterThan(0),
    );
    expect(
      tester
          .widgetList<OutlinedContainer>(
            find.descendant(
              of: contentScroll,
              matching: find.byType(OutlinedContainer),
            ),
          )
          .where(
            (row) =>
                row.theme ==
                AppTheme.settingsRowTheme(
                  tester.element(contentScroll),
                  highlighted: true,
                ),
          ),
      // Import, export, backup and restore.
      hasLength(4),
    );

    await tester.pump(AppMotion.settingsHighlightHold);
    await tester.pump(AppMotion.quick);

    expect(
      tester
          .widgetList<OutlinedContainer>(
            find.descendant(
              of: contentScroll,
              matching: find.byType(OutlinedContainer),
            ),
          )
          .where(
            (row) =>
                row.theme ==
                AppTheme.settingsRowTheme(
                  tester.element(contentScroll),
                  highlighted: true,
                ),
          ),
      isEmpty,
    );

    await tester.enterText(
      find.byKey(const ValueKey<String>('settings-search')),
      'setting that does not exist',
    );
    await tester.pump();

    expect(find.text('No settings found'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the settings document usable at narrow large-text sizes', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(const Size(320, 480));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    await controller.initialize();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      ShadcnApp(home: SettingsScreen(controller: controller)),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('settings-category-list')),
      findsOneWidget,
    );
    expect(find.byType(NavigationSidebar), findsNothing);
    final categoryList = find.descendant(
      of: find.byKey(const ValueKey<String>('settings-category-list')),
      matching: find.byType(Scrollable),
    );
    for (final slug in [
      'clipboard',
      'privacy',
      'sync',
      'notifications',
      'data',
      'about',
    ]) {
      final category = find.byKey(
        ValueKey<String>('mobile-settings-section-$slug'),
      );
      // Headings order the list differently, and it builds lazily.
      tester.state<ScrollableState>(categoryList).position.jumpTo(0);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(category, 150, scrollable: categoryList);
      await tester.pumpAndSettle();
      await tester.tap(category);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey<String>('settings-back')));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'opens mobile categories and returns with toolbar and system Back',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 720));
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: FakeSettingsRepository(),
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      await controller.initialize();
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: AppTheme.mode,
          builder: AppTheme.builder,
          home: Scaffold(child: SettingsScreen(controller: controller)),
        ),
      );
      await tester.pump();

      Future<void> open(String slug) async {
        final category = find.byKey(
          ValueKey<String>('mobile-settings-section-$slug'),
        );
        await tester.ensureVisible(category);
        await tester.tap(category);
        await tester.pumpAndSettle();
      }

      await open('clipboard');
      final header = find.byType(AppBar);
      final title = find.descendant(
        of: header,
        matching: find.text('Clipboard'),
      );
      final backIcon = find.descendant(
        of: header,
        matching: find.byIcon(LucideIcons.arrowLeft),
      );
      expect(
        tester.getCenter(title).dy,
        closeTo(tester.getCenter(backIcon).dy, 0.01),
      );
      expect(
        DefaultTextStyle.of(tester.element(title)).style.leadingDistribution,
        TextLeadingDistribution.even,
      );
      expect(find.text('Storage quota'), findsOneWidget);
      expect(find.text('Clipboard capture'), findsOneWidget);
      expect(find.text('Excluded apps'), findsNothing);
      await tester.tap(find.byKey(const ValueKey<String>('settings-back')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('settings-category-list')),
        findsOneWidget,
      );

      await open('data');
      expect(find.text('Encrypted backup'), findsOneWidget);
      expect(find.text('Storage quota'), findsNothing);
      expect(find.text('Clipboard capture'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey<String>('settings-category-list')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'mobile search reveals the new category and survives desktop resize',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(390, 720));
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: FakeSettingsRepository(),
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      await controller.initialize();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ShadcnApp(home: SettingsScreen(controller: controller)),
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('settings-search')),
        'retention',
      );
      await tester.pump();
      final result = find.byKey(
        const ValueKey<String>('mobile-settings-result-retention'),
      );
      expect(
        find.descendant(of: result, matching: find.text('Clipboard')),
        findsOneWidget,
      );
      await tester.tap(result);
      await tester.pumpAndSettle();
      expect(find.text('Retention'), findsOneWidget);
      final row = find.byKey(const ValueKey<String>('settings-row-Retention'));
      expect(
        tester.widget<OutlinedContainer>(row).theme,
        AppTheme.settingsRowTheme(tester.element(row), highlighted: true),
      );
      await tester.pump(AppMotion.settingsHighlightHold);
      await tester.pumpAndSettle();
      expect(
        tester.widget<OutlinedContainer>(row).theme,
        AppTheme.settingsRowTheme(tester.element(row), highlighted: false),
      );
      await tester.binding.setSurfaceSize(const Size(1000, 720));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const ValueKey<String>('settings-back')));
      await tester.pump(AppMotion.emphasized);
      await tester.pump();
      expect(
        find.byKey(const ValueKey<String>('settings-navigation-sidebar')),
        findsOneWidget,
      );
      expect(find.text('Storage quota'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a running export is its own progress indicator and excludes backup',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final repository = _SteppedExportRepository();
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      await controller.initialize();
      addTearDown(controller.dispose);
      controller.showSection(SettingsSectionId.data);
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: SettingsScreen(controller: controller),
        ),
      );
      // Button insets ease in on the first frames.
      await tester.pumpAndSettle();
      final export = find.widgetWithText(Button, 'Export');
      final idle = tester.getRect(export);
      // By row: the portable backup has a Back up of its own.
      Button button(String row, String label) => tester.widget<Button>(
        find.ancestor(
          of: find.descendant(
            of: find.byKey(ValueKey<String>('settings-row-$row')),
            matching: find.text(label),
          ),
          matching: find.byType(Button),
        ),
      );

      await tester.tap(export);
      await tester.pump();
      // No total yet: the label stays and the control reads as busy.
      expect(button('Export text history', 'Export').onPressed, isNull);
      expect(button('Encrypted backup', 'Back up').onPressed, isNull);
      final indicator = find.byType(FileOperationsButtonProgress);
      expect(
        tester.getSemantics(indicator),
        isSemantics(label: 'Export text history', value: ''),
      );

      repository.progress!(1, 4);
      await tester.pump();
      expect(find.text('25%'), findsOneWidget);
      final running = find.ancestor(
        of: find.text('25%'),
        matching: find.byType(Button),
      );
      expect(tester.getRect(running), idle);
      expect(
        tester.getSemantics(indicator),
        isSemantics(label: 'Export text history', value: '25%'),
      );

      repository.finish.complete();
      await tester.pump();
      expect(find.text('25%'), findsNothing);
      expect(indicator, findsNothing);
      expect(button('Export text history', 'Export').onPressed, isNotNull);
      expect(find.text('4 text clips'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      semantics.dispose();
    },
  );

  testWidgets(
    'Data actions keep export, backup, and confirmed restore behavior',
    (tester) async {
      final repository = FakeSettingsRepository();
      final controller = SettingsController(
        screenshotProtection: FakeScreenshotProtection(),
        repository: repository,
        filePicker: FakeSettingsFilePicker(),
        notifications: FakeCaptureNotificationPort(),
        captureRefreshInterval: Duration.zero,
      );
      await controller.initialize();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        ShadcnApp(home: SettingsScreen(controller: controller)),
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey<String>('settings-section-data')),
          matching: find.text('Data'),
        ),
      );
      await tester.pump();
      // By row: the portable backup has a Back up and a Restore of its own.
      Finder inRow(String row, Finder finder) => find.descendant(
        of: find.byKey(ValueKey<String>('settings-row-$row')),
        matching: finder,
      );
      for (final (row, label) in [
        ('Export text history', 'Export'),
        ('Encrypted backup', 'Back up'),
      ]) {
        final button = inRow(row, find.widgetWithText(Button, label));
        final clickable = tester.widget<Clickable>(
          find.descendant(of: button, matching: find.byType(Clickable)).first,
        );
        final decoration =
            clickable.decoration!.resolve(const {}) as BoxDecoration;
        expect(decoration.border?.top.style, BorderStyle.solid);
        expect(
          decoration.border?.top.color,
          Theme.of(tester.element(button)).colorScheme.border,
        );
      }
      await tester.tap(find.text('Export'));
      await tester.pump();
      expect(repository.exportCalls, 1);
      // Skipped non-text clips are expected and not mentioned.
      expect(find.text('4 text clips'), findsOneWidget);
      await tester.tap(inRow('Encrypted backup', find.text('Back up')));
      await tester.pump();
      expect(repository.backupCalls, 1);
      expect(find.text('Backup created'), findsOneWidget);
      expect(find.text('2.0 KiB'), findsOneWidget);
      // The toasts close on their own before Restore is used.
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
      final restore = inRow('Restore backup', find.text('Restore'));
      await tester.ensureVisible(restore);
      await tester.tap(restore);
      await tester.pump();
      expect(find.text('Replace local history?'), findsOneWidget);
      expect(repository.restoreCalls, 0);
      await tester.tap(find.text('Cancel'));
      await tester.pump(AppMotion.emphasized);
      await tester.pump();
      expect(repository.restoreCalls, 0);
      await tester.tap(restore);
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Restore'),
        ),
      );
      await tester.pump(AppMotion.emphasized);
      await tester.pump();
      expect(repository.restoreCalls, 1);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(seconds: 1));
    },
  );

  testWidgets('names unreadable text clips in the export toast', (
    tester,
  ) async {
    final repository = FakeSettingsRepository()..exportSkippedUndecryptable = 2;
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    await controller.initialize();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      ShadcnApp(home: SettingsScreen(controller: controller)),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-data')),
        matching: find.text('Data'),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Export'));
    await tester.pump();

    expect(find.text('Text history exported'), findsOneWidget);
    expect(find.text('4 text clips · 2 could not be read'), findsOneWidget);
    await tester.pump(kDefaultDuration);
    await tester.pump();
    expect(find.text('Text history exported').hitTestable(), findsOneWidget);
    await tester.drag(
      find.text('Text history exported'),
      Offset(-tester.getSize(find.byType(ToastEntryLayout)).width, 0),
    );
    await tester.pump();
    await tester.pump(kDefaultDuration);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Modules stays inside Settings with its existing manager', (
    tester,
  ) async {
    final controller = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    final modules = ModulesController(
      repository: MemoryModulesRepository(),
      marketplace: MemoryModuleMarketplace(),
    );
    await Future.wait([controller.initialize(), modules.initialize()]);
    addTearDown(controller.dispose);
    addTearDown(modules.dispose);
    await tester.pumpWidget(
      ShadcnApp(
        home: SettingsScreen(controller: controller, modules: modules),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-modules')),
        matching: find.text('Modules'),
      ),
    );
    await tester.pump();
    expect(find.byType(ModulesSettingsView), findsOneWidget);
    expect(find.text('Marketplace'), findsOneWidget);
    expect(find.text('Installed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offers and starts the same application update from settings', (
    tester,
  ) async {
    final settings = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    final updater = AppUpdateController(
      repository: _SettingsUpdateRepository(),
      platform: _SettingsUpdatePlatform(),
      scheduleInterval: Duration.zero,
    );
    await Future.wait([settings.initialize(), updater.initialize()]);
    addTearDown(settings.dispose);
    addTearDown(updater.dispose);

    await tester.pumpWidget(
      ShadcnApp(
        home: SettingsScreen(controller: settings, appUpdate: updater),
      ),
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-about')),
        matching: find.text('About'),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('install-app-update')),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Update now'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey<String>('install-app-update')));
    await tester.pump();

    expect(
      find.text('Continue in the Android system installer.'),
      findsOneWidget,
    );
  });

  testWidgets('installed macOS update offers Restart and invokes relaunch', (
    tester,
  ) async {
    final settings = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    var restarts = 0;
    final updater = AppUpdateController(
      repository: _SettingsUpdateRepository(),
      platform: _SettingsUpdatePlatform(
        target: AppUpdateTarget.macos,
        result: AppUpdateInstallResult.restartRequired,
      ),
      restart: () async {
        restarts++;
      },
      scheduleInterval: Duration.zero,
    );
    await Future.wait([settings.initialize(), updater.initialize()]);
    await updater.install();
    addTearDown(settings.dispose);
    addTearDown(updater.dispose);
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: SettingsScreen(controller: settings, appUpdate: updater),
      ),
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-about')),
        matching: find.text('About'),
      ),
    );
    await tester.pump();
    final restart = find.byKey(
      const ValueKey<String>('restart-after-app-update'),
    );
    await tester.ensureVisible(restart);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Restart CopyPaste'), findsOneWidget);
    expect(find.text('Quit CopyPaste'), findsNothing);
    await tester.tap(restart);
    await tester.pump();
    expect(restarts, 1);
  });

  testWidgets('shows a toast after a manual update check finds no update', (
    tester,
  ) async {
    final settings = SettingsController(
      screenshotProtection: FakeScreenshotProtection(),
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      captureRefreshInterval: Duration.zero,
    );
    final updater = AppUpdateController(
      repository: _SettingsUpdateRepository(updateAvailable: false),
      platform: _SettingsUpdatePlatform(),
      scheduleInterval: Duration.zero,
    );
    await Future.wait([settings.initialize(), updater.initialize()]);
    addTearDown(settings.dispose);
    addTearDown(updater.dispose);

    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: AppTheme.mode,
        builder: AppTheme.builder,
        home: SettingsScreen(controller: settings, appUpdate: updater),
      ),
    );
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-about')),
        matching: find.text('About'),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('check-app-update')),
    );
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byKey(const ValueKey<String>('check-app-update')));
    await tester.pump();

    expect(find.text('No updates available'), findsOneWidget);
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
  });
}

class _SteppedExportRepository extends FakeSettingsRepository {
  final finish = Completer<void>();
  DataTransferProgressCallback? progress;

  @override
  Future<TextExportResult> exportTextHistory(
    String path, {
    DataTransferProgressCallback? onProgress,
  }) async {
    progress = onProgress;
    await finish.future;
    return super.exportTextHistory(path);
  }
}

class _DialogRestoreRepository extends FakeSettingsRepository {
  bool failRestore = false;
  Completer<void>? pending;

  @override
  Future<void> restoreHistory(String path) async {
    if (failRestore) throw StateError('Backup unavailable');
    await pending?.future;
    await super.restoreHistory(path);
  }
}

class _RejectedExclusionRepository extends FakeSettingsRepository {
  @override
  Future<RuntimeSettings> updateSettings(RuntimeSettingsChange change) {
    if (change.excludedAppIds != null) {
      throw const runtime.RuntimeError(
        code: 'invalid_request',
        message:
            'excluded_app_bundle_ids contains an entry that is empty or too long',
      );
    }
    return super.updateSettings(change);
  }
}

class _FailingStopCaptureControl implements CaptureServiceControl {
  @override
  Future<void> setPaused(bool paused) async {
    if (paused) throw StateError('capture drain failed');
  }
}

class _UnavailableCaptureControl implements CaptureServiceControl {
  @override
  Future<void> setPaused(bool paused) async {
    if (!paused) throw const CaptureServiceUnavailable();
  }
}

class _ResumeCompensationFailsRepository extends FakeSettingsRepository {
  var captureWrites = 0;

  @override
  Future<CaptureSettingsState> setCapturePaused(bool paused) async {
    captureWrites++;
    if (captureWrites == 2) throw StateError('compensation unavailable');
    return super.setCapturePaused(paused);
  }
}

class _SettingsUpdateRepository implements AppUpdateRepository {
  _SettingsUpdateRepository({this.updateAvailable = true});

  final bool updateAvailable;

  late final AppReleaseAsset asset = AppReleaseAsset(
    name: 'CopyPaste-v1.0.1-android.apk',
    downloadUri: Uri.parse(
      'https://github.com/dmytro-yevs/copypaste/releases/download/v1.0.1/CopyPaste-v1.0.1-android.apk',
    ),
    sha256: 'a' * 64,
    sizeBytes: 1024,
    signatureUri: Uri.parse(
      'https://github.com/dmytro-yevs/copypaste/releases/download/v1.0.1/CopyPaste-v1.0.1-android.apk.sig',
    ),
    signatureSha256: 'b' * 64,
    signatureSizeBytes: 512,
  );

  @override
  Future<DownloadedAppUpdate> download(
    AppRelease release, {
    required void Function(double progress) onProgress,
  }) async {
    onProgress(1);
    return DownloadedAppUpdate(path: '/tmp/${asset.name}', asset: asset);
  }

  @override
  Future<AppRelease?> findUpdate({
    required Version currentVersion,
    required AppUpdateTarget target,
  }) async => updateAvailable
      ? AppRelease(
          version: Version.parse('1.0.1'),
          releaseUri: Uri.parse(
            'https://github.com/dmytro-yevs/copypaste/releases/tag/v1.0.1',
          ),
          prerelease: false,
          asset: asset,
        )
      : null;

  @override
  void dispose() {}
}

class _SettingsUpdatePlatform implements AppUpdatePlatform {
  _SettingsUpdatePlatform({
    this.target = AppUpdateTarget.android,
    this.result = AppUpdateInstallResult.started,
  });
  final AppUpdateInstallResult result;
  @override
  Future<AppUpdateInstallResult?> restoreInstallation() async => null;

  @override
  final AppUpdateTarget target;

  @override
  Future<AppUpdateAvailability> availability() async =>
      const AppUpdateAvailability.available();

  @override
  Future<String> currentVersion() async => '1.0.0';

  @override
  Future<AppUpdateInstallResult> install({
    required AppRelease release,
    DownloadedAppUpdate? package,
  }) async => result;

  @override
  Future<bool> backgroundDownloadAllowed() async => true;

  @override
  Future<void> openReleasePage(Uri uri) async {}

  @override
  Future<void> openAutoBlockerSettings() async {}
}

class _PollingSettingsRepository extends FakeSettingsRepository {
  bool fail = false;

  @override
  Future<CaptureSettingsState> captureState() async {
    if (fail) throw StateError('disconnected');
    return capture;
  }
}

class _PollingScreenshotCapture implements ScreenshotCapture {
  ScreenshotCaptureStatus current = const ScreenshotCaptureStatus();

  @override
  bool get supported => true;
  @override
  Future<ScreenshotCaptureStatus> status() async => current;
  @override
  Future<ScreenshotCaptureStatus> requestPermission() async => current;
  @override
  Future<ScreenshotCaptureStatus> setEnabled(bool enabled) async => current;
}
