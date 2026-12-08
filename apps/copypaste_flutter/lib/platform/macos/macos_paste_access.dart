import 'package:flutter/services.dart';

/// CopyPaste's entry in the macOS "Paste from Other Apps" setting.
enum MacosPasteAccess {
  /// macOS before 15.4 has no such setting.
  unrestricted,

  /// macOS has not asked yet; it may ask once on the next copy.
  notAsked,

  /// macOS would ask on every copy, so copies are not read.
  ask,
  allowed,
  denied;

  /// Copies from other apps are not saved until the user chooses Allow.
  bool get blocksCapture => this == ask || this == denied;

  /// Whether the setup row has anything to show.
  bool get applies => this != unrestricted;

  /// macOS lists CopyPaste in Privacy & Security once it has asked; only
  /// then can the user change the setting, so only then Settings shows it.
  bool get listedInSystemSettings =>
      this == ask || this == allowed || this == denied;
}

abstract interface class MacosPasteAccessGateway {
  Future<MacosPasteAccess> read();

  /// Opens Privacy & Security; false when System Settings did not open.
  Future<bool> openSettings();
}

class MethodChannelMacosPasteAccessGateway implements MacosPasteAccessGateway {
  MethodChannelMacosPasteAccessGateway({MethodChannel? channel})
    : _channel =
          channel ?? const MethodChannel('com.copypaste.app/macos_setup');

  final MethodChannel _channel;

  @override
  Future<MacosPasteAccess> read() async =>
      switch (await _channel.invokeMethod<String>('pasteAccess')) {
        'not_asked' => MacosPasteAccess.notAsked,
        'ask' => MacosPasteAccess.ask,
        'allowed' => MacosPasteAccess.allowed,
        'denied' => MacosPasteAccess.denied,
        _ => MacosPasteAccess.unrestricted,
      };

  @override
  Future<bool> openSettings() async =>
      await _channel.invokeMethod<bool>('openPasteAccessSettings') ?? false;
}
