import 'dart:ffi';

import 'package:flutter/services.dart';
import 'package:pub_semver/pub_semver.dart';

/// The project's public pages, opened in the browser by the platform, which
/// trusts this repository's pages only. Nothing is sent from the app: a
/// problem report is an issue form the user completes and submits.
class ProjectPages {
  const ProjectPages({
    MethodChannel channel = const MethodChannel('com.copypaste.app/app_update'),
    Abi Function() abi = Abi.current,
  }) : _channel = channel,
       _abi = abi;

  final MethodChannel _channel;
  final Abi Function() _abi;

  static final documentation = Uri.parse(
    'https://github.com/dmytro-yevs/copypaste#readme',
  );
  static final _latestRelease = Uri.https(
    'github.com',
    '/dmytro-yevs/copypaste/releases/latest',
  );

  /// The release notes of [version], whose tag leaves out build metadata.
  static Uri releaseNotes(String version) {
    final parsed = Version.parse(version.trim());
    final tag = Version(
      parsed.major,
      parsed.minor,
      parsed.patch,
      pre: parsed.preRelease.isEmpty ? null : parsed.preRelease.join('.'),
    );
    return Uri.https('github.com', '/dmytro-yevs/copypaste/releases/tag/v$tag');
  }

  /// A new issue that names the app version, platform and system version.
  static Uri problemReport({
    required String platform,
    String? version,
    String? system,
  }) {
    final body = [
      'Version: ${version ?? 'unknown'}',
      'Platform: $platform',
      'System: ${system ?? 'unknown'}',
    ].join('\n');
    return Uri.parse(
      'https://github.com/dmytro-yevs/copypaste/issues/new'
      '?body=${Uri.encodeComponent('$body\n\n')}',
    );
  }

  Future<void> openDocumentation() => _open(documentation);

  /// The installed version's notes, or the latest release's when the
  /// version is unknown.
  Future<void> openReleaseNotes() async {
    final version = await _read('currentVersion');
    Uri page;
    try {
      page = version == null ? _latestRelease : releaseNotes(version);
    } on FormatException {
      page = _latestRelease;
    }
    await _open(page);
  }

  Future<void> reportProblem() async {
    final version = await _read('currentVersion');
    final system = await _read('systemVersion');
    await _open(
      problemReport(
        platform: _abi().toString(),
        version: version?.trim(),
        system: system?.trim(),
      ),
    );
  }

  /// Throws a [PlatformException] when the browser could not be opened.
  Future<void> _open(Uri page) async {
    try {
      await _channel.invokeMethod<void>('openProjectPage', {
        'url': page.toString(),
      });
    } on MissingPluginException {
      throw PlatformException(code: 'open_failed');
    }
  }

  Future<String?> _read(String method) async {
    try {
      return await _channel.invokeMethod<String>(method);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
