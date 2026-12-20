import 'dart:async';
import 'dart:math' as math;

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/app/theme/app_tooltip.dart';
import 'package:copypaste_flutter/features/devices/device_label.dart';
import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/presentation/file_clip_summary.dart';
import 'package:copypaste_flutter/features/history/presentation/history_clip_presentation.dart';
import 'package:copypaste_flutter/features/history/presentation/history_code_highlighter.dart';
import 'package:copypaste_flutter/features/history/presentation/source_app_label.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/shared/state_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../presentation/history_color_swatch.dart';
import '../presentation/history_expiry_text.dart';
import '../presentation/secret_spoiler.dart';
import 'history_clip_menu.dart';
import 'history_sections.dart';

/// One clip in the History list, with its actions and context menu.
class HistoryClipCard extends StatefulWidget {
  const HistoryClipCard({
    super.key,
    required this.clip,
    required this.controller,
    required this.selected,
    required this.showKindLabel,
    required this.onPressed,
    required this.onDragSelection,
    this.onListKey,
    this.similar = false,
  });

  final HistoryClip clip;
  final HistoryController controller;
  final bool selected;
  final bool showKindLabel;

  /// Marks a search result that does not contain the words searched for.
  final bool similar;
  final VoidCallback onPressed;
  final void Function(Offset, ScrollableState) onDragSelection;

  /// The list's key handling. A focused row sits outside the list's own
  /// focus node, so its arrow, page and shortcut keys are passed on here.
  final KeyEventResult Function(KeyEvent event)? onListKey;

  @override
  State<HistoryClipCard> createState() => HistoryClipCardState();
}

class HistoryClipCardState extends State<HistoryClipCard> {
  final _focus = FocusNode(skipTraversal: true);
  late final _buttonFocus = FocusNode(onKeyEvent: _handleKey);
  bool _hovered = false;
  bool _focused = false;
  bool _menuOpen = false;
  PointerDownEvent? _pointerDown;
  PointerDownEvent? _pressDown;
  PointerDownEvent? _lastClick;

  @override
  void dispose() {
    _focus.dispose();
    _buttonFocus.dispose();
    super.dispose();
  }

  /// Moves the keyboard to the row, so its focus ring shows where it is.
  void focusRow() => _buttonFocus.requestFocus();

  bool get _actionsEnabled =>
      !widget.controller.bulk.isBulkSelecting &&
      !widget.controller.bulk.isBulkMutating;

  void _copy() => unawaited(
    copyHistoryClip(
      context,
      controller: widget.controller,
      clipId: widget.clip.id,
    ),
  );

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (widget.onListKey?.call(event) == KeyEventResult.handled) {
      return KeyEventResult.handled;
    }
    if (event is! KeyDownEvent ||
        !_actionsEnabled ||
        (event.logicalKey != LogicalKeyboardKey.enter &&
            event.logicalKey != LogicalKeyboardKey.numpadEnter)) {
      return KeyEventResult.ignored;
    }
    _copy();
    return KeyEventResult.handled;
  }

  /// A mouse double-click copies; on macOS Control-click opens the menu.
  void _handlePressed() {
    final down = _pressDown;
    final previous = _lastClick;
    _pressDown = null;
    _lastClick = null;
    if (down != null &&
        down.kind == PointerDeviceKind.mouse &&
        _actionsEnabled) {
      final keys = HardwareKeyboard.instance;
      if (Theme.of(context).platform == TargetPlatform.macOS &&
          keys.isControlPressed) {
        unawaited(_showMenu(context, position: down.position));
        return;
      }
      if (!keys.isShiftPressed &&
          !keys.isControlPressed &&
          !keys.isMetaPressed) {
        if (previous != null &&
            down.timeStamp - previous.timeStamp <= kDoubleTapTimeout &&
            (down.position - previous.position).distance <= kDoubleTapSlop) {
          _copy();
          return;
        }
        _lastClick = down;
      }
    }
    widget.onPressed();
  }

  Future<void> _showMenu(BuildContext anchor, {Offset? position}) async {
    setState(() => _menuOpen = true);
    try {
      await showDropdown<void>(
        context: anchor,
        position: position,
        alignment: position == null
            ? AlignmentDirectional.topEnd
            : AlignmentDirectional.topStart,
        anchorAlignment: position == null
            ? AlignmentDirectional.bottomEnd
            : null,
        builder: (popupContext) => AppTheme.popupSurface(
          popupContext,
          child: DropdownMenu(
            children: historyClipMenuItems(
              context,
              controller: widget.controller,
              clip: widget.clip,
              includeCopy: position != null,
            ),
          ),
        ),
      ).future;
    } finally {
      if (mounted) setState(() => _menuOpen = false);
    }
  }

  Widget _copyButton({required bool touch}) => AppTooltip(
    tooltip: (context) =>
        TooltipContainer(child: Text(context.l10n.commonCopy)),
    child: Semantics(
      label: context.l10n.commonCopy,
      button: true,
      child: Button.secondary(
        key: ValueKey<String>('history-row-copy-${widget.clip.id}'),
        style: touch
            ? AppTheme.historyDragHandleStyle(dragging: false, touch: true)
            : const ButtonStyle.secondaryIcon(density: ButtonDensity.iconDense),
        onPressed: _actionsEnabled ? _copy : null,
        child: const AppIconFrame(child: Icon(LucideIcons.copy)),
      ),
    ),
  );

  Widget _moreButton() => AppTooltip(
    tooltip: (context) =>
        TooltipContainer(child: Text(context.l10n.historyMoreActions)),
    child: Semantics(
      label: context.l10n.historyMoreActions,
      button: true,
      child: Builder(
        builder: (anchor) => Button.secondary(
          key: ValueKey<String>('history-row-more-${widget.clip.id}'),
          style: const ButtonStyle.secondaryIcon(
            density: ButtonDensity.iconDense,
          ),
          onPressed: _actionsEnabled
              ? () => unawaited(_showMenu(anchor))
              : null,
          child: const AppIconFrame(child: Icon(LucideIcons.ellipsis)),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final controller = widget.controller;
    final dragging = controller.pinnedOrder.draggedPinnedId == clip.id;
    final touch = Theme.of(context).platform == TargetPlatform.android;
    final showActions =
        !controller.bulk.isBulkSelecting && (_hovered || _focused || _menuOpen);
    final showTouchCopy = touch && !controller.bulk.isBulkSelecting;
    final showHandle =
        !controller.bulk.isBulkSelecting &&
        clip.pinned &&
        controller.window.hasUnfilteredQuery;
    final card = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: FocusableActionDetector(
        focusNode: _focus,
        includeFocusSemantics: false,
        onFocusChange: (value) => setState(() => _focused = value),
        child: DecoratedBox(
          decoration: dragging
              ? AppTheme.historyPinnedDragDecoration(context)
              : const BoxDecoration(),
          child: Stack(
            children: [
              Semantics(
                selected: widget.selected,
                button: true,
                child: Button(
                  key: ValueKey<String>('history-clip-${clip.id}'),
                  focusNode: _buttonFocus,
                  onTapDown: (_) => _pressDown = _pointerDown,
                  onTapCancel: () => _pressDown = null,
                  onPressed: controller.bulk.isBulkMutating
                      ? null
                      : _handlePressed,
                  onLongPressStart: controller.bulk.isBulkMutating
                      ? null
                      : (details) => widget.onDragSelection(
                          details.globalPosition,
                          Scrollable.of(context),
                        ),
                  alignment: Alignment.centerLeft,
                  style: AppTheme.historyClipButtonStyle(
                    selected: widget.selected,
                  ),
                  child: Row(
                    children: [
                      if (controller.bulk.isBulkSelecting) ...[
                        IgnorePointer(
                          child: ExcludeSemantics(
                            child: Checkbox(
                              state: widget.selected
                                  ? CheckboxState.checked
                                  : CheckboxState.unchecked,
                              enabled: !controller.bulk.isBulkMutating,
                              onChanged: (_) {},
                            ),
                          ),
                        ),
                        const Gap(AppSpacing.sm),
                      ],
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: showTouchCopy
                                ? AppControlSize.touch +
                                      AppSpacing.sm +
                                      (showHandle
                                          ? AppControlSize.touch + AppSpacing.xs
                                          : AppSpacing.zero)
                                : AppSpacing.zero,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExcludeFocus(
                                excluding: controller.bulk.isBulkSelecting,
                                child: ExcludeSemantics(
                                  excluding: controller.bulk.isBulkSelecting,
                                  child: IgnorePointer(
                                    ignoring: controller.bulk.isBulkSelecting,
                                    child: _ClipContent(
                                      clip: clip,
                                      controller: controller,
                                    ),
                                  ),
                                ),
                              ),
                              const Gap(AppSpacing.xxs),
                              _ClipMeta(
                                clip: clip,
                                controller: controller,
                                showKindLabel: widget.showKindLabel,
                                similar: widget.similar,
                                timeVisible: !showActions,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showActions || dragging || showTouchCopy)
                Positioned(
                  top: AppSpacing.zero,
                  bottom: AppSpacing.zero,
                  right: AppSpacing.sm,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: AppSpacing.xs,
                      children: [
                        if (showActions || showTouchCopy)
                          _copyButton(touch: touch),
                        if (showActions) ...[
                          AppTooltip(
                            tooltip: (context) => TooltipContainer(
                              child: Text(
                                clip.pinned
                                    ? context.l10n.historyUnpinClip
                                    : context.l10n.historyPinClip,
                              ),
                            ),
                            child: Semantics(
                              label: clip.pinned
                                  ? context.l10n.historyUnpinClip
                                  : context.l10n.historyPinClip,
                              toggled: clip.pinned,
                              button: true,
                              child: Button.secondary(
                                key: ValueKey<String>(
                                  'history-row-pin-${clip.id}',
                                ),
                                style: const ButtonStyle.secondaryIcon(
                                  density: ButtonDensity.iconDense,
                                ),
                                onPressed:
                                    controller.mutations.isPinPending(clip.id)
                                    ? null
                                    : () =>
                                          controller.mutations.togglePin(clip),
                                child: AppIconFrame(
                                  child: Icon(
                                    clip.pinned
                                        ? LucideIcons.pinOff
                                        : LucideIcons.pin,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (showActions) _moreButton(),
                        if (showHandle)
                          AppTooltip(
                            key: ValueKey<String>(
                              'history-reorder-action-${clip.id}',
                            ),
                            tooltip: (context) => TooltipContainer(
                              child: Text(
                                context.l10n.historyReorderPinnedClip,
                              ),
                            ),
                            child: CallbackShortcuts(
                              bindings: {
                                const SingleActivator(
                                  LogicalKeyboardKey.arrowUp,
                                  alt: true,
                                ): () => unawaited(
                                  controller.pinnedOrder.shiftPinned(
                                    clip.id,
                                    up: true,
                                  ),
                                ),
                                const SingleActivator(
                                  LogicalKeyboardKey.arrowDown,
                                  alt: true,
                                ): () => unawaited(
                                  controller.pinnedOrder.shiftPinned(
                                    clip.id,
                                    up: false,
                                  ),
                                ),
                              },
                              child: Semantics(
                                label: context.l10n.historyReorderPinnedClip,
                                hint: context.l10n.historyReorderPinnedHint,
                                onIncrease:
                                    controller.pinnedOrder.canReorderPinned
                                    ? () => unawaited(
                                        controller.pinnedOrder.shiftPinned(
                                          clip.id,
                                          up: false,
                                        ),
                                      )
                                    : null,
                                onDecrease:
                                    controller.pinnedOrder.canReorderPinned
                                    ? () => unawaited(
                                        controller.pinnedOrder.shiftPinned(
                                          clip.id,
                                          up: true,
                                        ),
                                      )
                                    : null,
                                // Pan uses twice the touch slop of an axis drag.
                                // Match the list's threshold so its vertical scroll
                                // recognizer cannot steal a touch on this handle.
                                child: MediaQuery(
                                  data: MediaQuery.of(context).copyWith(
                                    gestureSettings: DeviceGestureSettings(
                                      touchSlop:
                                          (MediaQuery.gestureSettingsOf(
                                                context,
                                              ).touchSlop ??
                                              kTouchSlop) /
                                          2,
                                    ),
                                  ),
                                  child: Listener(
                                    onPointerCancel: (_) => controller
                                        .pinnedOrder
                                        .cancelPinnedDrag(),
                                    child: SortableDragHandle(
                                      enabled: controller
                                          .pinnedOrder
                                          .canReorderPinned,
                                      child: Button.secondary(
                                        key: ValueKey<String>(
                                          'history-row-reorder-${clip.id}',
                                        ),
                                        style: AppTheme.historyDragHandleStyle(
                                          dragging: dragging,
                                          touch: touch,
                                        ),
                                        onPressed:
                                            controller
                                                .pinnedOrder
                                                .canReorderPinned
                                            ? () {}
                                            : null,
                                        child: const AppIconFrame(
                                          child: Icon(LucideIcons.gripVertical),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final menu = !touch && _actionsEnabled;
    // The context menu popup inherits the theme around it; the row keeps the
    // app theme.
    final rowTheme = Theme.of(context);
    return Theme(
      data: AppTheme.popupTheme(context),
      child: ContextMenu(
        enabled: menu,
        items: menu
            ? historyClipMenuItems(
                context,
                controller: controller,
                clip: clip,
                includeCopy: true,
              )
            : const [],
        child: Theme(
          data: rowTheme,
          child: Listener(
            onPointerDown: (event) => _pointerDown = event,
            child: card,
          ),
        ),
      ),
    );
  }
}

class _ClipContent extends StatefulWidget {
  const _ClipContent({
    required this.clip,
    required this.controller,
    this.revealed = false,
  });

  final HistoryClip clip;
  final HistoryController controller;
  final bool revealed;

  @override
  State<_ClipContent> createState() => _ClipContentState();
}

class _ClipContentState extends State<_ClipContent> {
  final _highlightMemo = HistoryCodeHighlightMemo();
  String? _highlightClipId;

  HistoryClip get clip => widget.clip;
  HistoryController get controller => widget.controller;
  bool get revealed => widget.revealed;

  @override
  void dispose() {
    _highlightMemo.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (clip.id != _highlightClipId) {
      _highlightMemo.clear();
      _highlightClipId = clip.id;
    }
    if (clip.masked && !revealed) {
      _highlightMemo.clear();
      return FutureBuilder<HistoryClip>(
        future: controller.media.spoilerContent(clip.id),
        builder: (context, snapshot) => Align(
          alignment: Alignment.centerLeft,
          child: SecretSpoiler(
            key: ValueKey('history-spoiler-${clip.id}'),
            clipId: clip.id,
            controller: controller.spoilers,
            unlock: () => controller.secrets.unlock([clip]),
            child: snapshot.hasError
                ? StateView.error(title: context.l10n.historyClipUnavailable)
                : _ClipContent(
                    clip: snapshot.data ?? clip,
                    controller: controller,
                    revealed: true,
                  ),
          ),
        ),
      );
    }
    final kind = clip.contentKind;
    if (kind != HistoryClipKind.code && kind != HistoryClipKind.json) {
      _highlightMemo.clear();
    }
    if (kind == HistoryClipKind.file) {
      return FileClipSummary(
        clip: clip,
        pathKey: ValueKey('history-file-path-${clip.id}'),
      );
    }
    if (kind == HistoryClipKind.color && clip.colorRgba != null) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HistoryColorSwatch(rgba: clip.colorRgba!),
          const Gap(AppSpacing.md),
          Expanded(
            child: Text(
              clip.preview,
              style: Theme.of(context).typography.mono,
              maxLines: HistoryClipPresentation.previewMaxLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      );
    }
    if (kind == HistoryClipKind.code || kind == HistoryClipKind.json) {
      final highlighted = _highlightMemo.highlight(
        clip.preview,
        Theme.of(context),
        json: kind == HistoryClipKind.json,
      );
      return Text.rich(
        highlighted.span,
        maxLines: HistoryClipPresentation.previewMaxLines,
        overflow: TextOverflow.ellipsis,
      );
    }
    if (kind != HistoryClipKind.image) {
      return Text(
        clip.preview.isEmpty ? clip.contentKind.label : clip.preview,
        style: kind == HistoryClipKind.path
            ? Theme.of(context).typography.mono
            : null,
        maxLines: HistoryClipPresentation.previewMaxLines,
        overflow: TextOverflow.ellipsis,
      );
    }
    final textStyle = DefaultTextStyle.of(context).style;
    final linePainter = TextPainter(
      text: TextSpan(text: 'Ag', style: textStyle),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final maxHeight = linePainter.height * 8;
    linePainter.dispose();
    return LayoutBuilder(
      builder: (context, constraints) {
        final pixelRatio = MediaQuery.devicePixelRatioOf(context);
        // Limit both dimensions in physical pixels before decoding the preview.
        final bounds = HistoryImagePreviewBounds(
          width: (constraints.maxWidth * pixelRatio).ceil().clamp(1, 2048),
          height: (maxHeight * pixelRatio).ceil().clamp(1, 2048),
        );
        return FutureBuilder<HistoryImagePreview?>(
          future: controller.media.requestImagePreview(clip.id, bounds: bounds),
          builder: (context, snapshot) {
            final preview = snapshot.data;
            if (preview == null) {
              final placeholder = const AppIconFrame(
                child: Icon(LucideIcons.image),
              );
              return revealed ? placeholder : Center(child: placeholder);
            }
            if (preview.width <= 0 || preview.height <= 0) {
              final placeholder = const AppIconFrame(
                child: Icon(LucideIcons.imageOff),
              );
              return revealed ? placeholder : Center(child: placeholder);
            }
            final scale = math.min(
              1.0,
              math.min(
                constraints.maxWidth / preview.width,
                maxHeight / preview.height,
              ),
            );
            final image = SizedBox(
              width: preview.width * scale,
              height: preview.height * scale,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: Image.memory(
                  preview.bytes,
                  key: ValueKey<String>('history-card-image-${clip.id}'),
                  fit: BoxFit.contain,
                  alignment: Alignment.centerLeft,
                  cacheWidth: math.min(
                    preview.width,
                    (preview.width * scale * pixelRatio).ceil().clamp(1, 2048),
                  ),
                  cacheHeight: math.min(
                    preview.height,
                    (preview.height * scale * pixelRatio).ceil().clamp(1, 2048),
                  ),
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: AppIconFrame(child: Icon(LucideIcons.imageOff)),
                  ),
                ),
              ),
            );
            return revealed
                ? image
                : Align(alignment: Alignment.centerLeft, child: image);
          },
        );
      },
    );
  }
}

class _ClipMeta extends StatelessWidget {
  const _ClipMeta({
    required this.clip,
    required this.controller,
    required this.showKindLabel,
    required this.similar,
    required this.timeVisible,
  });

  final HistoryClip clip;
  final HistoryController controller;
  final bool showKindLabel;
  final bool similar;

  /// False while the row actions cover the end of the line.
  final bool timeVisible;

  /// The space between two items of the line.
  static const _gap = WidgetSpan(child: SizedBox(width: AppSpacing.md));

  @override
  Widget build(BuildContext context) {
    final style = AppTheme.historyMetadataTextStyle(context);
    final strutStyle = AppTheme.historyMetadataStrutStyle(context);
    Widget icon(IconData data) => AppIconFrame(
      size: AppIconSize.xs,
      child: Icon(data, size: AppIconSize.xs, color: style.color),
    );
    final kindIcon = icon(HistoryClipPresentation.icon(clip.contentKind));
    final annotations = clip.annotations;
    final tags = [
      ...controller.tags.names(clip.tagIds),
      for (final name in controller.tags.names(annotations.ruleTagIds))
        context.l10n.historyRuleTag(name),
    ];
    final provenance = HistoryClipPresentation.provenance(
      context.l10n,
      annotations.provenance,
    );
    final expiresAt = annotations.keep ? null : annotations.expiresAt;
    final formats = clip.masked
        ? null
        : HistoryClipPresentation.formats(context.l10n, clip.formats);
    final cutLines = HistoryClipPresentation.cutLineCount(clip);
    // A clip captured here does not repeat this device's name.
    final origin = controller.window.facets.namesOtherDevice(clip.origin)
        ? clip.origin
        : null;
    // The items yield to the time, which always shows in full.
    return Row(
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: showKindLabel
                      ? kindIcon
                      : Semantics(
                          label: context.l10n.historyClipKindSemantics(
                            clip.contentKind.label,
                          ),
                          child: kindIcon,
                        ),
                ),
                if (showKindLabel) TextSpan(text: ' ${clip.contentKind.label}'),
                if (similar) ...[
                  _gap,
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: AppTooltip(
                      tooltip: (context) => TooltipContainer(
                        child: Text(context.l10n.historySearchSimilarHint),
                      ),
                      child: Semantics(
                        key: const ValueKey<String>('history-similar-badge'),
                        label: context.l10n.historySearchSimilarHint,
                        child: ExcludeSemantics(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: AppSpacing.xxs,
                            children: [
                              icon(LucideIcons.sparkles),
                              Text(
                                context.l10n.historySearchSimilarBadge,
                                style: style,
                                strutStyle: strutStyle,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                if (formats != null) ...[_gap, TextSpan(text: formats)],
                if (expiresAt != null) ...[
                  _gap,
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: HistoryExpiryText(
                      expiresAt: expiresAt,
                      style: style.copyWith(
                        color: Theme.of(context).colorScheme.destructive,
                      ),
                      strutStyle: strutStyle,
                    ),
                  ),
                ],
                if (clip.sourceApp != null) ...[
                  _gap,
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: SourceAppLabel(
                      name: clip.sourceApp!,
                      icon: controller.media.requestSourceIcon(
                        clip.sourceAppIconId,
                      ),
                      iconSize: AppIconSize.xs,
                      style: style,
                      strutStyle: strutStyle,
                    ),
                  ),
                ],
                if (provenance != null) ...[
                  if (clip.sourceApp == null) _gap,
                  TextSpan(
                    text: clip.sourceApp == null
                        ? provenance
                        : ' ($provenance)',
                  ),
                ],
                if (origin != null) ...[
                  _gap,
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: DeviceLabel(
                      name: origin,
                      deviceClass: clip.originDeviceClass,
                      iconSize: AppIconSize.xs,
                      style: style,
                      strutStyle: strutStyle,
                    ),
                  ),
                ],
                if (tags.isNotEmpty) ...[
                  _gap,
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Semantics(
                      label: context.l10n.historyTags,
                      child: icon(LucideIcons.tag),
                    ),
                  ),
                  TextSpan(text: ' ${context.l10n.joinList(tags)}'),
                ],
                if (cutLines != null) ...[
                  // Last, so it yields first; the preview is already read
                  // in full.
                  _gap,
                  TextSpan(
                    text: context.l10n.historyClipLineCount(cutLines),
                    semanticsLabel: '',
                  ),
                ],
              ],
            ),
            key: ValueKey<String>('history-clip-meta-${clip.id}'),
            style: style,
            strutStyle: strutStyle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const Gap(AppSpacing.md),
        Visibility.maintain(
          visible: timeVisible,
          child: Text(
            HistoryClipPresentation.capturedAt(
              context,
              clip.createdAt,
              dated: historyRowHasDayBand(clip, controller.window.query.sort),
            ),
            key: ValueKey<String>('history-clip-time-${clip.id}'),
            style: style,
            strutStyle: strutStyle,
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ],
    );
  }
}
