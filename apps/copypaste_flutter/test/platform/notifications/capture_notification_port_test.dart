import 'dart:io';
import 'dart:typed_data';

import 'package:copypaste_flutter/platform/notifications/capture_notification_port.dart';
import 'package:copypaste_flutter/platform/notifications/capture_notification_preview.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('previews use private unique files removed once replaced', () async {
    final root = await Directory.systemTemp.createTemp('capture-preview-');
    addTearDown(() => root.delete(recursive: true));
    final leftover = await Directory(
      '${root.path}/notification-preview-previous-run',
    ).create();
    final plugin = _Notifications();
    final port = PlatformCaptureNotificationPort(
      plugin: plugin,
      cacheDirectory: () async => root,
    );
    final preview = CaptureNotificationPreview(
      text: 'Image',
      imagePng: Uint8List.fromList([1, 2, 3]),
    );

    await port.showCaptured(preview: preview);
    await port.showCaptured(preview: preview);

    expect(leftover.existsSync(), isFalse);
    expect(plugin.existedWhenShown, [true, true]);
    final [first, second] = plugin.imagePaths;
    expect(first, isNot(second));
    expect(File(first).parent.existsSync(), isFalse);
    expect(File(second).readAsBytesSync(), [1, 2, 3]);
    if (!Platform.isWindows) {
      expect(File(second).parent.statSync().mode & 0x1ff, 0x1c0);
    }
  });
}

class _Notifications implements FlutterLocalNotificationsPlugin {
  final imagePaths = <String>[];
  final existedWhenShown = <bool>[];

  @override
  Future<bool?> initialize({
    required InitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
    onDidReceiveBackgroundNotificationResponse,
  }) async => true;

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails,
    String? payload,
  }) async {
    final path = (notificationDetails!.linux!.icon! as FilePathLinuxIcon).path;
    imagePaths.add(path);
    existedWhenShown.add(File(path).existsSync());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
