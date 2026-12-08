import 'package:copypaste_flutter/platform/macos/macos_paste_access.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/macos_paste_access');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'only Ask and Deny block capture; an unknown answer hides the row',
    () async {
      var answer = 'ask';
      messenger.setMockMethodCallHandler(channel, (call) async => answer);
      final gateway = MethodChannelMacosPasteAccessGateway(channel: channel);

      expect((await gateway.read()).blocksCapture, isTrue);
      answer = 'denied';
      expect((await gateway.read()).blocksCapture, isTrue);
      answer = 'not_asked';
      expect((await gateway.read()).blocksCapture, isFalse);
      answer = 'something-new';
      final unknown = await gateway.read();
      expect(unknown, MacosPasteAccess.unrestricted);
      expect(unknown.applies, isFalse);
    },
  );
}
