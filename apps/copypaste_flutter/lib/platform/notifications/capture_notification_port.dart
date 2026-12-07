import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:path_provider/path_provider.dart';

import 'capture_notification_preview.dart';
import 'app_notification_service.dart';

abstract interface class CaptureNotificationPort {
  Future<void> initialize();

  Future<bool> requestPermission();

  Future<void> showCaptured({CaptureNotificationPreview? preview});
}

class PlatformCaptureNotificationPort implements CaptureNotificationPort {
  PlatformCaptureNotificationPort({
    FlutterLocalNotificationsPlugin? plugin,
    Future<Directory> Function()? cacheDirectory,
  }) : _notifications = plugin == null
           ? AppNotificationService.instance
           : AppNotificationService(plugin: plugin),
       _cacheDirectory = cacheDirectory ?? getApplicationCacheDirectory;

  static const _previewPrefix = 'notification-preview-';

  final AppNotificationService _notifications;
  final Future<Directory> Function() _cacheDirectory;
  FlutterLocalNotificationsPlugin get _plugin => _notifications.plugin;
  bool _initialized = false;
  Future<void>? _leftoversRemoved;
  Directory? _previewDirectory;

  @override
  Future<void> initialize() async {
    if (_initialized || Platform.isAndroid) return;
    await (_leftoversRemoved ??= _removeLeftovers());
    await _notifications.initialize();
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() => _notifications.requestPermission();

  @override
  Future<void> showCaptured({CaptureNotificationPreview? preview}) async {
    if (Platform.isAndroid) return;
    await initialize();
    Directory? written;
    try {
      final image = preview?.imagePng;
      if (image != null) written = await _writePreview(image);
    } catch (_) {
      // An unavailable image cache must not suppress the notification text.
    }
    final imagePath = written == null ? null : _previewFile(written).path;
    var posted = false;
    try {
      await _plugin.show(
        id: 2208,
        title: AppStrings.current.platformCaptureNotificationTitle,
        body:
            preview?.text ?? AppStrings.current.platformCaptureNotificationBody,
        notificationDetails: NotificationDetails(
          macOS: DarwinNotificationDetails(
            presentSound: false,
            attachments: imagePath == null
                ? null
                : [DarwinNotificationAttachment(imagePath)],
          ),
          windows: WindowsNotificationDetails(
            audio: WindowsNotificationAudio.silent(),
            images: imagePath == null
                ? const []
                : [WindowsImage(Uri.file(imagePath), altText: preview!.text)],
          ),
          linux: LinuxNotificationDetails(
            icon: imagePath == null ? null : FilePathLinuxIcon(imagePath),
            suppressSound: true,
          ),
        ),
      );
      posted = true;
    } finally {
      // Linux and Windows read the image path lazily, so a preview is removed
      // only once the notification that shows it has been replaced.
      final unused = posted ? _previewDirectory : written;
      if (posted) _previewDirectory = written;
      if (unused != null) await _remove(unused);
    }
  }

  /// Writes into a new randomly named directory in the per-user cache that no
  /// other account can read or plant files in. `Directory.createTemp` applies
  /// the umask on Linux, so POSIX hosts call `mkdtemp`, which creates it 0700.
  Future<Directory> _writePreview(Uint8List png) async {
    final cache = await _cacheDirectory();
    final directory = Platform.isWindows
        ? await cache.createTemp(_previewPrefix)
        : _privateTemporaryDirectory('${cache.path}/$_previewPrefix');
    try {
      final file = _previewFile(directory);
      await file.create(exclusive: true);
      await file.writeAsBytes(png, flush: true);
      return directory;
    } catch (_) {
      await _remove(directory);
      rethrow;
    }
  }

  static File _previewFile(Directory directory) =>
      File('${directory.path}${Platform.pathSeparator}preview.png');

  /// Previews of a previous run, and the fixed-name file older builds kept in
  /// the shared temporary directory.
  Future<void> _removeLeftovers() async {
    try {
      final root = await _cacheDirectory();
      await for (final entry in root.list(followLinks: false)) {
        final name = entry.path.split(Platform.pathSeparator).last;
        if (entry is Directory && name.startsWith(_previewPrefix)) {
          await _remove(entry);
        }
      }
      final temporary = await getTemporaryDirectory();
      await File(
        '${temporary.path}${Platform.pathSeparator}copypaste-capture-preview.png',
      ).delete();
    } catch (_) {
      // Leftovers must not block notifications; the next start retries.
    }
  }

  static Future<void> _remove(Directory directory) async {
    try {
      await directory.delete(recursive: true);
    } on FileSystemException {
      // Already removed, for example by the OS clearing its caches.
    }
  }
}

class NotificationPermissionDenied implements Exception {
  const NotificationPermissionDenied();
}

@Native<Pointer<Uint8> Function(Pointer<Uint8>)>(
  symbol: 'mkdtemp',
  isLeaf: true,
)
external Pointer<Uint8> _mkdtemp(Pointer<Uint8> template);

Directory _privateTemporaryDirectory(String prefix) {
  final template = Uint8List.fromList([...utf8.encode('${prefix}XXXXXX'), 0]);
  if (_mkdtemp(template.address) == nullptr) {
    throw FileSystemException('Could not create a private directory', prefix);
  }
  return Directory(utf8.decode(template.sublist(0, template.length - 1)));
}
