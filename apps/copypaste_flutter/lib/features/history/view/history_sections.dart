import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/presentation/history_search_match.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/shared/system_date_time.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

/// Rows sit inside the list's focus-ring inset with the shared row gap below.
const historyRowPadding = EdgeInsets.fromLTRB(
  AppTheme.focusRingInset,
  0,
  AppTheme.focusRingInset,
  AppSpacing.sm,
);

/// A row of the History list: a group header or a clip.
sealed class HistoryListRow {
  const HistoryListRow();
}

class HistorySectionRow extends HistoryListRow {
  const HistorySectionRow(this.section);

  final HistorySection section;
}

class HistoryClipRow extends HistoryListRow {
  const HistoryClipRow(this.clip);

  final HistoryClip clip;
}

enum HistorySectionKind { pinned, similar, today, yesterday, date }

/// A History group: the pinned clips, the similar search results or one
/// local calendar day.
class HistorySection {
  const HistorySection(this.kind, {this.date});

  final HistorySectionKind kind;
  final DateTime? date;

  String get key => switch (kind) {
    HistorySectionKind.pinned => 'pinned',
    HistorySectionKind.similar => 'similar',
    HistorySectionKind.today => 'today',
    HistorySectionKind.yesterday => 'yesterday',
    HistorySectionKind.date =>
      'date-${date!.toIso8601String().split('T').first}',
  };

  String label(BuildContext context) => switch (kind) {
    HistorySectionKind.pinned => context.l10n.historySectionPinned,
    HistorySectionKind.similar => context.l10n.historySectionSimilar,
    HistorySectionKind.today => context.l10n.historySectionToday,
    HistorySectionKind.yesterday => context.l10n.historySectionYesterday,
    HistorySectionKind.date => formatSystemDate(context, date!),
  };

  /// Whether the band folds its group. Similar results stay listed, so
  /// keyboard navigation never lands on a hidden row.
  bool get collapsible => kind != HistorySectionKind.similar;

  /// The exact number of clips in the group; null while it is not known.
  int? count(HistoryGroupCounts? counts) => switch (kind) {
    HistorySectionKind.pinned => counts?.pinned,
    HistorySectionKind.similar => null,
    _ => date == null ? null : counts?.day(date!),
  };

  /// The calendar date behind a relative day label.
  String? detail(BuildContext context) => switch (kind) {
    HistorySectionKind.today ||
    HistorySectionKind.yesterday => formatSystemWeekdayDate(context, date!),
    HistorySectionKind.pinned ||
    HistorySectionKind.similar ||
    HistorySectionKind.date => null,
  };
}

/// The band that opens a History group and collapses it.
class HistorySectionHeader extends StatelessWidget {
  const HistorySectionHeader({
    super.key,
    required this.section,
    required this.collapsed,
    required this.onToggle,
    this.count,
  });

  final HistorySection section;
  final int? count;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final label = section.label(context);
    if (!section.collapsible) {
      return Padding(
        padding: historyRowPadding,
        child: Semantics(
          header: true,
          label: label,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                key: ValueKey<String>('history-section-${section.key}'),
                spacing: AppSpacing.sm,
                children: [
                  const AppIconFrame(
                    size: AppIconSize.sm,
                    child: Icon(LucideIcons.sparkles, size: AppIconSize.sm),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      style: AppTheme.historySectionTextStyle(
                        context,
                        emphasized: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final detail = section.detail(context);
    final count = switch (this.count) {
      final count? => context.l10n.historySectionClipCount(count),
      null => null,
    };
    return Padding(
      padding: historyRowPadding,
      child: Semantics(
        header: true,
        button: true,
        expanded: !collapsed,
        label: context.l10n.joinList([label, ?detail, ?count]),
        child: Button.ghost(
          key: ValueKey<String>('history-section-${section.key}'),
          style: AppTheme.historySectionButtonStyle,
          onPressed: onToggle,
          child: ExcludeSemantics(
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                if (section.kind == HistorySectionKind.pinned)
                  const AppIconFrame(
                    size: AppIconSize.sm,
                    child: Icon(LucideIcons.pin, size: AppIconSize.sm),
                  ),
                Expanded(
                  // The count, then the date, drops below the label before
                  // any of them wraps.
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    children: [
                      Text(
                        label,
                        style: AppTheme.historySectionTextStyle(
                          context,
                          emphasized: true,
                        ),
                      ),
                      if (detail != null)
                        Text(
                          detail,
                          style: AppTheme.historySectionTextStyle(
                            context,
                            emphasized: false,
                          ),
                        ),
                      if (count != null)
                        Text(
                          count,
                          key: ValueKey<String>(
                            'history-section-count-${section.key}',
                          ),
                          style: AppTheme.historySectionTextStyle(
                            context,
                            emphasized: false,
                          ),
                        ),
                    ],
                  ),
                ),
                AppIconFrame(
                  size: AppIconSize.sm,
                  child: Icon(
                    collapsed
                        ? LucideIcons.chevronRight
                        : LucideIcons.chevronDown,
                    size: AppIconSize.sm,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Whether [clip] is listed under a band that names its calendar day. The
/// pinned group and the relevance order have no such band.
bool historyRowHasDayBand(HistoryClip clip, HistorySort sort) =>
    !clip.pinned && sort != HistorySort.relevance;

/// The group key of the last unpinned clip of a relevance page: `similar`
/// when it is a similar result of [search], else null.
String? historyRelevanceSectionKey(List<HistoryClip>? items, String? search) {
  if (items == null || search == null) return null;
  final unpinned = items.where((item) => !item.pinned);
  return unpinned.isNotEmpty && historyClipIsSimilarMatch(unpinned.last, search)
      ? 'similar'
      : null;
}

/// The rows of one page of clips under their group headers. A page that
/// continues the group [initialSectionKey] does not repeat its header.
/// With [similarTo] set, relevance order puts a band before the clips that
/// do not contain the search words.
List<HistoryListRow> historyListRows(
  List<HistoryClip> items, {
  required HistorySort sort,
  required DateTime now,
  required bool Function(String) isSectionCollapsed,
  String? initialSectionKey,
  String? similarTo,
}) {
  final rows = <HistoryListRow>[];
  final pinned = items.where((item) => item.pinned);
  if (pinned.isNotEmpty) {
    if (initialSectionKey != 'pinned') {
      rows.add(
        const HistorySectionRow(HistorySection(HistorySectionKind.pinned)),
      );
    }
    if (!isSectionCollapsed('pinned')) {
      rows.addAll(pinned.map(HistoryClipRow.new));
    }
  }

  final unpinned = items.where((item) => !item.pinned).toList();
  if (sort == HistorySort.relevance) {
    var inSimilar = initialSectionKey == 'similar';
    for (final clip in unpinned) {
      if (!inSimilar && similarTo != null) {
        inSimilar = historyClipIsSimilarMatch(clip, similarTo);
        if (inSimilar) {
          rows.add(
            const HistorySectionRow(HistorySection(HistorySectionKind.similar)),
          );
        }
      }
      rows.add(HistoryClipRow(clip));
    }
    return rows;
  }

  unpinned.sort((left, right) {
    final byCreatedAt = left.createdAt.compareTo(right.createdAt);
    final byId = left.id.compareTo(right.id);
    return sort == HistorySort.newest
        ? (byCreatedAt != 0 ? -byCreatedAt : -byId)
        : (byCreatedAt != 0 ? byCreatedAt : byId);
  });

  final today = historyCalendarDay(now);
  String? previousSectionKey = initialSectionKey;
  for (final clip in unpinned) {
    final date = historyCalendarDay(clip.createdAt);
    final section = _dateSection(date, today: today);
    if (section.key != previousSectionKey) {
      rows.add(HistorySectionRow(section));
      previousSectionKey = section.key;
    }
    if (!isSectionCollapsed(section.key)) {
      rows.add(HistoryClipRow(clip));
    }
  }
  return rows;
}

HistorySection _dateSection(DateTime date, {required DateTime today}) {
  return switch (historyDateSectionKey(date, today)) {
    'today' => HistorySection(HistorySectionKind.today, date: date),
    'yesterday' => HistorySection(HistorySectionKind.yesterday, date: date),
    _ => HistorySection(HistorySectionKind.date, date: date),
  };
}
