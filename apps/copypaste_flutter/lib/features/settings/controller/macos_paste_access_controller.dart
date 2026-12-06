import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/widgets.dart';

import '../../../platform/macos/macos_paste_access.dart';

/// Follows the macOS "Paste from Other Apps" setting while Settings is open;
/// the user changes it in System Settings, so it is read again on resume.
class MacosPasteAccessController extends ChangeNotifier
    with WidgetsBindingObserver {
  MacosPasteAccessController(this._gateway);

  final MacosPasteAccessGateway _gateway;
  MacosPasteAccess? _access;
  bool _disposed = false;
  bool _observing = false;
  String? _error;

  /// Null while unknown; the row stays hidden.
  MacosPasteAccess? get access => _access;
  String? get error => _error;

  Future<void> refresh() async {
    if (_disposed) return;
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    MacosPasteAccess? next;
    try {
      next = await _gateway.read();
    } catch (_) {
      next = null;
    }
    if (_disposed || next == _access) return;
    _access = next;
    notifyListeners();
  }

  Future<void> openSettings() async {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
    var opened = false;
    try {
      opened = await _gateway.openSettings();
    } catch (_) {
      opened = false;
    }
    if (opened || _disposed) return;
    _error = AppStrings.current.sharedPasteAccessOpenFailed;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  @override
  void dispose() {
    _disposed = true;
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
