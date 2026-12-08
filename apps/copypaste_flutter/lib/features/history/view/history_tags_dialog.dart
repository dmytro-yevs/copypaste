import 'dart:async';

import 'package:flutter/services.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_icon_frame.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_tooltip.dart';
import '../../../shared/failure_toasts.dart';
import '../../../shared/state_view.dart';
import '../controller/history_controller.dart';
import '../controller/history_tags_controller.dart';
import '../models/history_models.dart';

Future<void> showHistoryTagsDialog(
  BuildContext context, {
  required HistoryController controller,
  List<String> clipIds = const [],
  Object? anchor,
}) async {
  if (!context.mounted || !controller.tags.available) return;
  await AppOverlays.showCompactEditor<void>(
    context,
    anchor: anchor,
    maxWidth: (context.size?.width ?? AppOverlaySize.compactEditorMaxWidth)
        .clamp(
          AppOverlaySize.compactEditorMinWidth + AppSpacing.md * 2,
          AppOverlaySize.compactEditorMaxWidth,
        ),
    builder: (_) => _TagsEditor(history: controller, clipIds: clipIds),
  );
  await controller.window.refreshFacets();
}

enum _TagAction { rename, delete }

class _TagsEditor extends StatefulWidget {
  const _TagsEditor({required this.history, required this.clipIds});
  final HistoryController history;
  final List<String> clipIds;
  @override
  State<_TagsEditor> createState() => _TagsEditorState();
}

class _TagsEditorState extends State<_TagsEditor> {
  final _name = TextEditingController();
  final _nameFocus = FocusNode();
  late final HistoryTagsController _tags = widget.history
      .createTagsController();
  late final Listenable _changes = Listenable.merge([_tags, _name]);

  @override
  void initState() {
    super.initState();
    unawaited(_tags.load(widget.clipIds));
  }

  String? _editingId;
  String? _deletingId;

  void _edit(HistoryTag tag) {
    setState(() {
      _editingId = tag.id;
      _name.text = tag.name;
      _deletingId = null;
    });
  }

  Future<void> _save() async {
    if (_tags.busy || _tags.loading || _name.text.trim().isEmpty) return;
    if (await _tags.save(_name.text, id: _editingId) && mounted) {
      setState(() {
        _editingId = null;
        _name.clear();
      });
      // The field was disabled while saving; it is enabled from the next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _nameFocus.requestFocus();
      });
    }
  }

  void _escape(BuildContext context) {
    if (_editingId != null && !_tags.busy) {
      setState(() {
        _editingId = null;
        _name.clear();
      });
    } else {
      unawaited(closeOverlay<void>(context));
    }
  }

  @override
  void dispose() {
    _nameFocus.dispose();
    _name.dispose();
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FailureToasts(
    listenable: _tags,
    failure: () => _tags.actionError,
    title: (context) => context.l10n.historyTagsUpdateErrorTitle,
    child: AnimatedBuilder(
      animation: _changes,
      builder: (context, _) {
        final tags = _tags;
        final strings = context.l10n;
        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                _escape(context),
          },
          // Escape reaches the bindings while the name field is unfocused or
          // disabled, since focus then stays in this scope.
          child: FocusScope(
            autofocus: true,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppOverlaySize.compactEditorMinWidth,
              ),
              child: SizedBox(
                width: AppOverlaySize.compactEditorMaxWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(strings.historyTags).semiBold(),
                    const Gap(AppSpacing.md),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (tags.loading && tags.tags.isEmpty)
                              const StateView.loading()
                            else if (tags.error != null)
                              StateView.error(
                                title: strings.historyTagsLoadFailedTitle,
                                onRetry: () =>
                                    unawaited(tags.load(tags.clipIds)),
                              )
                            else if (tags.tags.isEmpty)
                              StateView.empty(
                                title: strings.historyTagsEmpty,
                                compact: true,
                              ),
                            for (final tag in tags.tags)
                              if (_deletingId == tag.id)
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(tag.name),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      spacing: AppSpacing.sm,
                                      children: [
                                        Button.outline(
                                          onPressed: tags.busy
                                              ? null
                                              : () => setState(
                                                  () => _deletingId = null,
                                                ),
                                          child: Text(strings.commonCancel),
                                        ),
                                        Button.destructive(
                                          onPressed: tags.busy
                                              ? null
                                              : () async {
                                                  if (await tags.delete(
                                                        tag.id,
                                                      ) &&
                                                      mounted) {
                                                    setState(
                                                      () => _deletingId = null,
                                                    );
                                                  }
                                                },
                                          child: Text(strings.commonDelete),
                                        ),
                                      ],
                                    ),
                                  ],
                                )
                              else
                                Row(
                                  spacing: AppSpacing.sm,
                                  children: [
                                    Expanded(
                                      child: tags.clipIds.isEmpty
                                          ? Text(tag.name)
                                          : Checkbox(
                                              state:
                                                  tags.assignedCount(tag.id) ==
                                                      tags.clipIds.length
                                                  ? CheckboxState.checked
                                                  : tags.assignedCount(
                                                          tag.id,
                                                        ) ==
                                                        0
                                                  ? CheckboxState.unchecked
                                                  : CheckboxState.indeterminate,
                                              onChanged: tags.busy
                                                  ? null
                                                  : (_) => tags.assign(
                                                      tag.id,
                                                      tags.assignedCount(
                                                            tag.id,
                                                          ) !=
                                                          tags.clipIds.length,
                                                    ),
                                              trailing: Flexible(
                                                child: Text(tag.name),
                                              ),
                                            ),
                                    ),
                                    OverlayAnchor(
                                      anchor: (
                                        'history-tag-actions',
                                        _tags,
                                        tag.id,
                                      ),
                                      child: ComponentTheme<SelectTheme>(
                                        data: AppTheme.selectTheme(
                                          context,
                                          variant:
                                              AppSelectVariant.inlineAction,
                                          labels: [
                                            strings.historyTagRename,
                                            strings.commonDelete,
                                          ],
                                          anchor: LinkedAnchor(
                                            (
                                              'history-tag-actions',
                                              _tags,
                                              tag.id,
                                            ),
                                            registry: OverlayAnchorRegistry.of(
                                              context,
                                            ),
                                          ),
                                        ),
                                        child: AppTooltip(
                                          tooltip: (_) => TooltipContainer(
                                            child: Text(
                                              strings.historyTagActions,
                                            ),
                                          ),
                                          child: Select<_TagAction>(
                                            key: ValueKey(
                                              'history-tag-actions-${tag.id}',
                                            ),
                                            enabled: !tags.busy,
                                            value: null,
                                            expandIcon: null,
                                            placeholder: const AppIconFrame(
                                              size: AppIconSize.sm,
                                              child: Icon(
                                                LucideIcons.ellipsis,
                                                size: AppIconSize.sm,
                                              ),
                                            ),
                                            itemBuilder: (context, _) =>
                                                const AppIconFrame(
                                                  size: AppIconSize.sm,
                                                  child: Icon(
                                                    LucideIcons.ellipsis,
                                                    size: AppIconSize.sm,
                                                  ),
                                                ),
                                            onChanged: (action) {
                                              if (action == _TagAction.rename) {
                                                _edit(tag);
                                              }
                                              if (action == _TagAction.delete) {
                                                setState(() {
                                                  _deletingId = tag.id;
                                                  _editingId = null;
                                                  _name.clear();
                                                });
                                              }
                                            },
                                            popup: SelectPopup<_TagAction>.noVirtualization(
                                              items: SelectItemList(
                                                children: [
                                                  SelectItemButton<_TagAction>(
                                                    value: _TagAction.rename,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const AppIconFrame(
                                                          size: AppIconSize.sm,
                                                          child: Icon(
                                                            LucideIcons.pencil,
                                                            size:
                                                                AppIconSize.sm,
                                                          ),
                                                        ),
                                                        const Gap(
                                                          AppSpacing.sm,
                                                        ),
                                                        Text(
                                                          strings
                                                              .historyTagRename,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  SelectItemButton<_TagAction>(
                                                    value: _TagAction.delete,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        const AppIconFrame(
                                                          size: AppIconSize.sm,
                                                          child: Icon(
                                                            LucideIcons.trash2,
                                                            size:
                                                                AppIconSize.sm,
                                                          ),
                                                        ),
                                                        const Gap(
                                                          AppSpacing.sm,
                                                        ),
                                                        Text(
                                                          strings.commonDelete,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ).call,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                          ],
                        ),
                      ),
                    ),
                    const Gap(AppSpacing.md),
                    TextField(
                      key: const ValueKey('history-tag-name'),
                      controller: _name,
                      focusNode: _nameFocus,
                      autofocus: widget.clipIds.isEmpty,
                      enabled: !tags.busy && !tags.loading,
                      maxLength: 64,
                      placeholder: Text(strings.historyTagNamePlaceholder),
                      decoration: AppOverlays.dialogFieldDecoration(context),
                      onSubmitted: (_) => _save(),
                      skipInputFeatureFocusTraversal: true,
                      features: [
                        InputFeature.trailing(
                          Semantics(
                            label: _editingId == null
                                ? strings.historyCreateTag
                                : strings.historySaveTag,
                            button: true,
                            child: Button.ghost(
                              key: const ValueKey('history-tag-submit'),
                              style: AppTheme.inputFeatureButtonStyle,
                              onPressed:
                                  tags.busy ||
                                      tags.loading ||
                                      _name.text.trim().isEmpty
                                  ? null
                                  : _save,
                              child: AppIconFrame(
                                child: Icon(
                                  _editingId == null
                                      ? LucideIcons.plus
                                      : LucideIcons.check,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
