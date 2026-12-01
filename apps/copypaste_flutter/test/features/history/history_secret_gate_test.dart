import 'dart:async';

import 'package:copypaste_flutter/features/history/controller/history_controller.dart';
import 'package:copypaste_flutter/features/history/controller/history_spoiler_controller.dart';
import 'package:copypaste_flutter/features/history/models/history_models.dart';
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
  Future<void> copy(String id) async => copies.add(id);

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
