import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_icon_frame.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../models/content_rule_models.dart';
import '../presentation/rule_messages.dart';

/// Explains how rules treated a sample or a clip: each evaluated rule with
/// its conditions (matched, not matched or unknown), then the combined
/// result. Used by the rule tester and the History inspector.
class RuleTracePanel extends StatelessWidget {
  const RuleTracePanel({
    super.key,
    required this.trace,
    this.options = const RuleOptions(),
    this.conditionLabel,
    this.transformedOutput,
    this.sample,
  });

  final RuleTrace trace;

  /// Names for the tags and transforms the result lists.
  final RuleOptions options;

  /// Describes condition [index] of rule [ruleId]; null shows its number.
  final String? Function(String ruleId, int index)? conditionLabel;

  /// The sample after the rules' transforms, when it can be shown.
  final String? transformedOutput;

  /// The tested text; its parts that conditions matched are highlighted.
  final String? sample;

  /// Where a rule's name starts, past its result icon; the lines nested
  /// under the rule start there too.
  static const _nestedInset = AppIconSize.sm + AppSpacing.sm;

  /// Lines of the sample or the output shown before an ellipsis.
  static const _textLines = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      key: const ValueKey('rule-trace-panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trace.steps.isEmpty)
          Text(l10n.rulesTraceNoRules).small().muted()
        else
          for (final step in trace.steps) ...[
            _step(context, step),
            const Gap(AppSpacing.sm),
          ],
        if (sample case final text? when trace.matches.isNotEmpty) ...[
          Text(l10n.rulesTraceMatches).small().medium(),
          const Gap(AppSpacing.xs),
          _textCard(
            Text.rich(
              TextSpan(children: _highlighted(context, text)),
              key: const ValueKey('rule-trace-matches'),
              maxLines: _textLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const Gap(AppSpacing.sm),
        ],
        const Gap(AppSpacing.sm),
        Text(l10n.rulesTraceOutcomeTitle).small().medium(),
        const Gap(AppSpacing.xs),
        ..._outcome(context),
      ],
    );
  }

  /// [text] with the parts the trace matched highlighted.
  List<TextSpan> _highlighted(BuildContext context, String text) {
    final spans = <TextSpan>[];
    var shown = 0;
    for (final range in trace.matches) {
      final start = range.start.clamp(shown, text.length);
      final end = range.end.clamp(start, text.length);
      if (start > shown) {
        spans.add(TextSpan(text: text.substring(shown, start)));
      }
      if (end > start) {
        spans.add(
          TextSpan(
            text: text.substring(start, end),
            style: AppTheme.textHighlight(context),
          ),
        );
      }
      shown = end;
    }
    if (shown < text.length) spans.add(TextSpan(text: text.substring(shown)));
    return spans;
  }

  Widget _textCard(Widget text) => Card(
    theme: AppTheme.settingsGroupCardTheme,
    padding: const EdgeInsets.all(AppSpacing.md),
    child: text.small(),
  );

  Widget _resultLine(
    BuildContext context,
    RuleTraceResult result,
    String label, {
    String? detail,
  }) {
    final l10n = context.l10n;
    final tone = switch (result) {
      RuleTraceResult.matched => AppStatusTone.success,
      RuleTraceResult.error => AppStatusTone.error,
      RuleTraceResult.unknown => AppStatusTone.warning,
      _ => AppStatusTone.muted,
    };
    final state = l10n.ruleTraceResult(result);
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconFrame(
            size: AppIconSize.sm,
            child: Icon(
              RuleIcons.result(result),
              size: AppIconSize.sm,
              color: AppTheme.statusColor(context, tone),
            ),
          ),
          const Gap(AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.rulesTraceLine(label, state)).small(),
                if (detail != null) Text(detail).xSmall().muted(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _step(BuildContext context, RuleTraceStep step) {
    final l10n = context.l10n;
    final name = l10n.ruleName(step.ruleName);
    return Card(
      theme: AppTheme.settingsGroupCardTheme,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _resultLine(
            context,
            step.result,
            name,
            detail: step.result == RuleTraceResult.error
                ? l10n.rulesTraceRuleError
                : null,
          ),
          for (final condition in step.conditions)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: _nestedInset,
                top: AppSpacing.xs,
              ),
              child: _resultLine(
                context,
                condition.result,
                conditionLabel?.call(step.ruleId, condition.index) ??
                    l10n.rulesTraceCondition(condition.index + 1),
                detail: condition.result == RuleTraceResult.unknown
                    ? l10n.rulesTraceUnknownReason
                    : null,
              ),
            ),
          if (step.actions.isNotEmpty) ...[
            const Gap(AppSpacing.xs),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: _nestedInset),
              child: Text(
                l10n.joinList(step.actions.map(l10n.rulesActionType)),
              ).xSmall().muted(),
            ),
          ],
          if (step.stopped) ...[
            const Gap(AppSpacing.xs),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: _nestedInset),
              child: Text(l10n.rulesTraceStopped).xSmall().muted(),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _outcome(BuildContext context) {
    final l10n = context.l10n;
    if (trace.noEffect) return [Text(l10n.rulesTraceNoEffect).small().muted()];
    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          AppIconFrame(
            size: AppIconSize.sm,
            child: Icon(icon, size: AppIconSize.sm),
          ),
          const Gap(AppSpacing.sm),
          Expanded(child: Text(text).small()),
        ],
      ),
    );
    return [
      if (trace.skipped)
        line(RuleIcons.action(RuleActionType.dontSave), l10n.rulesTraceSkipped),
      if (trace.secret)
        line(
          RuleIcons.action(RuleActionType.markSecret),
          l10n.rulesTraceSecret,
        ),
      if (trace.hiddenFromIntegrations)
        line(
          RuleIcons.action(RuleActionType.hideFromIntegrations),
          l10n.rulesTraceHidden,
        ),
      if (trace.expiresAfter case final expiry?)
        line(
          RuleIcons.action(RuleActionType.deleteAfter),
          l10n.rulesTraceExpires(l10n.ruleDuration(expiry)),
        ),
      if (trace.tagIds.isNotEmpty)
        line(
          RuleIcons.action(RuleActionType.addTags),
          l10n.rulesTraceTags(
            l10n.joinList(trace.tagIds.map((id) => options.tagName(id) ?? id)),
          ),
        ),
      if (trace.transformIds.isNotEmpty)
        line(
          RuleIcons.action(RuleActionType.transform),
          l10n.rulesTraceTransforms(
            l10n.joinList(
              trace.transformIds.map((id) => options.transform(id)?.name ?? id),
            ),
          ),
        ),
      if (transformedOutput case final output?) ...[
        const Gap(AppSpacing.xs),
        Text(l10n.rulesTraceOutput).small().medium(),
        const Gap(AppSpacing.xs),
        _textCard(
          Text(
            output,
            key: const ValueKey('rule-trace-output'),
            maxLines: _textLines,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    ];
  }
}
