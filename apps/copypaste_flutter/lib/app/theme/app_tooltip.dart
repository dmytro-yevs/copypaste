import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'app_motion.dart';

/// The application's tooltip: the stock tooltip surface with the stock
/// triggers, placed once when it opens.
///
/// The stock [Tooltip] follows its anchor by polling it on every frame, and
/// times its opening delay with an animation, so a resting pointer keeps the
/// whole window redrawing. A tooltip closes as soon as the pointer leaves its
/// anchor, so it never has to follow one, and a timer waits without frames.
///
/// Pressing or activating the control also closes its tooltip, which then
/// stays closed until the pointer leaves the control and comes back.
class AppTooltip extends StatefulWidget {
  const AppTooltip({super.key, required this.tooltip, required this.child});

  final WidgetBuilder tooltip;
  final Widget child;

  @override
  State<AppTooltip> createState() => _AppTooltipState();
}

class _AppTooltipState extends State<AppTooltip> {
  static final _activationKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
  };

  final _controller = OverlayController();
  Timer? _opening;

  /// The control was pressed or activated under a pointer that has not left
  /// it since.
  bool _dismissed = false;
  Offset? _exitedAt;

  @override
  void dispose() {
    _opening?.cancel();
    HardwareKeyboard.instance.removeHandler(_closeOnActivation);
    _controller.dispose();
    super.dispose();
  }

  void _enter() {
    if (_opening != null) return;
    _opening = Timer(AppMotion.tooltipDelay, _open);
    // The control consumes the keys that activate it, so they are watched
    // from here. Removing first keeps one handler when this runs again.
    HardwareKeyboard.instance
      ..removeHandler(_closeOnActivation)
      ..addHandler(_closeOnActivation);
  }

  void _pointerEntered(PointerEnterEvent event) {
    // A pointer that comes back exactly where it left did not move: an
    // overlay covered the control and uncovered it again.
    if (_dismissed && event.position == _exitedAt) return;
    _dismissed = false;
    _enter();
  }

  void _pointerExited(PointerExitEvent event) {
    _exitedAt = event.position;
    _leave();
  }

  void _open() {
    _opening = null;
    if (!mounted) return;
    unawaited(
      _controller.show<void>(
        context,
        const TooltipConfiguration(
          alignment: Alignment.topCenter,
          anchorAlignment: Alignment.bottomCenter,
          follow: false,
        ),
        builder: (context) => widget.tooltip(context),
        adaptive: false,
      ),
    );
  }

  void _leave() {
    _opening?.cancel();
    _opening = null;
    HardwareKeyboard.instance.removeHandler(_closeOnActivation);
    _controller.close();
  }

  void _dismiss() {
    _dismissed = true;
    _leave();
  }

  /// Never claims the key: the control still has to act on it.
  bool _closeOnActivation(KeyEvent event) {
    if (event is! KeyDownEvent || !_activationKeys.contains(event.logicalKey)) {
      return false;
    }
    var within = false;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((
      ancestor,
    ) {
      within = ancestor == context;
      return !within;
    });
    if (within) _dismiss();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // Without a pointer to rest, a long press opens the tooltip.
    final touch = switch (Theme.of(context).platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    return TapRegion(
      onTapOutside: (_) => _leave(),
      child: MouseRegion(
        hitTestBehavior: HitTestBehavior.deferToChild,
        onEnter: _pointerEntered,
        onExit: _pointerExited,
        child: Listener(
          // A touch press belongs to the long press below.
          onPointerDown: touch ? null : (_) => _dismiss(),
          child: GestureDetector(
            onLongPressDown: touch ? (_) => _enter() : null,
            onLongPressCancel: touch ? _dismiss : null,
            onLongPressUp: touch ? _dismiss : null,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
