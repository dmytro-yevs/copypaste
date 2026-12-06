import 'package:copypaste_flutter/app/navigation/navigation.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/features/settings/controller/settings_controller.dart';
import 'package:copypaste_flutter/features/settings/models/relay_address.dart';
import 'package:copypaste_flutter/features/settings/models/sync_status.dart';
import 'package:copypaste_flutter/features/settings/view/settings_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'settings_test_support.dart';

void main() {
  testWidgets('a typed relay address is saved and an invalid one is not', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakeSettingsRepository();
    final controller = SettingsController(
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      screenshotProtection: FakeScreenshotProtection(),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: AppTheme.mode,
        builder: AppTheme.builder,
        home: Scaffold(child: SettingsScreen(controller: controller)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-sync')),
        matching: find.text('Sync'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    final field = find.byKey(const ValueKey<String>('settings-relay-url-'));
    final save = find.byKey(const ValueKey<String>('settings-relay-save'));
    await tester.ensureVisible(field);

    await tester.enterText(field, 'https://relay.example.com');
    await tester.pump();
    expect(tester.widget<Button>(save).onPressed, isNull);

    await tester.enterText(field, 'wss://relay.example.com');
    await tester.pump();
    await tester.tap(save);
    await tester.pump(const Duration(milliseconds: 500));

    expect(repository.currentSettings.relayUrl, 'wss://relay.example.com');
  });

  testWidgets('a relay address typed on the compact Sync page can be saved', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = FakeSettingsRepository();
    final controller = SettingsController(
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      screenshotProtection: FakeScreenshotProtection(),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Scaffold(child: SettingsScreen(controller: controller)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('mobile-settings-section-sync')),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey<String>('settings-relay-url-'));
    final save = find.byKey(const ValueKey<String>('settings-relay-save'));
    await tester.ensureVisible(field);
    expect(tester.widget<Button>(save).onPressed, isNull);

    await tester.enterText(field, 'wss://relay.example.com');
    await tester.pump();
    expect(tester.widget<Button>(save).onPressed, isNotNull);

    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(repository.currentSettings.relayUrl, 'wss://relay.example.com');
  });

  testWidgets('an unsaved relay address keeps the compact Sync page open', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = SettingsController(
      repository: FakeSettingsRepository(),
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      screenshotProtection: FakeScreenshotProtection(),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    final navigation = AppNavigationController();
    addTearDown(navigation.dispose);
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: AppNavigationHost(
          controller: navigation,
          child: Scaffold(child: SettingsScreen(controller: controller)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('mobile-settings-section-sync')),
    );
    await tester.pumpAndSettle();
    expect(navigation.overlaysPassive, isTrue);

    final field = find.byKey(const ValueKey<String>('settings-relay-url-'));
    await tester.ensureVisible(field);
    await tester.enterText(field, 'wss://relay.example.com');
    await tester.pump();
    expect(navigation.overlaysPassive, isFalse);

    await tester.enterText(field, '');
    await tester.pump();
    expect(navigation.overlaysPassive, isTrue);
  });

  testWidgets('a relay is tested before saving and plain ws:// stays local', (
    tester,
  ) async {
    final repository = FakeSettingsRepository()
      ..relayTestResult = RelayTestResult.unauthorized;
    await _openSync(tester, repository);
    final field = find.byKey(const ValueKey<String>('settings-relay-url-'));
    final save = find.byKey(const ValueKey<String>('settings-relay-save'));
    await tester.ensureVisible(field);

    await tester.enterText(field, 'ws://relay.example.com');
    await tester.pump();
    expect(tester.widget<Button>(save).onPressed, isNull);
    expect(
      find.textContaining('Use wss:// for a relay outside your network.'),
      findsOneWidget,
    );

    await tester.enterText(field, 'wss://relay.example.com/?token=t');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('settings-relay-test')));
    await tester.pump();
    await tester.pump();
    expect(repository.relayTests, ['wss://relay.example.com/?token=t']);
    expect(
      find.textContaining('The relay refused the access token.'),
      findsOneWidget,
    );
  });

  testWidgets("a paired device's relay is offered until it is used", (
    tester,
  ) async {
    final repository = FakeSettingsRepository();
    await _openSync(tester, repository);
    repository.syncChanges.add(
      const SyncStatus(
        revision: 1,
        relayOffer: 'wss://relay.example.com/?token=t',
      ),
    );
    await tester.pump();
    expect(find.text('Your other device uses a relay'), findsOneWidget);

    final use = find.byKey(
      const ValueKey<String>('settings-relay-proposal-use'),
    );
    await tester.ensureVisible(use);
    await tester.tap(use);
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      repository.currentSettings.relayUrl,
      'wss://relay.example.com/?token=t',
    );
    expect(
      find.byKey(const ValueKey<String>('settings-relay-proposal')),
      findsNothing,
    );
  });

  testWidgets('an opened relay link is saved only after confirmation', (
    tester,
  ) async {
    final repository = FakeSettingsRepository();
    final controller = await _openSync(tester, repository);
    controller.relaySetup.openLink(
      'copypaste://relay/v1?address=wss%3A%2F%2Frelay.example.com',
    );
    await tester.pump();
    expect(find.text('Relay found'), findsOneWidget);
    expect(repository.currentSettings.relayUrl, isEmpty);

    final use = find.byKey(
      const ValueKey<String>('settings-relay-proposal-use'),
    );
    await tester.ensureVisible(use);
    await tester.tap(use);
    await tester.pump(const Duration(milliseconds: 500));
    expect(repository.currentSettings.relayUrl, 'wss://relay.example.com');
  });
}

/// Shows the Sync section of a wide settings screen.
Future<SettingsController> _openSync(
  WidgetTester tester,
  FakeSettingsRepository repository,
) async {
  await tester.binding.setSurfaceSize(const Size(1000, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final controller = SettingsController(
    repository: repository,
    filePicker: FakeSettingsFilePicker(),
    notifications: FakeCaptureNotificationPort(),
    screenshotProtection: FakeScreenshotProtection(),
    captureRefreshInterval: Duration.zero,
  );
  addTearDown(controller.dispose);
  await controller.initialize();
  await tester.pumpWidget(
    ShadcnApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: AppTheme.mode,
      builder: AppTheme.builder,
      home: Scaffold(child: SettingsScreen(controller: controller)),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(
    find.descendant(
      of: find.byKey(const ValueKey<String>('settings-section-sync')),
      matching: find.text('Sync'),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  return controller;
}
