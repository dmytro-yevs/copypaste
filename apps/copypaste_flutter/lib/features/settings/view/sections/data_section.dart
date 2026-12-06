import 'dart:async';

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/device_preferences.dart';
import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_overlays.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_toast.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/error_text.dart';
import '../../../../shared/dialogs/question_dialog.dart';
import '../../../../shared/format_bytes.dart';
import '../../../../shared/system_date_time.dart';
import '../../../applications/controller/application_directory.dart';
import '../../../history_import/repository/history_import_repository.dart';
import '../../../history_import/view/history_import_dialog.dart';
import '../../../history/view/history_delete_dialog.dart';
import '../../../transfers/file_operations_button_progress.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../controller/storage_maintenance_controller.dart';
import '../../models/backup_schedule.dart';
import '../../models/save_folder_label.dart';
import '../../models/settings_models.dart';
import '../../models/settings_outcomes.dart';
import '../passphrase_fields.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import '../storage_maintenance_group.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// Storage maintenance and the history import, export, backup and restore.
class DataSettingsSection extends BuiltInSettingsSection {
  const DataSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    required this.historyImport,
    required this.applications,
    this.storage,
    this.devicePreferences,
    this.onClearHistory,
  });

  static const _storageUsage = 'result-storage-usage';
  static const _clearCache = 'result-clear-cache';
  static const _dataFolder = 'result-data-folder';
  static const _upgradeBackups = 'result-upgrade-backups';
  static const _confirmDelete = 'result-confirm-delete';
  static const _historyFiles = 'result-history-files';
  static const _portableBackup = 'result-portable-backup';
  static const _backupSchedule = 'result-backup-schedule';
  static const _importTarget = 'result-import-history';
  static const _clearHistory = 'result-clear-history';

  /// The settings screen, which reports finished transfers.
  final BuildContext screen;
  final SettingsController controller;
  final StorageMaintenanceController? storage;
  final DevicePreferences? devicePreferences;
  final HistoryImportRepository historyImport;

  /// Names and icons of the clipboard apps an import can read.
  final ApplicationDirectory applications;

  /// Deletes every unpinned clip; the row is offered only with it.
  final Future<bool> Function()? onClearHistory;

  @override
  SettingsSectionId get id => SettingsSectionId.data;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      if (storage case final storage?) ...[
        target(
          _storageUsage,
          label: l10n.settingsStorageUsageTitle,
          description: l10n.settingsStorageUsageDescription,
        ),
        target(
          _clearCache,
          label: l10n.settingsClearCacheTitle,
          description: l10n.settingsClearCacheDescription,
        ),
        if (storage.canOpenFolders)
          target(
            _dataFolder,
            label: l10n.settingsDataFolderTitle,
            description: l10n.settingsDataFolderDescription,
          ),
        target(
          _upgradeBackups,
          label: l10n.settingsUpgradeBackupsTitle,
          description: l10n.settingsUpgradeBackupsDescription,
        ),
        // The storage group shows the confirmation row.
        if (devicePreferences != null)
          target(
            _confirmDelete,
            label: l10n.settingsConfirmDeleteTitle,
            description: l10n.settingsConfirmDeleteDescription,
          ),
      ],
      target(
        _historyFiles,
        label: l10n.settingsHistoryFilesTitle,
        description: l10n.settingsHistoryFilesSearchDescription,
        keywords: l10n.settingsHistoryFilesKeywords,
      ),
      target(
        _portableBackup,
        label: l10n.settingsPortableBackupTitle,
        description: l10n.settingsPortableBackupDescription,
        keywords: l10n.settingsPortableBackupKeywords,
      ),
      target(
        _backupSchedule,
        label: l10n.settingsBackupScheduleTitle,
        description: l10n.settingsBackupScheduleDescription,
        keywords: l10n.settingsPortableBackupKeywords,
      ),
      target(
        _importTarget,
        label: l10n.settingsImportHistoryTitle,
        description: _importDescription(l10n),
      ),
      if (onClearHistory != null)
        target(
          _clearHistory,
          label: l10n.settingsClearHistoryTitle,
          description: l10n.settingsClearHistoryDescription,
        ),
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) => SettingsSection(
    showHeading: showHeading,
    icon: id.icon,
    key: sectionKey,
    title: context.l10n.settingsSectionData,
    groupContent: false,
    children: [
      if (storage case final storage?) ...[
        StorageMaintenanceGroup(
          controller: storage,
          confirmDelete: devicePreferences?.confirmSingleDelete,
          keys: StorageRowKeys(
            usage: keys[_storageUsage],
            clearCache: keys[_clearCache],
            dataFolder: keys[_dataFolder],
            confirmDelete: keys[_confirmDelete],
            upgradeBackups: keys[_upgradeBackups],
          ),
          highlighted: scope.highlightedTargetId,
          canRestore: () => controller.canStart(SettingsOperation.restore),
        ),
        const Gap(AppSpacing.xxxl),
      ],
      SettingsGroup(
        children: [
          _historyFilesRows(context, scope),
          if (onClearHistory case final clear?)
            SettingRow(
              key: keys[_clearHistory],
              highlighted: scope.isHighlighted(_clearHistory),
              title: context.l10n.settingsClearHistoryTitle,
              description: context.l10n.settingsClearHistoryDescription,
              trailing: Button.destructive(
                key: const ValueKey<String>('settings-clear-history'),
                style: AppTheme.actionButtonStyle(
                  const ButtonStyle.destructive(),
                ),
                onPressed: () =>
                    unawaited(showHistoryClearDialog(screen, clear: clear)),
                leading: const AppIconFrame(child: Icon(LucideIcons.trash2)),
                child: Text(context.l10n.commonClear),
              ),
            ),
        ],
      ),
      const Gap(AppSpacing.xxxl),
      SettingsGroup(
        children: [
          _portableRows(context, scope),
          const Divider(),
          _scheduleRows(context, scope),
        ],
      ),
    ],
  );

  Widget _portableRows(BuildContext context, SettingsSectionScope scope) {
    final l10n = context.l10n;
    final highlighted = scope.isHighlighted(_portableBackup);
    return Column(
      key: keys[_portableBackup],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingRow(
          highlighted: highlighted,
          title: l10n.settingsPortableBackupTitle,
          description: l10n.settingsPortableBackupDescription,
          trailing: _transferAction(
            operation: SettingsOperation.portableBackup,
            kind: DataTransferKind.portableBackup,
            icon: LucideIcons.lockKeyhole,
            label: l10n.settingsCreateBackupAction,
            name: l10n.settingsPortableBackupTitle,
            onPressed: _createPortableBackup,
          ),
        ),
        const Divider(),
        SettingRow(
          highlighted: highlighted,
          title: l10n.settingsPortableRestoreTitle,
          description: l10n.settingsPortableRestoreDescription,
          trailing: _transferAction(
            operation: SettingsOperation.portableRestore,
            kind: DataTransferKind.portableRestore,
            icon: LucideIcons.archiveRestore,
            label: l10n.settingsRestoreAction,
            name: l10n.settingsPortableRestoreTitle,
            onPressed: _restorePortableBackup,
          ),
        ),
      ],
    );
  }

  Widget _scheduleRows(BuildContext context, SettingsSectionScope scope) {
    final l10n = context.l10n;
    final schedule = controller.backupSchedule ?? const BackupSchedule();
    final highlighted = scope.isHighlighted(_backupSchedule);
    final canChange = controller.canStart(SettingsOperation.backupSchedule);
    final keepChoices = {...BackupSchedule.keepChoices, schedule.keep}.toList()
      ..sort();
    return Column(
      key: keys[_backupSchedule],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingRow(
          highlighted: highlighted,
          title: l10n.settingsBackupScheduleTitle,
          description: _scheduleStatus(context, schedule),
          trailing: Select<BackupInterval>(
            key: const ValueKey('settings-backup-schedule'),
            value: schedule.interval,
            onChanged: canChange
                ? (next) {
                    if (next != null) unawaited(_changeInterval(next));
                  }
                : null,
            popup: SelectPopup<BackupInterval>.noVirtualization(
              items: SelectItemList(
                children: [
                  for (final interval in BackupInterval.values)
                    SelectItemButton<BackupInterval>(
                      value: interval,
                      child: Text(_intervalLabel(l10n, interval)),
                    ),
                ],
              ),
            ).call,
            itemBuilder: (context, interval) =>
                Text(_intervalLabel(l10n, interval)),
          ),
        ),
        if (schedule.running) ...[
          const Divider(),
          SettingRow(
            highlighted: highlighted,
            title: l10n.settingsBackupFolderTitle,
            description: saveFolderLabel(schedule.folder),
            trailing: Button.secondary(
              key: const ValueKey('settings-backup-folder-choose'),
              style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
              onPressed: canChange ? () => unawaited(_changeFolder()) : null,
              leading: settingsActionIcon(
                controller,
                SettingsOperation.backupSchedule,
                LucideIcons.folderOpen,
              ),
              child: Text(l10n.settingsSaveFolderChooseAction),
            ),
          ),
          const Divider(),
          SettingRow(
            highlighted: highlighted,
            title: l10n.settingsBackupKeepTitle,
            description: l10n.settingsBackupKeepDescription,
            trailing: Select<int>(
              key: const ValueKey('settings-backup-keep'),
              value: schedule.keep,
              onChanged: canChange
                  ? (next) {
                      if (next != null) {
                        unawaited(
                          controller.setBackupSchedule(
                            interval: schedule.interval,
                            keep: next,
                          ),
                        );
                      }
                    }
                  : null,
              popup: SelectPopup<int>.noVirtualization(
                items: SelectItemList(
                  children: [
                    for (final keep in keepChoices)
                      SelectItemButton<int>(
                        value: keep,
                        child: Text(_count(l10n, keep)),
                      ),
                  ],
                ),
              ).call,
              itemBuilder: (context, keep) => Text(_count(l10n, keep)),
            ),
          ),
        ],
      ],
    );
  }

  static String _count(AppLocalizations l10n, int value) =>
      NumberFormat.decimalPattern(l10n.localeName).format(value);

  static String _intervalLabel(
    AppLocalizations l10n,
    BackupInterval interval,
  ) => switch (interval) {
    BackupInterval.off => l10n.settingsBackupIntervalOff,
    BackupInterval.daily => l10n.settingsBackupIntervalDaily,
    BackupInterval.weekly => l10n.settingsBackupIntervalWeekly,
  };

  static String _scheduleStatus(BuildContext context, BackupSchedule schedule) {
    final l10n = context.l10n;
    if (!schedule.running) return l10n.settingsBackupScheduleDescription;
    if (schedule.lastFailed) return l10n.settingsBackupScheduleFailed;
    return switch (schedule.lastBackupAt) {
      final at? => l10n.settingsBackupScheduleLast(
        formatSystemDate(context, at),
      ),
      null => l10n.settingsBackupScheduleNoneYet,
    };
  }

  Widget _historyFilesRows(BuildContext context, SettingsSectionScope scope) {
    final l10n = context.l10n;
    final highlighted = scope.isHighlighted(_historyFiles);
    return Column(
      key: keys[_historyFiles],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingRow(
          key: keys[_importTarget],
          highlighted: highlighted || scope.isHighlighted(_importTarget),
          title: l10n.settingsImportHistoryTitle,
          description: _importDescription(l10n),
          trailing: Button.secondary(
            key: const ValueKey('settings-import-history'),
            style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
            onPressed: _importHistory,
            leading: const AppIconFrame(child: Icon(LucideIcons.fileInput)),
            child: Text(l10n.settingsImportAction),
          ),
        ),
        const Divider(),
        SettingRow(
          highlighted: highlighted,
          title: l10n.settingsExportTextTitle,
          description: l10n.settingsExportTextDescription,
          trailing: _transferAction(
            operation: SettingsOperation.exportText,
            kind: DataTransferKind.textExport,
            icon: LucideIcons.fileOutput,
            label: l10n.settingsExportAction,
            name: l10n.settingsExportTextTitle,
            onPressed: _exportTextHistory,
          ),
        ),
        const Divider(),
        SettingRow(
          highlighted: highlighted,
          title: l10n.settingsBackupTitle,
          description: l10n.settingsBackupDescription,
          trailing: _transferAction(
            operation: SettingsOperation.backup,
            kind: DataTransferKind.backup,
            icon: LucideIcons.archive,
            label: l10n.settingsCreateBackupAction,
            name: l10n.settingsBackupTitle,
            onPressed: _createBackup,
          ),
        ),
        const Divider(),
        SettingRow(
          highlighted: highlighted,
          title: l10n.settingsRestoreTitle,
          description: l10n.settingsRestoreDescription,
          trailing: Button.destructive(
            style: AppTheme.actionButtonStyle(const ButtonStyle.destructive()),
            onPressed: controller.canStart(SettingsOperation.restore)
                ? _confirmRestore
                : null,
            leading: settingsActionIcon(
              controller,
              SettingsOperation.restore,
              LucideIcons.clipboardList,
            ),
            child: Text(l10n.settingsRestoreAction),
          ),
        ),
      ],
    );
  }

  /// A history file action that becomes its own progress indicator while it
  /// runs: same place and size, the share done in place of its label, or the
  /// label while the total is unknown.
  Widget _transferAction({
    required SettingsOperation operation,
    required DataTransferKind kind,
    required IconData icon,
    required String label,
    required String name,
    required VoidCallback onPressed,
  }) => ValueListenableBuilder<DataTransferProgress?>(
    valueListenable: controller.dataTransfer,
    builder: (context, transfer, _) => _transferButton(
      context,
      operation: operation,
      fraction: transfer?.kind == kind ? transfer!.fraction : null,
      icon: icon,
      label: label,
      name: name,
      onPressed: onPressed,
    ),
  );

  Widget _transferButton(
    BuildContext context, {
    required SettingsOperation operation,
    required double? fraction,
    required IconData icon,
    required String label,
    required String name,
    required VoidCallback onPressed,
  }) {
    final percent = fraction == null
        ? null
        : NumberFormat.percentPattern(
            context.l10n.localeName,
          ).format((fraction * 100).floor() / 100);
    final button = Button.secondary(
      style: AppTheme.actionButtonStyle(const ButtonStyle.secondary()),
      onPressed: controller.canStart(operation) ? onPressed : null,
      leading: settingsActionIcon(controller, operation, icon),
      child: percent == null
          ? Text(label)
          : Stack(
              alignment: Alignment.center,
              children: [
                Visibility.maintain(visible: false, child: Text(label)),
                Positioned.fill(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(percent, maxLines: 1),
                  ),
                ),
              ],
            ),
    );
    if (!controller.isPending(operation)) return button;
    return Semantics(
      container: true,
      role: percent == null
          ? SemanticsRole.loadingSpinner
          : SemanticsRole.progressBar,
      label: name,
      value: percent,
      minValue: percent == null ? null : '0',
      maxValue: percent == null ? null : '100',
      child: ExcludeSemantics(
        child: FileOperationsButtonProgress(progress: fraction, child: button),
      ),
    );
  }

  Future<void> _confirmRestore() async {
    final l10n = screen.l10n;
    final restored = await AppOverlays.showActionDialog(
      screen,
      icon: LucideIcons.clipboardList,
      title: Text(l10n.settingsRestoreDialogTitle),
      content: Text(l10n.settingsRestoreDialogMessage),
      actionLabel: l10n.settingsRestoreAction,
      changes: controller,
      canConfirm: () => controller.canStart(SettingsOperation.restore),
      onConfirm: controller.restoreBackup,
      failureMessage: () =>
          controller.errorFor(SettingsOperation.restore) ??
          l10n.settingsRestoreFailed,
    );
    if (restored != true || !screen.mounted) return;
    AppToast.show(
      screen,
      title: l10n.settingsRestoreDoneTitle,
      tone: AppToastTone.success,
    );
  }

  String _importDescription(AppLocalizations l10n) =>
      historyImport.findsOtherApps
      ? l10n.settingsImportHistoryDescription
      : l10n.settingsImportHistoryAndroidDescription;

  /// Elsewhere than on desktop only a file can be imported, so the system
  /// picker opens first and the dialog shows what the file holds.
  Future<void> _importHistory() async {
    String? path;
    if (!historyImport.findsOtherApps) {
      try {
        path = await historyImport.chooseFile();
      } on Object catch (error) {
        if (!screen.mounted) return;
        AppToast.show(
          screen,
          title: screen.l10n.historyImportFailed,
          message: ErrorText.describe(error),
          tone: AppToastTone.error,
        );
        return;
      }
      if (path == null) return;
    }
    if (!screen.mounted) return;
    final outcome = await showHistoryImportDialog(
      screen,
      repository: historyImport,
      applications: applications,
      path: path,
    );
    if (outcome == null || !screen.mounted) return;
    final l10n = screen.l10n;
    final result = outcome.result;
    if (result == null) {
      AppToast.show(
        screen,
        title: l10n.historyImportCancelledTitle,
        message: l10n.historyImportCancelledMessage,
      );
      return;
    }
    AppToast.show(
      screen,
      title: l10n.historyImportDoneTitle,
      message: SettingsOutcomes.imported(l10n, result),
      tone: AppToastTone.success,
    );
  }

  Future<void> _exportTextHistory() async {
    final result = await controller.exportTextHistory(
      confirmInApp: () async =>
          screen.mounted && await confirmOwnerInApp(screen),
    );
    if (!screen.mounted || result == null) return;
    final l10n = screen.l10n;
    AppToast.show(
      screen,
      title: l10n.settingsExportDoneTitle,
      message: SettingsOutcomes.exported(l10n, result),
      tone: result.skippedUndecryptable == 0
          ? AppToastTone.success
          : AppToastTone.information,
    );
  }

  Future<void> _createPortableBackup() async {
    final l10n = screen.l10n;
    final passphrase = TextEditingController();
    final repeat = TextEditingController();
    BackupResult? result;
    try {
      await AppOverlays.showActionDialog(
        screen,
        icon: LucideIcons.lockKeyhole,
        title: Text(l10n.settingsPortableBackupDialogTitle),
        content: PassphraseFields(
          passphrase: passphrase,
          repeat: repeat,
          message: l10n.settingsPortableBackupDialogMessage,
        ),
        actionLabel: l10n.settingsCreateBackupAction,
        destructive: false,
        changes: Listenable.merge([controller, passphrase, repeat]),
        canConfirm: () =>
            controller.canStart(SettingsOperation.portableBackup) &&
            PassphraseFields.valid(passphrase, repeat),
        onConfirm: () async {
          result = await controller.createPortableBackup(passphrase.text);
          if (result != null) return true;
          // A cancelled chooser leaves the dialog open and idle.
          return controller.errorFor(SettingsOperation.portableBackup) == null
              ? null
              : false;
        },
        failureMessage: () =>
            controller.errorFor(SettingsOperation.portableBackup) ??
            l10n.settingsPortableBackupFailed,
      );
    } finally {
      passphrase.dispose();
      repeat.dispose();
    }
    final done = result;
    if (done == null || !screen.mounted) return;
    AppToast.show(
      screen,
      title: l10n.settingsBackupDoneTitle,
      message: formatBytes(done.sizeBytes),
      tone: AppToastTone.success,
    );
  }

  /// The file first, then its passphrase: a wrong one can be retried
  /// without choosing the file again.
  Future<void> _restorePortableBackup() async {
    final path = await controller.choosePortableRestorePath();
    if (path == null || !screen.mounted) return;
    final l10n = screen.l10n;
    final passphrase = TextEditingController();
    int? added;
    try {
      await AppOverlays.showActionDialog(
        screen,
        icon: LucideIcons.archiveRestore,
        title: Text(l10n.settingsPortableRestoreDialogTitle),
        content: PassphraseFields(
          passphrase: passphrase,
          message: l10n.settingsPortableRestoreDescription,
        ),
        actionLabel: l10n.settingsRestoreAction,
        destructive: false,
        changes: Listenable.merge([controller, passphrase]),
        canConfirm: () =>
            controller.canStart(SettingsOperation.portableRestore) &&
            PassphraseFields.valid(passphrase, null),
        onConfirm: () async {
          added = await controller.restorePortableBackup(path, passphrase.text);
          return added != null;
        },
        failureMessage: () =>
            controller.errorFor(SettingsOperation.portableRestore) ??
            l10n.settingsPortableRestoreFailed,
      );
    } finally {
      passphrase.dispose();
    }
    final count = added;
    if (count == null || !screen.mounted) return;
    AppToast.show(
      screen,
      title: l10n.settingsRestoreDoneTitle,
      message: l10n.settingsPortableRestoreDone(count),
      tone: AppToastTone.success,
    );
  }

  Future<void> _changeInterval(BackupInterval next) async {
    final schedule = controller.backupSchedule ?? const BackupSchedule();
    if (next == BackupInterval.off ||
        (schedule.hasKey && schedule.folder.isNotEmpty)) {
      await controller.setBackupSchedule(interval: next);
      return;
    }
    var folder = schedule.folder;
    if (folder.isEmpty) {
      folder = await controller.chooseBackupFolder() ?? '';
      if (folder.isEmpty || !screen.mounted) return;
    }
    final l10n = screen.l10n;
    final passphrase = TextEditingController();
    final repeat = TextEditingController();
    try {
      await AppOverlays.showActionDialog(
        screen,
        icon: LucideIcons.calendarClock,
        title: Text(l10n.settingsBackupScheduleDialogTitle),
        content: PassphraseFields(
          passphrase: passphrase,
          repeat: repeat,
          message: l10n.settingsBackupScheduleDialogMessage,
        ),
        actionLabel: l10n.settingsBackupScheduleAction,
        destructive: false,
        changes: Listenable.merge([controller, passphrase, repeat]),
        canConfirm: () =>
            controller.canStart(SettingsOperation.backupSchedule) &&
            PassphraseFields.valid(passphrase, repeat),
        onConfirm: () => controller.setBackupSchedule(
          interval: next,
          folder: folder,
          passphrase: passphrase.text,
        ),
        failureMessage: () =>
            controller.errorFor(SettingsOperation.backupSchedule) ??
            l10n.settingsRuntimeChangeFailed,
      );
    } finally {
      passphrase.dispose();
      repeat.dispose();
    }
  }

  Future<void> _changeFolder() async {
    final schedule = controller.backupSchedule;
    final folder = await controller.chooseBackupFolder();
    if (schedule == null || folder == null || folder.isEmpty) return;
    await controller.setBackupSchedule(
      interval: schedule.interval,
      folder: folder,
    );
  }

  Future<void> _createBackup() async {
    final result = await controller.createBackup();
    if (!screen.mounted || result == null) return;
    final l10n = screen.l10n;
    AppToast.show(
      screen,
      title: l10n.settingsBackupDoneTitle,
      message: formatBytes(result.sizeBytes),
      tone: AppToastTone.success,
    );
  }
}
