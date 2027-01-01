import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/sync_status.dart';

/// The synchronization status the header shows.
///
/// A reconnect passes through several states within milliseconds, and each one
/// changes the width of the header. A new state is shown once it has lasted
/// [settleAfter], or after [showAfter] when the states keep changing.
class SettledSyncStatus extends ValueNotifier<SyncStatus> {
  SettledSyncStatus(super.value);

  static const settleAfter = Duration(seconds: 2);
  static const showAfter = Duration(seconds: 6);

  SyncStatus? _pending;
  Timer? _settle;
  Timer? _show;

  void report(SyncStatus next) {
    if (_looksLike(value, next) || _showsAtOnce(next)) {
      _accept(next);
      return;
    }
    final changed = _pending == null || !_looksLike(_pending!, next);
    _pending = next;
    if (changed) {
      _settle?.cancel();
      _settle = Timer(settleAfter, _acceptPending);
    }
    _show ??= Timer(showAfter, _acceptPending);
  }

  /// The first status, a problem the user must act on, and their own changes.
  bool _showsAtOnce(SyncStatus next) =>
      (value.phase == SyncPhase.unavailable && value.peers.isEmpty) ||
      next.tone == SyncTone.error ||
      (next.phase == SyncPhase.disabled) !=
          (value.phase == SyncPhase.disabled) ||
      next.peers.length != value.peers.length;

  bool _looksLike(SyncStatus a, SyncStatus b) =>
      a.label == b.label &&
      a.tone == b.tone &&
      a.peers.length == b.peers.length;

  void _acceptPending() => _accept(_pending!);

  void _accept(SyncStatus next) {
    _cancel();
    value = next;
  }

  void _cancel() {
    _pending = null;
    _settle?.cancel();
    _show?.cancel();
    _settle = _show = null;
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }
}
