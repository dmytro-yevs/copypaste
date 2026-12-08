import 'package:flutter/foundation.dart';

/// Another clipboard manager whose history was found on this device.
@immutable
class HistoryImportSource {
  const HistoryImportSource({required this.id, required this.name, this.appId});

  final String id;
  final String name;

  /// The manager's own application identifier, for its installed icon.
  final String? appId;
}

/// What importing one history would read.
@immutable
class HistoryImportPreview {
  const HistoryImportPreview({
    required this.sourceId,
    required this.count,
    this.oldest,
    this.newest,
  });

  final String sourceId;
  final int count;
  final DateTime? oldest;
  final DateTime? newest;
}

/// What a finished import did.
@immutable
class HistoryImportResult {
  const HistoryImportResult({
    required this.inserted,
    required this.skipped,
    required this.skippedDuplicate,
  });

  final int inserted;
  final int skipped;
  final int skippedDuplicate;
}
