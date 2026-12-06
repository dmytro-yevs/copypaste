import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../controller/history_controller.dart';

/// Deletes are undoable where the History screen offers Undo; Quick Paste
/// deletes at once.
Future<void> showHistoryBulkDeleteDialog(
  BuildContext context, {
  required HistoryController controller,
}) async {
  final strings = context.l10n;
  await AppOverlays.showActionDialog(
    context,
    icon: LucideIcons.trash2,
    title: AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Text(
        context.l10n.historyBulkDeleteTitle(
          controller.bulk.bulkSelectedIds.length,
        ),
      ),
    ),
    content: Text(strings.historyDeletePairedDevices),
    actionLabel: strings.commonDelete,
    changes: controller,
    canConfirm: () =>
        !controller.bulk.isBulkMutating &&
        controller.bulk.bulkSelectedIds.isNotEmpty,
    onConfirm: () => controller.bulk.deleteBulkSelection(undoable: true),
    failureMessage: () =>
        controller.errors.message ?? strings.historyErrorBulkDeleteFallback,
  );
}

Future<void> showHistoryDeleteDialog(
  BuildContext context, {
  required HistoryController controller,
  required String clipId,
}) async {
  if (!controller.confirmsSingleDelete) {
    await controller.mutations.deleteClip(clipId, undoable: true);
    return;
  }
  final strings = context.l10n;
  await AppOverlays.showActionDialog(
    context,
    icon: LucideIcons.trash2,
    title: Text(strings.historyDeleteClipTitle),
    content: Text(strings.historyDeletePairedDevices),
    actionLabel: strings.commonDelete,
    changes: controller,
    canConfirm: () => !controller.mutations.isDeletePending(clipId),
    onConfirm: () => controller.mutations.deleteClip(clipId, undoable: true),
    failureMessage: () =>
        controller.errors.message ?? strings.historyErrorDeleteClip,
  );
}

/// Confirms clearing every unpinned clip, then runs [clear]. Shared by
/// History and Settings, so both say the same about what stays.
Future<void> showHistoryClearDialog(
  BuildContext context, {
  required Future<bool> Function() clear,
}) async {
  final strings = context.l10n;
  await AppOverlays.showActionDialog(
    context,
    icon: LucideIcons.trash2,
    title: Text(strings.quickPasteClearHistoryTitle),
    content: Text(strings.quickPasteClearHistoryMessage),
    actionLabel: strings.commonClear,
    onConfirm: clear,
    failureMessage: () => AppStrings.current.quickPasteClearHistoryFailed,
  );
}
