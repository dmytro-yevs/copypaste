import 'dart:async';

import '../models/history_models.dart';
import 'history_spoiler_controller.dart';
import 'secret_access.dart';

/// The one check History makes before it reveals or hands out a masked clip.
/// It asks the device owner as the secret unlock setting decides; a revealed
/// clip, and every clip while secrets are unlocked, goes ahead without asking.
class HistorySecretGate {
  HistorySecretGate(
    this._access,
    this._spoilers, {
    required Future<HistoryClip> Function(String id) clip,
  }) : _clip = clip;

  /// Null where the repository keeps no secret state; nothing asks then.
  final SecretAccess? _access;
  final HistorySpoilerController _spoilers;
  final Future<HistoryClip> Function(String id) _clip;

  /// Asks in the app where the device cannot verify its owner. Set by the
  /// view that can show the question; without it such a device refuses.
  Future<bool> Function()? confirmUnlock;

  /// Whether the content of [clips] may be revealed or used. Asks at most
  /// once for all of them.
  Future<bool> unlock(Iterable<HistoryClip> clips) async {
    final access = _access;
    if (access == null) return true;
    final locked = {
      for (final clip in clips)
        if (clip.masked && !_spoilers.allows(clip.id)) clip.id,
    };
    if (locked.isEmpty) return true;
    final allowed = await access.request(
      clipId: locked.length == 1 ? locked.single : null,
      confirmInApp: confirmUnlock,
    );
    if (allowed) unawaited(_spoilers.refresh());
    return allowed;
  }

  /// [unlock] for clips known by id; they are looked up only while secrets
  /// are locked.
  Future<bool> unlockIds(Iterable<String> ids) async {
    final access = _access;
    if (access == null || !_spoilers.locked) return true;
    final List<HistoryClip> clips;
    try {
      clips = await Future.wait([
        for (final id in ids)
          if (!_spoilers.allows(id)) _clip(id),
      ]);
    } catch (_) {
      // A clip that cannot be read may be a secret.
      return access.request(confirmInApp: confirmUnlock);
    }
    return unlock(clips);
  }
}
