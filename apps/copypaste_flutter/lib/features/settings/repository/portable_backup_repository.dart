import 'package:copypaste_flutter/generated/api/backup.dart' as runtime;

import '../models/backup_schedule.dart';
import 'settings_repository.dart';

/// Backups any device restores with a passphrase, and their schedule.
abstract interface class PortableBackupRepository {
  /// Writes a backup to [path]; answers its size in bytes.
  Future<int> backup(
    String path,
    String passphrase, {
    DataTransferProgressCallback? onProgress,
  });

  /// Adds the backup at [path] to this history; answers the records added.
  Future<int> restore(
    String path,
    String passphrase, {
    DataTransferProgressCallback? onProgress,
  });

  Future<BackupSchedule> schedule();

  Future<BackupSchedule> setSchedule({
    required BackupInterval interval,
    required String folder,
    required int keep,
    String? passphrase,
  });
}

class RuntimePortableBackupRepository implements PortableBackupRepository {
  const RuntimePortableBackupRepository();

  @override
  Future<int> backup(
    String path,
    String passphrase, {
    DataTransferProgressCallback? onProgress,
  }) => _result(
    runtime.portableBackupHistory(filePath: path, passphrase: passphrase),
    onProgress,
  );

  @override
  Future<int> restore(
    String path,
    String passphrase, {
    DataTransferProgressCallback? onProgress,
  }) => _result(
    runtime.portableRestoreHistory(filePath: path, passphrase: passphrase),
    onProgress,
  );

  static Future<int> _result(
    Stream<runtime.PortableUpdate> updates,
    DataTransferProgressCallback? onProgress,
  ) async {
    await for (final update in updates) {
      if (update.error case final error?) throw error;
      onProgress?.call(update.processed.toInt(), update.total.toInt());
      if (update.result case final result?) return result.toInt();
    }
    throw StateError('The portable backup ended without a result.');
  }

  @override
  Future<BackupSchedule> schedule() async =>
      _schedule(await runtime.getBackupSchedule());

  @override
  Future<BackupSchedule> setSchedule({
    required BackupInterval interval,
    required String folder,
    required int keep,
    String? passphrase,
  }) async => _schedule(
    await runtime.setBackupSchedule(
      interval: switch (interval) {
        BackupInterval.off => runtime.BackupInterval.off,
        BackupInterval.daily => runtime.BackupInterval.daily,
        BackupInterval.weekly => runtime.BackupInterval.weekly,
      },
      folder: folder,
      keep: keep,
      passphrase: passphrase,
    ),
  );

  static BackupSchedule _schedule(runtime.BackupScheduleData data) =>
      BackupSchedule(
        interval: switch (data.interval) {
          runtime.BackupInterval.off => BackupInterval.off,
          runtime.BackupInterval.daily => BackupInterval.daily,
          runtime.BackupInterval.weekly => BackupInterval.weekly,
        },
        folder: data.folder,
        keep: data.keep,
        hasKey: data.hasKey,
        lastBackupAt: switch (data.lastBackupAtMs) {
          final at? => DateTime.fromMillisecondsSinceEpoch(at.toInt()),
          null => null,
        },
        lastFailed: data.lastFailed,
      );
}
