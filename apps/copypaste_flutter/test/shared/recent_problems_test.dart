import 'package:copypaste_flutter/shared/recent_problems.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a repeated failure moves to the top instead of repeating', () {
    var now = DateTime(2026, 12, 6, 10);
    final problems = RecentProblems(clock: () => now);
    addTearDown(problems.dispose);

    problems.record(title: 'Sync failed', message: 'Offline');
    now = now.add(const Duration(minutes: 1));
    problems.record(title: 'Export failed');
    now = now.add(const Duration(minutes: 1));
    problems.record(title: 'Sync failed', message: 'Offline');

    expect(problems.entries.map((entry) => entry.title), [
      'Sync failed',
      'Export failed',
    ]);
    expect(problems.entries.first.at, now);
  });

  test('the log keeps only the newest failures', () {
    final problems = RecentProblems();
    addTearDown(problems.dispose);
    const extra = 5;
    for (var index = 0; index < RecentProblems.capacity + extra; index++) {
      problems.record(title: 'Failure $index');
    }

    expect(problems.entries, hasLength(RecentProblems.capacity));
    expect(
      problems.entries.first.title,
      'Failure ${RecentProblems.capacity + extra - 1}',
    );

    problems.clear();
    expect(problems.entries, isEmpty);
  });
}
