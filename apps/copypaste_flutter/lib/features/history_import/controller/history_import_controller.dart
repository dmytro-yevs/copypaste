import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/history_import_models.dart';
import '../repository/history_import_repository.dart';

enum HistoryImportPhase { loading, choosing, reading, ready, importing, failed }

/// How an import dialog ended, for the confirmation shown after it closes.
@immutable
class HistoryImportOutcome {
  const HistoryImportOutcome.done(HistoryImportResult this.result)
    : cancelled = false;

  const HistoryImportOutcome.cancelled() : result = null, cancelled = true;

  final HistoryImportResult? result;
  final bool cancelled;
}

/// Choosing a history, reading what it holds, and importing it.
class HistoryImportController extends ChangeNotifier {
  HistoryImportController(this._repository);

  final HistoryImportRepository _repository;

  HistoryImportPhase _phase = HistoryImportPhase.loading;
  List<HistoryImportSource> _sources = const [];
  String? _selectedSource;
  String? _path;
  HistoryImportPreview? _preview;
  Object? _error;
  int _processed = 0;
  int _total = 0;
  int _request = 0;
  bool _disposed = false;

  HistoryImportPhase get phase => _phase;
  List<HistoryImportSource> get sources => _sources;
  String? get selectedSource => _selectedSource;
  HistoryImportPreview? get preview => _preview;
  Object? get error => _error;
  int get processed => _processed;
  int get total => _total;
  bool get findsOtherApps => _repository.findsOtherApps;

  bool get canImport =>
      _phase == HistoryImportPhase.ready && (_preview?.count ?? 0) > 0;

  /// Lists the sources found here, or reads [path] when one was chosen
  /// before the dialog opened.
  Future<void> start({String? path}) async {
    if (path != null) return _read(path: path);
    try {
      _sources = _repository.findsOtherApps
          ? await _repository.sources()
          : const [];
    } on Object {
      _sources = const [];
    }
    _set(HistoryImportPhase.choosing);
  }

  Future<void> select(HistoryImportSource source) {
    _selectedSource = source.id;
    return _read(sourceId: source.id);
  }

  Future<void> chooseFile() async {
    final path = await _repository.chooseFile();
    if (path == null || _disposed) return;
    _selectedSource = null;
    await _read(path: path);
  }

  /// Runs the import. Null when it failed, which [error] then describes.
  Future<HistoryImportOutcome?> run() async {
    final preview = _preview;
    if (!canImport || preview == null) return null;
    _processed = 0;
    _total = preview.count;
    _set(HistoryImportPhase.importing);
    try {
      final result = await _repository.run(
        preview,
        path: _path,
        onProgress: (processed, total) {
          _processed = processed;
          _total = total;
          if (!_disposed) notifyListeners();
        },
      );
      return result == null
          ? const HistoryImportOutcome.cancelled()
          : HistoryImportOutcome.done(result);
    } on Object catch (error) {
      _error = error;
      _set(HistoryImportPhase.failed);
      return null;
    }
  }

  void cancel() {
    if (_phase == HistoryImportPhase.importing) _repository.cancel();
  }

  Future<void> _read({String? sourceId, String? path}) async {
    final request = ++_request;
    _path = path;
    _preview = null;
    _error = null;
    _set(HistoryImportPhase.reading);
    try {
      final preview = await _repository.preview(sourceId: sourceId, path: path);
      if (request != _request) return;
      _preview = preview;
      _set(HistoryImportPhase.ready);
    } on Object catch (error) {
      if (request != _request) return;
      _error = error;
      _set(HistoryImportPhase.failed);
    }
  }

  void _set(HistoryImportPhase phase) {
    if (_disposed) return;
    _phase = phase;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_phase == HistoryImportPhase.importing) _repository.cancel();
    super.dispose();
  }
}
