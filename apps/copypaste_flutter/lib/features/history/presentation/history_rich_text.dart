import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../models/history_models.dart';

/// Holds the span of the formatted form shown, for the lifetime of its owner.
/// Runs match by identity: a reloaded clip brings a new list.
class HistoryRichTextMemo {
  List<HistoryRichRun>? _runs;
  ThemeData? _theme;
  TextSpan? _span;

  TextSpan span(List<HistoryRichRun> runs, ThemeData theme) {
    final cached = _span;
    if (cached != null && identical(_runs, runs) && _theme == theme) {
      return cached;
    }
    final span = TextSpan(
      children: [
        for (final run in runs)
          TextSpan(text: run.text, style: _style(run, theme)),
      ],
    );
    _runs = runs;
    _theme = theme;
    _span = span;
    return span;
  }

  void clear() {
    _runs = null;
    _theme = null;
    _span = null;
  }
}

/// The look of one run in the shared typography. A link is marked but not
/// followed: the preview carries no target.
TextStyle? _style(HistoryRichRun run, ThemeData theme) {
  final typography = theme.typography;
  TextStyle? style;
  TextStyle merge(TextStyle next) => style?.merge(next) ?? next;
  if (run.heading > 0) {
    style = merge(
      run.heading <= 2
          ? typography.large.merge(typography.semiBold)
          : typography.semiBold,
    );
  }
  if (run.bold) style = merge(typography.bold);
  if (run.italic) style = merge(typography.italic);
  if (run.code) style = merge(typography.mono);
  if (run.link) style = merge(TextStyle(color: theme.colorScheme.primary));
  final decorations = [
    if (run.underline || run.link) TextDecoration.underline,
    if (run.strike) TextDecoration.lineThrough,
  ];
  if (decorations.isNotEmpty) {
    style = merge(TextStyle(decoration: TextDecoration.combine(decorations)));
  }
  return style;
}
