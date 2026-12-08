import 'package:copypaste_flutter/generated/api/history.dart' as runtime;
import 'package:copypaste_flutter/generated/api/settings.dart' as runtime;

import '../../../shared/runtime_event_service.dart';
import '../../settings/models/settings_models.dart';
import '../../settings/repository/runtime_settings_repository.dart';

/// The app lock the runtime keeps for every window of this device.
abstract interface class AppLockRepository {
  Future<AppLock> mode();

  /// Whether opening the app asks the device owner first.
  Future<bool> locked();

  /// The owner verified; answers whether the app is still locked.
  Future<bool> unlock();

  /// The app is in use, so an open lock's idle time starts again.
  Future<void> activity();

  Future<void> lock();

  /// Fires when the lock may have changed, for example after sleep.
  Stream<void> changes();
}

class RuntimeAppLockRepository implements AppLockRepository {
  const RuntimeAppLockRepository();

  @override
  Future<AppLock> mode() async =>
      appLockFromRuntime((await runtime.getRuntimeSettings()).appLock);

  @override
  Future<bool> locked() async => (await runtime.getSpoilerState()).appLocked;

  @override
  Future<bool> unlock() async =>
      (await runtime.appLock(action: runtime.AppLockAction.unlock)).appLocked;

  @override
  Future<void> activity() =>
      runtime.appLock(action: runtime.AppLockAction.activity);

  @override
  Future<void> lock() => runtime.appLock(action: runtime.AppLockAction.lock);

  @override
  Stream<void> changes() => RuntimeEventService.instance.events
      .where((event) => event.kind == RuntimeEventKind.items)
      .map((_) {});
}
