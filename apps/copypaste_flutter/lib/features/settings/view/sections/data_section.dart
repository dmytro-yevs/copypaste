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
import '../../../../shared/format_bytes.dart';
import '../../../history/view/history_delete_dialog.dart';
import '../../../transfers/file_operations_button_progress.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../controller/storage_maintenance_controller.dart';
import '../../models/settings_models.dart';
import '../../models/settings_outcomes.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import '../storage_maintenance_group.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// Storage maintenance and the history export, backup and restore.
class DataSettingsSection extends BuiltInSettingsSection {
  const DataSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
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
  static const _clearHistory = 'result-clear-history';

  /// The settings screen, which reports finished transfers.
  final BuildContext screen;
  final SettingsController controller;
  final StorageMaintenanceController? storage;
  final DevicePreferences? devicePreferences;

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
    ],
  );

  Widget _historyFilesRows(BuildContext context, SettingsSectionScope scope) {
    final l10n = context.l10n;
    final highlighted = scope.isHighlighted(_historyFiles);
    return Column(
      key: keys[_historyFiles],
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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

  Future<void> _exportTextHistory() async {
    final result = await controller.exportTextHistory();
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
