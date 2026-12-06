/// How often scheduled portable backups run.
enum BackupInterval { off, daily, weekly }

/// Scheduled portable backups and what the last one did.
class BackupSchedule {
  const BackupSchedule({
    this.interval = BackupInterval.off,
    this.folder = '',
    this.keep = 7,
    this.hasKey = false,
    this.lastBackupAt,
    this.lastFailed = false,
  });

  /// Copies a folder may keep, offered from fewest to most.
  static const keepChoices = [3, 7, 14, 30];

  final BackupInterval interval;

  /// A folder path or an Android tree URI; empty while off.
  final String folder;
  final int keep;

  /// A passphrase is set, so copies are written without asking.
  final bool hasKey;
  final DateTime? lastBackupAt;
  final bool lastFailed;

  bool get running => interval != BackupInterval.off;
}
