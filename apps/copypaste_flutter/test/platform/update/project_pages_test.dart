import 'dart:ffi';

import 'package:copypaste_flutter/platform/update/project_pages.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test/project_pages');

  test('release notes name the installed tag without build metadata', () {
    expect(
      ProjectPages.releaseNotes('1.3.3+42').toString(),
      'https://github.com/dmytro-yevs/copypaste/releases/tag/v1.3.3',
    );
  });

  test('a problem report opens a prefilled issue and sends nothing', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return switch (call.method) {
            'currentVersion' => '1.3.3',
            'systemVersion' => '15.1.0',
            _ => null,
          };
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await const ProjectPages(
      channel: channel,
      abi: _macosArm64,
    ).reportProblem();

    expect(calls.map((call) => call.method), [
      'currentVersion',
      'systemVersion',
      'openProjectPage',
    ]);
    final page = Uri.parse((calls.last.arguments as Map)['url'] as String);
    expect(page.path, '/dmytro-yevs/copypaste/issues/new');
    expect(page.queryParameters.keys, ['body']);
    expect(
      page.queryParameters['body'],
      'Version: 1.3.3\nPlatform: macos_arm64\nSystem: 15.1.0\n\n',
    );
  });
}

Abi _macosArm64() => Abi.macosArm64;
