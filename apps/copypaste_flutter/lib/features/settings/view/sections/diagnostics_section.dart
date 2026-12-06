import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/recent_problems.dart';
import '../../../../shared/state_view.dart';
import '../../../../shared/system_date_time.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/settings_models.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// The runtime log level and the failures reported since start, above the
/// log the Diagnostics contribution shows. The section is listed only with
/// that contribution.
class DiagnosticsSettingsSection extends BuiltInSettingsSection {
  DiagnosticsSettingsSection({
    required super.keys,
    required this.controller,
    RecentProblems? problems,
  }) : problems = problems ?? RecentProblems.instance;

  static const _logLevel = 'result-log-level';
  static const _tooLarge = 'result-too-large-copies';
  static const _recentProblems = 'result-recent-problems';

  final SettingsController controller;
  final RecentProblems problems;

  @override
  SettingsSectionId get id => SettingsSectionId.diagnostics;

  @override
  bool isAvailable({required bool hasContributions}) => hasContributions;

  @override
  bool get sharesFrameWithContributions => true;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) => [
    target(
      _logLevel,
      label: context.l10n.diagnosticsLogLevelTitle,
      description: context.l10n.diagnosticsLogLevelDescription,
    ),
    if (controller.capture != null)
      target(
        _tooLarge,
        label: context.l10n.diagnosticsTooLargeTitle,
        description: context.l10n.diagnosticsTooLargeDescription,
      ),
    target(
      _recentProblems,
      label: context.l10n.diagnosticsRecentProblemsTitle,
      description: context.l10n.diagnosticsRecentProblemsDescription,
    ),
  ];

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) {
    final settings = controller.settings;
    if (settings == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    String label(RuntimeLogLevel level) => switch (level) {
      RuntimeLogLevel.error => l10n.diagnosticsLevelError,
      RuntimeLogLevel.warning => l10n.diagnosticsLevelWarning,
      RuntimeLogLevel.info => l10n.diagnosticsLevelInfo,
      RuntimeLogLevel.debug => l10n.diagnosticsLevelDebug,
    };
    final logLevel = SettingsGroup(
      children: [
        SettingRow(
          key: keys[_logLevel],
          highlighted: scope.isHighlighted(_logLevel),
          title: l10n.diagnosticsLogLevelTitle,
          description: l10n.diagnosticsLogLevelDescription,
          trailing: Select<RuntimeLogLevel>(
            key: const ValueKey('settings-log-level'),
            value: settings.logLevel,
            onChanged: canChangeSetting(controller, SettingsOperation.logLevel)
                ? (next) {
                    if (next != null) {
                      unawaited(controller.setLogLevel(next));
                    }
                  }
                : null,
            popup: SelectPopup<RuntimeLogLevel>.noVirtualization(
              items: SelectItemList(
                children: [
                  for (final level in RuntimeLogLevel.values)
                    SelectItemButton<RuntimeLogLevel>(
                      value: level,
                      child: Text(label(level)),
                    ),
                ],
              ),
            ).call,
            itemBuilder: (context, level) => Text(label(level)),
          ),
        ),
        if (controller.capture case final capture?)
          SettingRow(
            key: keys[_tooLarge],
            highlighted: scope.isHighlighted(_tooLarge),
            title: l10n.diagnosticsTooLargeTitle,
            description: l10n.diagnosticsTooLargeDescription,
            trailing: Text(
              '${capture.rejectedTooLarge}',
              key: const ValueKey('settings-too-large-copies'),
            ),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        logLevel,
        const Gap(AppSpacing.xxxl),
        ListenableBuilder(
          listenable: problems,
          builder: (context, _) => _recentProblemsGroup(context, scope),
        ),
      ],
    );
  }

  Widget _recentProblemsGroup(
    BuildContext context,
    SettingsSectionScope scope,
  ) {
    final l10n = context.l10n;
    final entries = problems.entries;
    return SettingsGroup(
      key: keys[_recentProblems],
      children: [
        SettingRow(
          highlighted: scope.isHighlighted(_recentProblems),
          title: l10n.diagnosticsRecentProblemsTitle,
          description: l10n.diagnosticsRecentProblemsDescription,
          trailing: Button.secondary(
            key: const ValueKey('settings-recent-problems-clear'),
            style: AppTheme.controlButtonStyle(const ButtonStyle.secondary()),
            onPressed: entries.isEmpty ? null : problems.clear,
            child: Text(l10n.commonClear),
          ),
        ),
        if (entries.isEmpty)
          StateView.empty(
            key: const ValueKey('settings-recent-problems-empty'),
            compact: true,
            icon: LucideIcons.circleCheck,
            title: l10n.diagnosticsRecentProblemsEmpty,
          )
        else
          for (final entry in entries)
            SettingRow(
              title: entry.title,
              description: entry.message,
              trailing: Text(formatSystemRecentTime(context, entry.at)).muted(),
            ),
      ],
    );
  }
}
