import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../features/history/controller/history_controller.dart';
import '../../features/history/models/history_models.dart';
import '../../features/history/view/history_clip_menu.dart';
import '../../features/settings/controller/quick_paste_settings_controller.dart';
import '../../features/settings/controller/settings_controller.dart';
import '../../features/settings/models/settings_models.dart';
import '../../l10n/l10n.dart';
import '../../platform/capture/capture_control_state.dart';
import '../../platform/macos/macos_menu_commands.dart';
import '../../platform/update/project_pages.dart';
import '../navigation/navigation.dart';
import '../theme/app_motion.dart';
import '../theme/app_overlays.dart';
import '../theme/app_toast.dart';
import 'keyboard_shortcuts.dart';

/// Carries out the commands of the macOS menu bar and keeps its items in
/// step with the app; on other platforms it only shows [child].
class AppMenuCommands extends StatefulWidget {
  const AppMenuCommands({
    super.key,
    required this.navigation,
    this.history,
    this.settings,
    this.quickPaste,
    this.onOpenQuickPaste,
    this.projectPages = const ProjectPages(),
    this.menu = const MacosMenuCommands(),
    required this.child,
  });

  final AppNavigationController navigation;
  final HistoryController? history;
  final SettingsController? settings;
  final QuickPasteSettingsController? quickPaste;
  final Future<void> Function()? onOpenQuickPaste;
  final ProjectPages projectPages;
  final MacosMenuCommands menu;
  final Widget child;

  @override
  State<AppMenuCommands> createState() => _AppMenuCommandsState();
}

class _AppMenuCommandsState extends State<AppMenuCommands> {
  Listenable? _listening;
  MenuCommandState? _shown;
  bool _shortcutsOpen = false;

  static bool get _hasMenuBar => defaultTargetPlatform == TargetPlatform.macOS;

  @override
  void initState() {
    super.initState();
    if (!_hasMenuBar) return;
    widget.menu.setHandler(_perform);
    _listen();
  }

  @override
  void didUpdateWidget(AppMenuCommands oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_hasMenuBar) return;
    if (oldWidget.menu != widget.menu) {
      oldWidget.menu.setHandler(null);
      widget.menu.setHandler(_perform);
      _shown = null;
    }
    if (oldWidget.history != widget.history ||
        oldWidget.settings != widget.settings ||
        _shown == null) {
      _listen();
    }
  }

  @override
  void dispose() {
    _listening?.removeListener(_sync);
    if (_hasMenuBar) widget.menu.setHandler(null);
    super.dispose();
  }

  void _listen() {
    _listening?.removeListener(_sync);
    _listening = Listenable.merge([widget.history, widget.settings])
      ..addListener(_sync);
    _sync();
  }

  /// Sends the menu bar what its items show, only when that changed.
  void _sync() {
    final capture = widget.settings?.capture?.controlState;
    final history = widget.history;
    final state = (
      captureRunning:
          capture == null || capture == CaptureControlState.unavailable
          ? null
          : !capture.canResume,
      canTransform: _transformable != null,
      canCreateClip: history?.capabilities.edits != null,
    );
    if (state == _shown) return;
    _shown = state;
    unawaited(_send(state));
  }

  /// A state the menu bar did not take is sent again with the next change.
  Future<void> _send(MenuCommandState state) async {
    if (!await widget.menu.update(state) && _shown == state) _shown = null;
  }

  /// The selected clip, while it can be transformed.
  _ClipTarget? get _transformable {
    final history = widget.history;
    final clip = history?.selection.selectedClip;
    if (history == null || clip == null) return null;
    return historyClipActions(
          history,
          clip,
        ).contains(HistoryClipAction.transform)
        ? (history: history, clip: clip)
        : null;
  }

  /// A dialog in front owns the window; commands that act behind it wait.
  bool get _modal => Navigator.of(context, rootNavigator: true).canPop();

  /// Whether a new drawer may open: one that holds work is never replaced.
  bool get _drawerFree => !_modal && AppOverlays.drawerPassiveOf(context);

  /// Where history drawers and dialogs open: inside the shell's body.
  BuildContext? get _body => widget.navigation.navigatorKey.currentContext;

  void _perform(MenuCommand command) {
    if (!mounted) return;
    final navigation = widget.navigation;
    switch (command) {
      case MenuCommand.history:
        _show(AppDestination.history);
      case MenuCommand.devices:
        _show(AppDestination.devices);
      case MenuCommand.settings:
        _show(AppDestination.settings);
      case MenuCommand.newClip:
        final history = widget.history;
        if (!_drawerFree || history == null) return;
        navigation.selectDestination(AppDestination.history);
        if (_body case final body?) {
          unawaited(showHistoryNewClipDrawer(body, controller: history));
        }
      case MenuCommand.transform:
        final target = _transformable;
        if (!_drawerFree || target == null) return;
        navigation.selectDestination(AppDestination.history);
        if (_body case final body?) {
          unawaited(
            runHistoryClipAction(
              body,
              controller: target.history,
              clip: target.clip,
              action: HistoryClipAction.transform,
            ),
          );
        }
      case MenuCommand.quickPaste:
        unawaited(widget.onOpenQuickPaste?.call());
      case MenuCommand.toggleCapture:
        final settings = widget.settings;
        if (settings != null &&
            settings.capture != null &&
            settings.canStart(SettingsOperation.capture)) {
          unawaited(settings.toggleCapture());
        }
      case MenuCommand.keyboardShortcuts:
        unawaited(_showShortcuts());
      case MenuCommand.documentation:
        unawaited(_openPage(widget.projectPages.openDocumentation));
      case MenuCommand.whatsNew:
        unawaited(_openPage(widget.projectPages.openReleaseNotes));
      case MenuCommand.reportProblem:
        unawaited(_openPage(widget.projectPages.reportProblem));
    }
  }

  void _show(AppDestination destination) {
    if (_modal) return;
    unawaited(
      widget.navigation.activateDestination(
        destination,
        disableAnimations: AppMotion.reducedMotionOf(context),
      ),
    );
  }

  Future<void> _showShortcuts() async {
    if (_shortcutsOpen) return;
    _shortcutsOpen = true;
    try {
      await showKeyboardShortcuts(
        context,
        quickPaste: quickPasteShortcutKeys(widget.quickPaste),
      );
    } finally {
      _shortcutsOpen = false;
    }
  }

  Future<void> _openPage(Future<void> Function() open) async {
    try {
      await open();
    } on PlatformException {
      if (!mounted) return;
      AppToast.show(
        context,
        title: context.l10n.settingsPageOpenFailed,
        tone: AppToastTone.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

typedef _ClipTarget = ({HistoryController history, HistoryClip clip});
