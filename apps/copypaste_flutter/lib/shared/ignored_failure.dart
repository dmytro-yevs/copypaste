import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Where [IgnoredFailure.ignoreFailure] reports a failure it ends. It goes to
/// `developer.log`, which only debugging tools read, never the runtime log.
@visibleForTesting
void Function(String operation, Object error, StackTrace stack)
ignoredFailureLog = _developerLog;

void _developerLog(String operation, Object error, StackTrace stack) =>
    developer.log(
      'Ignored failure: $operation',
      name: 'copypaste.ignored',
      error: error,
      stackTrace: stack,
    );

extension IgnoredFailure<T> on Future<T> {
  /// Completes normally whatever this future does, for work whose failure
  /// does not matter by design. [operation] names it in the debug log.
  Future<void> ignoreFailure(String operation) => then<void>(
    (_) {},
    onError: (Object error, StackTrace stack) =>
        ignoredFailureLog(operation, error, stack),
  );

  /// Completes once this future does, either way, to order work after it.
  /// The failure is not ended here: whoever awaits this future gets it.
  Future<void> get settled => then<void>((_) {}, onError: (Object _) {});
}
