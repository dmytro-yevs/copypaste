import 'dart:io';

import 'package:file_selector/file_selector.dart';

import '../../../generated/api/history_import.dart' as runtime;
import '../../../l10n/l10n.dart';
import '../../../platform/files/history_file_picker.dart';
import '../../../platform/files/platform_file_gateway.dart';
import '../models/history_import_models.dart';

/// Reports clips read of the total while an import runs.
typedef HistoryImportProgressCallback = void Function(int processed, int total);

abstract interface class HistoryImportRepository {
  /// Other clipboard managers are desktop apps; elsewhere only a CopyPaste
  /// export can be imported.
  bool get findsOtherApps;

  Future<List<HistoryImportSource>> sources();

  /// A history store or export chosen by the user, or null when dismissed.
  Future<String?> chooseFile();

  /// Reads [sourceId]'s usual store, or the file at [path].
  Future<HistoryImportPreview> preview({String? sourceId, String? path});

  /// Null when [cancel] stopped the import; clips stored before that stay.
  Future<HistoryImportResult?> run(
    HistoryImportPreview preview, {
    String? path,
    HistoryImportProgressCallback? onProgress,
  });

  void cancel();
}

class RuntimeHistoryImportRepository implements HistoryImportRepository {
  const RuntimeHistoryImportRepository({
    this.fileGateway = const PlatformFileGateway(),
  });

  final PlatformFileGateway fileGateway;

  static const _extensions = ['json', 'db', 'sqlite', 'alfdb', 'dat'];

  @override
  bool get findsOtherApps => !Platform.isAndroid;

  @override
  Future<List<HistoryImportSource>> sources() async => [
    for (final source in await runtime.historyImportSources())
      HistoryImportSource(
        id: source.id,
        name: source.name,
        appId: source.appId,
      ),
  ];

  @override
  Future<String?> chooseFile() async {
    if (Platform.isAndroid) {
      final copy = await SystemHistoryFilePicker.copyChosenAndroidDocument(
        destination: (_) => fileGateway.androidStagingPath('import.json'),
      );
      return copy?.path;
    }
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: AppStrings.current.historyImportFileType,
          extensions: _extensions,
        ),
      ],
    );
    return file?.path;
  }

  @override
  Future<HistoryImportPreview> preview({String? sourceId, String? path}) async {
    final preview = await runtime.previewHistoryImport(
      sourceId: sourceId,
      filePath: path,
    );
    DateTime? date(int? ms) =>
        ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    return HistoryImportPreview(
      sourceId: preview.sourceId,
      count: preview.count.toInt(),
      oldest: date(preview.oldestMs),
      newest: date(preview.newestMs),
    );
  }

  @override
  Future<HistoryImportResult?> run(
    HistoryImportPreview preview, {
    String? path,
    HistoryImportProgressCallback? onProgress,
  }) async {
    await for (final update in runtime.importHistory(
      sourceId: preview.sourceId,
      filePath: path,
    )) {
      if (update.error case final error?) throw error;
      if (update.cancelled) return null;
      if (update.summary case final summary?) {
        return HistoryImportResult(
          inserted: summary.inserted,
          skipped: summary.skipped,
          skippedDuplicate: summary.skippedDuplicate,
        );
      }
      onProgress?.call(update.processed.toInt(), update.total.toInt());
    }
    throw StateError('The import ended without a result.');
  }

  @override
  void cancel() => runtime.cancelHistoryImport().ignore();
}
