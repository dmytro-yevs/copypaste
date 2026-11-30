import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_accent.dart';
import '../../../../app/theme/app_appearance.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/window_material_controller.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/desktop/window_material.dart';
import '../../controller/settings_navigation_state.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';

/// Accent, theme and the window material; listed only with [appearance].
class AppearanceSettingsSection extends BuiltInSettingsSection {
  const AppearanceSettingsSection({
    required super.keys,
    this.appearance,
    this.windowMaterial,
  });

  static const _accent = 'result-accent';
  static const _themeMode = 'result-theme-mode';
  static const _windowGlass = 'result-window-glass';

  /// The theme mode and accent of every window.
  final AppAppearance? appearance;
  final WindowMaterialController? windowMaterial;

  @override
  SettingsSectionId get id => SettingsSectionId.appearance;

  @override
  bool isAvailable({required bool hasContributions}) => appearance != null;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      if (appearance != null) ...[
        target(
          _accent,
          label: l10n.settingsAccentTitle,
          description: l10n.settingsAccentDescription,
          keywords: l10n.settingsAccentKeywords,
        ),
        target(
          _themeMode,
          label: l10n.settingsThemeTitle,
          description: l10n.settingsThemeDescription,
          keywords: l10n.settingsThemeKeywords,
        ),
      ],
      // Shown only where this window can show a system material.
      if (windowMaterial?.value.supported == true)
        target(
          _windowGlass,
          label: l10n.settingsWindowGlassTitle,
          description: l10n.settingsWindowGlassDescription,
        ),
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) => SettingsSection(
    key: sectionKey,
    title: context.l10n.settingsSectionAppearance,
    showHeading: showHeading,
    icon: id.icon,
    children: [
      if (appearance case final appearance?)
        ListenableBuilder(
          listenable: appearance,
          builder: (context, _) => SettingRow(
            key: keys[_accent],
            highlighted: scope.isHighlighted(_accent),
            title: context.l10n.settingsAccentTitle,
            description: context.l10n.settingsAccentDescription,
            trailing: Select<AppAccent>(
              key: const ValueKey('settings-accent'),
              value: appearance.accent.value,
              onChanged: (next) {
                if (next != null) unawaited(appearance.accent.set(next));
              },
              popup: SelectPopup<AppAccent>.noVirtualization(
                items: SelectItemList(
                  children: [
                    for (final option in AppAccent.values)
                      SelectItemButton<AppAccent>(
                        value: option,
                        child: _accentOption(context, appearance, option),
                      ),
                  ],
                ),
              ).call,
              itemBuilder: (context, selected) =>
                  _accentOption(context, appearance, selected),
            ),
          ),
        ),
      if (appearance?.themeMode case final themeMode?)
        ValueListenableBuilder<ThemeMode>(
          valueListenable: themeMode,
          builder: (context, mode, _) => SettingRow(
            key: keys[_themeMode],
            highlighted: scope.isHighlighted(_themeMode),
            title: context.l10n.settingsThemeTitle,
            trailing: Select<ThemeMode>(
              key: const ValueKey('settings-theme-mode'),
              value: mode,
              onChanged: (next) {
                if (next != null) unawaited(themeMode.set(next));
              },
              popup: SelectPopup<ThemeMode>.noVirtualization(
                items: SelectItemList(
                  children: [
                    for (final option in ThemeMode.values)
                      SelectItemButton<ThemeMode>(
                        value: option,
                        child: Text(_themeModeLabel(context, option)),
                      ),
                  ],
                ),
              ).call,
              itemBuilder: (context, selected) =>
                  Text(_themeModeLabel(context, selected)),
            ),
          ),
        ),
      if (windowMaterial case final material?)
        ValueListenableBuilder<WindowMaterialState>(
          valueListenable: material,
          builder: (context, state, _) => !state.supported
              ? const SizedBox.shrink()
              : ValueListenableBuilder<bool>(
                  valueListenable: material.preference,
                  builder: (context, enabled, _) => SettingRow(
                    key: keys[_windowGlass],
                    highlighted: scope.isHighlighted(_windowGlass),
                    title: context.l10n.settingsWindowGlassTitle,
                    description: context.l10n.settingsWindowGlassDescription,
                    trailing: Switch(
                      key: const ValueKey('settings-window-glass'),
                      value: enabled,
                      onChanged: (value) =>
                          unawaited(material.preference.set(value)),
                    ),
                  ),
                ),
        ),
    ],
  );

  static String _themeModeLabel(BuildContext context, ThemeMode mode) =>
      switch (mode) {
        ThemeMode.system => context.l10n.settingsThemeSystem,
        ThemeMode.light => context.l10n.settingsThemeLight,
        ThemeMode.dark => context.l10n.settingsThemeDark,
      };

  static Widget _accentOption(
    BuildContext context,
    AppAppearance appearance,
    AppAccent accent,
  ) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox.square(
        dimension: AppIconSize.statusIndicator,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: switch (accent) {
              AppAccent.system =>
                appearance.systemColor ?? AppTheme.navigationAccent,
              final preset => preset.color!,
            },
            shape: BoxShape.circle,
          ),
        ),
      ),
      const Gap(AppSpacing.sm),
      Text(_accentLabel(context, accent)),
    ],
  );

  static String _accentLabel(BuildContext context, AppAccent accent) {
    final l10n = context.l10n;
    return switch (accent) {
      AppAccent.system => l10n.settingsAccentSystem,
      AppAccent.standard => l10n.settingsAccentStandard,
      AppAccent.purple => l10n.settingsAccentPurple,
      AppAccent.pink => l10n.settingsAccentPink,
      AppAccent.red => l10n.settingsAccentRed,
      AppAccent.orange => l10n.settingsAccentOrange,
      AppAccent.yellow => l10n.settingsAccentYellow,
      AppAccent.green => l10n.settingsAccentGreen,
      AppAccent.teal => l10n.settingsAccentTeal,
      AppAccent.graphite => l10n.settingsAccentGraphite,
    };
  }
}
