import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/permissions/linux_integration.dart';
import '../../../../shared/format_bytes.dart';
import '../../../../shared/macos_paste_access_text.dart';
import '../../../../shared/linux_capture_blocker_text.dart';
import '../../../../shared/system_date_time.dart';
import '../../controller/quick_paste_settings_controller.dart';
import '../../controller/macos_paste_access_controller.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/save_folder_label.dart';
import '../../models/settings_limits.dart';
import '../../models/settings_models.dart';
import '../../models/storage_usage_text.dart';
import '../confirmation_dialog.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import '../stop_scale.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// What capture records, how long it is kept and how copied files are
/// stored.
class ClipboardSettingsSection extends BuiltInSettingsSection {
  const ClipboardSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    this.onOpenAndroidCaptureSetup,
    this.pasteAccess,
    this.linuxDesktop,
  });

  static const _androidBackgroundCapture = 'result-android-background-capture';
  static const _screenshotCapture = 'result-screenshot-capture';
  static const _clipboardCapture = 'result-clipboard-capture';
  static const _pasteAccess = 'result-paste-access';
  static const _retention = 'result-retention';
  static const _historyLimit = 'result-history-limit';
  static const _storageQuota = 'result-storage-quota';
  static const _maxFileSize = 'result-max-file-size';
  static const _fileStorage = 'result-file-storage';
  static const _saveFolder = 'result-save-folder';
  static const _autoDownload = 'result-auto-download';

  /// The settings screen, which confirms limits that remove history.
  final BuildContext screen;
  final SettingsController controller;
  final Future<void> Function()? onOpenAndroidCaptureSetup;

  /// The macOS "Paste from Other Apps" setting; null on other platforms.
  final MacosPasteAccessController? pasteAccess;

  /// Holds the Linux desktop integration status; null on other platforms.
  final QuickPasteSettingsController? linuxDesktop;

  @override
  SettingsSectionId get id => SettingsSectionId.clipboard;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      if (onOpenAndroidCaptureSetup != null)
        target(
          _androidBackgroundCapture,
          label: l10n.settingsAndroidCaptureTitle,
          description: l10n.settingsAndroidCaptureSearchDescription,
          keywords: l10n.settingsAndroidCaptureKeywords,
        ),
      if (controller.screenshotCaptureSupported)
        target(
          _screenshotCapture,
          label: l10n.settingsSaveScreenshotsTitle,
          description: l10n.settingsSaveScreenshotsSearchDescription,
          keywords: l10n.settingsSaveScreenshotsKeywords,
        ),
      target(
        _clipboardCapture,
        label: l10n.settingsClipboardCaptureTitle,
        description: l10n.settingsClipboardCaptureSearchDescription,
      ),
      if (pasteAccess?.access?.listedInSystemSettings == true)
        target(
          _pasteAccess,
          label: l10n.sharedPasteAccessTitle,
          description: l10n.settingsPasteAccessSearchDescription,
        ),
      target(
        _retention,
        label: l10n.settingsRetentionTitle,
        description: l10n.settingsRetentionDescription,
      ),
      target(
        _historyLimit,
        label: l10n.settingsHistoryLimitTitle,
        description: l10n.settingsHistoryLimitDescription,
        keywords: l10n.settingsHistoryLimitKeywords,
      ),
      target(
        _storageQuota,
        label: l10n.settingsStorageQuotaTitle,
        description: l10n.settingsStorageQuotaDescription,
        keywords: l10n.settingsStorageQuotaKeywords,
      ),
      target(
        _maxFileSize,
        label: l10n.settingsMaxFileSizeTitle,
        description: l10n.settingsMaxFileSizeSearchDescription,
        keywords: l10n.settingsMaxFileSizeKeywords,
      ),
      target(
        _fileStorage,
        label: l10n.settingsFileStorageTitle,
        description: l10n.settingsFileStorageDescription,
        keywords: l10n.settingsFileStorageKeywords,
      ),
      target(
        _saveFolder,
        label: l10n.settingsSaveFolderTitle,
        description: l10n.settingsSaveFolderSearchDescription,
        keywords: l10n.settingsSaveFolderKeywords,
      ),
      target(
        _autoDownload,
        label: l10n.settingsAutoDownloadTitle,
        description: l10n.settingsAutoDownloadDescription,
        keywords: l10n.settingsAutoDownloadKeywords,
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
    final capture = controller.capture;
    final screenshotCapture = controller.screenshotCapture;
    final l10n = context.l10n;
    return SettingsSection(
      showHeading: showHeading,
      icon: id.icon,
      key: sectionKey,
      title: l10n.settingsSectionClipboard,
      children: [
        if (onOpenAndroidCaptureSetup != null) ...[
          SettingRow(
            key: keys[_androidBackgroundCapture],
            highlighted: scope.isHighlighted(_androidBackgroundCapture),
            title: l10n.settingsAndroidCaptureTitle,
            description: l10n.settingsAndroidCaptureDescription,
            trailing: Button.secondary(
              style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
              onPressed: controller.canStart(SettingsOperation.capture)
                  ? onOpenAndroidCaptureSetup
                  : null,
              leading: const AppIconFrame(child: Icon(LucideIcons.shieldCheck)),
              child: Text(l10n.settingsOpenSetup),
            ),
          ),
        ],
        if (controller.screenshotCaptureSupported) ...[
          SettingRow(
            key: keys[_screenshotCapture],
            highlighted: scope.isHighlighted(_screenshotCapture),
            title: l10n.settingsSaveScreenshotsTitle,
            description: l10n.settingsSaveScreenshotsDescription,
            trailing: Switch(
              key: const ValueKey<String>('save-screenshots-switch'),
              value: screenshotCapture.enabled,
              onChanged:
                  controller.canStart(SettingsOperation.screenshotCapture)
                  ? controller.setScreenshotCaptureEnabled
                  : null,
            ),
          ),
          if (screenshotCapture.enabled && screenshotCapture.needsPermission)
            SettingRow(
              title: l10n.settingsScreenshotAccessTitle,
              description: l10n.settingsScreenshotAccessDescription,
              trailing: Button.secondary(
                style: AppTheme.actionButtonStyle(
                  const ButtonStyle.secondary(),
                ),
                key: const ValueKey<String>('screenshot-capture-permission'),
                onPressed:
                    controller.canStart(SettingsOperation.screenshotCapture)
                    ? controller.requestScreenshotCapturePermission
                    : null,
                child: Text(l10n.settingsAllowAccess),
              ),
            ),
          if (screenshotCapture.enabled &&
              !screenshotCapture.needsPermission &&
              !screenshotCapture.running)
            Alert(
              leading: AppTheme.attentionAlertIcon(context),
              title: Text(l10n.settingsScreenshotCaptureStoppedTitle),
              content: settingsMessageWithAction(
                l10n.settingsScreenshotCaptureStoppedMessage,
                Button.secondary(
                  onPressed:
                      controller.canStart(SettingsOperation.screenshotCapture)
                      ? () => controller.setScreenshotCaptureEnabled(true)
                      : null,
                  child: Text(l10n.settingsResumeCapture),
                ),
              ),
            ),
        ],
        SettingRow(
          key: keys[_clipboardCapture],
          highlighted: scope.isHighlighted(_clipboardCapture),
          title: l10n.settingsClipboardCaptureTitle,
          description: capture?.label ?? l10n.settingsCaptureStateUnavailable,
          trailing: SettingSwitch(
            label: l10n.settingsClipboardCaptureTitle,
            showState: false,
            toggle: Switch(
              value: !(capture?.paused ?? true),
              enabled: capture != null,
              onChanged:
                  capture == null ||
                      !controller.canStart(SettingsOperation.capture)
                  ? null
                  : (enabled) => controller.setCapturePaused(!enabled),
            ),
          ),
        ),
        if (capture != null && !capture.running && !capture.paused) ...[
          Alert(
            leading: AppTheme.attentionAlertIcon(context),
            title: Text(l10n.settingsCaptureStoppedTitle),
            content: Text(l10n.settingsCaptureStoppedMessage),
          ),
        ],
        if (linuxDesktop case final linux?)
          ListenableBuilder(
            listenable: linux,
            builder: (context, _) => _linuxClipboardAccessRow(context, linux),
          ),
        if (pasteAccess case final pasteAccess?)
          ListenableBuilder(
            listenable: pasteAccess,
            builder: (context, _) =>
                _pasteAccessRow(context, scope, pasteAccess),
          ),
        SettingRow(
          key: keys[_retention],
          highlighted: scope.isHighlighted(_retention),
          title: l10n.settingsRetentionTitle,
          description: settings.retentionDays == 0
              ? SettingsLimits.keptForeverHint(
                  l10n,
                  storageQuotaBytes: settings.storageQuotaBytes,
                  historyLimit: settings.historyLimit,
                )
              : l10n.settingsRetentionDescription,
          scale: (header) => StopScale(
            key: const ValueKey<String>('settings-retention-scale'),
            header: header,
            label: l10n.settingsRetentionTitle,
            stops: SettingsLimits.retentionStops(settings.retentionDays),
            value: settings.retentionDays,
            stopLabel: (days) => SettingsLimits.retentionLabel(l10n, days),
            pending: controller.isPending(SettingsOperation.retention),
            onCommit: canChangeSetting(controller, SettingsOperation.retention)
                ? _changeRetention
                : null,
          ),
        ),
        SettingRow(
          key: keys[_historyLimit],
          highlighted: scope.isHighlighted(_historyLimit),
          title: l10n.settingsHistoryLimitTitle,
          description: l10n.settingsHistoryLimitDescription,
          scale: (header) => StopScale(
            key: const ValueKey<String>('settings-history-limit-scale'),
            header: header,
            label: l10n.settingsHistoryLimitTitle,
            stops: SettingsLimits.historyLimitStops(settings.historyLimit),
            value: settings.historyLimit,
            stopLabel: (count) => SettingsLimits.historyLimitLabel(l10n, count),
            pending: controller.isPending(SettingsOperation.historyLimit),
            onCommit:
                canChangeSetting(controller, SettingsOperation.historyLimit)
                ? _changeHistoryLimit
                : null,
          ),
        ),
        SettingRow(
          key: keys[_storageQuota],
          highlighted: scope.isHighlighted(_storageQuota),
          title: l10n.settingsStorageQuotaTitle,
          description: l10n.settingsStorageQuotaDescription,
          status: controller.presentationActive
              ? ValueListenableBuilder<StorageUsage?>(
                  valueListenable: controller.storageUsage,
                  builder: (context, usage, _) => _storageUsage(context, usage),
                )
              : _storageUsage(context, controller.storageUsage.value),
          scale: (header) => StopScale(
            key: const ValueKey<String>('settings-storage-quota-scale'),
            header: header,
            label: l10n.settingsStorageQuotaTitle,
            stops: SettingsLimits.sizeStops(
              SettingsLimits.storageQuotaPresets,
              settings.storageQuotaBytes,
            ),
            value: settings.storageQuotaBytes,
            stopLabel: (bytes) => SettingsLimits.limitLabel(l10n, bytes),
            pending: controller.isPending(SettingsOperation.storageQuota),
            onCommit:
                canChangeSetting(controller, SettingsOperation.storageQuota)
                ? _changeStorageQuota
                : null,
          ),
        ),
        SettingRow(
          key: keys[_maxFileSize],
          highlighted: scope.isHighlighted(_maxFileSize),
          title: l10n.settingsMaxFileSizeTitle,
          description: l10n.settingsMaxFileSizeDescription,
          scale: (header) => StopScale(
            key: const ValueKey<String>('settings-max-file-size-scale'),
            header: header,
            label: l10n.settingsMaxFileSizeTitle,
            stops: SettingsLimits.sizeStops(
              SettingsLimits.maxFileSizePresets,
              settings.maxFileSizeBytes,
            ),
            value: settings.maxFileSizeBytes,
            stopLabel: (bytes) => SettingsLimits.limitLabel(l10n, bytes),
            pending: controller.isPending(SettingsOperation.maxFileSize),
            onCommit:
                canChangeSetting(controller, SettingsOperation.maxFileSize)
                ? (bytes) => controller.setMaxFileSizeBytes(bytes)
                : null,
          ),
        ),
        ..._fileRows(context, scope, settings),
      ],
    );
  }

  List<Widget> _fileRows(
    BuildContext context,
    SettingsSectionScope scope,
    RuntimeSettings settings,
  ) {
    final l10n = context.l10n;
    final folder = settings.fileSaveFolder;
    return [
      SettingRow(
        key: keys[_fileStorage],
        highlighted: scope.isHighlighted(_fileStorage),
        title: l10n.settingsFileStorageTitle,
        description: l10n.settingsFileStorageDescription,
        trailing: Select<FileStorageMode>(
          key: const ValueKey('settings-file-storage'),
          value: settings.fileStorage,
          onChanged: canChangeSetting(controller, SettingsOperation.fileStorage)
              ? (next) {
                  if (next != null) unawaited(controller.setFileStorage(next));
                }
              : null,
          popup: SelectPopup<FileStorageMode>.noVirtualization(
            items: SelectItemList(
              children: [
                for (final mode in FileStorageMode.values)
                  SelectItemButton<FileStorageMode>(
                    value: mode,
                    child: Text(_fileStorageLabel(l10n, mode)),
                  ),
              ],
            ),
          ).call,
          itemBuilder: (context, mode) => Text(_fileStorageLabel(l10n, mode)),
        ),
      ),
      SettingRow(
        key: keys[_saveFolder],
        highlighted: scope.isHighlighted(_saveFolder),
        title: l10n.settingsSaveFolderTitle,
        description: folder.isEmpty
            ? l10n.settingsSaveFolderAsk
            : saveFolderLabel(folder),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.xs,
          children: [
            if (folder.isNotEmpty)
              Button.ghost(
                key: const ValueKey('settings-save-folder-ask'),
                style: AppTheme.actionButtonStyle(const ButtonStyle.ghost()),
                onPressed: controller.canStart(SettingsOperation.fileSaveFolder)
                    ? () => unawaited(controller.clearSaveFolder())
                    : null,
                child: Text(l10n.settingsSaveFolderAskAction),
              ),
            Button.secondary(
              key: const ValueKey('settings-save-folder-choose'),
              style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
              onPressed: controller.canStart(SettingsOperation.fileSaveFolder)
                  ? () => unawaited(controller.chooseSaveFolder())
                  : null,
              leading: settingsActionIcon(
                controller,
                SettingsOperation.fileSaveFolder,
                LucideIcons.folderOpen,
              ),
              child: Text(l10n.settingsSaveFolderChooseAction),
            ),
          ],
        ),
      ),
      SettingRow(
        key: keys[_autoDownload],
        highlighted: scope.isHighlighted(_autoDownload),
        title: l10n.settingsAutoDownloadTitle,
        description: folder.isEmpty
            ? l10n.settingsAutoDownloadNeedsFolder
            : l10n.settingsAutoDownloadDescription,
        trailing: Switch(
          key: const ValueKey('settings-auto-download'),
          value: folder.isNotEmpty && settings.autoDownloadFiles,
          onChanged:
              folder.isNotEmpty &&
                  controller.canStart(SettingsOperation.autoDownloadFiles)
              ? controller.setAutoDownloadFiles
              : null,
        ),
      ),
    ];
  }

  static String _fileStorageLabel(
    AppLocalizations l10n,
    FileStorageMode mode,
  ) => switch (mode) {
    FileStorageMode.link => l10n.settingsFileStorageLink,
    FileStorageMode.copy => l10n.settingsFileStorageCopy,
  };

  /// Whether the Linux clipboard service reads the system clipboard, and
  /// the one action that fixes it when it does not.
  static Widget _linuxClipboardAccessRow(
    BuildContext context,
    QuickPasteSettingsController linux,
  ) {
    final l10n = context.l10n;
    final status = linux.linuxIntegration;
    final blocker = status == null
        ? LinuxCaptureBlocker.unknown
        : status.captureBlocker;
    final awaitsNextLogin = status?.awaitsNextLogin ?? false;
    return SettingRow(
      title: l10n.settingsLinuxClipboardAccessTitle,
      description: awaitsNextLogin
          ? l10n.onboardingLinuxCompanionNextLogin
          : blocker != null
          ? linuxCaptureBlockerText(l10n, blocker)
          : status!.basicCapture
          ? l10n.sharedLinuxCaptureBasic
          : l10n.settingsLinuxClipboardAccessReady,
      trailing: blocker == null || awaitsNextLogin
          ? null
          : Button.secondary(
              style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
              onPressed: linux.busy
                  ? null
                  : blocker.companionFixes
                  ? linux.openLinuxCompanionSetup
                  : linux.refreshLinuxIntegration,
              child: Text(
                blocker.companionFixes
                    ? l10n.settingsOpenSetup
                    : l10n.settingsCaptureCheckAgain,
              ),
            ),
    );
  }

  /// Whether macOS lets CopyPaste read other apps' copies, with the one
  /// action that fixes it when it does not.
  Widget _pasteAccessRow(
    BuildContext context,
    SettingsSectionScope scope,
    MacosPasteAccessController pasteAccess,
  ) {
    final access = pasteAccess.access;
    if (access == null || !access.listedInSystemSettings) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return SettingRow(
      key: keys[_pasteAccess],
      highlighted: scope.isHighlighted(_pasteAccess),
      title: l10n.sharedPasteAccessTitle,
      description: macosPasteAccessText(l10n, access),
      trailing: access.blocksCapture
          ? Button.secondary(
              style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
              onPressed: pasteAccess.openSettings,
              leading: const AppIconFrame(child: Icon(LucideIcons.shieldCheck)),
              child: Text(l10n.commonOpenSettings),
            )
          : null,
    );
  }

  static Widget _storageUsage(BuildContext context, StorageUsage? usage) =>
      usage == null
      ? const SizedBox.shrink()
      : Text(
          StorageUsageText.withOldest(
            context.l10n,
            usage,
            switch (usage.oldestUnpinnedAt) {
              final at? => formatSystemDate(context, at),
              null => null,
            },
          ),
          key: const ValueKey<String>('settings-storage-usage'),
        ).textSmall();

  Future<void> _changeRetention(int days) async {
    final l10n = screen.l10n;
    final current = controller.settings?.retentionDays;
    if (current == null) return;
    if (SettingsLimits.retentionTightens(from: current, to: days) &&
        !await showDestructiveConfirmation(
          screen,
          icon: LucideIcons.trash2,
          title: l10n.settingsRetentionConfirmTitle,
          message: l10n.settingsRetentionConfirmMessage(
            SettingsLimits.retentionLabel(l10n, days),
          ),
          confirmLabel: l10n.settingsLimitConfirmAction,
        )) {
      return;
    }
    if (screen.mounted) await controller.setRetentionDays(days);
  }

  Future<void> _changeHistoryLimit(int count) async {
    final l10n = screen.l10n;
    final current = controller.settings?.historyLimit;
    if (current == null) return;
    if (SettingsLimits.historyLimitTightens(from: current, to: count) &&
        !await showDestructiveConfirmation(
          screen,
          icon: LucideIcons.trash2,
          title: l10n.settingsHistoryLimitConfirmTitle,
          message: l10n.settingsHistoryLimitConfirmMessage(
            SettingsLimits.historyLimitLabel(l10n, count),
          ),
          confirmLabel: l10n.settingsLimitConfirmAction,
        )) {
      return;
    }
    if (screen.mounted) await controller.setHistoryLimit(count);
  }

  Future<void> _changeStorageQuota(int bytes) async {
    final l10n = screen.l10n;
    final current = controller.settings?.storageQuotaBytes;
    if (current == null) return;
    if (SettingsLimits.storageQuotaTightens(from: current, to: bytes) &&
        !await showDestructiveConfirmation(
          screen,
          icon: LucideIcons.trash2,
          title: l10n.settingsStorageQuotaConfirmTitle,
          message: switch (controller.storageUsage.value) {
            final usage? when usage.usedBytes > bytes =>
              l10n.settingsStorageQuotaConfirmRemovesMessage(
                SettingsLimits.limitLabel(l10n, bytes),
                formatBytes(usage.usedBytes),
              ),
            _ => l10n.settingsStorageQuotaConfirmMessage(
              SettingsLimits.limitLabel(l10n, bytes),
            ),
          },
          confirmLabel: l10n.settingsLimitConfirmAction,
        )) {
      return;
    }
    if (screen.mounted) await controller.setStorageQuotaBytes(bytes);
  }
}
