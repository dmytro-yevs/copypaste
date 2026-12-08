import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/features/history/controller/history_spoiler_controller.dart';
import 'package:copypaste_flutter/features/history/controller/secret_access.dart';
import 'package:copypaste_flutter/features/settings/controller/settings_controller.dart';
import 'package:copypaste_flutter/features/settings/models/settings_models.dart';
import 'package:copypaste_flutter/features/settings/repository/runtime_settings_repository.dart';
import 'package:copypaste_flutter/features/settings/view/settings_screen.dart';
import 'package:copypaste_flutter/generated/api/settings.dart' as runtime;
import 'package:copypaste_flutter/platform/security/device_authenticator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'settings_test_support.dart';

void main() {
  test('every runtime secret unlock choice maps to the same choice', () {
    for (final choice in runtime.RuntimeSecretUnlock.values) {
      final settings = RuntimeSettingsRepository.mapSettings(
        runtime.RuntimeSettingsData(
          maxFileSizeBytes: BigInt.zero,
          skipSecret: true,
          secretUnlock: choice,
          appLock: runtime.RuntimeAppLock.off,
          skipTransient: true,
          retentionDays: 0,
          historyLimit: 0,
          storageQuotaBytes: BigInt.zero,
          excludedAppIds: const [],
          lanVisibility: true,
          syncEnabled: true,
          relayUrl: '',
          portMapping: false,
          instantClipboard: true,
          notifyOnCopy: false,
          notificationPreview: true,
          soundOnCopy: false,
          fileStorage: runtime.RuntimeFileStorage.link,
          fileSaveFolder: '',
          logLevel: runtime.RuntimeLogLevel.info,
          autoDownloadFiles: false,
          restoreClipboardOnStart: false,
        ),
      );
      expect(settings.secretUnlock.name, choice.name);
    }
  });

  testWidgets('the privacy row shows the choice and saves a new one', (
    tester,
  ) async {
    final repository = FakeSettingsRepository();
    final settings = SettingsController(
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      screenshotProtection: FakeScreenshotProtection(),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(settings.dispose);
    await settings.initialize();
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Scaffold(child: SettingsScreen(controller: settings)),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey<String>('settings-section-privacy')),
        matching: find.text('Privacy'),
      ),
    );
    await tester.pump();
    await tester.pump();

    final field = find.byKey(const ValueKey('settings-secret-unlock'));
    expect(find.text('Verify to view secrets'), findsOneWidget);
    expect(
      find.descendant(of: field, matching: find.text('Once per session')),
      findsOneWidget,
    );
    await tester.ensureVisible(field);
    await tester.tap(field);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('For 5 minutes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.currentSettings.secretUnlock, SecretUnlock.fiveMinutes);
    expect(
      find.descendant(of: field, matching: find.text('For 5 minutes')),
      findsOneWidget,
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  test('changing the choice while secrets are locked asks first', () async {
    final repository = FakeSettingsRepository();
    final authenticator = _Authenticator(DeviceAuthResult.cancelled);
    final settings = SettingsController(
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      screenshotProtection: FakeScreenshotProtection(),
      secretAccess: SecretAccess(
        authenticator: authenticator,
        repository: _LockedSecrets(),
      ),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(settings.dispose);
    await settings.initialize();

    expect(await settings.setSecretUnlock(SecretUnlock.never), isFalse);
    expect(repository.currentSettings.secretUnlock, SecretUnlock.session);

    authenticator.result = DeviceAuthResult.success;
    expect(await settings.setSecretUnlock(SecretUnlock.never), isTrue);
    expect(repository.currentSettings.secretUnlock, SecretUnlock.never);
    expect(authenticator.prompts, 2);
  });

  test('a text export asks the owner first while secrets are locked', () async {
    final repository = FakeSettingsRepository();
    final authenticator = _Authenticator(DeviceAuthResult.cancelled);
    final settings = SettingsController(
      repository: repository,
      filePicker: FakeSettingsFilePicker(),
      notifications: FakeCaptureNotificationPort(),
      screenshotProtection: FakeScreenshotProtection(),
      secretAccess: SecretAccess(
        authenticator: authenticator,
        repository: _LockedSecrets(),
      ),
      captureRefreshInterval: Duration.zero,
    );
    addTearDown(settings.dispose);
    await settings.initialize();

    expect(await settings.exportTextHistory(), isNull);
    expect(repository.exportCalls, 0);

    authenticator.result = DeviceAuthResult.success;
    expect((await settings.exportTextHistory())?.exported, 4);
    expect(repository.exportCalls, 1);
  });
}

class _Authenticator implements DeviceAuthenticator {
  _Authenticator(this.result);

  DeviceAuthResult result;
  int prompts = 0;

  @override
  Future<DeviceAuthAvailability> availability() async =>
      DeviceAuthAvailability.available;

  @override
  Future<DeviceAuthResult> authenticate({required String reason}) async {
    prompts += 1;
    return result;
  }
}

class _LockedSecrets implements SecretAccessRepository {
  @override
  Future<HistorySpoilerState> readSpoilers() async =>
      const HistorySpoilerState(0, {}, locked: true);

  @override
  Future<HistorySpoilerState> unlockSecrets() async =>
      const HistorySpoilerState(1, {}, locked: true);
}
