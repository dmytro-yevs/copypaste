import 'dart:async';
import 'dart:math' as math;

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/app/theme/app_tooltip.dart';
import 'package:copypaste_flutter/features/devices/device_label.dart';
import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/presentation/history_clip_presentation.dart';
import 'package:copypaste_flutter/features/history/presentation/source_app_label.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_filter_indicator.dart';
import '../../../platform/desktop/desktop_shortcuts.dart';
import 'history_bulk_toolbar.dart';
import 'history_clip_menu.dart';
import 'history_date_filter.dart';
import 'history_delete_dialog.dart';
import 'history_search_suggestions.dart';
import 'history_tags_filter.dart';

/// Search, filters and actions above the History list, or the bulk
/// toolbar while clips are being selected.
class HistoryToolbar extends StatefulWidget {
  const HistoryToolbar({
    super.key,
    required this.controller,
    required this.searchController,
    this.findRequests,
    this.onSearchSubmitted,
    this.onOpenTransforms,
  });

  final HistoryController controller;
  final TextEditingController searchController;
  final ValueNotifier<bool>? findRequests;

  /// Enter in the search field on a desktop: moves to the results.
  final VoidCallback? onSearchSubmitted;

  /// Shows the text transforms settings; the More menu lists it when set.
  final VoidCallback? onOpenTransforms;

  @override
  State<HistoryToolbar> createState() => _HistoryToolbarState();
}

class _HistoryToolbarState extends State<HistoryToolbar> {
  final _searchFocus = FocusNode(debugLabel: 'History search');

  @override
  void initState() {
    super.initState();
    widget.findRequests?.addListener(_find);
    if (widget.findRequests?.value ?? false) _find();
  }

  @override
  void didUpdateWidget(covariant HistoryToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.findRequests != widget.findRequests) {
      oldWidget.findRequests?.removeListener(_find);
      widget.findRequests?.addListener(_find);
      if (widget.findRequests?.value ?? false) _find();
    }
  }

  @override
  void dispose() {
    widget.findRequests?.removeListener(_find);
    _searchFocus.dispose();
    super.dispose();
  }

  void _find() {
    if (!(widget.findRequests?.value ?? false)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !(widget.findRequests?.value ?? false)) return;
      widget.controller.bulk.endBulkSelection();
      setState(() => _searchExpanded = true);
      widget.findRequests!.value = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _searchFocus.requestFocus();
        widget.searchController.selection = TextSelection(
          baseOffset: 0,
          extentOffset: widget.searchController.text.length,
        );
      });
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  double _controlExtent(BuildContext context) =>
      AppTheme.controlHeight(context, minimum: AppControlSize.large);
  static const double _minimumExpandedSearchWidth =
      AppLayoutSize.historySearchMinWidth;
  static const double _toolbarGap = AppSpacing.sm;
  static const int _filterCount = 6;

  /// The width of the search text a collapsed toolbar keeps visible.
  static const double _activeSearchChipWidth = 168;
  bool _searchExpanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.controller.bulk.isBulkSelecting) {
      return HistoryBulkToolbar(controller: widget.controller);
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasReset = widget.controller.window.hasActiveFilters;
        final newClip = _showsNewClipButton(context);
        final actionCount =
            _filterCount + 3 + (hasReset ? 1 : 0) + (newClip ? 1 : 0);
        final expandedMinimum = _expandedToolbarMinimumWidth(context);
        final compactFilters = constraints.maxWidth < expandedMinimum;
        final collapseSearch =
            constraints.maxWidth <
            _minimumExpandedSearchWidth +
                (_controlExtent(context) * actionCount) +
                (_toolbarGap * actionCount);
        // The active search shows its text and a clear button where the
        // collapsed toolbar would otherwise show only the search icon.
        final searchChip =
            collapseSearch && widget.controller.window.query.hasSearch;
        final naturalWidth =
            _controlExtent(context) * (actionCount + 1) +
            _toolbarGap * actionCount +
            (searchChip ? _activeSearchChipWidth + _toolbarGap : 0);
        final toolbarScale = math.min(
          AppTheme.historyToolbarScale(context),
          constraints.maxWidth / naturalWidth,
        );
        if (collapseSearch && (_searchExpanded || _searchFocus.hasFocus)) {
          if (toolbarScale <= 0) return const SizedBox.shrink();
          return SizedBox(
            width: constraints.maxWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: constraints.maxWidth / toolbarScale,
                child: _searchField(compact: true),
              ),
            ),
          );
        }

        final filters = _filterSelects(
          context,
          compact: compactFilters || collapseSearch,
        );
        if (collapseSearch) {
          return Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: naturalWidth * toolbarScale,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _toolbarGap,
                  children: [
                    _selectionButton(),
                    if (searchChip)
                      ..._activeSearch()
                    else
                      AppTooltip(
                        tooltip: (_) => TooltipContainer(
                          child: Text(context.l10n.historySearch),
                        ),
                        child: Semantics(
                          label: context.l10n.historySearch,
                          button: true,
                          child: Button.secondary(
                            key: const ValueKey<String>(
                              'history-search-toggle',
                            ),
                            style: AppTheme.historyToolbarIconStyle,
                            onPressed: () =>
                                setState(() => _searchExpanded = true),
                            child: const AppIconFrame(
                              size: AppIconSize.md,
                              child: Icon(
                                LucideIcons.search,
                                size: AppIconSize.md,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ...filters,
                    if (hasReset) _resetButton(),
                    _importButton(),
                    if (newClip) _newClipButton(),
                    _moreButton(),
                  ],
                ),
              ),
            ),
          );
        }

        return Row(
          spacing: _toolbarGap,
          children: [
            _selectionButton(),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: _minimumExpandedSearchWidth,
                ),
                child: _searchField(compact: false),
              ),
            ),
            ...filters,
            if (hasReset) _resetButton(),
            _importButton(),
            if (newClip) _newClipButton(),
            _moreButton(),
          ],
        );
      },
    );
  }

  /// A collapsed toolbar's active search: its text, which reopens the field,
  /// and a button that clears it.
  List<Widget> _activeSearch() {
    final search = widget.controller.window.query.search.trim();
    final label = context.l10n.historySearchActive(search);
    return [
      AppTooltip(
        tooltip: (_) => TooltipContainer(child: Text(label)),
        child: Semantics(
          label: label,
          button: true,
          excludeSemantics: true,
          child: SizedBox(
            width: _activeSearchChipWidth,
            height: _controlExtent(context),
            child: Button.secondary(
              key: const ValueKey<String>('history-search-toggle'),
              style: _labeledButtonStyle,
              onPressed: () => setState(() => _searchExpanded = true),
              child: Row(
                spacing: AppSpacing.sm,
                children: [
                  const AppIconFrame(
                    size: AppIconSize.md,
                    child: Icon(LucideIcons.search, size: AppIconSize.md),
                  ),
                  Expanded(
                    child: Text(
                      search,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      AppTooltip(
        tooltip: (_) =>
            TooltipContainer(child: Text(context.l10n.historyClearSearch)),
        child: Semantics(
          label: context.l10n.historyClearSearch,
          button: true,
          child: Button.secondary(
            key: const ValueKey<String>('history-search-clear'),
            style: AppTheme.historyToolbarIconStyle,
            onPressed: _closeCompactSearch,
            child: const AppIconFrame(
              size: AppIconSize.md,
              child: Icon(LucideIcons.x, size: AppIconSize.md),
            ),
          ),
        ),
      ),
    ];
  }

  /// The style of a toolbar button that holds text beside its icon.
  AbstractButtonStyle get _labeledButtonStyle => const ButtonStyle.secondary()
      .copyWith(decoration: AppTheme.softSelectDecoration);

  /// Android has no keyboard shortcut for a new clip, so it gets a button.
  bool _showsNewClipButton(BuildContext context) =>
      Theme.of(context).platform == TargetPlatform.android &&
      widget.controller.capabilities.edits != null;

  Widget _newClipButton() => Semantics(
    label: context.l10n.historyNewClip,
    button: true,
    child: AppTooltip(
      tooltip: (_) =>
          TooltipContainer(child: Text(context.l10n.historyNewClip)),
      child: Button.secondary(
        key: const ValueKey<String>('history-new-clip'),
        style: AppTheme.historyToolbarIconStyle,
        onPressed: () => unawaited(
          showHistoryNewClipDrawer(context, controller: widget.controller),
        ),
        child: const AppIconFrame(
          size: AppIconSize.md,
          child: Icon(LucideIcons.plus, size: AppIconSize.md),
        ),
      ),
    ),
  );

  Widget _resetButton() => AppTooltip(
    tooltip: (_) =>
        TooltipContainer(child: Text(context.l10n.historyResetFilters)),
    child: Semantics(
      label: context.l10n.historyResetFilters,
      button: true,
      child: Button.secondary(
        key: const ValueKey('history-reset-filters'),
        style: AppTheme.historyToolbarIconStyle,
        onPressed: () {
          widget.searchController.clear();
          setState(() => _searchExpanded = false);
          unawaited(widget.controller.window.resetFilters());
        },
        child: const AppIconFrame(
          size: AppIconSize.md,
          child: Icon(LucideIcons.filterX, size: AppIconSize.md),
        ),
      ),
    ),
  );

  Widget _importButton() => Semantics(
    label: context.l10n.historyImportFiles,
    button: true,
    child: AppTooltip(
      tooltip: (_) =>
          TooltipContainer(child: Text(context.l10n.historyImportFiles)),
      child: Button.secondary(
        key: const ValueKey<String>('history-import-files'),
        style: AppTheme.historyToolbarIconStyle,
        onPressed:
            widget.controller.transfers.canImportFiles &&
                !widget.controller.transfers.isImportingFiles
            ? () => unawaited(widget.controller.transfers.chooseFiles())
            : null,
        child: widget.controller.transfers.isImportingFiles
            ? const AppIconFrame(
                size: AppIconSize.md,
                child: CircularProgressIndicator(size: AppIconSize.md),
              )
            : const AppIconFrame(
                size: AppIconSize.md,
                child: Icon(LucideIcons.filePlus, size: AppIconSize.md),
              ),
      ),
    ),
  );

  /// History-wide actions: clearing it, and the transforms it can apply.
  Widget _moreButton() => AppTooltip(
    tooltip: (_) =>
        TooltipContainer(child: Text(context.l10n.historyMoreActions)),
    child: Semantics(
      label: context.l10n.historyMoreActions,
      button: true,
      child: Builder(
        builder: (anchor) => Button.secondary(
          key: const ValueKey<String>('history-toolbar-more'),
          style: AppTheme.historyToolbarIconStyle,
          onPressed: () => unawaited(_showMore(anchor)),
          child: const AppIconFrame(
            size: AppIconSize.md,
            child: Icon(LucideIcons.ellipsis, size: AppIconSize.md),
          ),
        ),
      ),
    ),
  );

  Future<void> _showMore(BuildContext anchor) {
    final l10n = context.l10n;
    final mutations = widget.controller.mutations;
    final transforms = widget.onOpenTransforms;
    final destructive = Theme.of(context).colorScheme.destructive;
    return showDropdown<void>(
      context: anchor,
      alignment: AlignmentDirectional.topEnd,
      anchorAlignment: AlignmentDirectional.bottomEnd,
      builder: (popupContext) => AppTheme.popupSurface(
        popupContext,
        child: DropdownMenu(
          children: [
            if (transforms != null)
              MenuButton(
                key: const ValueKey<String>('history-toolbar-transforms'),
                onPressed: (_) => transforms(),
                leading: const AppIconFrame(
                  size: AppIconSize.sm,
                  child: Icon(LucideIcons.wandSparkles, size: AppIconSize.sm),
                ),
                child: Text(l10n.settingsSectionTransforms),
              ),
            MenuButton(
              key: const ValueKey<String>('history-toolbar-clear'),
              enabled: mutations.canDeleteAll,
              onPressed: (_) => unawaited(
                showHistoryClearDialog(context, clear: mutations.deleteAll),
              ),
              leading: AppIconFrame(
                size: AppIconSize.sm,
                child: Icon(
                  LucideIcons.trash2,
                  size: AppIconSize.sm,
                  color: destructive,
                ),
              ),
              child: Text(
                l10n.quickPasteClearHistory,
                style: TextStyle(color: destructive),
              ),
            ),
          ],
        ),
      ),
    ).future;
  }

  Widget _selectionButton() => Semantics(
    label: context.l10n.historySelectClips,
    button: true,
    child: AppTooltip(
      tooltip: (_) =>
          TooltipContainer(child: Text(context.l10n.historySelectClips)),
      child: Button.secondary(
        key: const ValueKey('history-select-clips'),
        style: AppTheme.historyToolbarIconStyle,
        onPressed: widget.controller.bulk.canBeginBulkSelection
            ? () {
                FocusManager.instance.primaryFocus?.unfocus();
                widget.controller.bulk.beginBulkSelection();
              }
            : null,
        child: const AppIconFrame(
          size: AppIconSize.md,
          child: Icon(LucideIcons.squareCheck, size: AppIconSize.md),
        ),
      ),
    ),
  );

  Widget _searchField({required bool compact}) {
    final field = TextField(
      padding: AppTheme.controlFieldPadding(
        context,
        minimum: AppControlSize.large,
      ),
      controller: widget.searchController,
      focusNode: _searchFocus,
      autofocus: compact,
      decoration: AppTheme.searchFieldDecoration(context),
      placeholder: Text(context.l10n.historySearch),
      onChanged: _searchChanged,
      onSubmitted: (value) {
        unawaited(widget.controller.searchSuggestions.remember(value));
        if (usesDesktopShortcuts) widget.onSearchSubmitted?.call();
      },
      skipInputFeatureFocusTraversal: true,
      features: compact
          ? [
              const InputFeature.leading(
                AppIconFrame(child: Icon(LucideIcons.search)),
              ),
              InputFeature.trailing(
                Semantics(
                  label: context.l10n.historyCloseSearch,
                  button: true,
                  child: Button.ghost(
                    style: AppTheme.inputFeatureButtonStyle,
                    onPressed: _closeCompactSearch,
                    child: const AppIconFrame(child: Icon(LucideIcons.x)),
                  ),
                ),
              ),
            ]
          : const [
              InputFeature.leading(
                AppIconFrame(child: Icon(LucideIcons.search)),
              ),
              InputFeature.clear(
                icon: AppIconFrame(child: Icon(LucideIcons.x)),
              ),
            ],
    );
    final suggested = HistorySearchSuggestions(
      controller: widget.controller,
      searchController: widget.searchController,
      focusNode: _searchFocus,
      child: field,
    );
    if (!compact) return suggested;
    // The close button is out of Tab order, so Escape closes the search.
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): _closeCompactSearch,
      },
      child: suggested,
    );
  }

  void _searchChanged(String value) {
    final window = widget.controller.window;
    window.updateSearch(value);
    widget.controller.searchSuggestions.update(
      value,
      window.query,
      window.facets,
    );
  }

  void _closeCompactSearch() {
    _searchFocus.unfocus();
    widget.searchController.clear();
    widget.controller.window.updateSearch('');
    setState(() => _searchExpanded = false);
  }

  List<Widget> _filterSelects(BuildContext context, {required bool compact}) {
    final query = widget.controller.window.query;
    final kindOptions = <_HistoryFilterOption<HistoryClipKind?>>[
      _HistoryFilterOption(
        id: 'all',
        label: context.l10n.historyFilterAllClips,
        value: null,
        icon: LucideIcons.listFilter,
      ),
      for (final kind in HistoryClipKind.values)
        _HistoryFilterOption(
          id: kind.name,
          label: kind.label,
          value: kind,
          icon: HistoryClipPresentation.icon(kind),
        ),
    ];
    final originOptions = <_HistoryFilterOption<String?>>[
      _HistoryFilterOption(
        id: 'all',
        label: context.l10n.historyFilterAllDevices,
        value: null,
        icon: LucideIcons.monitorSmartphone,
      ),
      for (final facet in widget.controller.window.facets.originDevices)
        _HistoryFilterOption(
          id: facet.id,
          label: facet.label,
          value: facet.id,
          contentBuilder: (compact) => Semantics(
            label: facet.label,
            child: DeviceLabel(
              name: facet.label,
              deviceClass: facet.deviceClass,
              iconSize: compact ? AppIconSize.md : AppIconSize.sm,
              showName: !compact,
            ),
          ),
        ),
    ];
    final sourceOptions = <_HistoryFilterOption<String?>>[
      _HistoryFilterOption(
        id: 'all',
        label: context.l10n.historyFilterAllApps,
        value: null,
        icon: LucideIcons.appWindow,
      ),
      for (final facet in widget.controller.window.facets.sourceApps)
        _HistoryFilterOption(
          id: facet.id,
          label: facet.label,
          value: facet.id,
          contentBuilder: (compact) => Semantics(
            label: facet.label,
            child: SourceAppLabel(
              name: facet.label,
              icon: widget.controller.media.requestSourceIcon(facet.iconId),
              iconSize: compact ? AppIconSize.md : AppIconSize.sm,
              showName: !compact,
            ),
          ),
        ),
    ];
    final sortOptions = <_HistoryFilterOption<HistorySort>>[
      for (final sort in HistorySort.values)
        if (sort != HistorySort.relevance || query.hasSearch)
          _HistoryFilterOption(
            id: sort.name,
            label: sort.label,
            value: sort,
            icon: LucideIcons.arrowDownUp,
          ),
    ];

    return [
      HistoryDateFilter(controller: widget.controller),
      HistoryTagsFilter(controller: widget.controller, compact: compact),
      _filterSelect(
        context,
        compact: compact,
        options: kindOptions,
        active: query.kind != null,
        value: query.kind,
        onChanged: (option) {
          final current = widget.controller.window.query;
          unawaited(
            widget.controller.window.updateQuery(
              option.value == null
                  ? current.copyWith(clearKind: true)
                  : current.copyWith(kind: option.value),
            ),
          );
        },
      ),
      _filterSelect(
        context,
        compact: compact,
        options: originOptions,
        active: query.origin != null,
        value: query.origin,
        onChanged: (option) {
          final current = widget.controller.window.query;
          unawaited(
            widget.controller.window.updateQuery(
              option.value == null
                  ? current.copyWith(clearOrigin: true)
                  : current.copyWith(origin: option.value),
            ),
          );
        },
      ),
      _filterSelect(
        context,
        compact: compact,
        options: sourceOptions,
        active: query.sourceApp != null,
        value: query.sourceApp,
        onChanged: (option) {
          final current = widget.controller.window.query;
          unawaited(
            widget.controller.window.updateQuery(
              option.value == null
                  ? current.copyWith(clearSourceApp: true)
                  : current.copyWith(sourceApp: option.value),
            ),
          );
        },
      ),
      _filterSelect(
        context,
        compact: compact,
        options: sortOptions,
        active: query.sort != HistorySort.newest,
        value: query.sort,
        onChanged: (option) {
          unawaited(
            widget.controller.window.updateQuery(
              widget.controller.window.query.copyWith(sort: option.value),
            ),
          );
        },
      ),
    ];
  }

  Widget _filterSelect<T>(
    BuildContext context, {
    required bool compact,
    bool active = false,
    required List<_HistoryFilterOption<T>> options,
    required T value,
    required ValueChanged<_HistoryFilterOption<T>> onChanged,
  }) => AppFilterIndicator(
    active: active,
    tooltip: _selectedOption(options, value).label,
    child: ComponentTheme<SelectTheme>(
      data: _filterSelectTheme(
        context,
        compact: compact,
        labels: options.map((option) => option.label),
      ),
      child: Select<_HistoryFilterOption<T>>(
        filled: true,
        constraints: _selectConstraints(context, compact),
        value: _selectedOption(options, value),
        onChanged: (option) {
          if (option != null) onChanged(option);
        },
        expandIcon: compact ? null : const SelectExpandIcon(),
        popup: _selectPopup(options).call,
        itemBuilder: (context, option) => option.build(compact: compact),
      ),
    ),
  );

  /// Filter popups list every option the window has room for; the popover
  /// still bounds them to the window and scrolls the rest.
  SelectTheme _filterSelectTheme(
    BuildContext context, {
    required bool compact,
    required Iterable<String> labels,
  }) {
    final theme = AppTheme.selectTheme(
      context,
      variant: compact
          ? AppSelectVariant.compactToolbar
          : AppSelectVariant.toolbar,
      labels: labels,
    );
    return theme.copyWith(
      popupConstraints: () => (theme.popupConstraints ?? const BoxConstraints())
          .copyWith(maxHeight: double.infinity),
    );
  }

  BoxConstraints? _selectConstraints(BuildContext context, bool compact) =>
      compact
      ? BoxConstraints.tightFor(
          width: _controlExtent(context),
          height: _controlExtent(context),
        )
      : null;

  double _expandedToolbarMinimumWidth(BuildContext context) {
    final query = widget.controller.window.query;
    final labels = [
      HistoryTagsFilter.selectionLabel(widget.controller),
      query.kind?.label ?? context.l10n.historyFilterAllClips,
      _facetLabel(
        widget.controller.window.facets.originDevices,
        query.origin,
        context.l10n.historyFilterAllDevices,
      ),
      _facetLabel(
        widget.controller.window.facets.sourceApps,
        query.sourceApp,
        context.l10n.historyFilterAllApps,
      ),
      query.sort.label,
    ];
    final theme = Theme.of(context);
    final style = DefaultTextStyle.of(
      context,
    ).style.merge(const ButtonStyle.secondary().textStyle(context, const {}));
    final textScaler = MediaQuery.textScalerOf(context);
    final filterChromeWidth =
        (AppSpacing.sm * 3) +
        AppIconSize.sm +
        (AppSpacing.sm * theme.scaling) +
        theme.iconTheme.small.size!;
    var width =
        _minimumExpandedSearchWidth +
        (_controlExtent(context) *
            (widget.controller.window.hasActiveFilters ? 5 : 4)) +
        (_toolbarGap *
            (_filterCount +
                3 +
                (widget.controller.window.hasActiveFilters ? 1 : 0)));
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        maxLines: 1,
        textDirection: Directionality.of(context),
        textScaler: textScaler,
      )..layout();
      width += painter.width.ceilToDouble() + filterChromeWidth;
      painter.dispose();
    }
    return width;
  }

  String _facetLabel(
    List<HistoryFilterFacet> facets,
    String? selectedId,
    String fallback,
  ) {
    for (final facet in facets) {
      if (facet.id == selectedId) return facet.label;
    }
    return fallback;
  }

  _HistoryFilterOption<T> _selectedOption<T>(
    List<_HistoryFilterOption<T>> options,
    T value,
  ) {
    return options.firstWhere(
      (option) => option.value == value,
      orElse: () => options.first,
    );
  }

  SelectPopup<_HistoryFilterOption<T>> _selectPopup<T>(
    List<_HistoryFilterOption<T>> options,
  ) {
    // Icon options listed with app or device labels take the labels' gap.
    final iconGap = options.any((option) => option.contentBuilder != null)
        ? AppSpacing.xs
        : AppSpacing.sm;
    return SelectPopup<_HistoryFilterOption<T>>.noVirtualization(
      items: SelectItemList(
        children: [
          for (final option in options)
            SelectItemButton<_HistoryFilterOption<T>>(
              value: option,
              child: option.build(compact: false, iconGap: iconGap),
            ),
        ],
      ),
    );
  }
}

class _HistoryFilterOption<T> {
  const _HistoryFilterOption({
    required this.id,
    required this.label,
    required this.value,
    this.icon,
    this.contentBuilder,
  }) : assert(icon != null || contentBuilder != null);

  final String id;
  final String label;
  final T value;
  final IconData? icon;
  final Widget Function(bool compact)? contentBuilder;

  Widget build({required bool compact, double iconGap = AppSpacing.sm}) {
    final builder = contentBuilder;
    if (builder != null) return builder(compact);
    final resolvedIcon = icon!;
    if (compact) {
      return Semantics(
        label: label,
        child: AppIconFrame(
          size: AppIconSize.md,
          child: Icon(resolvedIcon, size: AppIconSize.md),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIconFrame(
          size: AppIconSize.sm,
          child: Icon(resolvedIcon, size: AppIconSize.sm),
        ),
        Gap(iconGap),
        Text(label, maxLines: 1),
      ],
    );
  }

  @override
  bool operator ==(Object other) =>
      other is _HistoryFilterOption<T> && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
