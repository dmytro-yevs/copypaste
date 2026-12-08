import 'package:flutter/foundation.dart';

import '../models/history_models.dart';
import '../repository/history_repository.dart';

/// The repository, change notification and lifecycle shared by the owners
/// composed into one History controller.
class HistoryScope {
  HistoryScope(this.repository, this.notify);

  final HistoryRepository repository;
  final VoidCallback notify;
  bool disposed = false;
  bool suspended = false;

  /// Advances on every suspension so late responses cannot refill state.
  int generation = 0;

  /// Clips an undoable delete hides until it is done or undone, with their
  /// rows where the list had them.
  final Map<String, HistoryClip?> hidden = {};

  /// A page of [repository] without the [hidden] clips.
  Future<HistoryClipPage> query({
    required HistoryQuery query,
    required int limit,
    String? cursor,
  }) async {
    final page = await repository.query(
      query: query,
      limit: limit,
      cursor: cursor,
    );
    if (hidden.isEmpty) return page;
    return HistoryClipPage(
      items: [
        for (final item in page.items)
          if (!hidden.containsKey(item.id)) item,
      ],
      nextCursor: page.nextCursor,
      skippedUndecryptable: page.skippedUndecryptable,
    );
  }
}
