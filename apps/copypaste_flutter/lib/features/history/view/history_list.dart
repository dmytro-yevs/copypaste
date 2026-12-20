import 'dart:async';
import 'dart:math' as math;

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_overlays.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/controller/history_errors.dart';
import 'package:copypaste_flutter/features/history/controller/history_window_controller.dart';
import 'package:copypaste_flutter/features/history/controller/history_window_index.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/presentation/history_search_match.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/shared/state_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../platform/desktop/desktop_shortcuts.dart';
import 'history_clip_card.dart';
import 'history_clip_menu.dart';
import 'history_delete_dialog.dart';
import 'history_sections.dart';
import 'history_toolbar.dart';
import 'history_window_scroll.dart';

/// The History toolbar above the windowed clip list and its group headers.
class HistoryList extends StatefulWidget {
  const HistoryList({
    super.key,
    required this.controller,
    required this.scrollController,
    required this.searchController,
    this.findRequests,
    this.onOpenTransforms,
    this.quickPasteShortcut,
    required this.showKindLabel,
    required this.onSelected,
    required this.onDragSelection,
  });

  final HistoryController controller;
  final ScrollController scrollController;
  final TextEditingController searchController;
  final ValueNotifier<bool>? findRequests;
  final VoidCallback? onOpenTransforms;
  final ValueListenable<String?>? quickPasteShortcut;
  final bool showKindLabel;
  final ValueChanged<HistoryClip> onSelected;
  final void Function(String, Offset, ScrollableState) onDragSelection;

  @override
  State<HistoryList> createState() => HistoryListState();
}

class HistoryListState extends State<HistoryList> {
  final Map<String, SortableData<String>> _sortableData = {};
  final Map<String, GlobalKey> _clipKeys = {};
  final _viewportKey = GlobalKey();
  List<String> orderedIds = const [];
  double _bottomClearance = 0;

  RenderBox? get _viewport {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    return viewport is RenderBox && viewport.hasSize && viewport.attached
        ? viewport
        : null;
  }

  /// Whether the list keeps its last layout in a destination retained off
  /// screen, where it has no finite global position.
  bool get offScreen => _viewport?.localToGlobal(Offset.zero).isFinite == false;

  double? get visibleExtent {
    final viewport = _viewport;
    if (viewport == null) return null;
    final extent = viewport.size.height - _bottomClearance;
    return extent <= AppSpacing.xs ? null : extent;
  }

  /// A row's vertical span in viewport coordinates from its latest layout,
  /// which stays measurable while the list is off screen.
  (double, double)? rowSpan(String id) {
    final viewport = _viewport;
    final box = _clipKeys[id]?.currentContext?.findRenderObject();
    if (viewport == null ||
        box is! RenderBox ||
        !box.attached ||
        !box.hasSize) {
      return null;
    }
    final top = MatrixUtils.transformPoint(
      box.getTransformTo(viewport),
      Offset.zero,
    ).dy;
    return top.isFinite ? (top, top + box.size.height) : null;
  }

  Rect? get viewportBounds {
    final viewport = _viewport;
    if (viewport == null) return null;
    final rect = viewport.localToGlobal(Offset.zero) & viewport.size;
    final visible = Rect.fromLTRB(
      rect.left,
      rect.top,
      rect.right,
      math.max(rect.top, rect.bottom - _bottomClearance),
    );
    return visible.height <= AppSpacing.xs ? null : visible;
  }

  String? clipAt(Offset position) {
    final rect = viewportBounds;
    if (rect == null) return null;
    final point = Offset(
      rect.center.dx,
      position.dy.clamp(
        rect.top + AppSpacing.xxs,
        rect.bottom - AppSpacing.xxs,
      ),
    );
    for (final entry in _clipKeys.entries) {
      final box = entry.value.currentContext?.findRenderObject();
      if (box is RenderBox &&
          box.attached &&
          box.hasSize &&
          (box.localToGlobal(Offset.zero) & box.size).contains(point)) {
        return entry.key;
      }
    }
    return null;
  }

  /// Clips whose rows the list has built and still holds.
  Iterable<String> get clipRowIds => _clipKeys.keys;

  HistoryController get controller => widget.controller;
  ScrollController get scrollController => widget.scrollController;
  TextEditingController get searchController => widget.searchController;
  bool get showKindLabel => widget.showKindLabel;
  ValueChanged<HistoryClip> get onSelected => widget.onSelected;

  late final _focus = FocusNode(
    debugLabel: 'History list',
    skipTraversal: true,
    onKeyEvent: _handleKey,
  );

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool get _editingText =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<EditableText>() !=
      null;

  /// Whether a toolbar control, rather than the list, holds the focus.
  bool get _toolbarFocused =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<HistoryToolbar>() !=
      null;

  /// Plain keys only: with a modifier the arrows belong to other controls,
  /// such as reordering a pinned clip.
  static const _previousClip = SingleActivator(LogicalKeyboardKey.arrowUp);
  static const _nextClip = SingleActivator(LogicalKeyboardKey.arrowDown);
  static const _previousPage = SingleActivator(LogicalKeyboardKey.pageUp);
  static const _nextPage = SingleActivator(LogicalKeyboardKey.pageDown);
  static const _firstClip = SingleActivator(LogicalKeyboardKey.home);
  static const _lastClip = SingleActivator(LogicalKeyboardKey.end);
  static const _deleteKey = SingleActivator(
    LogicalKeyboardKey.delete,
    includeRepeats: false,
  );

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (controller.bulk.isBulkSelecting) return KeyEventResult.ignored;
    final keyboard = HardwareKeyboard.instance;
    if (_editingText) {
      // Down leaves the search for its results, as in Quick Paste.
      return _toolbarFocused && _nextClip.accepts(event, keyboard) && _enter()
          ? KeyEventResult.handled
          : KeyEventResult.ignored;
    }
    if (controller.window.state == HistoryLoadState.ready &&
        orderedIds.isNotEmpty) {
      if (_firstClip.accepts(event, keyboard)) {
        _selectClip(orderedIds.first);
        return KeyEventResult.handled;
      }
      if (_lastClip.accepts(event, keyboard)) {
        _selectClip(orderedIds.last);
        return KeyEventResult.handled;
      }
      final step = switch (event) {
        _ when _previousClip.accepts(event, keyboard) => -1,
        _ when _nextClip.accepts(event, keyboard) => 1,
        _ when _previousPage.accepts(event, keyboard) => -_pageRows,
        _ when _nextPage.accepts(event, keyboard) => _pageRows,
        _ => 0,
      };
      if (step != 0) {
        _moveSelection(step);
        return KeyEventResult.handled;
      }
    }
    final id = controller.selection.selectedId;
    if (id == null) return KeyEventResult.ignored;
    if (desktopShortcut(LogicalKeyboardKey.keyC).accepts(event, keyboard)) {
      unawaited(copyHistoryClip(context, controller: controller, clipId: id));
      return KeyEventResult.handled;
    }
    if (_deleteKey.accepts(event, keyboard) ||
        historyDeleteShortcut.accepts(event, keyboard)) {
      unawaited(_deleteSelected(id));
      return KeyEventResult.handled;
    }
    final clip =
        controller.selection.selectedClip ?? controller.window.clipById(id);
    if (clip == null) return KeyEventResult.ignored;
    for (final action in historyClipActions(controller, clip)) {
      if (!(historyClipActionShortcut(action)?.accepts(event, keyboard) ??
          false)) {
        continue;
      }
      unawaited(
        runHistoryClipAction(
          context,
          controller: controller,
          clip: clip,
          action: action,
        ),
      );
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Selects the neighbouring clip and brings its row into view.
  void _moveSelection(int offset) {
    final id = controller.selection.selectAdjacent(
      offset,
      orderedIds: orderedIds,
      fallbackId: _firstVisibleClip,
    );
    if (id != null) unawaited(_reveal(id).then((_) => _focusRow(id)));
  }

  void _selectClip(String id) {
    if (controller.selection.selectedId != id) {
      unawaited(controller.selection.select(id));
    }
    unawaited(_reveal(id).then((_) => _focusRow(id)));
  }

  /// Gives the keyboard to the row of the selected clip, so the focus ring
  /// and the selection are always on the same row.
  void _focusRow(String id) {
    if (!mounted || controller.selection.selectedId != id) return;
    final card = _cardOf(id);
    if (card != null) {
      card.focusRow();
      return;
    }
    // The row is built in the next frame when the scroll just reached it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && controller.selection.selectedId == id) {
        _cardOf(id)?.focusRow();
      }
    });
  }

  /// The card in the list row of [id]. Found below the row's own key: the
  /// card itself cannot carry a global key, as a dragged pinned clip copies
  /// its subtree.
  HistoryClipCardState? _cardOf(String id) {
    HistoryClipCardState? found;
    void visit(Element element) {
      if (found != null) return;
      if (element is StatefulElement && element.state is HistoryClipCardState) {
        found = element.state as HistoryClipCardState;
        return;
      }
      element.visitChildren(visit);
    }

    _clipKeys[id]?.currentContext?.visitChildElements(visit);
    return found;
  }

  /// Moves the keyboard from the search field to the first result.
  bool _enter() {
    if (controller.window.state != HistoryLoadState.ready ||
        orderedIds.isEmpty) {
      return false;
    }
    _focus.requestFocus();
    _selectClip(orderedIds.first);
    return true;
  }

  /// Rows a page key moves: those wholly on screen, less one kept in view.
  int get _pageRows {
    final extent = visibleExtent;
    if (extent == null) return 1;
    var rows = 0;
    for (final id in clipRowIds) {
      final span = rowSpan(id);
      if (span != null && span.$1 >= 0 && span.$2 <= extent) rows++;
    }
    return math.max(1, rows - 1);
  }

  /// Deletes the selected clip, then selects the row that took its place so
  /// the next press deletes on down the list.
  Future<void> _deleteSelected(String id) async {
    if (controller.mutations.isDeletePending(id)) return;
    final index = orderedIds.indexOf(id);
    final neighbours = [
      if (index >= 0 && index + 1 < orderedIds.length) orderedIds[index + 1],
      if (index > 0) orderedIds[index - 1],
    ];
    await showHistoryDeleteDialog(context, controller: controller, clipId: id);
    if (!mounted || controller.window.clipById(id) != null) return;
    for (final next in neighbours) {
      if (controller.window.clipById(next) == null) continue;
      _focus.requestFocus();
      _selectClip(next);
      return;
    }
  }

  /// The first clip whose row is on screen.
  String? get _firstVisibleClip {
    final extent = visibleExtent;
    if (extent == null) return null;
    for (final id in orderedIds) {
      final span = rowSpan(id);
      if (span != null && span.$2 > 0 && span.$1 < extent) return id;
    }
    return null;
  }

  /// Scrolls the least that shows the whole row of [id], paging towards a
  /// row the list has not built yet.
  Future<void> _reveal(String id) async {
    if (controller.window.clipById(id) == null) {
      await controller.window.materializeId(id);
    }
    await WidgetsBinding.instance.endOfFrame;
    while (mounted &&
        controller.selection.selectedId == id &&
        scrollController.hasClients) {
      final extent = visibleExtent;
      if (extent == null) return;
      final position = scrollController.position;
      final span = rowSpan(id);
      final double delta;
      if (span != null) {
        // The inset keeps the card's ring inside the viewport.
        final top = span.$1 - AppTheme.focusRingInset;
        delta = top < 0 || span.$2 - top > extent
            ? top
            : math.max(0.0, span.$2 - extent);
      } else {
        final target = orderedIds.indexOf(id);
        final built = orderedIds.indexWhere((row) => rowSpan(row) != null);
        if (target < 0 || built < 0) return;
        delta = position.viewportDimension * (target < built ? -1 : 1);
      }
      final offset = (position.pixels + delta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (offset == position.pixels) return;
      scrollController.jumpTo(offset);
      if (span != null) return;
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  /// The text searched for, or null without a search.
  String? get _searchedText {
    final query = controller.window.query;
    return query.hasSearch ? query.search : null;
  }

  /// Whether every clip found is a similar result and no more can load, so
  /// the search is known to have no exact match.
  bool get _hasNoExactMatch {
    final search = _searchedText;
    if (search == null || controller.window.canLoadMore) return false;
    final items = controller.window.items;
    return items.isNotEmpty &&
        items.every((clip) => historyClipIsSimilarMatch(clip, search));
  }

  void _clearSearch() {
    searchController.clear();
    final window = controller.window;
    unawaited(window.updateQuery(window.query.copyWith(search: '')));
    controller.searchSuggestions.update('', window.query, window.facets);
  }

  void _resetFilters() {
    searchController.clear();
    unawaited(controller.window.resetFilters());
  }

  /// The longest search text the empty state quotes in full.
  static const _quotedSearchLength = 40;

  /// Says why nothing is listed, with the action that widens the result.
  Widget _emptyState(BuildContext context) {
    final window = controller.window;
    final search = window.query.search.trim().characters;
    if (search.isNotEmpty) {
      return StateView.empty(
        title: context.l10n.historySearchNoMatchesTitle(
          search.length > _quotedSearchLength
              ? '${search.take(_quotedSearchLength)}…'
              : search.string,
        ),
        actionLabel: context.l10n.historyClearSearch,
        onAction: _clearSearch,
      );
    }
    if (!window.hasUnfilteredQuery) {
      return StateView.empty(
        title: context.l10n.historyFiltersNoMatchesTitle,
        actionLabel: context.l10n.historyResetFilters,
        onAction: _resetFilters,
      );
    }
    final shortcut = widget.quickPasteShortcut;
    if (shortcut == null) return _startState(context, null);
    return ValueListenableBuilder<String?>(
      valueListenable: shortcut,
      builder: (context, shortcut, _) => _startState(context, shortcut),
    );
  }

  /// An empty History says how to fill it: the Quick Paste key on
  /// desktops, sharing on Android.
  Widget _startState(BuildContext context, String? shortcut) {
    final l10n = context.l10n;
    return StateView.empty(
      key: const ValueKey<String>('history-empty'),
      title: l10n.historyEmptyTitle,
      message: Theme.of(context).platform == TargetPlatform.android
          ? l10n.historyEmptyAndroid
          : shortcut == null
          ? l10n.historyEmptyMessage
          : l10n.historyEmptyQuickPaste(shortcut),
    );
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _focus, child: _content(context));

  Widget _toolbar() => HistoryToolbar(
    controller: controller,
    searchController: searchController,
    findRequests: widget.findRequests,
    onSearchSubmitted: _enter,
    onOpenTransforms: widget.onOpenTransforms,
  );

  Widget _content(BuildContext context) {
    if (controller.window.state == HistoryLoadState.error) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _toolbar(),
          const Gap(AppSpacing.md),
          Expanded(
            child: StateView.error(
              title: context.l10n.historyUnavailableTitle,
              message: controller.errors.message,
              onRetry: () => unawaited(controller.window.retryHistory()),
            ),
          ),
        ],
      );
    }
    if (controller.window.state == HistoryLoadState.empty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _toolbar(),
          if (controller.window.skippedUndecryptable > 0) ...[
            const Gap(AppSpacing.md),
            _SkippedRowsWarning(count: controller.window.skippedUndecryptable),
          ],
          Expanded(child: _emptyState(context)),
        ],
      );
    }
    if (controller.window.state == HistoryLoadState.loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _toolbar(),
          const Expanded(child: StateView.loading()),
        ],
      );
    }
    final now = DateTime.now();
    final pages = controller.window.windowPages;
    final similarTo = _searchedText;
    String? previousSectionKey;
    final pageRows = <List<HistoryListRow>?>[];
    for (final page in pages) {
      final items = page.items;
      pageRows.add(
        items == null
            ? null
            : historyListRows(
                items,
                sort: controller.window.query.sort,
                now: now,
                isSectionCollapsed: controller.window.isSectionCollapsed,
                initialSectionKey: previousSectionKey,
                similarTo: similarTo,
              ),
      );
      previousSectionKey = _pageFinalSectionKey(page, now);
    }
    orderedIds = controller.window.visibleVisitedIds;
    final showLoadMore = controller.window.canLoadMore;
    final retainedIds = controller.window.items.map((item) => item.id).toSet();
    _sortableData.removeWhere((id, _) => !retainedIds.contains(id));
    _clipKeys.removeWhere((id, _) => !retainedIds.contains(id));
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    _bottomClearance = bottomPadding;
    final hasError =
        controller.errors.message == HistoryErrors.watchUnavailable;
    final hasLoadMore = controller.window.isLoadingMore || showLoadMore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _toolbar(),
        if (controller.window.skippedUndecryptable > 0) ...[
          const Gap(AppSpacing.md),
          _SkippedRowsWarning(count: controller.window.skippedUndecryptable),
        ],
        if (_hasNoExactMatch) ...[
          const Gap(AppSpacing.md),
          _NoExactMatchNotice(search: _searchedText!),
        ],
        // The list's own top inset completes the toolbar gap.
        const Gap(AppSpacing.md - AppTheme.focusRingInset),
        Expanded(
          // The list reaches past the column by the focus-ring inset and its
          // rows are inset by the same amount, so a focused card's ring fits
          // the viewport while cards stay aligned with the toolbar.
          child: AppOverlays.focusRingOverflow(
            axis: Axis.horizontal,
            child: SortableLayer(
              clipBehavior: Clip.hardEdge,
              dropDuration: AppMotion.resolve(context, AppMotion.standard),
              dropCurve: AppMotion.standardCurve,
              child: ScrollableSortableLayer(
                controller: scrollController,
                scrollThreshold: AppControlSize.touch,
                child: HistoryWindowScroll(
                  controller: scrollController,
                  viewportKey: _viewportKey,
                  topPadding: AppTheme.focusRingInset,
                  bottomPadding: bottomPadding,
                  pages: [
                    for (
                      var pageIndex = 0;
                      pageIndex < pages.length;
                      pageIndex++
                    )
                      HistoryWindowPageView(
                        id: pageIndex,
                        extent: pages[pageIndex].extent,
                        rows: pageRows[pageIndex]?.length ?? 0,
                        rowBuilder: pageRows[pageIndex] == null
                            ? null
                            : (context, index) =>
                                  _buildRow(pageRows[pageIndex]![index]),
                        onMeasured: (extent) => unawaited(
                          controller.window.reportPageExtent(pageIndex, extent),
                        ),
                        onPlaceholderVisible: () => unawaited(
                          controller.window.materializePage(pageIndex),
                        ),
                      ),
                  ],
                  trailing: hasLoadMore || hasError
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Center(
                            child: hasError
                                ? Alert(
                                    leading: AppTheme.attentionAlertIcon(
                                      context,
                                    ),
                                    title: Text(
                                      context.l10n.historyAttentionTitle,
                                    ),
                                    content: Text(controller.errors.message!),
                                  )
                                : controller.window.isLoadingMore
                                ? const AppIconFrame(
                                    size: AppIconSize.sm,
                                    child: CircularProgressIndicator(),
                                  )
                                : Button.ghost(
                                    onPressed: () =>
                                        unawaited(controller.window.loadMore()),
                                    child: Text(context.l10n.historyLoadMore),
                                  ),
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Key _rowKey(HistoryListRow row) => switch (row) {
    HistorySectionRow(:final section) => ValueKey<String>(
      'history-divider-${section.key}',
    ),
    HistoryClipRow(:final clip) => ValueKey<String>('history-row-${clip.id}'),
  };

  Widget _buildRow(HistoryListRow row) => switch (row) {
    HistorySectionRow(:final section) => HistorySectionHeader(
      key: _rowKey(row),
      section: section,
      count: section.count(controller.window.groupCounts),
      collapsed: controller.window.isSectionCollapsed(section.key),
      onToggle: () => controller.window.toggleSection(section.key),
    ),
    HistoryClipRow(:final clip) => _clipRow(clip),
  };

  String? _pageFinalSectionKey(HistoryWindowPage page, DateTime now) {
    if (page.ids.isEmpty) return null;
    final last = page.ids.length - 1;
    if (page.pinnedIds.contains(page.ids[last])) return 'pinned';
    if (controller.window.query.sort == HistorySort.relevance) {
      return historyRelevanceSectionKey(page.items, _searchedText);
    }
    return historyDateSectionKey(
      DateTime.fromMillisecondsSinceEpoch(page.createdAtMillis[last]),
      now,
    );
  }

  Widget _clipRow(HistoryClip clip) {
    final search = _searchedText;
    final similar = search != null && historyClipIsSimilarMatch(clip, search);
    final child = Padding(
      padding: historyRowPadding,
      child: HistoryClipCard(
        clip: clip,
        controller: controller,
        similar: similar,
        selected: controller.bulk.isBulkSelecting
            ? controller.bulk.isBulkSelected(clip.id)
            : controller.selection.selectedId == clip.id,
        showKindLabel: showKindLabel,
        onPressed: () {
          final keys = HardwareKeyboard.instance;
          final range = keys.isShiftPressed;
          // macOS reserves Control-click for the context menu.
          final additive =
              keys.isMetaPressed ||
              (keys.isControlPressed &&
                  Theme.of(context).platform != TargetPlatform.macOS);
          if (controller.bulk.isBulkSelecting || range || additive) {
            controller.bulk.selectBulkClip(
              clip.id,
              orderedIds: orderedIds,
              range: range,
              additive: additive,
            );
          } else {
            // The list takes the keyboard from a field or toolbar control,
            // so the arrows move the selection; a focused row keeps its ring.
            if (!_focus.hasFocus || _editingText || _toolbarFocused) {
              _focus.requestFocus();
            }
            onSelected(clip);
          }
        },
        onListKey: (event) => _handleKey(_focus, event),
        onDragSelection: (position, scrollable) =>
            widget.onDragSelection(clip.id, position, scrollable),
      ),
    );
    final key = ValueKey<String>('history-row-${clip.id}');
    final boundsKey = _clipKeys.putIfAbsent(clip.id, GlobalKey.new);
    Widget content = child;
    if (clip.pinned) {
      content = Sortable<String>(
        data: _sortableData.putIfAbsent(clip.id, () => SortableData(clip.id)),
        // Only the library-owned drag handle can initiate a gesture.
        enabled: false,
        canAcceptTop: (data) =>
            controller.pinnedOrder.canReorderPinned && data.data != clip.id,
        canAcceptBottom: (data) =>
            controller.pinnedOrder.canReorderPinned && data.data != clip.id,
        onAcceptTop: (data) => unawaited(
          controller.pinnedOrder.movePinned(data.data, clip.id, before: true),
        ),
        onAcceptBottom: (data) => unawaited(
          controller.pinnedOrder.movePinned(data.data, clip.id, before: false),
        ),
        onDragStart: () => controller.pinnedOrder.beginPinnedDrag(clip.id),
        onDragEnd: controller.pinnedOrder.endPinnedDrag,
        onDragCancel: controller.pinnedOrder.endPinnedDrag,
        placeholder: Padding(
          padding: historyRowPadding,
          child: DecoratedBox(
            key: const ValueKey<String>('history-pin-drop-placeholder'),
            decoration: AppTheme.historyPinnedDropDecoration(context),
            child: Center(
              child: AppIconFrame(
                size: AppIconSize.md,
                child: Icon(
                  LucideIcons.moveVertical,
                  size: AppIconSize.md,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
        ),
        child: child,
      );
    }
    // Sortable duplicates its child into drag feedback. The geometry key must
    // belong to the list row, outside that copied subtree.
    return KeyedSubtree(
      key: key,
      child: SizedBox(key: boundsKey, child: content),
    );
  }
}

class _SkippedRowsWarning extends StatelessWidget {
  const _SkippedRowsWarning({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Alert(
      leading: const AppIconFrame(child: Icon(LucideIcons.triangleAlert)),
      title: Text(context.l10n.historySkippedRowsTitle(count)),
      content: Text(context.l10n.historySkippedRowsMessage),
    );
  }
}

/// Says the search found no clip with the words typed, only similar ones.
class _NoExactMatchNotice extends StatelessWidget {
  const _NoExactMatchNotice({required this.search});

  final String search;

  @override
  Widget build(BuildContext context) {
    final trimmed = search.trim().characters;
    final quoted = trimmed.length > HistoryListState._quotedSearchLength
        ? '${trimmed.take(HistoryListState._quotedSearchLength)}…'
        : trimmed.string;
    return Semantics(
      key: const ValueKey<String>('history-no-exact-match'),
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          const AppIconFrame(
            size: AppIconSize.sm,
            child: Icon(LucideIcons.info, size: AppIconSize.sm),
          ),
          Expanded(
            child: Text(
              context.l10n.historySearchNoExactMatches(quoted),
            ).muted(),
          ),
        ],
      ),
    );
  }
}
