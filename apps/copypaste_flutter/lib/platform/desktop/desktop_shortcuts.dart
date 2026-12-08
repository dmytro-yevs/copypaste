import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

bool get usesDesktopShortcuts => switch (defaultTargetPlatform) {
  TargetPlatform.macOS ||
  TargetPlatform.windows ||
  TargetPlatform.linux => true,
  _ => false,
};

SingleActivator desktopShortcut(LogicalKeyboardKey key, {bool shift = false}) =>
    SingleActivator(
      key,
      meta: defaultTargetPlatform == TargetPlatform.macOS,
      control: defaultTargetPlatform != TargetPlatform.macOS,
      shift: shift,
      includeRepeats: false,
    );

/// Reads as the platform writes it: ⌘1 on macOS, Ctrl+1 elsewhere.
String desktopShortcutLabel(LogicalKeyboardKey key) =>
    defaultTargetPlatform == TargetPlatform.macOS
    ? '⌘${key.keyLabel}'
    : 'Ctrl+${key.keyLabel}';

/// A key's legend as the platform writes it: glyphs on macOS, names
/// elsewhere. For `KeyboardShortcutDisplayMapper`.
Widget desktopKeyLegend(BuildContext context, LogicalKeyboardKey key) {
  final macOS = defaultTargetPlatform == TargetPlatform.macOS;
  return Text(switch (key) {
    LogicalKeyboardKey.enter => macOS ? '↵' : 'Enter',
    LogicalKeyboardKey.shift ||
    LogicalKeyboardKey.shiftLeft ||
    LogicalKeyboardKey.shiftRight => macOS ? '⇧' : 'Shift',
    LogicalKeyboardKey.alt ||
    LogicalKeyboardKey.altLeft ||
    LogicalKeyboardKey.altRight => macOS ? '⌥' : 'Alt',
    LogicalKeyboardKey.control ||
    LogicalKeyboardKey.controlLeft ||
    LogicalKeyboardKey.controlRight => macOS ? '⌃' : 'Ctrl',
    LogicalKeyboardKey.meta ||
    LogicalKeyboardKey.metaLeft ||
    LogicalKeyboardKey.metaRight => macOS ? '⌘' : 'Win',
    LogicalKeyboardKey.backspace => macOS ? '⌫' : 'Backspace',
    LogicalKeyboardKey.delete => macOS ? '⌦' : 'Delete',
    LogicalKeyboardKey.tab => macOS ? '⇥' : 'Tab',
    LogicalKeyboardKey.escape => 'Esc',
    LogicalKeyboardKey.arrowUp => '↑',
    LogicalKeyboardKey.arrowDown => '↓',
    LogicalKeyboardKey.arrowLeft => '←',
    LogicalKeyboardKey.arrowRight => '→',
    LogicalKeyboardKey.pageUp => 'PgUp',
    LogicalKeyboardKey.pageDown => 'PgDn',
    _ => key.keyLabel,
  });
}

Map<ShortcutActivator, VoidCallback> desktopWindowBindings({
  Future<void> Function()? onClose,
  Future<void> Function()? onQuit,
  Future<void> Function()? onToggleFullScreen,
}) => {
  if (usesDesktopShortcuts) ...{
    if (onClose != null)
      desktopShortcut(LogicalKeyboardKey.keyW): () => unawaited(onClose()),
    if (onQuit != null)
      desktopShortcut(LogicalKeyboardKey.keyQ): () => unawaited(onQuit()),
    if (onToggleFullScreen != null &&
        defaultTargetPlatform != TargetPlatform.macOS)
      const SingleActivator(
        LogicalKeyboardKey.f11,
        includeRepeats: false,
      ): () =>
          unawaited(onToggleFullScreen()),
  },
};

/// Refresh uses Cmd/Ctrl+R everywhere and the F5 convention off macOS.
Map<ShortcutActivator, VoidCallback> desktopRefreshBindings(
  VoidCallback onRefresh,
) => {
  if (usesDesktopShortcuts) ...{
    desktopShortcut(LogicalKeyboardKey.keyR): onRefresh,
    if (defaultTargetPlatform != TargetPlatform.macOS)
      const SingleActivator(LogicalKeyboardKey.f5, includeRepeats: false):
          onRefresh,
  },
};

/// Supplement Flutter's platform editing defaults only where a convention is
/// missing. EditableText/SelectableText retain ownership of the actual actions.
Map<ShortcutActivator, Intent> get desktopTextEditingShortcuts =>
    switch (defaultTargetPlatform) {
      TargetPlatform.macOS => const {
        SingleActivator(
          LogicalKeyboardKey.keyV,
          meta: true,
          alt: true,
          shift: true,
        ): PasteTextIntent(
          SelectionChangedCause.keyboard,
        ),
      },
      TargetPlatform.windows => const {
        SingleActivator(LogicalKeyboardKey.keyY, control: true): RedoTextIntent(
          SelectionChangedCause.keyboard,
        ),
        ..._plainTextPaste,
      },
      TargetPlatform.linux => _plainTextPaste,
      _ => const {},
    };

const _plainTextPaste = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.keyV, control: true, shift: true):
      PasteTextIntent(SelectionChangedCause.keyboard),
};
