import 'package:copypaste_flutter/platform/pairing/pairing_presentation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('test/pairing-presentation');

  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('toggles capture protection through the native host channel', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return true;
        });
    final protection = MethodChannelPairingCaptureProtection(channel: channel);

    expect(await protection.setEnabled(true), isTrue);
    expect(await protection.setEnabled(false), isTrue);

    expect(calls.map((call) => call.method), [
      'setCaptureProtection',
      'setCaptureProtection',
    ]);
    expect(calls.first.arguments, <String, Object>{'enabled': true});
    expect(calls.last.arguments, <String, Object>{'enabled': false});
  });
}
