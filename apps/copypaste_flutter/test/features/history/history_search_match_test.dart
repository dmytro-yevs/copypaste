import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/presentation/history_search_match.dart';
import 'package:copypaste_flutter/features/history/view/history_sections.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryClip _clip(
  String id,
  String preview, {
  bool pinned = false,
  bool truncated = false,
  String contentType = 'text',
}) => HistoryClip(
  id: id,
  contentType: contentType,
  preview: preview,
  createdAt: DateTime(2026, 1, 2, 12),
  pinned: pinned,
  truncated: truncated,
);

void main() {
  group('historyClipIsSimilarMatch', () {
    test('a clip holding every searched word start is an exact match', () {
      expect(
        historyClipIsSimilarMatch(_clip('a', 'Quarterly Budget draft'), 'budg'),
        isFalse,
      );
      expect(
        historyClipIsSimilarMatch(_clip('a', 'foo bar'), 'foo-bar'),
        isFalse,
      );
      expect(
        historyClipIsSimilarMatch(_clip('a', 'Café menu'), 'cafe'),
        isFalse,
      );
    });

    test('a clip missing a searched word is a similar result', () {
      expect(
        historyClipIsSimilarMatch(_clip('a', 'Invoice paid'), 'zzq-94631'),
        isTrue,
      );
      expect(
        historyClipIsSimilarMatch(_clip('a', 'Invoice paid'), 'invoice late'),
        isTrue,
      );
    });

    test('a clip whose text cannot decide is never called similar', () {
      expect(
        historyClipIsSimilarMatch(
          _clip('a', 'Invoice', truncated: true),
          'zzq',
        ),
        isFalse,
      );
      expect(
        historyClipIsSimilarMatch(
          _clip('a', '', contentType: 'image/png'),
          'zzq',
        ),
        isFalse,
      );
      expect(historyClipIsSimilarMatch(_clip('a', 'Invoice'), '  '), isFalse);
    });
  });

  group('historyListRows with a similar search', () {
    List<String> rows(List<HistoryClip> clips, {String? initial}) => [
      for (final row in historyListRows(
        clips,
        sort: HistorySort.relevance,
        now: DateTime(2026, 1, 3),
        isSectionCollapsed: (_) => false,
        initialSectionKey: initial,
        similarTo: 'zzq',
      ))
        switch (row) {
          HistorySectionRow(:final section) => 'band:${section.key}',
          HistoryClipRow(:final clip) => clip.id,
        },
    ];

    test('puts one band before the first similar clip', () {
      expect(
        rows([
          _clip('exact', 'zzq token'),
          _clip('near1', 'Invoice'),
          _clip('near2', 'Receipt'),
        ]),
        ['exact', 'band:similar', 'near1', 'near2'],
      );
    });

    test('a page continuing the similar group does not repeat the band', () {
      expect(rows([_clip('near', 'Invoice')], initial: 'similar'), ['near']);
      expect(
        historyRelevanceSectionKey([_clip('near', 'Invoice')], 'zzq'),
        'similar',
      );
      expect(
        historyRelevanceSectionKey([_clip('exact', 'zzq')], 'zzq'),
        isNull,
      );
    });

    test(
      'keeps pinned clips in their own group and ignores them for the band',
      () {
        expect(
          rows([_clip('pin', 'Invoice', pinned: true), _clip('exact', 'zzq')]),
          ['band:pinned', 'pin', 'exact'],
        );
      },
    );
  });
}
