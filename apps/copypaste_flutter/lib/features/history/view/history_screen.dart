import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_overlays.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_toast.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/controller/history_errors.dart';
import 'package:copypaste_flutter/features/history/controller/history_pending_deletes.dart';
import 'package:copypaste_flutter/features/history/controller/history_window_controller.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/shared/adaptive_breakpoints.dart';
import 'package:copypaste_flutter/shared/failure_toasts.dart';
import 'package:copypaste_flutter/shared/state_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../platform/desktop/desktop_shortcuts.dart';
import '../../../platform/files/history_file_drop_target.dart';
import '../../../shared/dialogs/question_dialog.dart';
import '../controller/history_selection_gesture.dart';
import 'history_clip_menu.dart';
import 'history_delete_dialog.dart';
import 'history_inspector.dart';
import 'history_list.dart';

/// The shell-owned History destination body. It intentionally does not add an
/// AppBar because AppShell owns the destination title and navigation chrome.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.controller,
    this.onDrawerVisibilityChanged,
    this.findRequests,
    this.onOpenTransforms,
    this.quickPasteShortcut,
  });

  final HistoryController controller;
  final ValueChanged<bool>? onDrawerVisibilityChanged;
  final ValueNotifier<bool>? findRequests;

  /// Shows Settings at the text transforms; History's More menu offers it.
  final VoidCallback? onOpenTransforms;

  /// The Quick Paste shortcut as the tray shows it, null while it is off;
  /// an empty History teaches it.
  final ValueListenable<String?>? quickPasteShortcut;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _listKey = GlobalKey<HistoryListState>();
  final _selectionFocus = FocusNode(
    debugLabel: 'History selection',
    skipTraversal: true,
  );
  late final HistorySelectionGesture _selectionGesture;
  bool _wasSelecting = false;
  late final TextEditingController _searchController;
  ScrollController? _scrollController;
  ScrollController? _fallbackScrollController;
  bool _detailDrawerOpen = false;
  bool _fileDragHover = false;
  late int _operationErrorRevision;

  @override
  void initState() {
    super.initState();
    _operationErrorRevision = widget.controller.errors.operationErrorRevision;
    _searchController = TextEditingController(
      text: widget.controller.window.query.search,
    );
    _selectionGesture = HistorySelectionGesture(
      controller: widget.controller,
      clipAt: (position) => _listKey.currentState?.clipAt(position),
      orderedIds: () => _listKey.currentState?.orderedIds ?? const [],
      viewportBounds: () => _listKey.currentState?.viewportBounds,
    );
    widget.controller.addListener(_selectionChanged);
    widget.controller.window.beforeWindowChange = _captureMutationAnchor;
    widget.controller.window.afterWindowChange = _restoreMutationAnchor;
    widget.controller.secrets.confirmUnlock = _confirmUnlock;
    widget.controller.deletions.presenter = _offerUndo;
    unawaited(widget.controller.initialize());
  }

  /// The toast closes when the delete happens, also when the window hides
  /// first and deletes at once.
  Duration _offerUndo(HistoryDeleteBatch batch) {
    final l10n = context.l10n;
    final toast = AppToast.show(
      context,
      title: l10n.historyDeletedToast(batch.ids.length),
      actionLabel: l10n.commonUndo,
      onAction: batch.undo,
    );
    unawaited(
      batch.settled.then((_) {
        if (toast.isShowing) toast.close();
      }),
    );
    return MediaQuery.maybeAccessibleNavigationOf(context) == true
        ? AppMotion.toastActionHoldAccessible
        : AppMotion.toastHold;
  }

  Future<bool> _confirmUnlock() async {
    if (!mounted) return false;
    return confirmOwnerInApp(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next =
        PrimaryScrollController.maybeOf(context) ??
        (_fallbackScrollController ??= ScrollController());
    if (identical(next, _scrollController)) return;
    _scrollController?.removeListener(_loadMoreWhenNeeded);
    _scrollController = next;
    next.addListener(_loadMoreWhenNeeded);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_selectionChanged);
    widget.controller.window.beforeWindowChange = null;
    widget.controller.window.afterWindowChange = null;
    if (widget.controller.secrets.confirmUnlock == _confirmUnlock) {
      widget.controller.secrets.confirmUnlock = null;
    }
    if (widget.controller.deletions.presenter == _offerUndo) {
      widget.controller.deletions.presenter = null;
    }
    _selectionGesture.dispose();
    _selectionFocus.dispose();
    _searchController.dispose();
    _scrollController?.removeListener(_loadMoreWhenNeeded);
    _fallbackScrollController?.dispose();
    super.dispose();
  }

  void _selectionChanged() {
    final revision = widget.controller.errors.operationErrorRevision;
    if (revision != _operationErrorRevision) {
      _operationErrorRevision = revision;
      final message = widget.controller.errors.operationError;
      if (message != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            AppToast.show(
              context,
              title: context.l10n.historyActionFailedTitle,
              message: message,
              tone: AppToastTone.error,
            );
          }
        });
      }
    }
    final selecting = widget.controller.bulk.isBulkSelecting;
    // After the frame, so the control that started selection cannot keep
    // focus and Escape reaches the selection shortcuts.
    if (selecting && !_wasSelecting) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.controller.bulk.isBulkSelecting) {
          _selectionFocus.requestFocus();
        }
      });
    }
    _wasSelecting = selecting;
  }

  void _deleteBulkSelection() {
    if (widget.controller.bulk.isBulkMutating ||
        widget.controller.bulk.bulkSelectedIds.isEmpty) {
      return;
    }
    _selectionGesture.end();
    unawaited(
      showHistoryBulkDeleteDialog(context, controller: widget.controller),
    );
  }

  List<(String, double)> _mutationAnchors = const [];
  bool _keepsListTop = false;
  int _restoreGeneration = 0;

  /// Whether the list shows its first row, within a pixel.
  bool get _atListTop {
    final scroll = _scrollController;
    if (scroll == null || !scroll.hasClients) return false;
    final position = scroll.position;
    return position.pixels <= position.minScrollExtent + 1;
  }

  Future<Set<String>> _captureMutationAnchor() async {
    // A list at its top stays there, so a clip that arrives above the first
    // row shows whole instead of pushing the list down.
    _keepsListTop = _atListTop;
    final list = _listKey.currentState;
    final extent = list?.visibleExtent;
    if (list == null || extent == null) return const {};
    final anchors = <(String, double)>[];
    for (final id in list.clipRowIds) {
      final span = list.rowSpan(id);
      if (span != null && span.$1 < extent && span.$2 > 0) {
        anchors.add((id, span.$1));
      }
    }
    anchors.sort((left, right) => left.$2.compareTo(right.$2));
    _mutationAnchors = List.unmodifiable(anchors);
    return anchors.map((anchor) => anchor.$1).toSet();
  }

  void _restoreMutationAnchor() {
    final anchors = _mutationAnchors;
    final keepsTop = _keepsListTop;
    if (anchors.isEmpty && !keepsTop) return;
    _mutationAnchors = const [];
    _keepsListTop = false;
    final generation = ++_restoreGeneration;
    void restore() {
      final list = _listKey.currentState;
      final scroll = _scrollController;
      if (list == null || scroll?.hasClients != true) return;
      // A destination retained off screen is not laid out. Restore once it
      // shows again; waiting for a frame never schedules one.
      if (list.offScreen) {
        if (generation == _restoreGeneration) {
          WidgetsBinding.instance.addPostFrameCallback((_) => restore());
        }
        return;
      }
      final position = scroll!.position;
      if (keepsTop) {
        if (position.pixels > position.minScrollExtent) {
          scroll.jumpTo(position.minScrollExtent);
        }
        return;
      }
      for (final (id, top) in anchors) {
        final span = list.rowSpan(id);
        if (span == null) continue;
        scroll.jumpTo(
          (position.pixels + span.$1 - top).clamp(
            position.minScrollExtent,
            position.maxScrollExtent,
          ),
        );
        break;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) => restore());
    });
  }

  void _loadMoreWhenNeeded() {
    _selectionGesture.updateAfterScroll();
    final controller = _scrollController;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    if (_atListTop && widget.controller.window.canLoadPrevious) {
      unawaited(widget.controller.window.loadPrevious());
    } else if (position.pixels >= position.maxScrollExtent - 360) {
      unawaited(widget.controller.window.loadMore());
    }
  }

  @override
  Widget build(BuildContext context) {
    final errors = widget.controller.errors;
    return FailureToasts(
      listenable: widget.controller,
      // Operation failures are toasted by revision in [_selectionChanged].
      failure: () => switch (errors.message) {
        final message?
            when widget.controller.window.state != HistoryLoadState.error &&
                message != HistoryErrors.watchUnavailable &&
                message != errors.operationError =>
          message,
        _ => null,
      },
      title: (context) => context.l10n.historyActionFailedTitle,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, child) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final wide =
                  constraints.maxWidth >= AdaptiveBreakpoints.inspector;
              final body = _bodyFor(context, wide: wide);
              return HistoryFileDropTarget(
                enabled:
                    widget.controller.transfers.canImportFiles &&
                    !widget.controller.transfers.isImportingFiles &&
                    !widget.controller.bulk.isBulkSelecting &&
                    !_detailDrawerOpen,
                onFiles: (files) =>
                    unawaited(widget.controller.transfers.importFiles(files)),
                onHover: (hover) {
                  if (mounted) setState(() => _fileDragHover = hover);
                },
                child: DecoratedBox(
                  decoration: _fileDragHover
                      ? AppTheme.historyFileDropDecoration(context)
                      : const BoxDecoration(),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: CallbackShortcuts(
                      bindings: widget.controller.bulk.isBulkSelecting
                          ? {
                              const SingleActivator(LogicalKeyboardKey.escape):
                                  widget.controller.bulk.endBulkSelection,
                              const SingleActivator(LogicalKeyboardKey.delete):
                                  _deleteBulkSelection,
                              const SingleActivator(
                                LogicalKeyboardKey.backspace,
                              ): _deleteBulkSelection,
                              desktopShortcut(LogicalKeyboardKey.keyA):
                                  widget.controller.bulk.selectAll,
                            }
                          : {
                              if (usesDesktopShortcuts &&
                                  widget.controller.capabilities.edits != null)
                                desktopShortcut(LogicalKeyboardKey.keyN): () =>
                                    unawaited(
                                      showHistoryNewClipDrawer(
                                        context,
                                        controller: widget.controller,
                                      ),
                                    ),
                            },
                      child: Focus(
                        focusNode: _selectionFocus,
                        child: Listener(
                          onPointerDown: _selectionGesture.pointerDown,
                          onPointerMove: _selectionGesture.pointerMove,
                          onPointerUp: _selectionGesture.pointerUp,
                          onPointerCancel: _selectionGesture.pointerCancel,
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _bodyFor(BuildContext context, {required bool wide}) {
    final state = widget.controller.window.state;
    if (state == HistoryLoadState.initial) {
      return const StateView.loading();
    }
    final list = HistoryList(
      key: _listKey,
      controller: widget.controller,
      scrollController: _scrollController!,
      searchController: _searchController,
      findRequests: widget.findRequests,
      onOpenTransforms: widget.onOpenTransforms,
      quickPasteShortcut: widget.quickPasteShortcut,
      showKindLabel: wide,
      onSelected: (clip) => _select(context, clip, wide: wide),
      onDragSelection: _selectionGesture.begin,
    );
    if (!wide) return list;
    if (widget.controller.selection.selectedClip == null) {
      return SizedBox.expand(
        key: const ValueKey<String>('history-clip-list'),
        child: list,
      );
    }
    // Resizable panes clip their content, so the panel reaches past this
    // page by the focus-ring inset and each pane pads it back: the toolbar
    // and inspector rings stay whole and nothing moves.
    const inset = AppTheme.focusRingInset;
    return AppOverlays.focusRingOverflow(
      child: ResizablePanel.horizontal(
        dividerBuilder: (context) => null,
        draggerThickness: AppSpacing.md,
        children: [
          ResizablePane.flex(
            minSize: 440 + inset,
            initialFlex: 1.45,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                inset,
                inset,
                AppSpacing.lg,
                inset,
              ),
              child: SizedBox.expand(
                key: const ValueKey<String>('history-clip-list'),
                child: list,
              ),
            ),
          ),
          ResizablePane(
            initialSize: 360 + inset,
            minSize: 300 + inset,
            maxSize: 560 + inset,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                0,
                inset,
                inset,
                inset,
              ),
              child: HistoryInspector(
                controller: widget.controller,
                inDrawer: false,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _select(
    BuildContext context,
    HistoryClip clip, {
    required bool wide,
  }) async {
    await widget.controller.selection.select(clip.id);
    if (!context.mounted || wide || _detailDrawerOpen) return;
    _detailDrawerOpen = true;
    widget.onDrawerVisibilityChanged?.call(true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!context.mounted || widget.controller.selection.selectedId == null) {
        return;
      }
      var drawerCloseScheduled = false;
      await showOverlay<void>(
        context,
        // The detail is read-only; the selection survives its dismissal.
        AppOverlays.drawerConfiguration(context, passive: true),
        builder: (context) => ConstrainedBox(
          key: const ValueKey<String>('history-detail-drawer'),
          constraints: AppOverlays.drawerContentConstraints(context),
          child: AnimatedBuilder(
            animation: widget.controller,
            builder: (context, child) {
              if (widget.controller.selection.selectedId == null &&
                  !drawerCloseScheduled) {
                drawerCloseScheduled = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) unawaited(closeDrawer<void>(context));
                });
              }
              return HistoryInspector(
                controller: widget.controller,
                inDrawer: true,
              );
            },
          ),
        ),
      ).future;
    } finally {
      _detailDrawerOpen = false;
      widget.onDrawerVisibilityChanged?.call(false);
    }
  }
}
