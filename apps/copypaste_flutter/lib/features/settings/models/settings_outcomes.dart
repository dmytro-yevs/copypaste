import '../../../l10n/app_localizations.dart';
import '../../history_import/models/history_import_models.dart';
import 'settings_models.dart';

/// What to tell the user after a data action completed.
abstract final class SettingsOutcomes {
  /// Clips left out because they are not text are expected and not named;
  /// unreadable text clips are.
  static String exported(AppLocalizations l10n, TextExportResult result) {
    final exported = l10n.settingsExportedTextClips(result.exported);
    if (result.skippedUndecryptable == 0) return exported;
    return l10n.settingsOutcomeDetail(
      exported,
      l10n.settingsExportUnreadableClips(result.skippedUndecryptable),
    );
  }

  /// Duplicates are named as such; any other skipped clips are counted
  /// together with them.
  static String imported(AppLocalizations l10n, HistoryImportResult result) {
    final imported = l10n.historyImportImportedClips(result.inserted);
    if (result.skipped == 0) return imported;
    return l10n.settingsOutcomeDetail(
      imported,
      result.skipped == result.skippedDuplicate
          ? l10n.historyImportSkippedDuplicates(result.skipped)
          : l10n.historyImportSkippedClips(result.skipped),
    );
  }
}
