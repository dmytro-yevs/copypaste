import 'package:flutter/foundation.dart';

class HistorySpoilerState {
  const HistorySpoilerState(
    this.revision,
    this.revealedIds, {
    this.locked = false,
  });
  final int revision;
  final Set<String> revealedIds;

  /// Revealing or using a secret clip that is not revealed asks the device
  /// owner first.
  final bool locked;

  /// Whether [clipId] may be revealed or used without asking.
  bool allows(String? clipId) =>
      !locked || (clipId != null && revealedIds.contains(clipId));
}

/// The shared secret state every surface reads before it asks the device
/// owner, and records a verification in.
abstract interface class SecretAccessRepository {
  Future<HistorySpoilerState> readSpoilers();
  Future<HistorySpoilerState> unlockSecrets();
}

abstract interface class HistorySpoilerRepository
    implements SecretAccessRepository {
  Future<HistorySpoilerState> setSpoilerRevealed(String? id, bool revealed);
}

/// One revisioned presentation state for every clip surface in this engine.
/// The runtime repository shares the same state with other local engines.
class HistorySpoilerController extends ChangeNotifier {
  HistorySpoilerController(this._repository)
    : _state = _unknown(_repository != null);

  final HistorySpoilerRepository? _repository;
  HistorySpoilerState _state;
  bool _disposed = false;
  int _generation = 0;
  Future<void>? _refresh;
  int _refreshGeneration = -1;
  bool _refreshAgain = false;

  /// Until the runtime answers, secrets count as locked.
  static HistorySpoilerState _unknown(bool locked) =>
      HistorySpoilerState(-1, const {}, locked: locked);

  bool isRevealed(String id) => _state.revealedIds.contains(id);

  /// Whether any secret clip is revealed.
  bool get hasRevealed => _state.revealedIds.isNotEmpty;

  /// Revealing or using a secret clip that is not revealed asks first.
  bool get locked => _state.locked;

  /// Whether [clipId] may be revealed or used without asking.
  bool allows(String? clipId) => _state.allows(clipId);

  void _apply(HistorySpoilerState state) {
    if (_disposed || state.revision < _state.revision) return;
    final changed =
        state.locked != _state.locked ||
        !setEquals(state.revealedIds, _state.revealedIds);
    _state = state;
    if (changed) notifyListeners();
  }

  void disconnected() {
    if (_disposed) return;
    _generation++;
    final changed = _state.revealedIds.isNotEmpty || !_state.locked;
    _state = _unknown(_repository != null);
    if (changed) notifyListeners();
  }

  /// A request during a current-generation read joins it and runs one more
  /// read afterwards; a newer generation starts its own read immediately.
  Future<void> refresh() {
    final repository = _repository;
    if (_disposed || repository == null) return Future<void>.value();
    final running = _refresh;
    if (running != null && _refreshGeneration == _generation) {
      _refreshAgain = true;
      return running;
    }
    final generation = _refreshGeneration = _generation;
    late final Future<void> refresh;
    refresh = () async {
      try {
        do {
          _refreshAgain = false;
          await _read(repository, generation);
        } while (_refreshAgain && generation == _generation && !_disposed);
      } finally {
        if (identical(_refresh, refresh)) _refresh = null;
      }
    }();
    return _refresh = refresh;
  }

  Future<void> _read(
    HistorySpoilerRepository repository,
    int generation,
  ) async {
    try {
      final state = await repository.readSpoilers();
      if (generation == _generation) _apply(state);
    } catch (_) {
      if (!_disposed && generation == _generation) {
        _apply(HistorySpoilerState(_state.revision, {}, locked: true));
      }
    }
  }

  Future<bool> setRevealed(String? id, bool revealed) async {
    if (_disposed) return false;
    final generation = ++_generation;
    // Concealing takes effect before the backend round trip; revealing waits
    // for its acknowledgement so a failed request never exposes content.
    if (!revealed) {
      _apply(
        HistorySpoilerState(_state.revision, {
          if (id != null) ..._state.revealedIds.where((value) => value != id),
        }, locked: _state.locked),
      );
    }
    try {
      final repository = _repository;
      final state = repository == null
          ? HistorySpoilerState(_state.revision + 1, {
              ..._state.revealedIds,
              if (revealed && id != null) id,
            }, locked: _state.locked)
          : await repository.setSpoilerRevealed(id, revealed);
      if (generation == _generation) _apply(state);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
