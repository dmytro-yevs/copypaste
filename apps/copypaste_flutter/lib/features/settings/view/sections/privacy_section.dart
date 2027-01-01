import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_motion.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_tooltip.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/permissions/linux_integration.dart';
import '../../../../shared/dialogs/question_dialog.dart';
import '../../../../shared/linux_capture_blocker_text.dart';
import '../../../applications/controller/application_directory.dart';
import '../../../applications/repository/application_catalog.dart';
import '../../../applications/view/application_picker.dart';
import '../../controller/quick_paste_settings_controller.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/settings_models.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// Applications capture ignores, what it skips, when secret clips ask for
/// verification and screenshot protection.
class PrivacySettingsSection extends BuiltInSettingsSection {
  const PrivacySettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    required this.applications,
    required this.directory,
    this.linuxDesktop,
  });

  static const _excludedApplications = 'result-excluded-applications';
  static const _skipSecret = 'result-skip-secret';
  static const _secretUnlock = 'result-secret-unlock';
  static const _appLock = 'result-app-lock';
  static const _skipTransient = 'result-skip-transient';
  static const _blockScreenshots = 'result-block-screenshots';

  /// The settings screen, which shows the application picker.
  final BuildContext screen;
  final SettingsController controller;

  /// Applications the excluded applications list picks from.
  final ApplicationCatalog applications;

  /// Names and icons of the excluded applications, kept by the screen.
  final ApplicationDirectory directory;

  /// Holds the Linux desktop integration status; null on other platforms.
  final QuickPasteSettingsController? linuxDesktop;

  @override
  SettingsSectionId get id => SettingsSectionId.privacy;

  String _screenshotProtectionDescription(AppLocalizations l10n) =>
      controller.blockScreenshotsSupported
      ? l10n.settingsBlockScreenshotsDescription
      : l10n.settingsBlockScreenshotsUnsupported;

  static String _secretUnlockLabel(AppLocalizations l10n, SecretUnlock value) =>
      switch (value) {
        SecretUnlock.always => l10n.settingsSecretUnlockAlways,
        SecretUnlock.session => l10n.settingsSecretUnlockSession,
        SecretUnlock.oneMinute => l10n.settingsSecretUnlockMinutes(1),
        SecretUnlock.fiveMinutes => l10n.settingsSecretUnlockMinutes(5),
        SecretUnlock.fifteenMinutes => l10n.settingsSecretUnlockMinutes(15),
        SecretUnlock.thirtyMinutes => l10n.settingsSecretUnlockMinutes(30),
        SecretUnlock.oneHour => l10n.settingsSecretUnlockOneHour,
        SecretUnlock.never => l10n.settingsSecretUnlockNever,
      };

  static String _appLockLabel(AppLocalizations l10n, AppLock value) =>
      switch (value) {
        AppLock.off => l10n.settingsAppLockOff,
        AppLock.immediately => l10n.settingsAppLockImmediately,
        AppLock.oneMinute => l10n.settingsAppLockAfterMinutes(1),
        AppLock.fiveMinutes => l10n.settingsAppLockAfterMinutes(5),
        AppLock.fifteenMinutes => l10n.settingsAppLockAfterMinutes(15),
        AppLock.oneHour => l10n.settingsAppLockAfterOneHour,
      };

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      target(
        _excludedApplications,
        label: l10n.settingsExcludedAppsTitle,
        description: l10n.settingsExcludedAppsSearchDescription,
        keywords: l10n.settingsExcludedAppsKeywords,
      ),
      target(
        _skipSecret,
        label: l10n.settingsSkipSecretTitle,
        description: l10n.settingsSkipSecretDescription,
        keywords: l10n.settingsSkipSecretKeywords,
      ),
      target(
        _secretUnlock,
        label: l10n.settingsSecretUnlockTitle,
        description: l10n.settingsSecretUnlockDescription,
        keywords: l10n.settingsSecretUnlockKeywords,
      ),
      target(
        _appLock,
        label: l10n.settingsAppLockTitle,
        description: l10n.settingsAppLockDescription,
        keywords: l10n.settingsAppLockKeywords,
      ),
      target(
        _skipTransient,
        label: l10n.settingsSkipTransientTitle,
        description: l10n.settingsSkipTransientDescription,
        keywords: l10n.settingsSkipTransientKeywords,
      ),
      target(
        _blockScreenshots,
        label: l10n.settingsBlockScreenshotsTitle,
        description: _screenshotProtectionDescription(l10n),
        keywords: l10n.settingsBlockScreenshotsKeywords,
      ),
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) {
    final settings = controller.settings!;
    final l10n = context.l10n;
    return SettingsSection(
      showHeading: showHeading,
      icon: id.icon,
      key: sectionKey,
      title: l10n.settingsSectionPrivacy,
      children: [
        OutlinedContainer(
          key: keys[_excludedApplications],
          duration: AppMotion.resolve(context, AppMotion.quick),
          theme: AppTheme.settingsRowTheme(
            context,
            highlighted: scope.isHighlighted(_excludedApplications),
          ),
          clipBehavior: Clip.none,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.settingsExcludedAppsTitle).medium(),
                        const Gap(AppSpacing.xs),
                        Text(switch (defaultTargetPlatform) {
                          TargetPlatform.macOS ||
                          TargetPlatform.windows ||
                          TargetPlatform.linux =>
                            l10n.settingsExcludedAppsDesktopDescription,
                          TargetPlatform.android =>
                            l10n.settingsExcludedAppsAndroidDescription,
                          TargetPlatform.iOS || TargetPlatform.fuchsia =>
                            l10n.settingsExcludedAppsUnsupportedDescription,
                        }).muted().textSmall(),
                      ],
                    ),
                  ),
                  const Gap(AppSpacing.md),
                  Button.secondary(
                    onPressed:
                        controller.canStart(SettingsOperation.excludedApps)
                        ? _addExcludedApplication
                        : null,
                    leading: const AppIconFrame(child: Icon(LucideIcons.plus)),
                    child: Text(l10n.settingsExcludedAppsAdd),
                  ),
                ],
              ),
              if (linuxDesktop case final linux?)
                ListenableBuilder(
                  listenable: linux,
                  builder: (context, _) =>
                      _pausedCapture(context, linux.linuxIntegration),
                ),
              if (settings.excludedAppIds.isEmpty) ...[
                const Gap(AppSpacing.lg),
                Text(l10n.settingsExcludedAppsEmpty).muted().textSmall(),
              ] else ...[
                const Gap(AppSpacing.md),
                for (final appId in settings.excludedAppIds)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: ApplicationIdentity(
                      key: ValueKey('excluded-app-$appId'),
                      id: appId,
                      directory: directory,
                      builder: (context, app, label) => Row(
                        children: [
                          Expanded(child: label.small()),
                          AppTooltip(
                            tooltip: (context) => TooltipContainer(
                              child: Text(
                                context.l10n.settingsExcludedAppsRemove(
                                  app.name,
                                ),
                              ),
                            ),
                            child: Semantics(
                              label: context.l10n.settingsExcludedAppsRemove(
                                app.name,
                              ),
                              button: true,
                              child: Button.ghost(
                                style: AppTheme.controlButtonStyle(
                                  const ButtonStyle.ghostIcon(),
                                ),
                                onPressed:
                                    controller.canStart(
                                      SettingsOperation.excludedApps,
                                    )
                                    ? () => controller.removeExcludedApp(appId)
                                    : null,
                                child: const AppIconFrame(
                                  child: Icon(LucideIcons.x),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
        SettingRow(
          key: keys[_skipSecret],
          highlighted: scope.isHighlighted(_skipSecret),
          title: l10n.settingsSkipSecretTitle,
          description: l10n.settingsSkipSecretDescription,
          trailing: Switch(
            key: const ValueKey('skip-secret-switch'),
            value: settings.skipSecret,
            onChanged: controller.canStart(SettingsOperation.skipSecret)
                ? controller.setSkipSecret
                : null,
          ),
        ),
        SettingRow(
          key: keys[_secretUnlock],
          highlighted: scope.isHighlighted(_secretUnlock),
          title: l10n.settingsSecretUnlockTitle,
          description: l10n.settingsSecretUnlockDescription,
          trailing: Select<SecretUnlock>(
            key: const ValueKey('settings-secret-unlock'),
            value: settings.secretUnlock,
            onChanged:
                canChangeSetting(controller, SettingsOperation.secretUnlock)
                ? (next) {
                    if (next != null) {
                      unawaited(
                        controller.setSecretUnlock(
                          next,
                          confirmInApp: () async =>
                              context.mounted &&
                              await confirmOwnerInApp(context),
                        ),
                      );
                    }
                  }
                : null,
            popup: SelectPopup<SecretUnlock>.noVirtualization(
              items: SelectItemList(
                children: [
                  for (final value in SecretUnlock.values)
                    SelectItemButton<SecretUnlock>(
                      value: value,
                      child: Text(_secretUnlockLabel(l10n, value)),
                    ),
                ],
              ),
            ).call,
            itemBuilder: (context, value) =>
                Text(_secretUnlockLabel(l10n, value)),
          ),
        ),
        SettingRow(
          key: keys[_appLock],
          highlighted: scope.isHighlighted(_appLock),
          title: l10n.settingsAppLockTitle,
          description: l10n.settingsAppLockDescription,
          trailing: Select<AppLock>(
            key: const ValueKey('settings-app-lock'),
            value: settings.appLock,
            onChanged: canChangeSetting(controller, SettingsOperation.appLock)
                ? (next) {
                    if (next != null) unawaited(controller.setAppLock(next));
                  }
                : null,
            popup: SelectPopup<AppLock>.noVirtualization(
              items: SelectItemList(
                children: [
                  for (final value in AppLock.values)
                    SelectItemButton<AppLock>(
                      value: value,
                      child: Text(_appLockLabel(l10n, value)),
                    ),
                ],
              ),
            ).call,
            itemBuilder: (context, value) => Text(_appLockLabel(l10n, value)),
          ),
        ),
        SettingRow(
          key: keys[_skipTransient],
          highlighted: scope.isHighlighted(_skipTransient),
          title: l10n.settingsSkipTransientTitle,
          description: l10n.settingsSkipTransientDescription,
          trailing: Switch(
            key: const ValueKey('skip-transient-switch'),
            value: settings.skipTransient,
            onChanged: controller.canStart(SettingsOperation.skipTransient)
                ? controller.setSkipTransient
                : null,
          ),
        ),
        SettingRow(
          key: keys[_blockScreenshots],
          highlighted: scope.isHighlighted(_blockScreenshots),
          title: l10n.settingsBlockScreenshotsTitle,
          description: _screenshotProtectionDescription(l10n),
          trailing: Switch(
            key: const ValueKey('block-screenshots-switch'),
            value: controller.blockScreenshots,
            enabled: controller.blockScreenshotsSupported,
            onChanged:
                controller.blockScreenshotsSupported &&
                    controller.canStart(SettingsOperation.blockScreenshots)
                ? controller.setBlockScreenshots
                : null,
          ),
        ),
      ],
    );
  }

  Future<void> _addExcludedApplication() async {
    final app = await showApplicationPicker(
      screen,
      catalog: applications,
      exclude: controller.settings?.excludedAppIds ?? const [],
    );
    if (app == null || !screen.mounted) return;
    directory.remember(app);
    await controller.addExcludedApp(app.id);
  }

  /// Says so when the exclusions stop all capture in this Linux session.
  static Widget _pausedCapture(
    BuildContext context,
    LinuxIntegrationStatus? status,
  ) => switch (status?.captureBlocker) {
    final LinuxCaptureBlocker blocker &&
        (LinuxCaptureBlocker.exclusionsNeedCompanion ||
            LinuxCaptureBlocker.exclusionsUnsupported) =>
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.md),
        child: Alert(
          leading: const AppIconFrame(child: Icon(LucideIcons.circleAlert)),
          title: Text(linuxCaptureBlockerText(context.l10n, blocker)),
        ),
      ),
    _ => const SizedBox.shrink(),
  };
}
