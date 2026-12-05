import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';

import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/shell/header_action_content.dart';
import '../../app/shell/header_fit.dart';
import '../../app/theme/app_overlays.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_tooltip.dart';
import '../../shared/format_bytes.dart';
import '../../shared/failure_toasts.dart';
import '../../shared/state_view.dart';
import '../devices/device_presentation.dart';
import '../devices/devices_gateway.dart';
import 'file_operations_button_progress.dart';
import 'file_operations_controller.dart';
import 'file_operation_tile.dart';

/// Shared byte and phase presentation for the manager and clip inspector.
class FileOperationStatus extends StatelessWidget {
  const FileOperationStatus({super.key, required this.operation});
  final FileOperation operation;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (operation.error case final error?)
        FileOperationFailure(message: error)
      else
        Text(
          operation.kind == FileOperationKind.import
              ? context.l10n.transfersStatusSize(
                  operation.label,
                  formatBytes(operation.total),
                )
              : context.l10n.transfersStatusProgress(
                  operation.label,
                  formatBytes(operation.written),
                  formatBytes(operation.total),
                ),
        ),
      if (operation.active) ...[
        const Gap(AppSpacing.sm),
        LinearProgressIndicator(
          value: operation.progress,
          showSparks: false,
          disableAnimation: MediaQuery.disableAnimationsOf(context),
        ),
      ],
    ],
  );
}

class FileOperationsHeaderAction extends StatefulWidget {
  const FileOperationsHeaderAction({
    super.key,
    required this.controller,
    this.onDrawerVisibilityChanged,
    this.resolveDeviceClass,
    this.quiet = false,
  });
  final FileOperationsController controller;
  final ValueChanged<bool>? onDrawerVisibilityChanged;
  final DeviceClass? Function(String displayName)? resolveDeviceClass;

  /// For a header of borderless controls: draws no surface of its own and
  /// takes no room until an operation is active.
  final bool quiet;
  @override
  State<FileOperationsHeaderAction> createState() =>
      _FileOperationsHeaderActionState();
}

class _FileOperationsHeaderActionState
    extends State<FileOperationsHeaderAction> {
  OverlayCompleter<void>? _drawer;
  @override
  void dispose() {
    if (_drawer?.isCompleted == false) _drawer!.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final active = widget.controller.active.toList(growable: false);
      if (widget.quiet && active.isEmpty) return const SizedBox.shrink();
      final total = active.fold<int>(0, (sum, item) => sum + item.total);
      final written = active.fold<int>(0, (sum, item) => sum + item.written);
      final button = Semantics(
        label: active.isEmpty
            ? context.l10n.transfersTitle
            : context.l10n.transfersActiveTooltip(
                active.length,
                formatBytes(written),
                formatBytes(total),
              ),
        button: true,
        child: Button(
          key: const ValueKey('file-operations-open'),
          style: AppTheme.headerActionButtonStyle(
            widget.quiet
                ? const ButtonStyle.ghostIcon()
                : const ButtonStyle.secondaryIcon(),
          ),
          onPressed: _open,
          child: HeaderActionContent(
            icon: const AppIconFrame(child: Icon(LucideIcons.download)),
            label: active.isEmpty ? null : '${active.length}',
            labelUntil: widget.quiet ? null : HeaderStage.bottomNavigation,
          ),
        ),
      );
      return AppTooltip(
        tooltip: (_) => TooltipContainer(
          child: Text(
            active.isEmpty
                ? context.l10n.transfersTitle
                : context.l10n.transfersActiveTooltip(
                    active.length,
                    formatBytes(written),
                    formatBytes(total),
                  ),
          ),
        ),
        child: active.isEmpty
            ? button
            : FileOperationsButtonProgress(
                progress: total > 0 ? (written / total).clamp(0, 1) : null,
                child: button,
              ),
      );
    },
  );
  Future<void> _open() async {
    if (_drawer?.isCompleted == false) return;
    widget.onDrawerVisibilityChanged?.call(true);
    unawaited(widget.controller.refresh());
    try {
      final drawer = _drawer = showOverlay<void>(
        context,
        AppOverlays.drawerConfiguration(context),
        builder: (context) => ConstrainedBox(
          constraints: AppOverlays.drawerContentConstraints(context),
          child: _FileOperationsDrawer(
            controller: widget.controller,
            resolveDeviceClass: widget.resolveDeviceClass,
          ),
        ),
      );
      await drawer.future;
    } finally {
      _drawer = null;
      widget.onDrawerVisibilityChanged?.call(false);
    }
  }
}

class _FileOperationsDrawer extends StatelessWidget {
  const _FileOperationsDrawer({
    required this.controller,
    this.resolveDeviceClass,
  });
  final FileOperationsController controller;
  final DeviceClass? Function(String displayName)? resolveDeviceClass;
  @override
  Widget build(BuildContext context) => FailureToasts(
    listenable: controller,
    failure: () => controller.actionError,
    child: ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Scaffold(
        headers: [
          AppBar(
            title: Text(context.l10n.transfersTitle),
            subtitle: controller.active.isEmpty
                ? null
                : Text(
                    context.l10n.transfersActiveCount(controller.active.length),
                  ),
            trailing: [
              Semantics(
                label: context.l10n.commonClose,
                button: true,
                child: Button.ghost(
                  style: AppTheme.controlButtonStyle(
                    const ButtonStyle.ghostIcon(),
                  ),
                  onPressed: () => closeDrawer<void>(context),
                  child: const AppIconFrame(child: Icon(LucideIcons.x)),
                ),
              ),
            ],
          ),
          const Divider(),
        ],
        footers: [
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (controller.showingEarlier)
                  Button.secondary(
                    onPressed: controller.showLatest,
                    child: Text(context.l10n.transfersShowLatest),
                  ),
                if (controller.hasEarlier)
                  Button.secondary(
                    onPressed: controller.loadEarlier,
                    child: Text(context.l10n.transfersShowEarlier),
                  ),
                Button.outline(
                  onPressed: controller.items.any((item) => !item.active)
                      ? controller.clearHistory
                      : null,
                  leading: const AppIconFrame(child: Icon(LucideIcons.trash2)),
                  child: Text(context.l10n.transfersClearCompletedHistory),
                ),
              ],
            ),
          ),
        ],
        child: controller.failed
            ? StateView.error(
                title: context.l10n.transfersUnavailableTitle,
                message: controller.error,
                onRetry: controller.refresh,
              )
            : controller.items.isEmpty
            ? StateView.empty(
                title: context.l10n.transfersEmptyTitle,
                message: context.l10n.transfersEmptyMessage,
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: controller.items.length,
                separatorBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(),
                ),
                itemBuilder: (context, index) {
                  final item = controller.items[index];
                  final speed = controller.speedFor(item.id);
                  final canRetry =
                      !item.active &&
                      !item.completed &&
                      item.kind == FileOperationKind.receive &&
                      item.localPath != null;
                  return FileOperationTile(
                    key: ValueKey('file-operation-${item.id}'),
                    operation: item,
                    sourceDeviceIcon: DevicePresentation.icon(
                      resolveDeviceClass?.call(item.sourceDevice),
                    ),
                    destinationDeviceIcon: DevicePresentation.icon(
                      resolveDeviceClass?.call(item.destinationDevice),
                    ),
                    speedLabel: speed == null
                        ? null
                        : context.l10n.transfersSpeed(
                            formatBytes(speed.round()),
                          ),
                    onCancel:
                        item.active && item.kind == FileOperationKind.receive
                        ? () => controller.cancel(item)
                        : null,
                    onOpenFile: item.completed && item.localPath != null
                        ? () => controller.openFile(item)
                        : null,
                    onRemove: !item.active
                        ? () => controller.removeHistory(item)
                        : null,
                    onRetry:
                        canRetry &&
                            controller.forClip(item.itemId)?.active != true
                        ? () => controller.retry(item)
                        : null,
                  );
                },
              ),
      ),
    ),
  );
}
