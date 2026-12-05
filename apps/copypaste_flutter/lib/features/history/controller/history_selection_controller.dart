import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';

import '../models/history_models.dart';
import 'history_controller.dart';
import 'history_errors.dart';
import 'history_scope.dart';
import 'history_spoiler_controller.dart';
import 'history_summary.dart';

/// The single selected clip and the full detail loaded for it.
class HistorySelectionController {
  HistorySelectionController(
    this._scope,
    this._history, {
    required HistoryErrors errors,
    required HistorySpoilerController spoilers,
  }) : _errors = errors,
       _spoilers = spoilers;

  final HistoryScope _scope;
  final HistoryController _history;
  final HistoryErrors _errors;
  final HistorySpoilerController _spoilers;
  String? _selectedId;
  HistoryClip? _selectedClip;
  int _selectedDetailEpoch = 0;
  int? _loadedDetailEpoch;
  Future<void>? _selectedDetailLoad;
  int? _selectedDetailLoadEpoch;

  String? get selectedId => _selectedId;
  HistoryClip? get selectedClip => _selectedClip;

  Future<void> select(String id) async {
    if (_history.bulk.isBulkSelecting) return;
    final queryEpoch = _history.window.queryEpoch;
    final detailEpoch = ++_selectedDetailEpoch;
    _selectedId = id;
    _selectedClip = _history.window.clipById(id);
    _scope.notify();
    await _startSelectedDetailLoad(id, queryEpoch, detailEpoch);
  }

  /// Moves the selection [offset] rows through [orderedIds], the rendered
  /// order, and stops at its ends. A selection that is not listed starts at
  /// [fallbackId], else at the first row. Returns the newly selected clip.
  String? selectAdjacent(
    int offset, {
    required List<String> orderedIds,
    String? fallbackId,
  }) {
    if (_history.bulk.isBulkSelecting || orderedIds.isEmpty) return null;
    final selected = _selectedId;
    final index = selected == null ? -1 : orderedIds.indexOf(selected);
    final id = index < 0
        ? fallbackId ?? orderedIds.first
        : orderedIds[(index + offset).clamp(0, orderedIds.length - 1)];
    if (id == selected) return null;
    unawaited(select(id));
    return id;
  }

  void clearSelection() {
    _selectedDetailEpoch++;
    _selectedDetailLoad = null;
    _selectedDetailLoadEpoch = null;
    _selectedId = null;
    _selectedClip = null;
    _scope.notify();
  }

  /// Drops the selection without a notification; bulk selection replaces it.
  void release() {
    _selectedId = null;
    _selectedClip = null;
  }

  /// Keeps the loaded detail while its summary row is unchanged; any summary
  /// change, missing row or unfinished detail selects the clip again.
  void refresh() {
    final id = _selectedId;
    if (id == null) return;
    final selected = _selectedClip;
    final row = _history.window.clipById(id);
    if (selected != null &&
        row != null &&
        _loadedDetailEpoch == _selectedDetailEpoch &&
        historySummaryEquals(historySummary(selected), row)) {
      return;
    }
    unawaited(select(id));
  }

  /// Loads the selected detail again after a change event.
  void reloadDetail() {
    final id = _selectedId;
    if (id == null) return;
    final queryEpoch = _history.window.queryEpoch;
    final detailEpoch = ++_selectedDetailEpoch;
    _selectedClip = null;
    _selectedDetailLoad = null;
    _selectedDetailLoadEpoch = null;
    _scope.notify();
    unawaited(_startSelectedDetailLoad(id, queryEpoch, detailEpoch));
  }

  /// Discards an in-flight detail load for [id] before a local update.
  void invalidateDetail(String id) {
    if (_selectedId != id) return;
    _selectedDetailEpoch++;
    _selectedDetailLoad = null;
    _selectedDetailLoadEpoch = null;
  }

  void showDetail(String id, HistoryClip clip) {
    if (_selectedId != id) return;
    invalidateDetail(id);
    _selectedClip = clip;
  }

  void setPinned(String id, bool pinned) {
    if (_selectedId == id) {
      _selectedClip = _selectedClip?.copyWith(pinned: pinned);
    }
  }

  Future<void> awaitCurrentDetail() async {
    final load = _selectedDetailLoad;
    final detailEpoch = _selectedDetailLoadEpoch;
    if (load != null && detailEpoch == _selectedDetailEpoch) await load;
  }

  /// Releases the detail payload while keeping the selection identity.
  void suspend() {
    _selectedClip = null;
    _selectedDetailEpoch++;
    _selectedDetailLoad = null;
    _selectedDetailLoadEpoch = null;
  }

  Future<void> _startSelectedDetailLoad(
    String id,
    int queryEpoch,
    int detailEpoch,
  ) {
    late final Future<void> load;
    load = _loadSelectedDetail(id, queryEpoch, detailEpoch).whenComplete(() {
      if (identical(_selectedDetailLoad, load)) {
        _selectedDetailLoad = null;
        _selectedDetailLoadEpoch = null;
      }
    });
    _selectedDetailLoad = load;
    _selectedDetailLoadEpoch = detailEpoch;
    return load;
  }

  Future<void> _loadSelectedDetail(
    String id,
    int queryEpoch,
    int detailEpoch,
  ) async {
    try {
      final fullClip = await _scope.repository.get(id);
      if (fullClip.masked && _scope.repository is HistorySpoilerRepository) {
        await _spoilers.refresh();
      }
      if (!_history.window.isCurrent(queryEpoch) ||
          _selectedId != id ||
          _selectedDetailEpoch != detailEpoch) {
        return;
      }
      _selectedClip = fullClip;
      _loadedDetailEpoch = detailEpoch;
      _history.window.replace(fullClip);
      _scope.notify();
    } catch (_) {
      if (!_history.window.isCurrent(queryEpoch) ||
          _selectedId != id ||
          _selectedDetailEpoch != detailEpoch) {
        return;
      }
      _errors.message = AppStrings.current.historyErrorOpenClip;
      _scope.notify();
    }
  }
}
