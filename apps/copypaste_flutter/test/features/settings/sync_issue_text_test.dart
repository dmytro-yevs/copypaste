import 'package:copypaste_flutter/features/settings/models/sync_status.dart';
import 'package:flutter_test/flutter_test.dart';

SyncIssue _issue(String code) => SyncIssue(
  code: code,
  title: 'Runtime title',
  message: 'Runtime message.',
  severity: 'error',
  blocking: true,
  pending: false,
  since: DateTime(2026, 12, 6),
);

void main() {
  test('a known code reads as a plain sentence with a remedy', () {
    final issue = _issue('storage_full');

    expect(issue.displayTitle, 'Storage full');
    expect(issue.displayMessage, 'Free up storage on this device.');
  });

  test('a code this version does not know reads as a general problem', () {
    final issue = _issue('future_condition');

    expect(issue.displayTitle, 'Sync problem');
    expect(issue.displayMessage, 'Try syncing again.');
  });
}
