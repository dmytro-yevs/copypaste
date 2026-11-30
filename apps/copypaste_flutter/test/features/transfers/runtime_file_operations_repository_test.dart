import 'dart:convert';
import 'dart:io';

import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/repository/history_file_transfer.dart';
import 'package:copypaste_flutter/features/history/repository/history_repository.dart';
import 'package:copypaste_flutter/features/transfers/file_operations_controller.dart';
import 'package:copypaste_flutter/features/transfers/runtime_file_operations_repository.dart';
import 'package:copypaste_flutter/generated/frb_generated.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('operations read file count and resumability', () async {
    RustLib.initMock(api: _OperationsApi());
    addTearDown(RustLib.dispose);
    final operations = await const RuntimeFileOperationsRepository().load();
    expect(operations.map((item) => (item.fileCount, item.resumable)), [
      (3, true),
      (1, false),
    ]);
  });

  test(
    'request failure preserves the runtime destination for manager retry',
    () async {
      final root = await Directory.systemTemp.createTemp('manager-retry-');
      addTearDown(() => root.delete(recursive: true));
      final history = _FailedHistory();
      final transfer = HistoryFileTransfer(
        history,
        temporaryDirectory: () async => root,
      );
      final clip = HistoryClip(
        id: 'retry-file',
        contentType: 'file',
        preview: 'report.pdf',
        createdAt: DateTime(2026),
        pinned: false,
        file: const HistoryFileDetails(name: 'report.pdf', sizeBytes: 4),
      );
      await expectLater(
        transfer.prepare(clip, onProgress: (_) {}),
        throwsStateError,
      );
      final path = history.destination!;
      expect(
        await File(path).parent.exists(),
        isTrue,
        reason: 'A request failure must not remove a runtime-owned destination',
      );
      final api = _DownloadApi();
      RustLib.initMock(api: api);
      addTearDown(RustLib.dispose);
      await const RuntimeFileOperationsRepository().retry(
        FileOperation(
          id: 'failed-attempt',
          itemId: clip.id,
          name: 'report.pdf',
          kind: FileOperationKind.receive,
          phase: FileOperationPhase.failed,
          sourceDevice: 'Android',
          destinationDevice: 'Mac',
          written: 0,
          total: 4,
          startedAt: DateTime(2026),
          localPath: path,
          error: 'Source unavailable',
        ),
      );
      expect(api.itemId, clip.id);
      expect(await File(path).readAsBytes(), [1, 2, 3, 4]);
    },
  );

  test(
    'a late UI cancellation cannot roll back a runtime-committed file',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'late-download-cancel-',
      );
      addTearDown(() => root.delete(recursive: true));
      final path = '${root.path}/report.pdf';
      var cancelled = false;
      await HistoryFileTransfer(_CommittedHistory()).saveTo(
        HistoryClip(
          id: 'committed',
          contentType: 'file',
          preview: 'report.pdf',
          createdAt: DateTime(2026),
          pinned: false,
          file: const HistoryFileDetails(name: 'report.pdf', sizeBytes: 4),
        ),
        path,
        onProgress: (progress) {
          if (progress >= 0.99) cancelled = true;
        },
        isCancelled: () => cancelled,
      );
      expect(await File(path).readAsBytes(), [1, 2, 3, 4]);
    },
  );
}

class _FailedHistory
    implements
        HistoryRepository,
        HistoryDownloadedFileRepository,
        HistoryFileDownloadCancellation {
  String? destination;
  @override
  Future<String?> downloadedFile(String id) async => null;
  @override
  Future<void> saveFile(String id, String path) async {
    destination = path;
    throw StateError('Source unavailable');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DownloadApi implements RustLibApi {
  String? itemId;
  @override
  Future<void> crateApiFilesStartFileDownload({
    required String id,
    required String destPath,
    required String token,
  }) async {
    itemId = id;
    await File(destPath).writeAsBytes([1, 2, 3, 4]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OperationsApi implements RustLibApi {
  static Map<String, Object?> _record(String id) => {
    'id': id,
    'item_id': 'clip-$id',
    'name': 'a.pdf',
    'kind': 'receive',
    'phase': 'interrupted',
    'source_device': 'Android',
    'destination_device': 'Mac',
    'written': 1,
    'total': 4,
    'started_at': 0,
    'local_path': '/saved/$id',
  };

  @override
  Future<String> crateApiFilesFileOperations({
    required bool clear,
    String? before,
    String? id,
  }) async => jsonEncode([
    {..._record('set'), 'file_count': 3, 'resumable': true},
    _record('single'),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CommittedHistory extends _FailedHistory
    implements HistoryFileProgressRepository {
  @override
  Future<void> saveFileWithProgress(
    String id,
    String path,
    void Function(int written, int total) onProgress,
  ) async {
    await File(path).writeAsBytes([1, 2, 3, 4]);
    onProgress(4, 4);
  }
}
