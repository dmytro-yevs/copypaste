import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../l10n/l10n.dart';
import '../../../platform/desktop/global_shortcut.dart';
import '../../../shared/setup_setting_row.dart';

/// Teaches the shortcut that opens Quick Paste; it is changed in Settings.
class QuickPasteShortcutRow extends StatelessWidget {
  const QuickPasteShortcutRow({super.key, required this.shortcut});

  final DesktopShortcut shortcut;

  @override
  Widget build(BuildContext context) => SetupSettingRow(
    icon: LucideIcons.command,
    title: context.l10n.settingsQuickPasteShortcutTitle,
    description: context.l10n.onboardingQuickPasteShortcutDescription,
    action: KeyboardDisplay(keys: shortcut.displayKeys),
  );
}
