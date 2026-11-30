import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rust_bridge/flutter_rust_bridge.dart';

import '../generated/api/diagnostics.dart' as diagnostics;
import 'ignored_failure.dart';

typedef DartErrorRecorder =
    Future<void> Function(
      diagnostics.DartErrorType type,
      diagnostics.DartErrorSite site,
    );

/// Records errors nothing else handled in the runtime log, by class and
/// handler only.
///
/// Logs are exported for support, so the message, the stack and any value an
/// error carries stay in Dart: they can hold clip content or paths.
class UncaughtErrorReporter {
  UncaughtErrorReporter({
    DartErrorRecorder? record,
    bool debug = kDebugMode,
    FlutterExceptionHandler? presentError,
    Duration Function()? clock,
  }) : _record = record ?? _recordInRuntimeLog,
       _debug = debug,
       _presentError = presentError ?? FlutterError.presentError,
       _clock = clock ?? _monotonicClock;

  /// A repeated error, such as one thrown on every frame, is recorded at
  /// most once per [repeatWindow] so it cannot rotate the log away.
  static const repeatWindow = Duration(seconds: 1);

  final DartErrorRecorder _record;
  final bool _debug;
  final FlutterExceptionHandler _presentError;
  final Duration Function() _clock;
  final _lastRecorded =
      <(diagnostics.DartErrorType, diagnostics.DartErrorSite), Duration>{};
  static final Stopwatch _sinceStart = Stopwatch()..start();
  static Duration _monotonicClock() => _sinceStart.elapsed;

  /// Handles this engine's framework and otherwise unhandled errors.
  void install() {
    FlutterError.onError = handleFlutterError;
    PlatformDispatcher.instance.onError = handlePlatformError;
  }

  void handleFlutterError(FlutterErrorDetails details) {
    final recorded =
        details.silent ||
        _report(details.exception, diagnostics.DartErrorSite.framework);
    // The console gets the message and stack in debug builds, and whenever
    // the runtime log could not take the error.
    if (_debug || !recorded) _presentError(details);
  }

  /// Handled once recorded, except in debug builds, where the engine's own
  /// report with the message and stack is wanted.
  bool handlePlatformError(Object error, StackTrace stack) =>
      _report(error, diagnostics.DartErrorSite.platformDispatcher) && !_debug;

  /// Whether the runtime log takes the error, now or within the window.
  bool _report(Object error, diagnostics.DartErrorSite site) {
    final key = (classifyDartError(error), site);
    final now = _clock();
    final last = _lastRecorded[key];
    if (last != null && now - last < repeatWindow) return true;
    try {
      unawaited(_record(key.$1, site).ignoreFailure('recording a Dart error'));
    } catch (_) {
      // The bridge is not initialized yet; the caller reports the error.
      return false;
    }
    _lastRecorded[key] = now;
    return true;
  }

  static Future<void> _recordInRuntimeLog(
    diagnostics.DartErrorType type,
    diagnostics.DartErrorSite site,
  ) => diagnostics.recordDartError(errorType: type, site: site);
}

/// The class of [error] as the runtime log names it.
diagnostics.DartErrorType classifyDartError(Object error) => switch (error) {
  FlutterError() => diagnostics.DartErrorType.flutterError,
  AssertionError() => diagnostics.DartErrorType.assertionError,
  TypeError() => diagnostics.DartErrorType.typeError,
  RangeError() => diagnostics.DartErrorType.rangeError,
  ArgumentError() => diagnostics.DartErrorType.argumentError,
  StateError() => diagnostics.DartErrorType.stateError,
  UnsupportedError() => diagnostics.DartErrorType.unsupportedError,
  NoSuchMethodError() => diagnostics.DartErrorType.noSuchMethodError,
  ConcurrentModificationError() =>
    diagnostics.DartErrorType.concurrentModificationError,
  FrbException() => diagnostics.DartErrorType.bridgeError,
  FormatException() => diagnostics.DartErrorType.formatException,
  TimeoutException() => diagnostics.DartErrorType.timeoutException,
  PlatformException() ||
  MissingPluginException() => diagnostics.DartErrorType.platformException,
  IOException() => diagnostics.DartErrorType.ioException,
  Error() => diagnostics.DartErrorType.otherError,
  Exception() => diagnostics.DartErrorType.otherException,
  _ => diagnostics.DartErrorType.other,
};
