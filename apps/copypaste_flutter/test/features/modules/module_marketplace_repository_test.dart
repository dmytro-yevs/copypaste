import '../../support/temporary_payloads.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:pub_semver/pub_semver.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:copypaste_flutter/features/modules/models/module_marketplace_models.dart';
import 'package:copypaste_flutter/features/modules/models/module_models.dart';
import 'package:copypaste_flutter/features/modules/repository/github_module_marketplace_repository.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/platform/modules/module_marketplace_platform.dart';
import 'package:copypaste_flutter/platform/update/app_update_platform.dart';
import 'package:copypaste_flutter/shared/security/minisign_verifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final target = ModuleMarketplaceTarget(
    platform: 'macos',
    architecture: 'aarch64',
    appVersion: Version.parse('1.0.3'),
  );
  Map<String, Object> catalog() => {
    'schema_version': 1,
    'modules': [
      {
        'id': 'copypaste.ocr',
        'title': 'OCR',
        'description': 'Recognize images offline.',
        'version': '0.1.0',
        'app_versions': '>=1.0.0, <2.0.0',
        'artifacts': [
          for (final target in const [
            ('macos', 'aarch64'),
            ('windows', 'x86_64'),
            ('linux', 'x86_64'),
            ('linux', 'aarch64'),
            ('android', 'arm'),
            ('android', 'aarch64'),
            ('android', 'x86_64'),
          ])
            {
              'platform': target.$1,
              'architecture': target.$2,
              'url':
                  'https://github.com/dmytro-yevs/copypaste/releases/download/module-copypaste.ocr-v0.1.0/ocr-${target.$1}-${target.$2}.cpmodule',
              'size_bytes': 7,
              'sha256': sha256.convert(utf8.encode('package')).toString(),
            },
        ],
      },
    ],
  };

  test(
    'selects exact platform, process architecture, and app compatibility',
    () {
      for (final artifactTarget in const [
        ('macos', 'aarch64'),
        ('windows', 'x86_64'),
        ('linux', 'x86_64'),
        ('linux', 'aarch64'),
        ('android', 'arm'),
        ('android', 'aarch64'),
        ('android', 'x86_64'),
      ]) {
        final modules = const ModuleCatalogParser().parse(
          jsonEncode(catalog()),
          ModuleMarketplaceTarget(
            platform: artifactTarget.$1,
            architecture: artifactTarget.$2,
            appVersion: target.appVersion,
          ),
        );
        expect(
          modules.single.supportedPlatforms,
          unorderedEquals(ModulePlatform.values),
        );
        expect(
          modules.single.artifact!.downloadUri.path,
          endsWith('ocr-${artifactTarget.$1}-${artifactTarget.$2}.cpmodule'),
        );
      }
      for (final version in ['0.9.0', '2.0.0']) {
        expect(
          const ModuleCatalogParser().parse(
            jsonEncode(catalog()),
            ModuleMarketplaceTarget(
              platform: 'macos',
              architecture: 'aarch64',
              appVersion: Version.parse(version),
            ),
          ),
          hasLength(1),
        );
      }
      expect(
        const ModuleCatalogParser().parse(
          jsonEncode(catalog()),
          ModuleMarketplaceTarget(
            platform: 'android',
            architecture: 'x86',
            appVersion: target.appVersion,
          ),
        ),
        hasLength(1),
      );
    },
  );

  test(
    'preserves Android-only support on every target including unavailable ABIs',
    () {
      final body = catalog();
      final entry = (body['modules'] as List).single as Map;
      entry['supported_platforms'] = ['android'];
      entry['artifacts'] = (entry['artifacts'] as List)
          .where((artifact) => (artifact as Map)['platform'] == 'android')
          .toList();
      for (final platform in ['macos', 'windows', 'linux', 'android']) {
        for (final architecture in ['aarch64', 'x86']) {
          final module = const ModuleCatalogParser()
              .parse(
                jsonEncode(body),
                ModuleMarketplaceTarget(
                  platform: platform,
                  architecture: architecture,
                  appVersion: target.appVersion,
                ),
              )
              .single;
          expect(module.supportedPlatforms, [ModulePlatform.android]);
          expect(
            module.canInstall,
            platform == 'android' && architecture == 'aarch64',
          );
        }
      }
    },
  );

  test('keeps a module whose catalog entry names unknown targets', () {
    final body = catalog();
    final entry = (body['modules'] as List).single as Map;
    final artifacts = entry['artifacts'] as List<Map<String, Object>>;
    artifacts.add({
      ...artifacts.first,
      'platform': 'fuchsia',
      'architecture': 'riscv64',
      'url':
          'https://github.com/dmytro-yevs/copypaste/releases/download/module-copypaste.ocr-v0.1.0/ocr-fuchsia-riscv64.cpmodule',
    });
    entry['supported_platforms'] = [
      'macos',
      'windows',
      'linux',
      'android',
      'fuchsia',
    ];
    entry['localizations'] = {
      'uk': {'title': 'Р' * 201, 'description': 'Офлайн.'},
    };
    final module = const ModuleCatalogParser()
        .parse(jsonEncode(body), target)
        .single;
    expect(module.supportedPlatforms, unorderedEquals(ModulePlatform.values));
    expect(module.canInstall, isTrue);
    addTearDown(() => AppStrings.useLocale(const Locale('en')));
    AppStrings.useLocale(const Locale('uk'));
    expect((module.title, module.description), ('OCR', 'Офлайн.'));
  });

  test('shows catalog translations with an English fallback', () {
    final body = catalog();
    final entry = (body['modules'] as List).single as Map;
    entry['instructions'] = 'Open an image.';
    entry['localizations'] = {
      'uk': {
        'title': 'Розпізнавання',
        'description': 'Офлайн.',
        'instructions': 'Відкрийте зображення.',
      },
      'pt': {'title': 'Reconhecimento'},
    };
    final module = const ModuleCatalogParser()
        .parse(jsonEncode(body), target)
        .single;
    addTearDown(() => AppStrings.useLocale(const Locale('en')));
    expect(module.title, 'OCR');
    AppStrings.useLocale(const Locale('uk'));
    expect(
      (module.title, module.description, module.instructions),
      ('Розпізнавання', 'Офлайн.', 'Відкрийте зображення.'),
    );
    AppStrings.useLocale(const Locale('pt'));
    expect(module.title, 'Reconhecimento');
    expect(module.description, 'Recognize images offline.');
    expect(module.instructions, 'Open an image.');

    ((body['modules'] as List).single as Map)['localizations'] = {
      'uk': {'title': ' '},
    };
    expect(
      () => const ModuleCatalogParser().parse(jsonEncode(body), target),
      throwsA(isA<ModulesException>()),
    );
  });

  test(
    'rejects platform declarations that disagree with published artifacts',
    () {
      for (final platforms in [
        <String>[],
        ['android', 'android'],
        ['ios'],
        ['android'],
      ]) {
        final body = catalog();
        ((body['modules'] as List).single as Map)['supported_platforms'] =
            platforms;
        expect(
          () => const ModuleCatalogParser().parse(jsonEncode(body), target),
          throwsA(isA<ModulesException>()),
        );
      }
    },
  );

  test(
    'keeps incompatible modules visible with exact app and OS requirements',
    () {
      final body = catalog();
      final module = (body['modules'] as List).first as Map;
      module['app_versions'] = '>=1.0.6, <2.0.0';
      for (final artifact in module['artifacts'] as List) {
        (artifact as Map)['minimum_system_version'] = '14.0.0';
      }
      final oldApp = const ModuleCatalogParser()
          .parse(
            jsonEncode(body),
            ModuleMarketplaceTarget(
              platform: 'macos',
              architecture: 'aarch64',
              appVersion: Version.parse('1.0.4'),
              systemVersion: Version.parse('26.0.0'),
            ),
          )
          .single;
      expect(oldApp.availability, ModuleAvailability.appVersion);
      expect(oldApp.canInstall, isFalse);
      expect(oldApp.appRequirement, contains('1.0.6'));
      final oldSystem = const ModuleCatalogParser()
          .parse(
            jsonEncode(body),
            ModuleMarketplaceTarget(
              platform: 'macos',
              architecture: 'aarch64',
              appVersion: Version.parse('1.0.6'),
              systemVersion: Version.parse('13.0.0'),
            ),
          )
          .single;
      expect(oldSystem.availability, ModuleAvailability.systemVersion);
      expect(oldSystem.unavailableReason, 'Requires macOS 14 or newer.');
      expect(oldSystem.canInstall, isFalse);
      final compatible = const ModuleCatalogParser()
          .parse(
            jsonEncode(body),
            ModuleMarketplaceTarget(
              platform: 'macos',
              architecture: 'aarch64',
              appVersion: Version.parse('1.0.6'),
              systemVersion: Version.parse('14.0.0'),
            ),
          )
          .single;
      expect(compatible.canInstall, isTrue);
      final unknownApp = const ModuleCatalogParser()
          .parse(
            jsonEncode(body),
            const ModuleMarketplaceTarget(
              platform: 'macos',
              architecture: 'aarch64',
              appVersion: null,
            ),
          )
          .single;
      expect(unknownApp.canInstall, isFalse);
      expect(unknownApp.availability, ModuleAvailability.appVersion);
    },
  );

  test(
    'reads native versions and preserves app prerelease compatibility',
    () async {
      const channel = MethodChannel('test/modules/system-version');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async =>
                call.method == 'systemVersion' ? '16' : '1.0.6-beta.1',
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final platform = ModuleMarketplacePlatform(
        appPlatform: MethodChannelAppUpdatePlatform(channel: channel),
        systemChannel: channel,
        currentAbi: () => Abi.androidArm64,
      );
      final versions = await platform.currentTarget();
      expect(versions.appVersion, Version.parse('1.0.6-beta.1'));
      expect(versions.systemVersion, Version.parse('16.0.0'));
      final upcoming = await platform.currentTarget(
        appVersion: Version.parse('1.1.0'),
      );
      expect(upcoming.appVersion, Version.parse('1.1.0'));
      expect(upcoming.platform, versions.platform);
      expect(upcoming.architecture, versions.architecture);
      expect(upcoming.systemVersion, versions.systemVersion);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => null);
      final unknown = await platform.currentTarget();
      expect(unknown.appVersion, isNull);
      expect(unknown.systemVersion, isNull);
    },
  );

  test(
    'uses the normalized GNU libc version at the Linux marketplace boundary',
    () async {
      const channel = MethodChannel('test/modules/linux-system-version');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => call.method == 'systemVersion' ? '2.39.0' : '1.0.6',
          );
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final platform = ModuleMarketplacePlatform(
        appPlatform: MethodChannelAppUpdatePlatform(channel: channel),
        systemChannel: channel,
        currentAbi: () => Abi.linuxX64,
      );
      final target = await platform.currentTarget();
      expect(target.platform, 'linux');
      expect(target.systemVersion, Version.parse('2.39.0'));

      final body = catalog();
      for (final artifact
          in ((body['modules'] as List).single as Map)['artifacts'] as List) {
        if ((artifact as Map)['platform'] == 'linux') {
          artifact['minimum_system_version'] = '2.39.0';
        }
      }
      final supported = const ModuleCatalogParser()
          .parse(jsonEncode(body), target)
          .single;
      expect(supported.canInstall, isTrue);
      expect(supported.systemRequirement, 'glibc 2.39 or newer');

      final older = const ModuleCatalogParser()
          .parse(
            jsonEncode(body),
            ModuleMarketplaceTarget(
              platform: 'linux',
              architecture: 'x86_64',
              appVersion: Version.parse('1.0.6'),
              systemVersion: Version.parse('2.38.9'),
            ),
          )
          .single;
      expect(older.availability, ModuleAvailability.systemVersion);
      expect(older.unavailableReason, 'Requires glibc 2.39 or newer.');
    },
  );

  test(
    'rejects duplicate modules, duplicate targets, invalid metadata and foreign URLs',
    () {
      final malformed = <Map<String, Object>>[];
      final duplicate = catalog();
      (duplicate['modules'] as List).add((duplicate['modules'] as List).first);
      malformed.add(duplicate);
      for (final mutation in [
        (Map<Object?, Object?> module) => module['version'] = '0.2.0-beta',
        (Map<Object?, Object?> module) => module['title'] = '',
        (Map<Object?, Object?> module) => module['id'] = 'third-party.ocr',
        (Map<Object?, Object?> module) => (module['artifacts'] as List).add(
          (module['artifacts'] as List).first,
        ),
        (Map<Object?, Object?> module) =>
            ((module['artifacts'] as List).first as Map)['url'] =
                'https://example.com/ocr.cpmodule',
        (Map<Object?, Object?> module) =>
            ((module['artifacts'] as List).first as Map)['size_bytes'] =
                maximumModulePackageBytes + 1,
        (Map<Object?, Object?> module) =>
            ((module['artifacts'] as List).first as Map)['sha256'] =
                'incorrect',
      ]) {
        final value = catalog();
        mutation((value['modules'] as List).first as Map);
        malformed.add(value);
      }
      for (final value in malformed) {
        expect(
          () => const ModuleCatalogParser().parse(jsonEncode(value), target),
          throwsA(isA<ModulesException>()),
        );
      }
    },
  );

  test(
    'maps all supported process ABIs without guessing from the device name',
    () {
      final expected = {
        Abi.macosArm64: ('macos', 'aarch64'),
        Abi.macosX64: ('macos', 'x86_64'),
        Abi.windowsArm64: ('windows', 'aarch64'),
        Abi.windowsX64: ('windows', 'x86_64'),
        Abi.windowsIA32: ('windows', 'x86'),
        Abi.androidArm64: ('android', 'aarch64'),
        Abi.androidArm: ('android', 'arm'),
        Abi.androidX64: ('android', 'x86_64'),
        Abi.androidIA32: ('android', 'x86'),
        Abi.linuxX64: ('linux', 'x86_64'),
        Abi.linuxArm64: ('linux', 'aarch64'),
      };
      for (final entry in expected.entries) {
        expect(ModuleMarketplacePlatform.targetForAbi(entry.key), entry.value);
      }
      expect(
        () => ModuleMarketplacePlatform.targetForAbi(Abi.fuchsiaArm64),
        throwsA(isA<ModulesException>()),
      );
    },
  );

  test(
    'creates missing cache directories, authenticates downloads, and cleans private staging',
    () async {
      final client = _Client();
      final directory = await Directory.systemTemp.createTemp(
        'marketplace-test-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final cache = Directory('${directory.path}/missing/cache');
      expect(await cache.exists(), isFalse);
      final body = utf8.encode(jsonEncode(catalog()));
      final (publicKey, signature) = await _sign(body);
      client.routes[moduleCatalogName] = _Response(body);
      client.routes['$moduleCatalogName.sig'] = _Response(
        utf8.encode(signature),
      );
      final repository = GitHubModuleMarketplaceRepository(
        temporaryDirectory: () async => cache,
        currentTarget: () async => target,
        client: client,
        signatureVerifier: MinisignVerifier(publicKeyBase64: publicKey),
        preferences: _Preferences(),
      );
      addTearDown(repository.dispose);
      final module = (await repository.list()).single;
      expect(await cache.exists(), isTrue);
      expect(await temporaryPayloads(cache), isEmpty);
      await cache.delete(recursive: true);
      client.routes[module.artifact!.downloadUri.pathSegments.last] = _Response(
        utf8.encode('package'),
      );
      final progress = <double>[];
      final package = await repository.download(
        module,
        onProgress: progress.add,
      );
      expect(await File(package.path).readAsString(), 'package');
      expect(progress.last, 1);
      await package.dispose();
      expect(await cache.exists(), isTrue);
      expect(await temporaryPayloads(cache), isEmpty);

      client.routes[module.artifact!.downloadUri.pathSegments.last] = _Response(
        utf8.encode('changed'),
      );
      await expectLater(
        repository.download(module, onProgress: (_) {}),
        throwsA(isA<ModulesException>()),
      );
      expect(await temporaryPayloads(cache), isEmpty);
      client.routes[moduleCatalogName] = _Response(
        utf8.encode(jsonEncode({'schema_version': 1, 'modules': <Object?>[]})),
      );
      await expectLater(repository.list(), throwsA(isA<ModulesException>()));
      expect(await temporaryPayloads(cache), isEmpty);
    },
  );

  test(
    'rejects untrusted redirects and oversized streams before installation',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'marketplace-network-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final client = _Client();
      final repository = GitHubModuleMarketplaceRepository(
        temporaryDirectory: () async => directory,
        currentTarget: () async => target,
        client: client,
      );
      addTearDown(repository.dispose);
      client.routes[moduleCatalogName] = _Response(
        [],
        statusCode: 302,
        location: 'http://example.com/catalog',
      );
      await expectLater(repository.list(), throwsA(isA<ModulesException>()));
      expect(client.requests, hasLength(1));
      client.routes[moduleCatalogName] = _Response(
        List.filled(2 * 1024 * 1024 + 1, 0),
        contentLength: -1,
      );
      await expectLater(repository.list(), throwsA(isA<ModulesException>()));
      expect(await temporaryPayloads(directory), isEmpty);
      client.routes[moduleCatalogName] = _Response([], statusCode: 404);
      expect(await repository.list(), isEmpty);
      expect(await temporaryPayloads(directory), isEmpty);
    },
  );

  test(
    'rejects a legacy catalog signature for the Linux-capable feed',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'marketplace-feed-signature-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final client = _Client();
      final body = utf8.encode(jsonEncode(catalog()));
      final (publicKey, legacySignature) = await _sign(
        body,
        fileName: 'modules.json',
      );
      client.routes[moduleCatalogName] = _Response(body);
      client.routes['$moduleCatalogName.sig'] = _Response(
        utf8.encode(legacySignature),
      );
      final repository = GitHubModuleMarketplaceRepository(
        temporaryDirectory: () async => directory,
        currentTarget: () async => target,
        client: client,
        signatureVerifier: MinisignVerifier(publicKeyBase64: publicKey),
      );
      addTearDown(repository.dispose);

      await expectLater(repository.list(), throwsA(isA<ModulesException>()));
    },
  );

  test(
    'refuses a replayed older, unsequenced or expired catalog after a newer one',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'marketplace-freshness-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final client = _Client();
      final preferences = _Preferences();
      final repository = GitHubModuleMarketplaceRepository(
        temporaryDirectory: () async => directory,
        currentTarget: () async => target,
        client: client,
        signatureVerifier: _AcceptingVerifier(),
        preferences: preferences,
      );
      addTearDown(repository.dispose);
      client.routes['$moduleCatalogName.sig'] = _Response(utf8.encode('sig'));
      void publish(Map<String, Object> freshness) =>
          client.routes[moduleCatalogName] = _Response(
            utf8.encode(jsonEncode({...catalog(), ...freshness})),
          );

      publish({});
      expect(await repository.list(), hasLength(1));
      publish({'sequence': 2, 'expires': '2999-01-01T00:00:00Z'});
      expect(await repository.list(), hasLength(1));
      expect(preferences.sequence, 2);
      for (final replay in <Map<String, Object>>[
        {},
        {'sequence': 1, 'expires': '2999-01-01T00:00:00Z'},
        {'sequence': 3, 'expires': '2000-01-01T00:00:00Z'},
      ]) {
        publish(replay);
        await expectLater(
          repository.list(),
          throwsA(
            isA<ModulesException>().having(
              (error) => error.message,
              'message',
              AppStrings.current.modulesCatalogOutdated,
            ),
          ),
        );
      }
      expect(preferences.sequence, 2);
    },
  );
}

class _Preferences extends Fake implements SharedPreferencesAsync {
  final _values = <String, int>{};

  int? get sequence => _values.values.singleOrNull;

  @override
  Future<int?> getInt(String key) async => _values[key];

  @override
  Future<void> setInt(String key, int value) async => _values[key] = value;
}

class _AcceptingVerifier extends MinisignVerifier {
  _AcceptingVerifier() : super(publicKeyBase64: '');

  @override
  Future<bool> verifyFile({
    required File file,
    required String encodedSignature,
    required String expectedFileName,
  }) async => true;
}

Future<(String, String)> _sign(
  List<int> data, {
  String fileName = moduleCatalogName,
}) async {
  final algorithm = Ed25519();
  final pair = await algorithm.newKeyPair();
  final publicKey = await pair.extractPublicKey();
  final keyId = List.filled(8, 1);
  final digest = await Blake2b(hashLengthInBytes: 64).hash(data);
  final signature = await algorithm.sign(digest.bytes, keyPair: pair);
  final comment = 'timestamp:1\tfile:$fileName';
  final global = await algorithm.sign([
    ...signature.bytes,
    ...utf8.encode(comment),
  ], keyPair: pair);
  final envelope =
      'untrusted comment: test\n${base64.encode([0x45, 0x44, ...keyId, ...signature.bytes])}\ntrusted comment: $comment\n${base64.encode(global.bytes)}';
  return (
    base64.encode([0x45, 0x64, ...keyId, ...publicKey.bytes]),
    base64.encode(utf8.encode(envelope)),
  );
}

class _Client implements HttpClient {
  final routes = <String, _Response>{};
  final requests = <Uri>[];
  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    requests.add(url);
    return _Request(routes[url.pathSegments.last]!);
  }

  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements HttpClientRequest {
  _Request(this.response);
  final _Response response;
  @override
  final HttpHeaders headers = _Headers();
  @override
  bool followRedirects = true;
  @override
  Future<HttpClientResponse> close() async => response;
  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Headers implements HttpHeaders {
  _Headers([this.location]);
  final String? location;
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  String? value(String name) =>
      name == HttpHeaders.locationHeader ? location : null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(
    this.bytes, {
    this.statusCode = 200,
    int? contentLength,
    String? location,
  }) : contentLength = contentLength ?? bytes.length,
       headers = _Headers(location);
  final List<int> bytes;
  @override
  final int contentLength;
  @override
  final int statusCode;
  @override
  final HttpHeaders headers;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.fromIterable([bytes]).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
