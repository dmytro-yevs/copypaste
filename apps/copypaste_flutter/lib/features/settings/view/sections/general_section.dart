import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/device_preferences.dart';
import '../../../../app/localization/app_language.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/desktop/desktop_visibility_controller.dart';
import '../../../../platform/startup/launch_at_login.dart';
import '../../../../shared/preference_toggle.dart';
import '../../controller/launch_at_login_controller.dart';
import '../../controller/quick_paste_settings_controller.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/settings_models.dart';
import '../../models/desktop_presence.dart';
import '../confirmation_dialog.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';

/// Language, startup, clipboard restore and where the app shows itself.
class GeneralSettingsSection extends BuiltInSettingsSection {
  const GeneralSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    this.language,
    this.launchAtLogin,
    this.desktopVisibility,
    this.devicePreferences,
    this.quickPaste,
  });

  static const _language = 'result-language';
  static const _startAtLogin = 'result-start-at-login';
  static const _startInBackground = 'result-start-in-background';
  static const _restoreClipboard = 'result-restore-clipboard';
  static const _taskbarVisibility = 'result-taskbar-visibility';
  static const _trayVisibility = 'result-tray-visibility';
  static const _lightweightMode = 'result-lightweight-mode';

  /// The settings screen, which asks before hiding the last entry point.
  final BuildContext screen;
  final SettingsController controller;
  final AppLanguageController? language;
  final LaunchAtLoginController? launchAtLogin;
  final DesktopVisibilityController? desktopVisibility;
  final DevicePreferences? devicePreferences;

  /// Names the shortcut that still opens the app once it is hidden.
  final QuickPasteSettingsController? quickPaste;

  @override
  SettingsSectionId get id => SettingsSectionId.general;

  /// Android boot starts only the capture service, never the window.
  PreferenceToggle? get _startInBackgroundToggle =>
      launchAtLogin != null &&
          (defaultTargetPlatform == TargetPlatform.macOS ||
              defaultTargetPlatform == TargetPlatform.windows)
      ? devicePreferences?.startInBackground
      : null;

  static bool get _isMacOS => defaultTargetPlatform == TargetPlatform.macOS;

  static String _startupLabel(AppLocalizations l10n) =>
      defaultTargetPlatform == TargetPlatform.android
      ? l10n.settingsStartOnBootTitle
      : l10n.settingsStartAtLoginTitle;

  static String _taskbarVisibilityLabel(AppLocalizations l10n) =>
      _isMacOS ? l10n.settingsShowInDock : l10n.settingsShowInTaskbar;

  static String _trayVisibilityLabel(AppLocalizations l10n) =>
      _isMacOS ? l10n.settingsShowInMenuBar : l10n.settingsShowInSystemTray;

  static String _languageLabel(BuildContext context, AppLanguage language) =>
      language == AppLanguage.system
      ? context.l10n.settingsLanguageSystem
      : language.nativeName;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      if (language != null)
        target(
          _language,
          label: l10n.settingsLanguageTitle,
          description: l10n.settingsLanguageDescription,
          keywords: l10n.settingsLanguageKeywords,
        ),
      if (launchAtLogin != null)
        target(
          _startAtLogin,
          label: _startupLabel(l10n),
          description: l10n.settingsStartupSearchDescription,
          keywords: l10n.settingsStartupKeywords,
        ),
      if (_startInBackgroundToggle != null)
        target(
          _startInBackground,
          label: l10n.settingsStartInBackgroundTitle,
          description: l10n.settingsStartInBackgroundDescription,
        ),
      target(
        _restoreClipboard,
        label: l10n.settingsRestoreClipboardTitle,
        description: l10n.settingsRestoreClipboardDescription,
      ),
      if (desktopVisibility != null) ...[
        target(
          _taskbarVisibility,
          label: _taskbarVisibilityLabel(l10n),
          description: l10n.settingsTaskbarVisibilityDescription,
          keywords: l10n.settingsTaskbarVisibilityKeywords,
        ),
        target(
          _trayVisibility,
          label: _trayVisibilityLabel(l10n),
          description: l10n.settingsTrayVisibilityDescription,
          keywords: l10n.settingsTrayVisibilityKeywords,
        ),
        target(
          _lightweightMode,
          label: l10n.settingsLightweightModeTitle,
          description: l10n.settingsLightweightModeDescription,
          keywords: l10n.settingsLightweightModeKeywords,
        ),
      ],
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) {
    final visibility = desktopVisibility;
    return SettingsSection(
      key: sectionKey,
      title: context.l10n.settingsSectionGeneral,
      showHeading: showHeading,
      icon: id.icon,
      children: [
        if (language case final language?)
          ListenableBuilder(
            listenable: language,
            builder: (context, _) => SettingRow(
              key: keys[_language],
              highlighted: scope.isHighlighted(_language),
              title: context.l10n.settingsLanguageTitle,
              trailing: Select<AppLanguage>(
                key: const ValueKey('settings-language'),
                value: language.language,
                onChanged: (next) {
                  if (next != null) unawaited(language.select(next));
                },
                popup: SelectPopup<AppLanguage>.noVirtualization(
                  items: SelectItemList(
                    children: [
                      for (final option in AppLanguage.values)
                        SelectItemButton<AppLanguage>(
                          value: option,
                          child: Text(_languageLabel(context, option)),
                        ),
                    ],
                  ),
                ).call,
                itemBuilder: (context, selected) =>
                    Text(_languageLabel(context, selected)),
              ),
            ),
          ),
        if (launchAtLogin case final startup?)
          ListenableBuilder(
            listenable: startup,
            builder: (context, _) => _startupRow(context, scope, startup),
          ),
        if (_startInBackgroundToggle case final toggle?)
          ValueListenableBuilder<bool>(
            valueListenable: toggle,
            builder: (context, enabled, _) => SettingRow(
              key: keys[_startInBackground],
              highlighted: scope.isHighlighted(_startInBackground),
              title: context.l10n.settingsStartInBackgroundTitle,
              description: context.l10n.settingsStartInBackgroundDescription,
              trailing: Switch(
                key: const ValueKey('settings-start-in-background'),
                value: enabled,
                onChanged: (value) => unawaited(toggle.set(value)),
              ),
            ),
          ),
        if (controller.settings case final settings?)
          SettingRow(
            key: keys[_restoreClipboard],
            highlighted: scope.isHighlighted(_restoreClipboard),
            title: context.l10n.settingsRestoreClipboardTitle,
            description: context.l10n.settingsRestoreClipboardDescription,
            trailing: Switch(
              key: const ValueKey('settings-restore-clipboard'),
              value: settings.restoreClipboardOnStart,
              onChanged:
                  controller.canStart(SettingsOperation.restoreClipboardOnStart)
                  ? controller.setRestoreClipboardOnStart
                  : null,
            ),
          ),
        if (visibility != null) ...[
          ListenableBuilder(
            listenable: visibility,
            builder: (context, _) => SettingRow(
              key: keys[_taskbarVisibility],
              highlighted: scope.isHighlighted(_taskbarVisibility),
              title: _taskbarVisibilityLabel(context.l10n),
              trailing: Switch(
                key: const ValueKey('settings-show-in-taskbar'),
                value: visibility.preferences.showInTaskbar,
                onChanged: visibility.busy
                    ? null
                    : (value) => unawaited(
                        _setEntryPointVisible(
                          visibility,
                          taskbar: true,
                          visible: value,
                        ),
                      ),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: visibility,
            builder: (context, _) => SettingRow(
              key: keys[_trayVisibility],
              highlighted: scope.isHighlighted(_trayVisibility),
              title: _trayVisibilityLabel(context.l10n),
              description: context.l10n.settingsTrayVisibilityDescription,
              trailing: Switch(
                key: const ValueKey('settings-show-in-tray'),
                value: visibility.preferences.showInTray,
                onChanged: visibility.busy
                    ? null
                    : (value) => unawaited(
                        _setEntryPointVisible(
                          visibility,
                          taskbar: false,
                          visible: value,
                        ),
                      ),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: visibility,
            builder: (context, _) => SettingRow(
              key: keys[_lightweightMode],
              highlighted: scope.isHighlighted(_lightweightMode),
              title: context.l10n.settingsLightweightModeTitle,
              description: context.l10n.settingsLightweightModeDescription,
              trailing: Switch(
                key: const ValueKey('settings-lightweight-mode'),
                value: visibility.preferences.lightweightMode,
                onChanged: visibility.busy
                    ? null
                    : (value) =>
                          unawaited(visibility.setLightweightMode(value)),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _startupRow(
    BuildContext context,
    SettingsSectionScope scope,
    LaunchAtLoginController startup,
  ) {
    final l10n = context.l10n;
    return SettingRow(
      key: keys[_startAtLogin],
      highlighted: scope.isHighlighted(_startAtLogin),
      title: _startupLabel(l10n),
      description: switch (startup.status) {
        LaunchAtLoginStatus.requiresApproval =>
          defaultTargetPlatform == TargetPlatform.windows
              ? l10n.settingsStartupWindowsApproval
              : l10n.settingsStartupMacApproval,
        LaunchAtLoginStatus.unavailable => l10n.settingsStartupUnavailable,
        _ =>
          defaultTargetPlatform == TargetPlatform.android
              ? l10n.settingsStartupAndroidDescription
              : null,
      },
      trailing: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          if (startup.status == LaunchAtLoginStatus.requiresApproval)
            Button.secondary(
              onPressed: startup.openSystemSettings,
              child: Text(l10n.commonOpenSettings),
            ),
          SettingSwitch(
            label: _startupLabel(l10n),
            toggle: Switch(
              key: const ValueKey('settings-start-at-login'),
              value: startup.enabled,
              enabled: startup.status != LaunchAtLoginStatus.unavailable,
              onChanged:
                  startup.busy ||
                      startup.status == LaunchAtLoginStatus.unavailable
                  ? null
                  : startup.setEnabled,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _setEntryPointVisible(
    DesktopVisibilityController visibility, {
    required bool taskbar,
    required bool visible,
  }) async {
    final preferences = visibility.preferences;
    final otherVisible = taskbar
        ? preferences.showInTray
        : preferences.showInTaskbar;
    if (DesktopPresence.hidesLastEntryPoint(
      turningOn: visible,
      otherVisible: otherVisible,
    )) {
      final l10n = screen.l10n;
      final quickPaste = this.quickPaste;
      final confirmed = await showDestructiveConfirmation(
        screen,
        icon: LucideIcons.eyeOff,
        title: l10n.settingsHideEverywhereTitle,
        message: DesktopPresence.hiddenEverywhereMessage(
          l10n,
          registeredShortcut: quickPaste?.registeredShortcut,
          registeredShortcutDescription:
              quickPaste?.registeredShortcutDescription,
        ),
        confirmLabel: l10n.settingsHideEverywhereAction,
      );
      if (!confirmed || !screen.mounted) return;
    }
    await (taskbar
        ? visibility.setTaskbarVisible(visible)
        : visibility.setTrayVisible(visible));
  }
}
