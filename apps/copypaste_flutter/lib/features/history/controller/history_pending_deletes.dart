import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';

import 'history_controller.dart';
import 'history_errors.dart';
import 'history_scope.dart';

/// Offers Undo for [batch] and returns how long the offer stays open.
typedef HistoryUndoPresenter = Duration Function(HistoryDeleteBatch batch);

/// Clips one undoable delete hid; they are deleted when its window ends.
class HistoryDeleteBatch {
  HistoryDeleteBatch._(this._owner, this.ids);

  final HistoryPendingDeletes _owner;
  final List<String> ids;
  final _settled = Completer<void>();
  Timer? _timer;

  /// Completes once the clips are deleted or back in the list.
  Future<void> get settled => _settled.future;

  bool get pending => !_settled.isCompleted;

  /// Brings the clips back, unless they are already deleted.
  void undo() => _owner._undo(this);
}

/// Undoable deletes: the list hides the clips at once and the repository
/// deletes them when the Undo offer ends, or at once on [flush].
class HistoryPendingDeletes {
  HistoryPendingDeletes(
    this._scope,
    this._history, {
    required HistoryErrors errors,
  }) : _errors = errors;

  final HistoryScope _scope;
  final HistoryController _history;
  final HistoryErrors _errors;
  final List<HistoryDeleteBatch> _batches = [];

  /// The view that offers Undo; without one, deletes happen at once.
  HistoryUndoPresenter? presenter;

  bool get available =>
      presenter != null && !_scope.disposed && !_scope.suspended;

  /// Hides [ids] from the list now and deletes them when the Undo offer
  /// ends; null when no view offers Undo.
  Future<HistoryDeleteBatch?> delete(List<String> requested) async {
    final ids = [
      for (final id in requested)
        if (!_scope.hidden.containsKey(id)) id,
    ];
    if (!available || ids.isEmpty) return null;
    final window = _history.window;
    _scope.hidden.addAll({for (final id in ids) id: window.clipById(id)});
    if (window.hasEvictedPages) await window.beforeWindowChange?.call();
    final presenter = this.presenter;
    if (presenter == null || _scope.disposed || _scope.suspended) {
      ids.forEach(_scope.hidden.remove);
      window.afterWindowChange?.call();
      return null;
    }
    for (final id in ids) {
      window.removeClip(id);
      _history.bulk.deselect(id);
    }
    if (ids.contains(_history.selection.selectedId)) {
      _history.selection.clearSelection();
    }
    _history.media.trimSourceIcons();
    window.updateEmptyState();
    if (window.hasEvictedPages) window.afterWindowChange?.call();
    final batch = HistoryDeleteBatch._(this, List.unmodifiable(ids));
    _batches.add(batch);
    batch._timer = Timer(presenter(batch), () => unawaited(_commit(batch)));
    _scope.notify();
    return batch;
  }

  /// Deletes every hidden clip now, for a window that hides or closes.
  Future<void> flush() =>
      Future.wait([for (final batch in List.of(_batches)) _commit(batch)]);

  void _undo(HistoryDeleteBatch batch) {
    if (!_batches.remove(batch)) return;
    batch._timer?.cancel();
    batch.ids.forEach(_scope.hidden.remove);
    batch._settled.complete();
    if (!_scope.disposed && !_scope.suspended) {
      unawaited(_history.refresh.run());
    }
  }

  Future<void> _commit(HistoryDeleteBatch batch) async {
    if (!_batches.remove(batch)) return;
    batch._timer?.cancel();
    var failed = false;
    final deleted = <String>[];
    for (final id in batch.ids) {
      try {
        await _scope.repository.delete(id);
        deleted.add(id);
      } catch (_) {
        failed = true;
      }
    }
    if (!_scope.disposed) _history.media.forget(deleted);
    batch.ids.forEach(_scope.hidden.remove);
    batch._settled.complete();
    if (!failed || _scope.disposed) return;
    // A clip that could not be deleted comes back with the failure.
    _errors.reportOperation(
      batch.ids.length == 1
          ? AppStrings.current.historyErrorDeleteClip
          : AppStrings.current.historyErrorBulkDelete,
      action: HistoryAction.delete,
    );
    _scope.notify();
    if (!_scope.suspended) await _history.refresh.run();
  }
}
