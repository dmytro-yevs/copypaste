import 'dart:io';

import '../../../platform/android/android_capture_setup_gateway.dart';
import '../../../platform/android/screenshot_capture.dart';
import '../../../platform/desktop/global_shortcut.dart';
import '../../../platform/macos/macos_paste_access.dart';
import '../../../platform/macos/macos_setup_gateway.dart';
import '../../../platform/permissions/linux_integration.dart';
import '../../../platform/startup/launch_at_login.dart';
import '../../settings/repository/quick_paste_preferences_store.dart';
import '../repository/android_onboarding_store.dart';
import '../repository/onboarding_store.dart';
import 'android_onboarding_setup.dart';
import 'linux_onboarding_setup.dart';
import 'macos_onboarding_setup.dart';
import 'onboarding_setup.dart';
import 'windows_onboarding_setup.dart';

/// Creates the setup step for the host platform, or null when it has none.
///
/// [startup] is the host start-at-login adapter shared with Settings.
OnboardingSetup? platformOnboardingSetup({
  required LaunchAtLoginGateway startup,
}) {
  if (Platform.isMacOS) {
    return MacosOnboardingSetup(
      store: SharedPreferencesOnboardingStore(
        platform: OnboardingPlatform.macos,
      ),
      setup: MethodChannelMacosSetupGateway(),
      pasteAccess: MethodChannelMacosPasteAccessGateway(),
      startup: startup,
      quickPasteShortcut: _savedQuickPasteShortcut,
    );
  }
  if (Platform.isWindows) {
    return WindowsOnboardingSetup(
      store: SharedPreferencesOnboardingStore(
        platform: OnboardingPlatform.windows,
      ),
      startup: startup,
      quickPasteShortcut: _savedQuickPasteShortcut,
    );
  }
  if (Platform.isLinux) {
    return LinuxOnboardingSetup(
      store: SharedPreferencesOnboardingStore(
        platform: OnboardingPlatform.linux,
      ),
      integration: MethodChannelLinuxIntegrationPort(),
      startup: startup,
      quickPasteShortcut: _savedQuickPasteShortcut,
    );
  }
  if (Platform.isAndroid) {
    return AndroidOnboardingSetup(
      store: SharedPreferencesAndroidOnboardingStore(),
      setup: MethodChannelAndroidCaptureSetupGateway(),
      screenshots: const MethodChannelScreenshotCapture(),
    );
  }
  return null;
}

/// The shortcut saved in Quick Paste settings, unless it is switched off.
Future<DesktopShortcut?> _savedQuickPasteShortcut() async {
  final preferences = await SharedPreferencesQuickPastePreferencesStore()
      .read();
  return preferences.shortcutEnabled ? preferences.shortcut : null;
}
