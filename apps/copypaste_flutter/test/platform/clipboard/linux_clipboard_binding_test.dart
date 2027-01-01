import 'package:copypaste_flutter/platform/clipboard/linux_clipboard_binding.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('asking whether text can be pasted never fetches the text', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final sent = <String>[];
    messenger.allMessagesHandler = (channel, handler, message) async {
      sent.add(channel);
      return SystemChannels.platform.codec.encodeSuccessEnvelope({
        'value': true,
      });
    };
    addTearDown(() => messenger.allMessagesHandler = null);

    final platform = OptionalMethodChannel(
      SystemChannels.platform.name,
      SystemChannels.platform.codec,
      ClipboardFormatsMessenger(messenger),
    );
    expect(
      await platform.invokeMapMethod<String, Object?>('Clipboard.hasStrings'),
      {'value': true},
    );
    await platform.invokeMethod<Object?>('Clipboard.getData');
    expect(sent, [ClipboardFormatsMessenger.channel, platform.name]);
  });
}
