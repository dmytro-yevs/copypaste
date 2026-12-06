import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/shell/keyboard_shortcuts.dart';
import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/desktop/global_shortcut.dart';
import '../../controller/quick_paste_settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/desktop_presence.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import '../shortcut_recorder.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// The shortcuts reference and global shortcuts; feature contributions add
/// their own rows below.
class ShortcutsSettingsSection extends BuiltInSettingsSection {
  const ShortcutsSettingsSection({required super.keys, this.quickPaste});

  static const _quickPasteShortcut = 'result-quick-paste-shortcut';
  static const _reference = 'result-keyboard-shortcuts';

  final QuickPasteSettingsController? quickPaste;

  @override
  SettingsSectionId get id => SettingsSectionId.shortcuts;

  /// Recording a shortcut is input.
  @override
  bool get holdsInput => true;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      target(
        _reference,
        label: l10n.shortcutsTitle,
        description: l10n.shortcutsSettingDescription,
      ),
      if (quickPaste != null)
        target(
          _quickPasteShortcut,
          label: l10n.settingsQuickPasteShortcutTitle,
          description: l10n.settingsQuickPasteShortcutSearchDescription,
          keywords: l10n.settingsQuickPasteShortcutKeywords,
        ),
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) => _ShortcutsView(
    key: sectionKey,
    quickPaste: quickPaste,
    showHeading: showHeading,
    quickPasteShortcutKey: keys[_quickPasteShortcut],
    quickPasteShortcutHighlighted: scope.isHighlighted(_quickPasteShortcut),
    referenceKey: keys[_reference],
    referenceHighlighted: scope.isHighlighted(_reference),
  );
}

class _ShortcutsView extends StatelessWidget {
  const _ShortcutsView({
    super.key,
    required this.quickPaste,
    required this.showHeading,
    required this.quickPasteShortcutKey,
    required this.quickPasteShortcutHighlighted,
    required this.referenceKey,
    required this.referenceHighlighted,
  });

  final QuickPasteSettingsController? quickPaste;
  final bool showHeading;
  final Key quickPasteShortcutKey;
  final bool quickPasteShortcutHighlighted;
  final Key referenceKey;
  final bool referenceHighlighted;

  @override
  Widget build(BuildContext context) {
    final controller = quickPaste;
    return AnimatedBuilder(
      animation: controller ?? const AlwaysStoppedAnimation<void>(null),
      builder: (context, _) => SettingsSection(
        showHeading: showHeading,
        icon: SettingsSectionId.shortcuts.icon,
        title: SettingsSectionId.shortcuts.label,
        description: SettingsSectionId.shortcuts.description,
        children: [
          SettingRow(
            key: referenceKey,
            highlighted: referenceHighlighted,
            title: context.l10n.shortcutsTitle,
            description: context.l10n.shortcutsSettingDescription,
            trailing: Button.outline(
              key: const ValueKey<String>('settings-keyboard-shortcuts'),
              style: AppTheme.controlButtonStyle(const ButtonStyle.outline()),
              onPressed: () => unawaited(
                showKeyboardShortcuts(
                  context,
                  quickPaste: quickPasteShortcutKeys(controller),
                ),
              ),
              leading: const AppIconFrame(child: Icon(LucideIcons.keyboard)),
              child: Text(context.l10n.shortcutsShowAction),
            ),
          ),
          if (controller != null && controller.supported)
            SettingRow(
              key: quickPasteShortcutKey,
              highlighted: quickPasteShortcutHighlighted,
              title: context.l10n.settingsQuickPasteShortcutTitle,
              description: switch (controller.registeredShortcutDescription) {
                final shortcut? =>
                  context.l10n.settingsQuickPasteRegisteredShortcut(shortcut),
                null => context.l10n.settingsQuickPasteShortcutDescription,
              },
              status: switch (controller.shortcutRefusal) {
                final refusal? => SettingWarning(
                  key: const ValueKey<String>('quick-paste-shortcut-refused'),
                  message: _refusalMessage(context, refusal),
                ),
                null => null,
              },
              trailing: ShortcutToggle(
                key: const ValueKey<String>('quick-paste-shortcut-enabled'),
                enabled: controller.shortcutEnabled,
                onChanged: controller.busy
                    ? null
                    : (value) =>
                          unawaited(controller.setShortcutEnabled(value)),
                recorder: ShortcutRecorder(
                  shortcut: controller.shortcut,
                  enabled: !controller.busy && controller.shortcutEnabled,
                  onBeginRecording: controller.beginShortcutRecording,
                  onCancelRecording: controller.cancelShortcutRecording,
                  onRecorded: controller.setShortcut,
                  onReset: controller.resetShortcut,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _refusalMessage(
    BuildContext context,
    DesktopShortcutRefusal refusal,
  ) => switch (refusal.reason) {
    DesktopShortcutRefusalReason.inUse =>
      context.l10n.settingsQuickPasteShortcutInUse(
        DesktopPresence.shortcutText(refusal.shortcut.displayKeys),
      ),
    DesktopShortcutRefusalReason.rejected =>
      context.l10n.settingsRuntimeShortcutRegisterFailed,
  };
}
