import 'dart:collection';

import 'package:flutter/foundation.dart';

@immutable
class RecentProblem {
  const RecentProblem({required this.title, this.message, required this.at});

  final String title;
  final String? message;
  final DateTime at;
}

/// The failures this engine reported, newest first, so one the user missed
/// can still be read after its notice closed.
///
/// It holds at most [capacity] entries in memory and is never written to
/// disk: a failure message may name the user's files or devices.
class RecentProblems extends ChangeNotifier {
  RecentProblems({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  /// The log every failure notice of this engine records into.
  static final instance = RecentProblems();

  static const capacity = 20;

  final DateTime Function() _clock;
  final _entries = <RecentProblem>[];

  List<RecentProblem> get entries => UnmodifiableListView(_entries);

  /// A repeat moves the earlier report to the top instead of listing it twice.
  void record({required String title, String? message}) {
    _entries
      ..removeWhere((entry) => entry.title == title && entry.message == message)
      ..insert(0, RecentProblem(title: title, message: message, at: _clock()));
    if (_entries.length > capacity) {
      _entries.removeRange(capacity, _entries.length);
    }
    notifyListeners();
  }

  void clear() {
    if (_entries.isEmpty) return;
    _entries.clear();
    notifyListeners();
  }
}
