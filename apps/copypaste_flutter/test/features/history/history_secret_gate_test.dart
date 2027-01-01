import 'dart:async';
import 'dart:io';

import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/controller/history_spoiler_controller.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
import 'package:copypaste_flutter/features/history/repository/history_file_importer.dart';
import 'package:copypaste_flutter/features/history/repository/history_file_transfer.dart';
import 'package:copypaste_flutter/features/history/repository/history_repository.dart';
import 'package:copypaste_flutter/platform/security/device_authenticator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a locked secret is handed out only after one verification; plain, '
      'unlocked and revealed clips never ask', () async {
    final repository = _Repository();
    addTearDown(repository.events.close);
    final authenticator = _Authenticator();
    final controller = HistoryController(
      repository,
      authenticator: authenticator,
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    expect(await controller.transfers.copyClip('plain'), isTrue);
    expect(authenticator.prompts, 0);

    authenticator.result = DeviceAuthResult.cancelled;
    expect(await controller.transfers.copyClip('secret'), isFalse);
    expect(repository.copies, ['plain']);

    authenticator.result = DeviceAuthResult.success;
    expect(await controller.transfers.copyClip('secret'), isTrue);
    expect(authenticator.prompts, 2);
    expect(repository.unlocks, 1);
    expect(await controller.transfers.copyClip('secret'), isTrue);
    expect(authenticator.prompts, 2);

    // Locked again, a revealed clip is still used without asking.
    repository.state = const HistorySpoilerState(10, {}, locked: true);
    await controller.spoilers.refresh();
    await controller.spoilers.setRevealed('secret', true);
    expect(await controller.transfers.copyClip('secret'), isTrue);
    expect(authenticator.prompts, 2);
    expect(repository.copies, ['plain', 'secret', 'secret', 'secret']);
  });

  test('a received image is fetched before it is copied, and the reason is '
      'shown when its device is away', () async {
    final repository = _Repository();
    addTearDown(repository.events.close);
    final folder = await Directory.systemTemp.createTemp('copypaste-test-');
    addTearDown(() => folder.delete(recursive: true));
    final controller = HistoryController(
      repository,
      authenticator: _Authenticator(),
      fileTransfer: HistoryFileTransfer(
        repository,
        temporaryDirectory: () async => folder,
      ),
    );
    addTearDown(controller.dispose);
    await controller.initialize();

    repository.sourceAway = true;
    expect(await controller.transfers.copyClip('image'), isFalse);
    expect(controller.errors.message, 'The source device is unavailable.');
    expect(repository.copies, isEmpty);

    repository.sourceAway = false;
    expect(await controller.transfers.copyClip('image'), isTrue);
    expect(repository.copies, ['image']);
  });
}

class _Authenticator implements DeviceAuthenticator {
  DeviceAuthResult result = DeviceAuthResult.success;
  int prompts = 0;

  @override
  Future<DeviceAuthAvailability> availability() async =>
      DeviceAuthAvailability.available;

  @override
  Future<DeviceAuthResult> authenticate({required String reason}) async {
    prompts++;
    return result;
  }
}

class _Repository extends Fake
    implements HistoryRepository, HistorySpoilerRepository {
  final events = StreamController<HistoryRuntimeEvent>.broadcast();
  final copies = <String>[];
  int unlocks = 0;
  bool sourceAway = false;
  bool fetched = false;
  HistorySpoilerState state = const HistorySpoilerState(0, {}, locked: true);

  static final _clips = [
    HistoryClip(
      id: 'plain',
      contentType: 'text',
      preview: 'Plain',
      createdAt: DateTime.utc(2026),
      pinned: false,
    ),
    HistoryClip(
      id: 'secret',
      contentType: 'text',
      preview: '',
      createdAt: DateTime.utc(2026),
      pinned: false,
      secret: true,
    ),
    HistoryClip(
      id: 'image',
      contentType: 'file',
      preview: 'Clipboard image.png',
      createdAt: DateTime.utc(2026),
      pinned: false,
      file: const HistoryFileDetails(
        name: 'Clipboard image.png',
        mimeType: 'image/png',
      ),
    ),
  ];

  @override
  Stream<HistoryRuntimeEvent> watch() => events.stream;

  @override
  Future<HistoryFacets> facets() async => const HistoryFacets();

  @override
  Future<HistoryClipPage> query({
    required HistoryQuery query,
    required int limit,
    String? cursor,
  }) async => HistoryClipPage(items: _clips);

  @override
  Future<HistoryClip> get(String id) async =>
      _clips.firstWhere((clip) => clip.id == id);

  @override
  Future<void> copy(String id) async {
    if (id == 'image' && !fetched) {
      throw const HistoryFileOperationException(
        'Download this file before copying it.',
      );
    }
    copies.add(id);
  }

  @override
  Future<void> saveFile(String id, String destinationPath) async {
    if (sourceAway) {
      throw const HistoryFileOperationException(
        'The source device is unavailable.',
      );
    }
    await File(destinationPath).writeAsBytes(const [1, 2, 3]);
    fetched = true;
  }

  @override
  Future<HistorySpoilerState> readSpoilers() async => state;

  @override
  Future<HistorySpoilerState> unlockSecrets() async {
    unlocks++;
    return state = HistorySpoilerState(state.revision + 1, state.revealedIds);
  }

  @override
  Future<HistorySpoilerState> setSpoilerRevealed(
    String? id,
    bool revealed,
  ) async => state = HistorySpoilerState(state.revision + 1, {
    if (revealed && id != null) id,
  }, locked: state.locked);
}
