import 'dart:async';
import 'dart:math' as math;

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_motion.dart';
import '../../../app/theme/app_theme.dart';
import '../controller/history_spoiler_controller.dart';

/// Uses the content's actual layout while excluding its paint, focus, pointer
/// targets and semantics until the shared presentation state reveals the clip.
class SecretSpoiler extends StatefulWidget {
  const SecretSpoiler({
    super.key,
    required this.clipId,
    required this.controller,
    required this.child,
    this.unlock,
    this.stillWhileInactive = true,
  });
  final String clipId;
  final HistorySpoilerController controller;
  final Widget child;

  /// Asks the device owner before the clip is revealed; it stays concealed
  /// unless this answers true.
  final Future<bool> Function()? unlock;

  /// Whether the dust stops while the application is inactive, which on
  /// desktop means another application is in front. A host whose own focused
  /// window leaves the application inactive turns this off.
  final bool stillWhileInactive;

  @override
  State<SecretSpoiler> createState() => _SecretSpoilerState();
}

class _SecretSpoilerState extends State<SecretSpoiler>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  /// Animation ticks the dust may go unpainted before it stops drifting.
  static const _unseenTickLimit = 2;

  late final _motion = AppSpoilerMotion(vsync: this);
  bool _revealed = false;
  bool _unlocking = false;
  Offset? _origin;

  // Flutter paints the dust only while it is on screen, yet a running
  // animation makes the whole window redraw on every frame. Dust that goes
  // unpainted therefore stops drifting until it is painted again.
  bool _dustSeen = true;
  bool _dustPainted = true;
  int _unseenTicks = 0;
  AppLifecycleState? _lifecycle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    widget.controller.addListener(_changed);
    _motion.dust.addListener(_dustTicked);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMotion();
  }

  @override
  void didUpdateWidget(SecretSpoiler oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    _updateMotion();
  }

  void _changed() {
    if (!mounted) return;
    setState(_updateMotion);
  }

  void _updateMotion() {
    final revealed = widget.controller.isRevealed(widget.clipId);
    if (revealed) {
      // A mask shown again starts drifting and is checked afresh.
      _dustSeen = true;
      _dustPainted = true;
      _unseenTicks = 0;
      if (!_revealed) {
        _motion.open(reducedMotion: AppMotion.reducedMotionOf(context));
      }
    } else {
      _motion.conceal(
        drifting: _dustSeen && _attended && !AppMotion.reducedMotionOf(context),
      );
    }
    _revealed = revealed;
  }

  bool get _attended => switch (_lifecycle) {
    null || AppLifecycleState.resumed => true,
    AppLifecycleState.inactive => !widget.stillWhileInactive,
    _ => false,
  };

  void _dustTicked() {
    if (_dustPainted) {
      _dustPainted = false;
      _unseenTicks = 0;
    } else if (++_unseenTicks >= _unseenTickLimit) {
      _unseenTicks = 0;
      _dustSeen = false;
      _updateMotion();
    }
  }

  void _dustWasPainted() {
    _dustPainted = true;
    if (_dustSeen) return;
    _dustSeen = true;
    // Painting cannot start an animation; the end of this frame can.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _updateMotion();
    });
  }

  Future<void> _reveal() async {
    final unlock = widget.unlock;
    if (unlock != null) {
      if (_unlocking) return;
      _unlocking = true;
      try {
        if (!await unlock() || !mounted) return;
      } finally {
        _unlocking = false;
      }
    }
    await widget.controller.setRevealed(widget.clipId, true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    if (mounted && !_revealed) _updateMotion();
    if ((state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.detached) &&
        widget.controller.isRevealed(widget.clipId)) {
      unawaited(widget.controller.setRevealed(null, false));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_changed);
    _motion.dust.removeListener(_dustTicked);
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.mutedForeground;
    return Stack(
      children: [
        Visibility(
          visible: _revealed,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: AnimatedBuilder(
            animation: _motion.reveal,
            child: widget.child,
            builder: (context, child) => ClipPath(
              clipper: _RevealClipper(
                AppMotion.spoilerRevealCurve.transform(_motion.reveal.value),
                _origin,
              ),
              child: child,
            ),
          ),
        ),
        if (!_revealed)
          Positioned.fill(
            child: Semantics(
              label: context.l10n.historySpoilerRevealSemantics,
              child: Listener(
                onPointerDown: (event) => _origin = event.localPosition,
                child: Button.ghost(
                  style: AppTheme.spoilerButtonStyle,
                  onPressed: () => unawaited(_reveal()),
                  child: ExcludeSemantics(
                    child: SizedBox.expand(
                      // Dust steps repaint only this layer, not the row.
                      child: RepaintBoundary(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          child: CustomPaint(
                            painter: _DustPainter(
                              _motion.dust,
                              color,
                              _dustWasPainted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RevealClipper extends CustomClipper<Path> {
  const _RevealClipper(this.progress, this.origin);
  final double progress;
  final Offset? origin;
  @override
  Path getClip(Size size) {
    if (progress >= 1) return Path()..addRect(Offset.zero & size);
    final center = origin ?? size.center(Offset.zero);
    final radius = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius * progress));
  }

  @override
  bool shouldReclip(_RevealClipper old) =>
      old.progress != progress || old.origin != origin;
}

class _DustPainter extends CustomPainter {
  _DustPainter(this.time, this.color, this.onPaint) : super(repaint: time);
  final ValueListenable<double> time;
  final Color color;

  /// Reports that the dust reached the screen in this frame.
  final VoidCallback onPaint;
  @override
  void paint(Canvas canvas, Size size) {
    onPaint();
    final paint = Paint()..color = color.withValues(alpha: 0.12);
    canvas.drawRect(Offset.zero & size, paint);
    // Dust geometry is content-specific; its density is bounded independently of text length.
    final count = (size.width * size.height / 50).round().clamp(24, 256);
    for (var i = 0; i < count; i++) {
      final seed = i * 2.399963;
      final x = ((i * 0.618034 + time.value * 0.08) % 1) * size.width;
      final y =
          ((i * 0.414214 + math.sin(seed + time.value * math.pi * 2) * 0.025) %
              1) *
          size.height;
      paint.color = color.withValues(
        alpha: 0.3 + (math.sin(seed + time.value * math.pi * 2) + 1) * 0.3,
      );
      canvas.drawCircle(Offset(x, y), 0.5 + (i % 3) * 0.25, paint);
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) =>
      old.color != color || old.time != time;
}
