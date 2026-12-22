import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_icon_frame.dart';
import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_toast.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../platform/desktop/desktop_shortcuts.dart';
import '../../../shared/state_view.dart';
import '../../content_rules/view/rule_trace_panel.dart';
import '../../transforms/models/transform_models.dart';
import '../../transforms/view/transform_palette.dart';
import '../controller/history_controller.dart';
import '../controller/history_transfer_controller.dart';
import '../models/history_models.dart';
import 'clip_edit_drawer.dart';
import 'history_delete_dialog.dart';
import 'history_module_action_runner.dart';
import 'history_send_dialog.dart';
import 'history_tags_dialog.dart';

/// Copies one clip through [HistoryController] and confirms it with a toast.
Future<void> copyHistoryClip(
  BuildContext context, {
  required HistoryController controller,
  required String clipId,
  bool plainText = false,
}) async {
  if (!await controller.transfers.copyClip(clipId, plainText: plainText) ||
      !context.mounted) {
    return;
  }
  AppToast.show(
    context,
    title: context.l10n.historyCopiedTitle,
    message: plainText ? context.l10n.historyPlainTextCopied : null,
    tone: AppToastTone.success,
  );
}

/// Opens the native share sheet for [clip], anchored at the widget of
/// [context], and reports a failure with a toast.
Future<void> shareHistoryClip(
  BuildContext context, {
  required HistoryController controller,
  required HistoryClip clip,
}) async {
  if (await controller.transfers.shareClip(clip, origin: _originOf(context)) ||
      !context.mounted) {
    return;
  }
  _failure(context, context.l10n.historyErrorShareClip);
}

/// Opens one share sheet with the clips [clipIds] in the given order,
/// anchored at the widget of [context]. Text is joined the way Paste all
/// joins it; a toast tells when the text was left out or the share failed.
Future<void> shareHistoryClips(
  BuildContext context, {
  required HistoryController controller,
  required List<String> clipIds,
}) async {
  final origin = _originOf(context);
  final separator = await controller.capabilities.pasteAllSeparator();
  final result = await controller.transfers.shareClips(
    clipIds,
    separator: separator,
    origin: origin,
  );
  if (!context.mounted) return;
  switch (result) {
    case HistoryShareResult.shared || HistoryShareResult.cancelled:
      return;
    case HistoryShareResult.filesOnly:
      AppToast.show(
        context,
        title: context.l10n.historyBulkShareFilesOnlyTitle,
        message: context.l10n.historyBulkShareFilesOnly,
        tone: AppToastTone.information,
      );
    case HistoryShareResult.failed:
      _failure(context, context.l10n.historyErrorShareClips);
  }
}

/// The global rectangle of the widget of [context], where a share sheet
/// anchors.
Rect? _originOf(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
}

/// The actions other features add to a History clip. The row menu and the
/// inspector offer the same set for a clip, built by [historyClipActions].
enum HistoryClipAction {
  edit('edit'),
  transform('transform'),
  addToQueue('add-queue'),
  sendTo('send-to'),
  keep('keep'),
  explain('explain'),
  integrations('integrations');

  const HistoryClipAction(this.id);

  /// Stable part of the action's widget keys.
  final String id;

  String label(BuildContext context, HistoryClip clip) => switch (this) {
    edit => context.l10n.historyActionEdit,
    transform => context.l10n.historyActionTransform,
    addToQueue => context.l10n.historyActionAddToQueue,
    sendTo => context.l10n.historyActionSendTo,
    keep => context.l10n.historyActionKeep,
    explain => context.l10n.historyActionExplain,
    integrations =>
      clip.annotations.hiddenFromIntegrations
          ? context.l10n.historyActionShowToIntegrations
          : context.l10n.historyActionHideFromIntegrations,
  };

  IconData icon(HistoryClip clip) => switch (this) {
    edit => LucideIcons.pencil,
    transform => LucideIcons.wandSparkles,
    addToQueue => LucideIcons.listPlus,
    sendTo => LucideIcons.send,
    keep => LucideIcons.timerOff,
    explain => LucideIcons.circleHelp,
    integrations =>
      clip.annotations.hiddenFromIntegrations
          ? LucideIcons.eye
          : LucideIcons.eyeOff,
  };

  /// The on state of an action that toggles one; null for the others.
  bool? toggled(HistoryClip clip) =>
      this == integrations ? clip.annotations.hiddenFromIntegrations : null;
}

/// The key that runs [action] on the selected History clip; Quick Paste
/// uses the same keys for transforming and queueing.
SingleActivator? historyClipActionShortcut(HistoryClipAction action) =>
    switch (action) {
      HistoryClipAction.edit => desktopShortcut(LogicalKeyboardKey.keyE),
      HistoryClipAction.transform => desktopShortcut(LogicalKeyboardKey.keyT),
      HistoryClipAction.addToQueue => desktopShortcut(
        LogicalKeyboardKey.keyQ,
        shift: true,
      ),
      _ => null,
    };

/// Deletes the selected History clip: ⌘⌫ on macOS, Ctrl+Delete elsewhere,
/// where plain Delete does the same.
SingleActivator get historyDeleteShortcut => desktopShortcut(
  defaultTargetPlatform == TargetPlatform.macOS
      ? LogicalKeyboardKey.backspace
      : LogicalKeyboardKey.delete,
);

/// A menu item's key hint, shown only where the keyboard is the norm.
Widget? _menuShortcut(SingleActivator? shortcut) =>
    shortcut == null || !usesDesktopShortcuts
    ? null
    : MenuShortcut(activator: shortcut, combiner: const SizedBox.shrink());

/// The feature actions available for [clip], in display order. An action
/// whose capability the repository lacks is never offered.
List<HistoryClipAction> historyClipActions(
  HistoryController controller,
  HistoryClip clip,
) {
  final capabilities = controller.capabilities;
  final textual = clip.contentKind.isTextual;
  final annotated = capabilities.annotations != null;
  return [
    if (capabilities.edits != null && textual) HistoryClipAction.edit,
    if (capabilities.transforms != null && textual) HistoryClipAction.transform,
    if (capabilities.queue != null) HistoryClipAction.addToQueue,
    if (capabilities.send != null) HistoryClipAction.sendTo,
    if (annotated &&
        clip.annotations.expiresAt != null &&
        !clip.annotations.keep)
      HistoryClipAction.keep,
    if (annotated) HistoryClipAction.explain,
    // Masked clips are never shown to integrations.
    if (annotated &&
        !clip.masked &&
        (controller.moduleActions?.readsHistory ?? false))
      HistoryClipAction.integrations,
  ];
}

/// Menu entries for [actions]; [keyPrefix] names the surface in their keys.
/// [showShortcuts] adds the History list's keys, for menus of its rows.
List<MenuItem> historyClipActionMenuItems(
  BuildContext context, {
  required HistoryController controller,
  required HistoryClip clip,
  required Iterable<HistoryClipAction> actions,
  required String keyPrefix,
  bool showShortcuts = false,
}) => [
  for (final action in actions)
    MenuButton(
      key: ValueKey<String>('$keyPrefix-${action.id}-${clip.id}'),
      onPressed: (_) => unawaited(
        runHistoryClipAction(
          context,
          controller: controller,
          clip: clip,
          action: action,
        ),
      ),
      leading: AppIconFrame(
        size: AppIconSize.sm,
        child: Icon(action.icon(clip), size: AppIconSize.sm),
      ),
      trailing: showShortcuts
          ? _menuShortcut(historyClipActionShortcut(action))
          : null,
      child: Text(action.label(context, clip)),
    ),
];

/// The actions of a History row menu. [context] belongs to the row, so the
/// actions outlive the menu that starts them. Items stay enabled while a
/// mutation is pending because the library menu cannot disable a shown item.
List<MenuItem> historyClipMenuItems(
  BuildContext context, {
  required HistoryController controller,
  required HistoryClip clip,
  bool includeCopy = false,
}) {
  final strings = context.l10n;
  MenuItem item(
    String id,
    IconData icon,
    String label,
    VoidCallback onPressed, {
    Color? color,
    SingleActivator? shortcut,
  }) => MenuButton(
    key: ValueKey<String>('history-menu-$id-${clip.id}'),
    onPressed: (_) => onPressed(),
    leading: AppIconFrame(
      size: AppIconSize.sm,
      child: Icon(icon, size: AppIconSize.sm, color: color),
    ),
    trailing: _menuShortcut(shortcut),
    child: Text(label, style: TextStyle(color: color)),
  );

  return [
    if (includeCopy)
      item(
        'copy',
        LucideIcons.copy,
        strings.commonCopy,
        () => unawaited(
          copyHistoryClip(context, controller: controller, clipId: clip.id),
        ),
        shortcut: desktopShortcut(LogicalKeyboardKey.keyC),
      ),
    if (clip.richText)
      item(
        'copy-plain',
        LucideIcons.alignLeft,
        strings.historyCopyPlainText,
        () => unawaited(
          copyHistoryClip(
            context,
            controller: controller,
            clipId: clip.id,
            plainText: true,
          ),
        ),
      ),
    if (controller.transfers.canShare(clip))
      item(
        'share',
        LucideIcons.share,
        strings.historyShare,
        () => unawaited(
          shareHistoryClip(context, controller: controller, clip: clip),
        ),
      ),
    if (clip.pinned && controller.tags.available)
      item(
        'tags',
        LucideIcons.tags,
        strings.historyTagsAction,
        () => unawaited(
          showHistoryTagsDialog(
            context,
            controller: controller,
            clipIds: [clip.id],
          ),
        ),
      ),
    item(
      'secret',
      clip.secret ? LucideIcons.lockOpen : LucideIcons.lockKeyhole,
      clip.secret ? strings.historyRemoveSpoiler : strings.historyAddSpoiler,
      () {
        if (!controller.mutations.isSecretPending(clip.id)) {
          unawaited(_toggleSecret(context, controller, clip));
        }
      },
    ),
    ...historyClipActionMenuItems(
      context,
      controller: controller,
      clip: clip,
      actions: historyClipActions(controller, clip),
      keyPrefix: 'history-menu',
      showShortcuts: true,
    ),
    ...historyModuleActionMenuItems(
      context,
      controller: controller,
      clip: clip,
      actions: controller.moduleActions?.actionsFor(clip) ?? const [],
      keyPrefix: 'history-menu',
    ),
    const MenuDivider(),
    item(
      'delete',
      LucideIcons.trash2,
      strings.commonDelete,
      () {
        if (!controller.mutations.isDeletePending(clip.id)) {
          unawaited(
            showHistoryDeleteDialog(
              context,
              controller: controller,
              clipId: clip.id,
            ),
          );
        }
      },
      color: Theme.of(context).colorScheme.destructive,
      shortcut: historyDeleteShortcut,
    ),
  ];
}

/// Runs [action] for [clip] and reports its outcome with a toast.
Future<void> runHistoryClipAction(
  BuildContext context, {
  required HistoryController controller,
  required HistoryClip clip,
  required HistoryClipAction action,
}) async {
  final capabilities = controller.capabilities;
  // These hand the content out; queueing asks in addHistoryClipsToQueue.
  if (action == HistoryClipAction.edit ||
      action == HistoryClipAction.transform ||
      action == HistoryClipAction.sendTo) {
    if (!await controller.secrets.unlock([clip]) || !context.mounted) return;
  }
  switch (action) {
    case HistoryClipAction.edit:
      await controller.showingSecret(
        clip,
        () => _editClip(context, controller, clip.id),
      );
    case HistoryClipAction.transform:
      final transforms = capabilities.transforms;
      if (transforms == null) return;
      await controller.showingSecret(
        clip,
        () => showTransformPalette(
          context,
          repository: transforms.transforms,
          recents: transforms.transformRecents,
          source: TransformSource.clip(
            clip.id,
            formatted: clip.formats.isNotEmpty,
          ),
        ),
      );
    case HistoryClipAction.addToQueue:
      await addHistoryClipsToQueue(
        context,
        controller: controller,
        clipIds: [clip.id],
      );
    case HistoryClipAction.sendTo:
      await showHistorySendDialog(
        context,
        controller: controller,
        clipIds: [clip.id],
      );
    case HistoryClipAction.keep:
      if (capabilities.isAnnotationPending(clip.id)) return;
      final kept = await capabilities.keep(clip);
      if (!kept && context.mounted) {
        _failure(context, context.l10n.historyKeepFailed);
      }
    case HistoryClipAction.explain:
      await _showRuleTraceDialog(context, controller, clip.id);
    case HistoryClipAction.integrations:
      if (capabilities.isAnnotationPending(clip.id)) return;
      final changed = await capabilities.setHiddenFromIntegrations(
        clip,
        hidden: !clip.annotations.hiddenFromIntegrations,
      );
      if (!changed && context.mounted) {
        _failure(context, context.l10n.historyIntegrationsFailed);
      }
  }
}

/// Opens the editor for a new clip typed by the user.
Future<void> showHistoryNewClipDrawer(
  BuildContext context, {
  required HistoryController controller,
}) async {
  final edits = controller.capabilities.edits;
  if (edits == null) return;
  final id = await showClipEditDrawer(
    context,
    clips: edits.clipEdits,
    preferences: edits.clipEditPreferences,
  );
  if (id != null && context.mounted) _toast(context, true);
}

/// Appends [clipIds] to the paste queue in the given order, which is the
/// order the user selected them in. Locked secrets ask first.
Future<void> addHistoryClipsToQueue(
  BuildContext context, {
  required HistoryController controller,
  required List<String> clipIds,
}) async {
  if (!await controller.secrets.unlockIds(clipIds) || !context.mounted) return;
  final pending = await controller.capabilities.addToQueue(clipIds);
  if (!context.mounted) return;
  if (pending == null) {
    _failure(context, context.l10n.historyQueueAddFailed);
    return;
  }
  AppToast.show(
    context,
    title: context.l10n.pasteQueueAdded(pending),
    message: clipIds.length > 1
        ? context.l10n.historyQueueAddedInOrder(clipIds.length)
        : null,
    tone: AppToastTone.success,
  );
}

Future<void> _editClip(
  BuildContext context,
  HistoryController controller,
  String clipId,
) async {
  final edits = controller.capabilities.edits;
  if (edits == null) return;
  final HistoryClip detail;
  try {
    detail = await controller.capabilities.detail(clipId);
  } catch (_) {
    if (context.mounted) _failure(context, context.l10n.historyErrorOpenClip);
    return;
  }
  if (!context.mounted) return;
  final id = await showClipEditDrawer(
    context,
    clips: edits.clipEdits,
    preferences: edits.clipEditPreferences,
    clip: ClipEditTarget(
      id: detail.id,
      text: detail.body ?? detail.preview,
      rich: detail.richText,
    ),
    onCopy: (text) => controller.transfers.copyTextFrom(detail.id, text),
  );
  if (id != null && context.mounted) {
    _toast(context, true, success: context.l10n.historyEditSaved);
  }
}

Future<void> _showRuleTraceDialog(
  BuildContext context,
  HistoryController controller,
  String clipId,
) async {
  if (controller.capabilities.annotations == null) return;
  final explanation = controller.capabilities.explain(clipId);
  // The dialog's builder reports a failure; it subscribes a frame later.
  explanation.ignore();
  await AppOverlays.showDialog<void>(
    context,
    builder: (dialogContext) => AppOverlays.alertDialog(
      icon: LucideIcons.circleHelp,
      title: Text(dialogContext.l10n.historyActionExplain),
      content: ConstrainedBox(
        key: const ValueKey('history-rule-trace'),
        constraints: BoxConstraints(
          maxHeight:
              MediaQuery.sizeOf(dialogContext).height *
              AppOverlaySize.dialogContentHeightFactor,
        ),
        child: FutureBuilder(
          future: explanation,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return StateView.error(title: context.l10n.historyExplainFailed);
            }
            final data = snapshot.data;
            if (data == null) return const StateView.loading();
            final (trace, options) = data;
            return SingleChildScrollView(
              child: RuleTracePanel(trace: trace, options: options),
            );
          },
        ),
      ),
      actions: [
        Button.secondary(
          style: AppTheme.dialogButtonStyle(const ButtonStyle.secondary()),
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(dialogContext.l10n.commonClose),
        ),
      ],
    ),
  );
}

void _toast(
  BuildContext context,
  bool succeeded, {
  String? success,
  String? failure,
}) {
  if (!succeeded) {
    if (failure != null) _failure(context, failure);
    return;
  }
  AppToast.show(
    context,
    title: context.l10n.historySavedTitle,
    message: success,
    tone: AppToastTone.success,
  );
}

void _failure(BuildContext context, String message) => AppToast.show(
  context,
  title: context.l10n.historyActionFailedTitle,
  message: message,
  tone: AppToastTone.error,
);

Future<void> _toggleSecret(
  BuildContext context,
  HistoryController controller,
  HistoryClip clip,
) async {
  if (await controller.mutations.toggleSecret(clip) || !context.mounted) return;
  AppToast.show(
    context,
    title: context.l10n.historyUpdateFailedTitle,
    message: context.l10n.historyErrorSecrecyUpdate,
    tone: AppToastTone.error,
  );
}
