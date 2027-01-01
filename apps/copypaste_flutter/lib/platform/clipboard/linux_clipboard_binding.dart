import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Creates the binding of an engine; call it before anything else uses one.
void initializeWidgetsBinding() {
  if (Platform.isLinux) {
    LinuxClipboardBinding();
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
}

class LinuxClipboardBinding extends WidgetsFlutterBinding {
  @override
  BinaryMessenger createBinaryMessenger() =>
      ClipboardFormatsMessenger(super.createBinaryMessenger());
}

/// Lets the Linux runner answer [Clipboard.hasStrings] from the names of the
/// formats on the clipboard.
///
/// Text fields ask on every focus of their window, and Flutter's Linux engine
/// answers by fetching the whole text. GNOME Shell writes a large text into the
/// pipe of the window without returning to its main loop, so the desktop
/// freezes when the window waits for the Shell at that moment.
/// See https://gitlab.gnome.org/GNOME/mutter/-/issues/5301.
class ClipboardFormatsMessenger implements BinaryMessenger {
  const ClipboardFormatsMessenger(this._messenger);

  static const channel = 'com.copypaste.app/linux_clipboard';

  final BinaryMessenger _messenger;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    final platform = SystemChannels.platform;
    final asksForText =
        channel == platform.name &&
        platform.codec.decodeMethodCall(message).method ==
            'Clipboard.hasStrings';
    return _messenger.send(
      asksForText ? ClipboardFormatsMessenger.channel : channel,
      message,
    );
  }

  @override
  void setMessageHandler(String channel, MessageHandler? handler) =>
      _messenger.setMessageHandler(channel, handler);

  @override
  Future<void> handlePlatformMessage(
    String channel,
    ByteData? data,
    ui.PlatformMessageResponseCallback? callback,
  ) =>
      // The interface still requires the deprecated method.
      // ignore: deprecated_member_use
      _messenger.handlePlatformMessage(channel, data, callback);
}
