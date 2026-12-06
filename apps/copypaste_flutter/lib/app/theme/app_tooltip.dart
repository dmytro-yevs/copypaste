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
/// Keyboard focus opens it after the same delay; blur or Escape closes it. A
/// pointer may move onto an open tooltip without closing it.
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
  bool _overAnchor = false;
  bool _overTooltip = false;

  /// Keyboard focus opened the tooltip, so the pointer leaving keeps it.
  bool _byFocus = false;

  @override
  void dispose() {
    _opening?.cancel();
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _controller.dispose();
    super.dispose();
  }

  void _enter() {
    if (_opening != null || _controller.hasOpenOverlay) return;
    _opening = Timer(AppMotion.tooltipDelay, _open);
    // The control consumes the keys that activate it, so they are watched
    // from here. Removing first keeps one handler when this runs again.
    HardwareKeyboard.instance
      ..removeHandler(_handleKey)
      ..addHandler(_handleKey);
  }

  void _pointerEntered(PointerEnterEvent event) {
    _overAnchor = true;
    // A pointer that comes back exactly where it left did not move: an
    // overlay covered the control and uncovered it again.
    if (_dismissed && event.position == _exitedAt) return;
    _dismissed = false;
    _enter();
  }

  void _pointerExited(PointerExitEvent event) {
    _overAnchor = false;
    _exitedAt = event.position;
    _leaveUnlessHovered();
  }

  /// One pointer update reports leaving the anchor before entering the
  /// tooltip, so the check waits for the rest of that update.
  void _leaveUnlessHovered() => scheduleMicrotask(() {
    if (mounted && !_overAnchor && !_overTooltip && !_byFocus) _leave();
  });

  /// A press dismisses the tooltip only while the pointer stays on the
  /// control, and a pointer focuses the control it presses.
  void _focusChanged(bool focused) {
    if (!focused) {
      _leave();
    } else if (!(_dismissed && _overAnchor) &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      _dismissed = false;
      _byFocus = true;
      _enter();
    }
  }

  void _open() {
    _opening = null;
    if (!mounted) return;
    final reduced = AppMotion.reducedMotionOf(context);
    unawaited(
      _controller.show<void>(
        context,
        TooltipConfiguration(
          alignment: Alignment.topCenter,
          anchorAlignment: Alignment.bottomCenter,
          follow: false,
          showDuration: reduced ? AppMotion.instant : null,
          dismissDuration: reduced ? AppMotion.instant : null,
        ),
        builder: (context) => MouseRegion(
          onEnter: (_) => _overTooltip = true,
          onExit: (_) {
            _overTooltip = false;
            _leaveUnlessHovered();
          },
          child: widget.tooltip(context),
        ),
        adaptive: false,
      ),
    );
  }

  void _leave() {
    _opening?.cancel();
    _opening = null;
    _overTooltip = false;
    _byFocus = false;
    HardwareKeyboard.instance.removeHandler(_handleKey);
    _controller.close();
  }

  void _dismiss() {
    _dismissed = true;
    _leave();
  }

  /// Claims only an Escape that closes a visible tooltip: the control still
  /// has to act on its activation keys.
  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    final escape = event.logicalKey == LogicalKeyboardKey.escape;
    if (!escape && !_activationKeys.contains(event.logicalKey)) return false;
    if (escape) {
      final visible = _controller.hasOpenOverlay;
      if (visible || _opening != null) _dismiss();
      return visible;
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
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: _focusChanged,
      child: TapRegion(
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
      ),
    );
  }
}
