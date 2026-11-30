import 'dart:async';
import 'dart:io';

import 'package:copypaste_flutter/generated/api/diagnostics.dart';
import 'package:copypaste_flutter/generated/api/error.dart';
import 'package:copypaste_flutter/shared/ignored_failure.dart';
import 'package:copypaste_flutter/shared/uncaught_errors.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what the reporter would send to the runtime log.
class _FakeLog {
  final records = <(DartErrorType, DartErrorSite)>[];
  Object? failure;

  Future<void> record(DartErrorType type, DartErrorSite site) {
    records.add((type, site));
    final failure = this.failure;
    return failure == null ? Future.value() : Future.error(failure);
  }
}

void main() {
  late _FakeLog log;
  late List<FlutterErrorDetails> presented;
  late Duration clock;

  UncaughtErrorReporter reporter({bool debug = false}) => UncaughtErrorReporter(
    record: log.record,
    debug: debug,
    presentError: presented.add,
    clock: () => clock,
  );

  setUp(() {
    log = _FakeLog();
    presented = [];
    clock = Duration.zero;
  });

  test('a framework error is recorded by class and handler only', () {
    final details = FlutterErrorDetails(
      exception: StateError('copied secret text'),
      stack: StackTrace.current,
    );

    reporter().handleFlutterError(details);

    expect(log.records, [(DartErrorType.stateError, DartErrorSite.framework)]);
    expect(presented, isEmpty, reason: 'release keeps the console quiet');
  });

  test('debug builds still present framework errors', () {
    final details = FlutterErrorDetails(exception: TypeError());

    reporter(debug: true).handleFlutterError(details);

    expect(log.records, [(DartErrorType.typeError, DartErrorSite.framework)]);
    expect(presented, [details]);
  });

  test('a silent framework error is not recorded', () {
    reporter().handleFlutterError(
      const FlutterErrorDetails(exception: 'image unavailable', silent: true),
    );

    expect(log.records, isEmpty);
  });

  test('an unhandled error is handled once recorded, outside debug', () {
    final error = Exception('/Users/alice/notes.txt');

    expect(reporter().handlePlatformError(error, StackTrace.current), isTrue);
    expect(
      reporter(debug: true).handlePlatformError(error, StackTrace.current),
      isFalse,
      reason: 'debug keeps the engine report with its message and stack',
    );
    expect(log.records, [
      (DartErrorType.otherException, DartErrorSite.platformDispatcher),
      (DartErrorType.otherException, DartErrorSite.platformDispatcher),
    ]);
  });

  test('an error before the bridge starts is left to the console', () {
    final unready = UncaughtErrorReporter(
      record: (_, _) => throw StateError('bridge not initialized'),
      debug: false,
      presentError: presented.add,
    );
    final details = FlutterErrorDetails(exception: StateError('x'));

    expect(
      unready.handlePlatformError(StateError('x'), StackTrace.empty),
      isFalse,
    );
    unready.handleFlutterError(details);

    expect(presented, [details]);
  });

  test('a failed recording never raises another error', () async {
    final ignored = <Object>[];
    final previous = ignoredFailureLog;
    ignoredFailureLog = (_, error, _) => ignored.add(error);
    addTearDown(() => ignoredFailureLog = previous);
    log.failure = StateError('log closed');

    expect(
      reporter().handlePlatformError(TypeError(), StackTrace.empty),
      isTrue,
    );
    await pumpEventQueue();

    expect(ignored, [log.failure]);
  });

  test('a repeated error is recorded once per window', () {
    final errors = reporter();

    errors.handlePlatformError(TypeError(), StackTrace.empty);
    errors.handlePlatformError(TypeError(), StackTrace.empty);
    errors.handlePlatformError(StateError('other class'), StackTrace.empty);
    clock += UncaughtErrorReporter.repeatWindow;
    errors.handlePlatformError(TypeError(), StackTrace.empty);

    expect(log.records, [
      (DartErrorType.typeError, DartErrorSite.platformDispatcher),
      (DartErrorType.stateError, DartErrorSite.platformDispatcher),
      (DartErrorType.typeError, DartErrorSite.platformDispatcher),
    ]);
  });

  test('errors are classified without reading their content', () {
    final cases = <Object, DartErrorType>{
      FlutterError('build failed'): DartErrorType.flutterError,
      AssertionError('x'): DartErrorType.assertionError,
      TypeError(): DartErrorType.typeError,
      RangeError('x'): DartErrorType.rangeError,
      ArgumentError('x'): DartErrorType.argumentError,
      StateError('x'): DartErrorType.stateError,
      UnimplementedError(): DartErrorType.unsupportedError,
      ConcurrentModificationError(): DartErrorType.concurrentModificationError,
      const RuntimeError(code: 'runtime_internal', message: 'x'):
          DartErrorType.bridgeError,
      const FormatException('x'): DartErrorType.formatException,
      TimeoutException('x'): DartErrorType.timeoutException,
      PlatformException(code: 'x'): DartErrorType.platformException,
      MissingPluginException(): DartErrorType.platformException,
      const FileSystemException('x'): DartErrorType.ioException,
      Error(): DartErrorType.otherError,
      Exception('x'): DartErrorType.otherException,
      'a thrown string': DartErrorType.other,
    };
    for (final MapEntry(key: error, value: type) in cases.entries) {
      expect(classifyDartError(error), type, reason: '${error.runtimeType}');
    }
  });

  group('ignoreFailure', () {
    test('ends a failure in the debug log, naming the operation', () async {
      final ignored = <(String, Object)>[];
      final previous = ignoredFailureLog;
      ignoredFailureLog = (operation, error, _) =>
          ignored.add((operation, error));
      addTearDown(() => ignoredFailureLog = previous);
      final failure = StateError('tray gone');

      await Future<void>.error(failure).ignoreFailure('updating the tray');

      expect(ignored, [('updating the tray', failure)]);
    });

    test('lets a success through without logging', () async {
      final ignored = <String>[];
      final previous = ignoredFailureLog;
      ignoredFailureLog = (operation, _, _) => ignored.add(operation);
      addTearDown(() => ignoredFailureLog = previous);

      await Future.value(1).ignoreFailure('reading');

      expect(ignored, isEmpty);
    });
  });

  test('settled orders work after a failure that its awaiter owns', () async {
    final ignored = <String>[];
    final previous = ignoredFailureLog;
    ignoredFailureLog = (operation, _, _) => ignored.add(operation);
    addTearDown(() => ignoredFailureLog = previous);
    final work = Future<void>.error(StateError('write failed'));

    await work.settled;

    await expectLater(work, throwsStateError);
    expect(ignored, isEmpty);
  });
}
