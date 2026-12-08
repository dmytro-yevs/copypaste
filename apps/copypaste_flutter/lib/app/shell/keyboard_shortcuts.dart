import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../features/settings/controller/quick_paste_settings_controller.dart';
import '../../l10n/l10n.dart';
import '../../platform/desktop/desktop_shortcuts.dart';
import '../navigation/app_destination.dart';
import '../theme/app_overlays.dart';
import '../theme/app_theme.dart';
import '../theme/app_tokens.dart';

/// One entry of the shortcuts reference: each combination does [label].
class AppShortcut {
  AppShortcut(
    this.label,
    List<ShortcutActivator> activators, {
    this.range = false,
  }) : combinations = [
         for (final activator in activators)
           shortcutActivatorToKeySet(activator),
       ];

  const AppShortcut.keys(this.label, this.combinations) : range = false;

  final String label;
  final List<List<LogicalKeyboardKey>> combinations;

  /// The combinations are the ends of a range, such as ⌘1 to ⌘9.
  final bool range;
}

typedef AppShortcutGroup = ({String title, List<AppShortcut> shortcuts});

/// Opens the shortcuts reference: F1, or the command key with slash.
List<SingleActivator> get keyboardShortcutsActivators => [
  const SingleActivator(LogicalKeyboardKey.f1, includeRepeats: false),
  desktopShortcut(LogicalKeyboardKey.slash),
];

/// The keys of the global shortcut that opens Quick Paste, while it is on.
List<LogicalKeyboardKey>? quickPasteShortcutKeys(
  QuickPasteSettingsController? quickPaste,
) => quickPaste != null && quickPaste.supported && quickPaste.shortcutEnabled
    ? quickPaste.shortcut.displayKeys
    : null;

/// Every keyboard shortcut of the main window and Quick Paste, as this
/// platform binds them. [quickPaste] is the global shortcut that opens Quick
/// Paste, when one is set.
List<AppShortcutGroup> appShortcutGroups(
  AppLocalizations l10n, {
  List<LogicalKeyboardKey>? quickPaste,
}) {
  final macOS = defaultTargetPlatform == TargetPlatform.macOS;
  SingleActivator key(LogicalKeyboardKey trigger, {bool shift = false}) =>
      SingleActivator(trigger, shift: shift);
  SingleActivator command(LogicalKeyboardKey trigger, {bool shift = false}) =>
      desktopShortcut(trigger, shift: shift);
  return [
    (
      title: l10n.settingsSectionGeneral,
      shortcuts: [
        for (final destination in appNavigationDestinations)
          AppShortcut(destination.label, [
            command(destination.shortcutKey),
            if (destination.destination == AppDestination.settings)
              command(LogicalKeyboardKey.comma),
          ]),
        AppShortcut(l10n.historySearch, [command(LogicalKeyboardKey.keyF)]),
        AppShortcut(l10n.historyNewClip, [command(LogicalKeyboardKey.keyN)]),
        AppShortcut(l10n.shortcutsRefresh, [
          command(LogicalKeyboardKey.keyR),
          if (!macOS) key(LogicalKeyboardKey.f5),
        ]),
        AppShortcut(l10n.commonBack, [
          macOS
              ? command(LogicalKeyboardKey.bracketLeft)
              : const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true),
        ]),
        AppShortcut(l10n.shortcutsCloseOverlay, [
          key(LogicalKeyboardKey.escape),
        ]),
        AppShortcut(l10n.shortcutsFullScreen, [
          macOS
              ? const SingleActivator(
                  LogicalKeyboardKey.keyF,
                  meta: true,
                  control: true,
                )
              : key(LogicalKeyboardKey.f11),
        ]),
        AppShortcut(l10n.shortcutsCloseWindow, [
          command(LogicalKeyboardKey.keyW),
        ]),
        AppShortcut(l10n.appQuit, [command(LogicalKeyboardKey.keyQ)]),
        AppShortcut(l10n.shortcutsTitle, keyboardShortcutsActivators),
      ],
    ),
    (
      title: l10n.appDestinationHistory,
      shortcuts: [
        AppShortcut(l10n.shortcutsMoveSelection, [
          key(LogicalKeyboardKey.arrowUp),
          key(LogicalKeyboardKey.arrowDown),
        ]),
        AppShortcut(l10n.shortcutsFirstLast, [
          key(LogicalKeyboardKey.home),
          key(LogicalKeyboardKey.end),
        ]),
        AppShortcut(l10n.shortcutsPage, [
          key(LogicalKeyboardKey.pageUp),
          key(LogicalKeyboardKey.pageDown),
        ]),
        AppShortcut(l10n.commonCopy, [command(LogicalKeyboardKey.keyC)]),
        AppShortcut(l10n.historyActionEdit, [command(LogicalKeyboardKey.keyE)]),
        AppShortcut(l10n.historyActionTransform, [
          command(LogicalKeyboardKey.keyT),
        ]),
        AppShortcut(l10n.historyActionAddToQueue, [
          command(LogicalKeyboardKey.keyQ, shift: true),
        ]),
        AppShortcut(l10n.commonDelete, [
          macOS
              ? command(LogicalKeyboardKey.backspace)
              : key(LogicalKeyboardKey.delete),
        ]),
        AppShortcut(l10n.shortcutsSelectAll, [
          command(LogicalKeyboardKey.keyA),
        ]),
        AppShortcut(l10n.historyBulkExit, [key(LogicalKeyboardKey.escape)]),
      ],
    ),
    (
      title: l10n.settingsSectionQuickPaste,
      shortcuts: [
        if (quickPaste != null)
          AppShortcut.keys(l10n.settingsQuickPasteShortcutTitle, [quickPaste]),
        AppShortcut(l10n.shortcutsMoveSelection, [
          key(LogicalKeyboardKey.arrowUp),
          key(LogicalKeyboardKey.arrowDown),
        ]),
        AppShortcut(l10n.shortcutsPage, [
          key(LogicalKeyboardKey.pageUp),
          key(LogicalKeyboardKey.pageDown),
        ]),
        AppShortcut(l10n.quickPasteHintPaste, [key(LogicalKeyboardKey.enter)]),
        AppShortcut(l10n.quickPasteHintPlainText, [
          key(LogicalKeyboardKey.enter, shift: true),
        ]),
        AppShortcut(l10n.shortcutsInvertPaste, [
          const SingleActivator(LogicalKeyboardKey.enter, alt: true),
        ]),
        AppShortcut(l10n.shortcutsPickClip, [
          command(LogicalKeyboardKey.digit1),
          command(LogicalKeyboardKey.digit9),
        ], range: true),
        AppShortcut(l10n.commonPin, [
          const SingleActivator(LogicalKeyboardKey.keyP, alt: true),
        ]),
        AppShortcut(l10n.historyActionAddToQueue, [
          command(LogicalKeyboardKey.keyQ, shift: true),
        ]),
        AppShortcut(l10n.commonDelete, [
          command(LogicalKeyboardKey.backspace, shift: true),
        ]),
        AppShortcut(l10n.quickPasteHintTransform, [
          command(LogicalKeyboardKey.keyT),
        ]),
        AppShortcut(l10n.shortcutsNextTab, [
          const SingleActivator(LogicalKeyboardKey.tab, control: true),
          const SingleActivator(
            LogicalKeyboardKey.tab,
            control: true,
            shift: true,
          ),
        ]),
        AppShortcut(l10n.historySearch, [command(LogicalKeyboardKey.keyF)]),
        AppShortcut(l10n.commonClose, [key(LogicalKeyboardKey.escape)]),
      ],
    ),
  ];
}

/// Shows the shortcuts reference over the window.
Future<void> showKeyboardShortcuts(
  BuildContext context, {
  List<LogicalKeyboardKey>? quickPaste,
}) {
  final groups = appShortcutGroups(context.l10n, quickPaste: quickPaste);
  return AppOverlays.showDialog<void>(
    context,
    builder: (dialogContext) => AppOverlays.alertDialog(
      icon: LucideIcons.keyboard,
      title: Text(dialogContext.l10n.shortcutsTitle),
      content: KeyboardShortcutDisplayMapper(
        builder: desktopKeyLegend,
        child: Column(
          key: const ValueKey<String>('keyboard-shortcuts'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, group) in groups.indexed) ...[
              Padding(
                padding: EdgeInsets.only(
                  top: index == 0 ? AppSpacing.sm : AppSpacing.xl,
                  bottom: AppSpacing.xs,
                ),
                child: Semantics(
                  header: true,
                  child: Text(group.title).semiBold().foreground(),
                ),
              ),
              for (final shortcut in group.shortcuts)
                _ShortcutRow(shortcut: shortcut),
            ],
          ],
        ),
      ),
      actions: [
        Button.primary(
          key: const ValueKey<String>('keyboard-shortcuts-close'),
          style: AppTheme.dialogButtonStyle(const ButtonStyle.primary()),
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(dialogContext.l10n.commonClose),
        ),
      ],
    ),
  );
}

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.shortcut});

  final AppShortcut shortcut;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(shortcut.label)),
          const Gap(AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (index, keys) in shortcut.combinations.indexed) ...[
                if (index > 0) Text(shortcut.range ? '–' : '/').muted(),
                KeyboardDisplay(keys: keys),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}
