import 'package:copypaste_flutter/l10n/l10n.dart';

import '../models/history_models.dart';
import 'history_controller.dart';
import 'history_errors.dart';
import 'history_media_cache.dart';
import 'history_scope.dart';
import 'history_spoiler_controller.dart';
import 'history_window_controller.dart';

/// Single-clip secret, pin and delete changes, and deleting unpinned history,
/// with their pending state.
class HistoryMutationController {
  HistoryMutationController(
    this._scope,
    this._history, {
    required HistoryErrors errors,
    required HistorySpoilerController spoilers,
    required HistoryMediaCache media,
  }) : _errors = errors,
       _spoilers = spoilers,
       _media = media;

  final HistoryScope _scope;
  final HistoryController _history;
  final HistoryErrors _errors;
  final HistorySpoilerController _spoilers;
  final HistoryMediaCache _media;
  final Set<String> _secretMutations = <String>{};
  final Set<String> _pinMutations = <String>{};
  final Set<String> _deleteMutations = <String>{};
  bool _isDeletingAll = false;

  bool get isDeletingAll => _isDeletingAll;

  /// Whether there may be history to clear; a filter can hide what it
  /// holds, so a filtered list counts as holding some.
  bool get canDeleteAll =>
      !_isDeletingAll &&
      (!_history.window.hasUnfilteredQuery ||
          _history.window.state != HistoryLoadState.empty);
  bool get hasPending =>
      _secretMutations.isNotEmpty ||
      _pinMutations.isNotEmpty ||
      _deleteMutations.isNotEmpty;
  bool isSecretPending(String id) => _secretMutations.contains(id);
  bool isPinPending(String id) =>
      _history.pinnedOrder.isReorderingPinned || _pinMutations.contains(id);
  bool isDeletePending(String id) =>
      _history.pinnedOrder.isReorderingPinned || _deleteMutations.contains(id);

  bool get _locked =>
      _history.bulk.isBulkMutating || _history.pinnedOrder.isInteracting;

  /// Returns false when the change failed. Removing the mark exposes the
  /// clip, so a locked secret asks first; unverified, nothing changes.
  Future<bool> toggleSecret(HistoryClip clip) async {
    if (_scope.disposed || !_secretMutations.add(clip.id)) return false;
    final selection = _history.selection;
    _scope.notify();
    try {
      if (clip.secret && !await _history.secrets.unlock([clip])) return true;
      if (_scope.disposed) return true;
      selection.invalidateDetail(clip.id);
      _scope.notify();
      final updated = await _scope.repository.setSecret(clip.id, !clip.secret);
      if (_scope.disposed) return true;
      final concealed = _spoilers.setRevealed(clip.id, false);
      _media.forgetSpoilerContent(clip.id);
      _history.window.replace(updated);
      selection.showDetail(clip.id, updated);
      _scope.notify();
      await concealed;
      return true;
    } catch (_) {
      if (!_scope.disposed) {
        _errors.message = AppStrings.current.historyErrorSecrecyUpdate;
      }
      return false;
    } finally {
      _secretMutations.remove(clip.id);
      if (!_scope.disposed) _scope.notify();
    }
  }

  Future<bool> togglePin(HistoryClip clip) async {
    if (_locked) return false;
    if (!_pinMutations.add(clip.id)) {
      return false;
    }
    final window = _history.window;
    final next = !clip.pinned;
    if (window.hasEvictedPages) await window.beforeWindowChange?.call();
    if (_scope.disposed) {
      _pinMutations.remove(clip.id);
      window.afterWindowChange?.call();
      return false;
    }
    window.replace(clip.copyWith(pinned: next));
    _history.selection.setPinned(clip.id, next);
    if (window.hasEvictedPages) window.afterWindowChange?.call();
    _scope.notify();
    try {
      await _scope.repository.setPinned(clip.id, next);
      return true;
    } catch (_) {
      window.replace(clip);
      _history.selection.setPinned(clip.id, clip.pinned);
      _errors.reportOperation(
        AppStrings.current.historyErrorPinUpdate,
        action: HistoryAction.pin,
      );
      _scope.notify();
      return false;
    } finally {
      _pinMutations.remove(clip.id);
      if (!_scope.disposed) {
        _scope.notify();
      }
    }
  }

  Future<bool> deleteSelected() async {
    final id = _history.selection.selectedId;
    return id == null ? false : deleteClip(id);
  }

  /// [undoable] hides the clip and deletes it once the view's Undo offer
  /// ends, where a view makes one.
  Future<bool> deleteClip(String id, {bool undoable = false}) async {
    if (_locked) return false;
    if (undoable && _history.deletions.available) {
      return await _history.deletions.delete([id]) != null;
    }
    if (!_deleteMutations.add(id)) {
      return false;
    }
    final window = _history.window;
    _scope.notify();
    try {
      await _scope.repository.delete(id);
      if (window.hasEvictedPages) await window.beforeWindowChange?.call();
      if (_scope.disposed) {
        window.afterWindowChange?.call();
        return true;
      }
      window.removeClip(id);
      _history.bulk.deselect(id);
      if (_history.selection.selectedId == id) {
        _history.selection.clearSelection();
      }
      _media
        ..forget([id])
        ..trimSourceIcons();
      window.updateEmptyState();
      if (window.hasEvictedPages) window.afterWindowChange?.call();
      _scope.notify();
      return true;
    } catch (_) {
      _errors.reportOperation(
        AppStrings.current.historyErrorDeleteClip,
        action: HistoryAction.delete,
      );
      _scope.notify();
      return false;
    } finally {
      _deleteMutations.remove(id);
      if (!_scope.disposed) {
        _scope.notify();
      }
    }
  }

  Future<bool> deleteAll() async {
    if (_locked || _isDeletingAll) return false;
    final window = _history.window;
    final selection = _history.selection;
    _isDeletingAll = true;
    _scope.notify();
    try {
      await _history.deletions.flush();
      await _scope.repository.deleteAll();
      if (window.hasEvictedPages || window.canLoadMore) {
        final selected = selection.selectedClip;
        if (selected != null && !selected.pinned) selection.clearSelection();
        await window.reload();
        _media.retainWhere((id) => window.clipById(id) != null);
        return true;
      }
      window.keepPinnedOnly();
      _history.bulk.prune();
      final selectedId = selection.selectedId;
      if (selectedId != null && window.clipById(selectedId) == null) {
        selection.clearSelection();
      }
      _media
        ..retainWhere((id) => window.clipById(id) != null)
        ..trimSourceIcons();
      _scope.notify();
      return true;
    } catch (_) {
      _errors.message = AppStrings.current.historyErrorDeleteAll;
      _scope.notify();
      return false;
    } finally {
      _isDeletingAll = false;
      if (!_scope.disposed) {
        _scope.notify();
      }
    }
  }
}
