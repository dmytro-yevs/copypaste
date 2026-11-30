import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../l10n/l10n.dart';
import '../../../modules/controller/module_view_services.dart';
import '../../../modules/controller/modules_controller.dart';
import '../../../modules/view/modules_settings_view.dart';
import '../../controller/settings_navigation_state.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';

/// Installed modules; listed only with [modules].
class ModulesSettingsSection extends BuiltInSettingsSection {
  const ModulesSettingsSection({
    required super.keys,
    required this.services,
    this.modules,
  });

  static const _modules = 'result-modules';

  final ModulesController? modules;
  final ModuleViewServices services;

  @override
  SettingsSectionId get id => SettingsSectionId.modules;

  @override
  bool isAvailable({required bool hasContributions}) => modules != null;

  /// Module views may hold input.
  @override
  bool get holdsInput => true;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) => [
    if (modules != null)
      SettingsSearchTarget(
        id: _modules,
        section: id,
        label: context.l10n.settingsSectionModules,
        description: context.l10n.settingsModulesSearchDescription,
        keywords: context.l10n.settingsModulesKeywords,
        targetKey: sectionKey,
      ),
  ];

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) => SettingsSection(
    key: sectionKey,
    title: context.l10n.settingsSectionModules,
    showHeading: showHeading,
    icon: id.icon,
    groupContent: false,
    description: context.l10n.settingsModulesDescription,
    children: [ModulesSettingsView(controller: modules!, services: services)],
  );
}
