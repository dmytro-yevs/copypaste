import '../../../l10n/app_localizations.dart';
import '../../../shared/format_bytes.dart';
import 'settings_limits.dart';
import 'settings_models.dart';

/// Words for storage used against the quota. Measured sizes use
/// [formatBytes]; the quota is named exactly, as the quota scale names it.
abstract final class StorageUsageText {
  /// "2.1 GiB used of 5 GiB", or "2.1 GiB used" without a quota; usage over
  /// the quota says so in words.
  static String summary(AppLocalizations l10n, StorageUsage usage) {
    final used = formatBytes(usage.usedBytes);
    final amount = usage.hasQuota
        ? l10n.storageUsageOfQuota(
            used,
            SettingsLimits.limitLabel(l10n, usage.quotaBytes),
          )
        : l10n.storageUsageNoQuota(used);
    return usage.overQuota
        ? l10n.storageUsageDetail(amount, l10n.storageUsageOverQuota)
        : amount;
  }

  /// [summary] with the oldest clip's date when there is one.
  static String withOldest(
    AppLocalizations l10n,
    StorageUsage usage,
    String? oldestDate,
  ) {
    final text = summary(l10n, usage);
    return oldestDate == null
        ? text
        : l10n.storageUsageDetail(
            text,
            l10n.storageUsageOldestClip(oldestDate),
          );
  }
}
