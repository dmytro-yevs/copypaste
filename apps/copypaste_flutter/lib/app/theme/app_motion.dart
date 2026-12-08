import 'dart:math' as math;
import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart' show Ticker, TickerCallback;
import 'package:flutter_animate/flutter_animate.dart';

/// Canonical timing, easing, and reusable effects for application-owned motion.
///
/// Stock shadcn components keep their package-owned transitions. New CopyPaste
/// motion must use this contract instead of declaring local durations, curves,
/// controllers, or effect chains.
abstract final class AppMotion {
  static const Duration instant = Duration.zero;
  static const Duration quick = Duration(milliseconds: 100);
  static const Duration standard = Duration(milliseconds: 200);
  static const double selectionScrollVelocityScalar = 50;
  static const Duration emphasized = Duration(milliseconds: 300);
  static const Duration spoilerDust = Duration(seconds: 3);

  /// Dust advances at 30 fps rather than on every display frame.
  static const Duration spoilerDustFrame = Duration(
    microseconds: 1000000 ~/ 30,
  );
  static const Duration spoilerReveal = Duration(milliseconds: 350);
  static const Curve spoilerRevealCurve = Curves.easeOut;
  static const Duration settingsHighlightHold = Duration(milliseconds: 1200);

  /// How long a pointer rests on a control before its tooltip opens.
  static const Duration tooltipDelay = Duration(milliseconds: 500);
  static const Duration toastHold = Duration(seconds: 5);

  /// The stock toast entrance and exit.
  static const Duration toastEntry = Duration(milliseconds: 500);

  /// A failure is reported nowhere else, so its toast stays long enough to
  /// read.
  static const Duration toastFailureHold = Duration(seconds: 10);
  static const Duration toastActionHoldAccessible = Duration(seconds: 10);
  static const Duration navigation = Duration(milliseconds: 320);
  static const Duration navigationHold = Duration(milliseconds: 375);
  static const double navigationPressScale = 1.012;
  static const double navigationHoldScale = 1.019;
  static const double navigationPressVelocity = -0.45;
  static const double navigationReleaseVelocity = 0.25;
  static const double navigationMinimumSelectionScale = 0.6;
  static final navigationPressSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 250,
    ratio: 0.25,
  );
  static final navigationSelectorSpring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 1500,
    ratio: 0.5,
  );
  static const double navigationIconPeakScale = 1.08;
  static double navigationIconScale(double progress) =>
      1 + (navigationIconPeakScale - 1) * math.sin(math.pi * progress);
  static const Curve navigationCurve = Curves.decelerate;

  static Widget navigationSelection(
    BuildContext context, {
    required double weight,
    required bool directlyManipulated,
    required ValueWidgetBuilder<double> builder,
  }) => TweenAnimationBuilder<double>(
    tween: Tween(begin: weight, end: weight),
    duration: directlyManipulated ? instant : resolve(context, navigation),
    curve: navigationCurve,
    builder: builder,
  );

  static Widget navigationIconResponse(
    BuildContext context, {
    required bool selected,
    required Widget child,
  }) {
    if (reducedMotionOf(context)) return child;
    final weight = selected ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: weight, end: weight),
      duration: navigation,
      curve: navigationCurve,
      builder: (context, progress, child) =>
          Transform.scale(scale: navigationIconScale(progress), child: child),
      child: child,
    );
  }

  static const Curve standardCurve = Curves.easeInOutCubic;
  static const Curve enterCurve = Curves.easeOutCubic;
  static const Curve exitCurve = Curves.easeInCubic;

  /// Interpolates an event-driven progress value without an initial animation.
  static Widget progressTransition(
    BuildContext context, {
    required double value,
    required ValueWidgetBuilder<double> builder,
  }) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: value, end: value),
    duration: resolve(context, quick),
    curve: standardCurve,
    builder: builder,
  );

  static const List<Effect<dynamic>> fadeIn = <Effect<dynamic>>[
    FadeEffect(duration: standard, curve: enterCurve),
  ];

  static const List<Effect<dynamic>> fadeUp = <Effect<dynamic>>[
    FadeEffect(duration: standard, curve: enterCurve),
    SlideEffect(
      begin: Offset(0, 0.02),
      end: Offset.zero,
      duration: standard,
      curve: enterCurve,
    ),
  ];

  static const List<Effect<dynamic>> scaleIn = <Effect<dynamic>>[
    FadeEffect(duration: standard, curve: enterCurve),
    ScaleEffect(
      begin: Offset(0.98, 0.98),
      end: Offset(1, 1),
      duration: standard,
      curve: enterCurve,
    ),
  ];

  static const List<Effect<dynamic>> fadeOut = <Effect<dynamic>>[
    FadeEffect(begin: 1, end: 0, duration: quick, curve: exitCurve),
  ];

  static Widget inspectorEntrance(
    BuildContext context, {
    required Widget child,
  }) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: resolve(context, standard),
    curve: enterCurve,
    builder: (context, value, child) => Opacity(opacity: value, child: child),
    child: child,
  );

  /// Animates decoration and size changes with the shared motion policy.
  static Widget decoratedBox(
    BuildContext context, {
    required Decoration decoration,
    double? width,
    double? height,
    AlignmentGeometry? alignment,
    EdgeInsetsGeometry? margin,
    Widget? child,
  }) => AnimatedContainer(
    duration: resolve(context, standard),
    curve: standardCurve,
    width: width,
    height: height,
    alignment: alignment,
    margin: margin,
    decoration: decoration,
    child: child,
  );

  /// Keeps overlay content above the keyboard using the shared motion policy.
  static Widget keyboardInsets(BuildContext context, {required Widget child}) =>
      AnimatedPadding(
        duration: resolve(context, standard),
        curve: standardCurve,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: child,
      );

  static bool reducedMotionOf(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static Duration resolve(BuildContext context, Duration duration) =>
      reducedMotionOf(context) ? instant : duration;

  static Duration resolveDisabled(bool disabled, Duration duration) =>
      disabled ? instant : duration;

  /// The shortest step of a library animation that only finishes its work,
  /// such as removing a closed toast, when a frame completes it.
  static const Duration settle = Duration(milliseconds: 1);

  /// [duration], or [settle] when motion is reduced.
  static Duration resolveSettled(BuildContext context, Duration duration) =>
      reducedMotionOf(context) ? settle : duration;

  /// A controller already at its end, for a library transition that reduced
  /// motion shows in place; it closes in one [settle] step. The caller
  /// disposes it.
  static AnimationController settledController() => AnimationController(
    vsync: const _FrameTickerProvider(),
    duration: settle,
    value: 1,
  );

  static List<Effect<dynamic>> resolveEffects(
    BuildContext context,
    List<Effect<dynamic>> effects,
  ) => reducedMotionOf(context) ? const <Effect<dynamic>>[] : effects;

  /// Aligns flutter_animate's implicit defaults with the CopyPaste contract.
  static void configureLibrary() {
    Animate.defaultDuration = standard;
    Animate.defaultCurve = standardCurve;
  }
}

/// Ticks with frames for a controller that no widget owns.
class _FrameTickerProvider implements TickerProvider {
  const _FrameTickerProvider();

  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

/// Owns the canonical spring animations used by the compact navigation surface.
class AppNavigationMotion {
  AppNavigationMotion({required TickerProvider vsync})
    : press = AnimationController.unbounded(vsync: vsync, value: 1),
      selector = AnimationController.unbounded(vsync: vsync);

  final AnimationController press;
  final AnimationController selector;

  Widget pressResponse({required Widget child}) =>
      ScaleTransition(scale: press, child: child);

  void pressTo(
    double target, {
    required double velocity,
    required bool reduced,
  }) {
    if (reduced) {
      press.value = 1;
      return;
    }
    unawaited(
      press.animateWith(
        SpringSimulation(
          AppMotion.navigationPressSpring,
          press.value,
          target,
          velocity,
        ),
      ),
    );
  }

  /// Completes when the spring settles, or is cancelled by a new gesture.
  TickerFuture settleSelector(double target) => selector.animateWith(
    SpringSimulation(
      AppMotion.navigationSelectorSpring,
      selector.value,
      target,
      0,
    ),
  );

  void dispose() {
    press.dispose();
    selector.dispose();
  }
}

/// Owns the canonical dust and explicit reveal transitions for confidential clips.
class AppSpoilerMotion {
  AppSpoilerMotion({required TickerProvider vsync})
    : reveal = AnimationController(
        vsync: vsync,
        duration: AppMotion.spoilerReveal,
      );
  final _dust = _SpoilerDustClock();
  final AnimationController reveal;

  /// Dust phase in `[0, 1)` over [AppMotion.spoilerDust].
  ValueListenable<double> get dust => _dust;

  /// Dust drifts only while [drifting]. Each of its steps redraws the whole
  /// window, so dust that nobody can see must not keep the application drawing.
  /// Stopped dust keeps its phase and resumes from it.
  void conceal({required bool drifting}) {
    reveal.reset();
    if (drifting) {
      _dust.start();
    } else {
      _dust.stop();
    }
  }

  void open({required bool reducedMotion}) {
    _dust.stop();
    if (reducedMotion) {
      reveal.value = 1;
    } else {
      reveal.forward(from: 0);
    }
  }

  void dispose() {
    _dust.dispose();
    reveal.dispose();
  }
}

/// A ticker would request a window frame on every vsync; this clock requests
/// one only when the phase advances, every [AppMotion.spoilerDustFrame].
class _SpoilerDustClock extends ValueNotifier<double> {
  _SpoilerDustClock() : super(0);
  Timer? _timer;

  void start() {
    if (_timer != null) return;
    final from = value;
    final step =
        AppMotion.spoilerDustFrame.inMicroseconds /
        AppMotion.spoilerDust.inMicroseconds;
    // A late timer reports the skipped steps in its tick, so speed holds.
    _timer = Timer.periodic(
      AppMotion.spoilerDustFrame,
      (timer) => value = (from + timer.tick * step) % 1,
    );
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
