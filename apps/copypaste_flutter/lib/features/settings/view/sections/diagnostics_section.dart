import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../l10n/l10n.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/settings_models.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// The runtime log level, above the log the Diagnostics contribution shows.
/// The section is listed only with that contribution.
class DiagnosticsSettingsSection extends BuiltInSettingsSection {
  const DiagnosticsSettingsSection({
    required super.keys,
    required this.controller,
  });

  static const _logLevel = 'result-log-level';
  static const _tooLarge = 'result-too-large-copies';

  final SettingsController controller;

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
    return SettingsGroup(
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
  }
}
