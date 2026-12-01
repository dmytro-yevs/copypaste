import 'package:copypaste_flutter/generated/api/history.dart' as runtime;

import '../controller/history_spoiler_controller.dart';

HistorySpoilerState historySpoilerState(runtime.SpoilerState state) =>
    HistorySpoilerState(
      state.revision.toInt(),
      state.revealedIds.toSet(),
      locked: state.locked,
    );

/// The runtime's secret state, for surfaces without a history repository.
class RuntimeSecretAccessRepository implements SecretAccessRepository {
  const RuntimeSecretAccessRepository();

  @override
  Future<HistorySpoilerState> readSpoilers() async =>
      historySpoilerState(await runtime.getSpoilerState());

  @override
  Future<HistorySpoilerState> unlockSecrets() async =>
      historySpoilerState(await runtime.unlockSecrets());
}
