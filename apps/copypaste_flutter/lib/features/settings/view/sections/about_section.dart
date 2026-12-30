import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/device_preferences.dart';
import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_toast.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/update/project_pages.dart';
import '../../../update/controller/app_update_controller.dart';
import '../../../update/models/app_update_models.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';

/// The welcome tour, the version, application updates and the project's
/// help pages.
class AboutSettingsSection extends BuiltInSettingsSection {
  const AboutSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    this.appUpdate,
    this.devicePreferences,
    this.onShowWelcomeTour,
    this.projectPages = const ProjectPages(),
  });

  static const _applicationUpdates = 'result-application-updates';
  static const _downloadUpdates = 'result-download-updates';
  static const _whatsNew = 'result-whats-new';
  static const _documentation = 'result-documentation';
  static const _reportProblem = 'result-report-problem';

  /// The settings screen, which reports the outcome of an update check.
  final BuildContext screen;

  /// Rebuilds the section while there is no [appUpdate].
  final SettingsController controller;
  final AppUpdateController? appUpdate;
  final DevicePreferences? devicePreferences;
  final Future<void> Function()? onShowWelcomeTour;
  final ProjectPages projectPages;

  @override
  SettingsSectionId get id => SettingsSectionId.about;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      if (appUpdate != null) ...[
        target(
          _applicationUpdates,
          label: l10n.settingsUpdatesTitle,
          description: l10n.settingsUpdatesSearchDescription,
          keywords: l10n.settingsUpdatesKeywords,
        ),
        if (devicePreferences != null)
          target(
            _downloadUpdates,
            label: l10n.settingsDownloadUpdatesTitle,
            description: l10n.settingsDownloadUpdatesDescription,
          ),
      ],
      target(
        _whatsNew,
        label: l10n.settingsWhatsNewTitle,
        description: l10n.settingsWhatsNewDescription,
        keywords: l10n.settingsHelpKeywords,
      ),
      target(
        _documentation,
        label: l10n.settingsDocumentationTitle,
        description: l10n.settingsDocumentationDescription,
        keywords: l10n.settingsHelpKeywords,
      ),
      target(
        _reportProblem,
        label: l10n.settingsReportProblemTitle,
        description: l10n.settingsReportProblemDescription,
        keywords: l10n.settingsHelpKeywords,
      ),
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) => AnimatedBuilder(
    animation: appUpdate ?? controller,
    builder: (context, _) => _section(context, scope, showHeading),
  );

  Widget _section(
    BuildContext context,
    SettingsSectionScope scope,
    bool showHeading,
  ) {
    final l10n = context.l10n;
    return SettingsSection(
      showHeading: showHeading,
      icon: id.icon,
      key: sectionKey,
      title: l10n.settingsSectionAbout,
      children: [
        if (onShowWelcomeTour case final showTour?)
          SettingRow(
            title: l10n.settingsWelcomeTourTitle,
            description: l10n.settingsWelcomeTourDescription,
            trailing: Button.outline(
              key: const ValueKey<String>('settings-welcome-tour'),
              style: AppTheme.controlButtonStyle(const ButtonStyle.outline()),
              onPressed: () => unawaited(showTour()),
              leading: const AppIconFrame(child: Icon(LucideIcons.sparkles)),
              child: Text(l10n.settingsWelcomeTourAction),
            ),
          ),
        SettingRow(
          title: l10n.settingsVersionTitle,
          trailing: Text(
            appUpdate?.currentVersion?.toString() ??
                l10n.settingsVersionUnavailable,
          ),
        ),
        if (appUpdate case final update?) ...[
          AnimatedBuilder(
            animation: update,
            builder: (context, _) => SettingRow(
              key: keys[_applicationUpdates],
              highlighted: scope.isHighlighted(_applicationUpdates),
              title: context.l10n.settingsUpdatesTitle,
              description: _updateDescription(context.l10n, update),
              trailing: _updateAction(context.l10n, update),
            ),
          ),
          if (update.autoBlockerBlocked)
            SettingRow(
              key: const ValueKey<String>('app-update-auto-blocker'),
              title: l10n.updateAutoBlockerTitle,
              description: l10n.updateAutoBlockerDescription,
              trailing: Button.outline(
                style: AppTheme.controlButtonStyle(const ButtonStyle.outline()),
                onPressed: () => unawaited(_openAutoBlockerSettings(update)),
                leading: const AppIconFrame(child: Icon(LucideIcons.settings)),
                child: Text(l10n.commonOpenSettings),
              ),
            ),
          if (update.developerUnverified) ...[
            SettingRow(
              key: const ValueKey<String>('app-update-allow-unverified'),
              title: l10n.updateUnverifiedAllowTitle,
              description: l10n.updateUnverifiedAllowDescription,
              trailing: Button.outline(
                style: AppTheme.controlButtonStyle(const ButtonStyle.outline()),
                onPressed: () => unawaited(_openInstallGuide(update)),
                leading: const AppIconFrame(
                  child: Icon(LucideIcons.externalLink),
                ),
                child: Text(l10n.updateInstallGuideAction),
              ),
            ),
            if (update.adbInstallCommand case final command?)
              SettingRow(
                key: const ValueKey<String>('app-update-adb-install'),
                title: l10n.updateAdbInstallTitle,
                description: command,
                trailing: Button.outline(
                  style: AppTheme.controlButtonStyle(
                    const ButtonStyle.outline(),
                  ),
                  onPressed: () => unawaited(_copyAdbInstallCommand(update)),
                  leading: const AppIconFrame(child: Icon(LucideIcons.copy)),
                  child: Text(l10n.commonCopy),
                ),
              ),
          ],
          if (devicePreferences?.downloadUpdatesInBackground case final toggle?)
            ValueListenableBuilder<bool>(
              valueListenable: toggle,
              builder: (context, enabled, _) => SettingRow(
                key: keys[_downloadUpdates],
                highlighted: scope.isHighlighted(_downloadUpdates),
                title: context.l10n.settingsDownloadUpdatesTitle,
                description: context.l10n.settingsDownloadUpdatesDescription,
                trailing: Switch(
                  key: const ValueKey('settings-download-updates'),
                  value: enabled,
                  onChanged: (value) => unawaited(toggle.set(value)),
                ),
              ),
            ),
        ],
        for (final (id, title, description, action, open) in [
          (
            _whatsNew,
            l10n.settingsWhatsNewTitle,
            l10n.settingsWhatsNewDescription,
            l10n.settingsOpenPageAction,
            projectPages.openReleaseNotes,
          ),
          (
            _documentation,
            l10n.settingsDocumentationTitle,
            l10n.settingsDocumentationDescription,
            l10n.settingsOpenPageAction,
            projectPages.openDocumentation,
          ),
          (
            _reportProblem,
            l10n.settingsReportProblemTitle,
            l10n.settingsReportProblemDescription,
            l10n.settingsReportProblemAction,
            projectPages.reportProblem,
          ),
        ])
          SettingRow(
            key: keys[id],
            highlighted: scope.isHighlighted(id),
            title: title,
            description: description,
            trailing: Button.outline(
              key: ValueKey<String>('settings-$id'),
              style: AppTheme.controlButtonStyle(const ButtonStyle.outline()),
              onPressed: () => unawaited(_openPage(open)),
              leading: const AppIconFrame(
                child: Icon(LucideIcons.externalLink),
              ),
              child: Text(action),
            ),
          ),
      ],
    );
  }

  Future<void> _openPage(Future<void> Function() open) async {
    try {
      await open();
    } on PlatformException {
      if (!screen.mounted) return;
      AppToast.show(
        screen,
        title: screen.l10n.settingsPageOpenFailed,
        tone: AppToastTone.error,
      );
    }
  }

  static String? _updateDescription(
    AppLocalizations l10n,
    AppUpdateController update,
  ) {
    final current = update.currentVersion?.toString();
    final available = update.release?.version.toString();
    return switch (update.phase) {
      AppUpdatePhase.idle => null,
      AppUpdatePhase.checking => l10n.settingsUpdateChecking,
      AppUpdatePhase.upToDate =>
        current == null
            ? l10n.settingsUpdateUpToDate
            : l10n.settingsUpdateVersionUpToDate(current),
      AppUpdatePhase.available when update.downloaded =>
        l10n.settingsUpdateDownloadedReady('$available'),
      AppUpdatePhase.available => l10n.settingsUpdateAvailable(
        '$available',
        '$current',
      ),
      AppUpdatePhase.downloading => l10n.settingsUpdateDownloading(
        '$available',
        (update.downloadProgress * 100).round(),
      ),
      AppUpdatePhase.preparingModules => l10n.settingsUpdatePreparingModules,
      AppUpdatePhase.installing =>
        update.message ?? l10n.settingsUpdateInstalling('$available'),
      AppUpdatePhase.permissionRequired ||
      AppUpdatePhase.restartRequired ||
      AppUpdatePhase.unavailable ||
      AppUpdatePhase.error =>
        update.message ?? l10n.settingsUpdateNeedsAttention,
    };
  }

  Widget _updateAction(AppLocalizations l10n, AppUpdateController update) {
    return switch (update.phase) {
      AppUpdatePhase.available => Button.primary(
        key: const ValueKey<String>('install-app-update'),
        onPressed: update.install,
        leading: const AppIconFrame(child: Icon(LucideIcons.download)),
        child: Text(l10n.settingsUpdateNowAction),
      ),
      AppUpdatePhase.permissionRequired => Button.primary(
        key: const ValueKey<String>('continue-app-update'),
        onPressed: update.install,
        leading: const AppIconFrame(child: Icon(LucideIcons.settings)),
        child: Text(l10n.commonContinue),
      ),
      AppUpdatePhase.unavailable => Button.secondary(
        key: const ValueKey<String>('open-update-release'),
        onPressed: update.openReleasePage,
        leading: const AppIconFrame(child: Icon(LucideIcons.externalLink)),
        child: Text(l10n.settingsUpdateOpenReleaseAction),
      ),
      AppUpdatePhase.checking => Button.secondary(
        onPressed: null,
        leading: const AppIconFrame(child: Icon(LucideIcons.refreshCw)),
        child: Text(l10n.settingsUpdateCheckingAction),
      ),
      AppUpdatePhase.downloading => Button.secondary(
        onPressed: null,
        leading: const AppIconFrame(child: Icon(LucideIcons.download)),
        child: Text(l10n.settingsUpdateDownloadingAction),
      ),
      AppUpdatePhase.preparingModules ||
      AppUpdatePhase.installing => Button.secondary(
        onPressed: null,
        leading: const AppIconFrame(child: Icon(LucideIcons.loaderCircle)),
        child: Text(l10n.settingsUpdateInstallingAction),
      ),
      AppUpdatePhase.restartRequired => Button.primary(
        key: const ValueKey<String>('restart-after-app-update'),
        onPressed: update.busy || !update.canRestart
            ? null
            : update.restartApplication,
        leading: const AppIconFrame(child: Icon(LucideIcons.refreshCw)),
        child: Text(l10n.settingsUpdateRestartAction),
      ),
      AppUpdatePhase.idle ||
      AppUpdatePhase.upToDate ||
      AppUpdatePhase.error => Button.secondary(
        key: const ValueKey<String>('check-app-update'),
        onPressed: () => _checkForUpdates(update),
        leading: const AppIconFrame(child: Icon(LucideIcons.refreshCw)),
        child: Text(
          update.phase == AppUpdatePhase.idle
              ? l10n.settingsUpdateCheckAction
              : l10n.settingsUpdateCheckAgainAction,
        ),
      ),
    };
  }

  Future<void> _openInstallGuide(AppUpdateController update) async {
    if (await update.openInstallGuide() || !screen.mounted) return;
    AppToast.show(
      screen,
      title: screen.l10n.updateReleasePageOpenFailed,
      tone: AppToastTone.error,
    );
  }

  Future<void> _openAutoBlockerSettings(AppUpdateController update) async {
    if (await update.openAutoBlockerSettings() || !screen.mounted) return;
    AppToast.show(
      screen,
      title: screen.l10n.onboardingAndroidAccessSettingsFailed,
      tone: AppToastTone.error,
    );
  }

  Future<void> _copyAdbInstallCommand(AppUpdateController update) async {
    if (await update.copyAdbInstallCommand() || !screen.mounted) return;
    AppToast.show(
      screen,
      title: screen.l10n.sharedSetupCommandsCopyFailed,
      tone: AppToastTone.error,
    );
  }

  Future<void> _checkForUpdates(AppUpdateController update) async {
    await update.check();
    if (!screen.mounted) return;

    final l10n = screen.l10n;
    switch (update.phase) {
      case AppUpdatePhase.upToDate:
        final version = update.currentVersion?.toString();
        AppToast.show(
          screen,
          title: l10n.settingsUpdateNoneTitle,
          message: version == null ? null : l10n.settingsUpdateVersion(version),
          tone: AppToastTone.success,
        );
        break;
      case AppUpdatePhase.available:
        final version = update.release?.version.toString();
        AppToast.show(
          screen,
          title: l10n.settingsUpdateAvailableTitle,
          message: version == null ? null : l10n.settingsUpdateVersion(version),
        );
        break;
      case AppUpdatePhase.unavailable:
        AppToast.show(
          screen,
          title: l10n.settingsUpdateUnavailableTitle,
          message: update.message ?? l10n.settingsUpdateUnavailableMessage,
          tone: AppToastTone.error,
        );
        break;
      case AppUpdatePhase.error:
        AppToast.show(
          screen,
          title: l10n.settingsUpdateCheckFailedTitle,
          message: update.message,
          tone: AppToastTone.error,
        );
        break;
      case AppUpdatePhase.idle ||
          AppUpdatePhase.checking ||
          AppUpdatePhase.downloading ||
          AppUpdatePhase.preparingModules ||
          AppUpdatePhase.installing ||
          AppUpdatePhase.permissionRequired ||
          AppUpdatePhase.restartRequired:
        break;
    }
  }
}
