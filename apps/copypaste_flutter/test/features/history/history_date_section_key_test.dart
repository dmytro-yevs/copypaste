import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('date groups follow local calendar days', () {
    final now = DateTime(2026, 11, 11, 9);

    expect(historyDateSectionKey(DateTime(2026, 11, 11), now), 'today');
    expect(
      historyDateSectionKey(DateTime(2026, 11, 10, 23, 59), now),
      'yesterday',
    );
    expect(
      historyDateSectionKey(DateTime(2026, 11, 9, 12), now),
      'date-2026-11-09',
    );
    expect(
      historyDateSectionKey(DateTime(2025, 12, 31, 12), DateTime(2026, 1, 1)),
      'yesterday',
    );
  });

  test('UTC instants group by the local day they show as', () {
    final now = DateTime(2026, 11, 11, 9);
    final clip = DateTime(2026, 11, 10, 23, 30);
    final local = historyDateSectionKey(clip, now);

    expect(historyDateSectionKey(clip.toUtc(), now), local);
    expect(historyDateSectionKey(clip, now.toUtc()), local);
  });
}
