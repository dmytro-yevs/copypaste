import 'dart:async';
import 'dart:io';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pub_semver/pub_semver.dart';

import '../../../platform/clipboard/clipboard_writer.dart';
import '../../../platform/update/app_update_platform.dart';
import '../models/app_update_models.dart';
import '../repository/app_update_repository.dart';

class AppUpdateController extends ChangeNotifier {
  static final Uri _releasePageFallback = Uri.https(
    'github.com',
    '/dmytro-yevs/copypaste/releases/latest',
  );
  static const _blockedCode = 'installation_blocked';
  static const _unverifiedCode = 'developer_unverified';

  /// Outcomes that need the user, not a silent restore: device protection or
  /// Android developer verification refused the package.
  static const _userActionCodes = {
    _blockedCode,
    _unverifiedCode,
    'verification_unavailable',
  };

  /// How to install a CopyPaste release that Android refuses to install.
  static final Uri androidInstallGuide = Uri.https(
    'github.com',
    '/dmytro-yevs/copypaste/blob/main/packaging/android/INSTALL.md',
  );

  /// How old the last answer may get before a running application checks
  /// again.
  static const checkInterval = Duration(hours: 6);

  /// Failed background downloads of one version before they stop.
  static const _maximumPrefetchFailures = 3;

  AppUpdateController({
    required AppUpdateRepository repository,
    required AppUpdatePlatform platform,
    Future<void> Function()? restart,
    Future<void> Function(Version)? prepareModules,
    ValueListenable<bool>? downloadInBackground,
    void Function(AppUpdatePhase phase)? onPhase,
    this.scheduleInterval = const Duration(hours: 1),
    DateTime Function()? now,
    ClipboardWriter clipboard = const SystemClipboardWriter(),
  }) : _repository = repository,
       _clipboard = clipboard,
       _platform = platform,
       _restart = restart,
       _prepareModules = prepareModules,
       _downloadInBackground = downloadInBackground,
       _onPhase = onPhase,
       _now = now ?? DateTime.now;

  final AppUpdateRepository _repository;
  final AppUpdatePlatform _platform;
  final Future<void> Function()? _restart;
  final Future<void> Function(Version)? _prepareModules;
  final ValueListenable<bool>? _downloadInBackground;
  final ClipboardWriter _clipboard;

  /// Observes phase changes, e.g. for the runtime log.
  final void Function(AppUpdatePhase phase)? _onPhase;

  /// How often a running application looks whether a check is due and
  /// retries a background download that waited or failed. Zero leaves both
  /// to the caller.
  final Duration scheduleInterval;
  final DateTime Function() _now;
  Timer? _schedule;
  DateTime? _checkedAt;
  int _prefetchFailures = 0;
  Future<DownloadedAppUpdate?>? _prefetch;
  Version? _modulesPreparedFor;
  bool _restarting = false;

  AppUpdatePhase _phase = AppUpdatePhase.idle;
  Version? _currentVersion;
  AppRelease? _release;
  DownloadedAppUpdate? _downloaded;
  MacosAppUpdateInstallation? _macosInstallation;
  String? _message;
  String? _errorCode;
  double _downloadProgress = 0;
  bool _disposed = false;

  AppUpdatePhase get phase => _phase;
  Version? get currentVersion => _currentVersion;
  AppRelease? get release => _release;
  String? get message => _message;
  double get downloadProgress => _downloadProgress;

  /// Android refused the update because its developer is not verified. The
  /// user can allow unverified apps once or install it from a computer.
  bool get developerUnverified =>
      _phase == AppUpdatePhase.error && _errorCode == _unverifiedCode;

  /// The ADB command that installs the release Android refused.
  String? get adbInstallCommand => switch (_release?.version) {
    final version? => 'adb install -r CopyPaste-v$version-android.apk',
    null => null,
  };

  /// The available update is downloaded and verified; installing is instant.
  bool get downloaded => _downloaded != null;
  bool get canRestart => _restart != null;
  bool get busy =>
      _restarting ||
      switch (_phase) {
        AppUpdatePhase.checking ||
        AppUpdatePhase.downloading ||
        AppUpdatePhase.preparingModules ||
        AppUpdatePhase.installing => true,
        _ => false,
      };

  Future<void> initialize() async {
    _downloadInBackground?.addListener(_prefetchAvailable);
    if (scheduleInterval > Duration.zero) {
      _schedule ??= Timer.periodic(
        scheduleInterval,
        (_) => unawaited(_runSchedule()),
      );
    }
    await check();
    final target = _platform.target;
    if (_disposed ||
        (target != AppUpdateTarget.android &&
            target != AppUpdateTarget.linux)) {
      return;
    }
    final previousPhase = _phase;
    _setPhase(AppUpdatePhase.installing);
    try {
      final result = await _platform.restoreInstallation();
      if (_disposed) return;
      if (result == null) {
        _setPhase(previousPhase);
      } else {
        await _applyInstallResult(result);
      }
    } on PlatformException catch (error) {
      final message = _platformErrorMessage(error.code);
      // A refused installation needs the user, so it is shown with a retry.
      if (_userActionCodes.contains(error.code)) {
        _errorCode = error.code;
        _fail(message);
      } else {
        _restoreFailed(previousPhase, message);
      }
    } catch (_) {
      _restoreFailed(
        previousPhase,
        AppStrings.current.updateRestoreInstallationFailed,
      );
    }
  }

  /// A pending installation that cannot be restored keeps the check result.
  void _restoreFailed(AppUpdatePhase previousPhase, String message) {
    if (_disposed) return;
    _message = message;
    _setPhase(previousPhase);
  }

  Future<void> check() => _check(quiet: false);

  /// Checks again once the last answer is older than [checkInterval]. Nobody
  /// asked for this check, so a failure keeps that answer.
  Future<void> checkIfDue() async {
    final checkedAt = _checkedAt;
    if (checkedAt != null) {
      // A clock that moved back makes the age of the answer unknown.
      final age = _now().difference(checkedAt);
      if (!age.isNegative && age < checkInterval) return;
    }
    await _check(quiet: true);
  }

  Future<void> _runSchedule() async {
    await checkIfDue();
    _prefetchAvailable();
  }

  Future<void> _check({required bool quiet}) async {
    if (busy || _disposed) return;
    // A started installation waits for the user, not for a newer release.
    if (quiet &&
        (_phase == AppUpdatePhase.permissionRequired ||
            _phase == AppUpdatePhase.restartRequired)) {
      return;
    }
    final last = quiet
        ? (
            phase: _phase,
            message: _message,
            release: _release,
            downloaded: _downloaded,
            macosInstallation: _macosInstallation,
            errorCode: _errorCode,
          )
        : null;
    var answered = true;
    void failed(String message) {
      answered = false;
      if (last == null) {
        _fail(message);
        return;
      }
      if (_disposed) return;
      // The log records the failure; the screen keeps the last answer.
      _onPhase?.call(AppUpdatePhase.error);
      _release = last.release;
      _downloaded = last.downloaded;
      _macosInstallation = last.macosInstallation;
      _message = last.message;
      _errorCode = last.errorCode;
      _phase = last.phase;
      notifyListeners();
    }

    _setPhase(AppUpdatePhase.checking);
    _message = null;
    try {
      final installed = Version.parse(await _platform.currentVersion());
      if (_disposed) return;
      // The installed version is local; it stays known when the lookup fails.
      if (installed != _currentVersion) {
        _currentVersion = installed;
        notifyListeners();
      }
      final target = _platform.target;
      AppUpdateAvailability? availability;
      final AppRelease? release;
      if (target == AppUpdateTarget.linux) {
        availability = await _platform.availability();
        if (!availability.available) {
          // Automatic package installation is optional on Linux. Keep a
          // verified GitHub release page available for manual installation.
          final fallbackRelease = await _repository.findUpdate(
            currentVersion: installed,
            target: target,
          );
          if (_disposed) return;
          _release = fallbackRelease;
          _downloaded = null;
          _downloadProgress = 0;
          _message = availability.reason;
          _setPhase(AppUpdatePhase.unavailable);
          return;
        }
        final installation = availability.linuxInstallation;
        final repository = _repository;
        if (installation == null || repository is! LinuxAppUpdateRepository) {
          throw AppUpdateException(
            AppStrings.current.updateLinuxAutomaticUnsupported,
          );
        }
        release = await (repository as LinuxAppUpdateRepository)
            .findLinuxUpdate(
              currentVersion: installed,
              installation: installation,
            );
      } else {
        release = await _repository.findUpdate(
          currentVersion: installed,
          target: target,
        );
      }
      if (_disposed) return;
      if (release?.version != _release?.version) {
        _downloaded = null;
        _prefetchFailures = 0;
      }
      _release = release;
      _downloadProgress = 0;
      _macosInstallation = null;
      if (release == null) {
        _setPhase(AppUpdatePhase.upToDate);
        return;
      }
      availability ??= await _platform.availability();
      if (_disposed) return;
      if (!availability.available) {
        _message = availability.reason;
        _setPhase(AppUpdatePhase.unavailable);
        return;
      }
      _macosInstallation = availability.macosInstallation;
      if (_macosInstallation == MacosAppUpdateInstallation.bundle &&
          release.asset == null) {
        _message = AppStrings.current.updateMacosPackageMissing;
        _setPhase(AppUpdatePhase.unavailable);
        return;
      }
      _setPhase(AppUpdatePhase.available);
      unawaited(_prefetchInBackground(release));
    } on FormatException {
      failed(AppStrings.current.updateInstalledVersionInvalid);
    } on AppUpdateException catch (error) {
      failed(error.message);
    } on SocketException {
      failed(AppStrings.current.updateCheckUnreachable);
    } on TimeoutException {
      failed(AppStrings.current.updateCheckTimedOut);
    } on PlatformException {
      failed(AppStrings.current.updateCheckDeviceFailed);
    } catch (_) {
      failed(AppStrings.current.updateCheckFailed);
    } finally {
      if (answered && !_disposed) _checkedAt = _now();
    }
  }

  Future<void> install() async {
    final release = _release;
    if (release == null || busy || _disposed) return;
    try {
      var package = _downloaded ?? await _prefetch;
      if (_disposed) return;
      if (downloads && package == null) {
        _downloadProgress = 0;
        _setPhase(AppUpdatePhase.downloading);
        package = await _repository.download(
          release,
          onProgress: (progress) {
            if (_disposed) return;
            _downloadProgress = progress.clamp(0, 1);
            notifyListeners();
          },
        );
        if (_disposed) return;
        _downloaded = package;
      }
      final prepareModules = _prepareModules;
      if (prepareModules != null && _modulesPreparedFor != release.version) {
        _setPhase(AppUpdatePhase.preparingModules);
        try {
          await prepareModules(release.version);
        } catch (_) {
          // Optional module updates must never prevent an application update.
        }
        if (_disposed) return;
        _modulesPreparedFor = release.version;
      }
      _setPhase(AppUpdatePhase.installing);
      _message = null;
      final result = await _platform.install(
        release: release,
        package: package,
      );
      if (_disposed) return;
      await _applyInstallResult(result);
    } on AppUpdateException catch (error) {
      _fail(error.message);
    } on SocketException {
      _fail(AppStrings.current.updateDownloadFailed);
    } on TimeoutException {
      _fail(AppStrings.current.updateDownloadTimedOut);
    } on PlatformException catch (error) {
      _errorCode = error.code;
      _fail(_platformErrorMessage(error.code));
    } catch (_) {
      _fail(AppStrings.current.updateInstallFailed);
    }
  }

  bool get downloads =>
      _platform.target != AppUpdateTarget.macos ||
      _macosInstallation == MacosAppUpdateInstallation.bundle;

  /// Starts the background download of an update that still waits for one.
  void _prefetchAvailable() {
    final release = _release;
    if (_disposed || _phase != AppUpdatePhase.available || release == null) {
      return;
    }
    unawaited(_prefetchInBackground(release));
  }

  /// Downloads and verifies [release] while it waits to be installed, unless
  /// the user turned that off or the platform reports a metered or low-power
  /// condition. A failure is silent: installing downloads again.
  Future<void> _prefetchInBackground(AppRelease release) async {
    if (_downloadInBackground?.value != true ||
        !downloads ||
        _downloaded != null ||
        _prefetch != null ||
        _prefetchFailures >= _maximumPrefetchFailures) {
      return;
    }
    final completer = Completer<DownloadedAppUpdate?>();
    _prefetch = completer.future;
    DownloadedAppUpdate? package;
    try {
      if (await _platform.backgroundDownloadAllowed()) {
        package = await _repository.download(release, onProgress: (_) {});
      }
    } catch (_) {
      package = null;
      _prefetchFailures++;
    } finally {
      completer.complete(package);
      _prefetch = null;
    }
    if (_disposed || package == null || _release?.version != release.version) {
      return;
    }
    _downloaded = package;
    notifyListeners();
  }

  Future<void> _applyInstallResult(AppUpdateInstallResult result) async {
    switch (result) {
      case AppUpdateInstallResult.started:
        _message = switch (_platform.target) {
          AppUpdateTarget.android =>
            AppStrings.current.updateContinueInAndroidInstaller,
          AppUpdateTarget.linux =>
            AppStrings.current.updateContinueInPackageManager,
          _ => AppStrings.current.updateInstallerStarting,
        };
        _setPhase(AppUpdatePhase.installing);
        break;
      case AppUpdateInstallResult.permissionRequired:
        _message = switch (_platform.target) {
          AppUpdateTarget.android =>
            AppStrings.current.updatePermissionRequiredAndroid,
          AppUpdateTarget.linux =>
            AppStrings.current.updatePermissionRequiredLinux,
          _ => AppStrings.current.updatePermissionRequired,
        };
        _setPhase(AppUpdatePhase.permissionRequired);
        break;
      case AppUpdateInstallResult.restartRequired:
        _message = AppStrings.current.updateRestartRequired;
        _setPhase(AppUpdatePhase.restartRequired);
        break;
      case AppUpdateInstallResult.installed:
        _setPhase(AppUpdatePhase.idle);
        await check();
        break;
    }
  }

  Future<void> restartApplication() async {
    final restart = _restart;
    if (restart == null ||
        _phase != AppUpdatePhase.restartRequired ||
        busy ||
        _disposed) {
      return;
    }
    _restarting = true;
    _message = AppStrings.current.updateRestarting;
    notifyListeners();
    try {
      await restart();
    } catch (_) {
      _message = AppStrings.current.updateRestartFailed;
    } finally {
      _restarting = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> openReleasePage() async {
    try {
      await _platform.openReleasePage(
        _release?.releaseUri ?? _releasePageFallback,
      );
    } on PlatformException {
      _fail(AppStrings.current.updateReleasePageOpenFailed);
    }
  }

  /// Opens the Android install guide; false when no browser could open it.
  Future<bool> openInstallGuide() async {
    try {
      await _platform.openReleasePage(androidInstallGuide);
      return true;
    } on PlatformException {
      return false;
    }
  }

  /// Copies [adbInstallCommand]; false when there is none or copying failed.
  Future<bool> copyAdbInstallCommand() async {
    final command = adbInstallCommand;
    if (command == null) return false;
    try {
      await _clipboard.writeText(command);
      return true;
    } catch (_) {
      return false;
    }
  }

  String _platformErrorMessage(String code) => switch (code) {
    'package_invalid' => AppStrings.current.updatePackageInvalid,
    'signature_invalid' => AppStrings.current.updateSignatureInvalid,
    'downgrade_refused' => AppStrings.current.updateDowngradeRefused,
    'homebrew_unavailable' => AppStrings.current.updateHomebrewRequired,
    'installation_cancelled' => AppStrings.current.updateInstallationCancelled,
    _blockedCode => AppStrings.current.updateInstallationBlocked,
    _unverifiedCode => AppStrings.current.updateDeveloperUnverified,
    'verification_unavailable' =>
      AppStrings.current.updateVerificationUnavailable,
    'installation_conflict' => AppStrings.current.updateInstallationConflict,
    'installation_incompatible' =>
      AppStrings.current.updateInstallationIncompatible,
    'installation_storage' => AppStrings.current.updateInstallationStorage,
    'installation_interrupted' =>
      AppStrings.current.updateInstallationInterrupted,
    'installation_busy' => AppStrings.current.updateInstallationBusy,
    'invalid_arguments' => AppStrings.current.updatePackageDetailsInvalid,
    'unsupported_installation' =>
      AppStrings.current.updateLinuxAutomaticUnsupported,
    'verification_failed' => AppStrings.current.updateIntegrityCheckFailed,
    'installer_launch_failed' => AppStrings.current.updateInstallerLaunchFailed,
    'update_busy' => AppStrings.current.updateInstallationBusy,
    'install_location_translocated' =>
      AppStrings.current.updateInstallLocationTranslocated,
    'install_location_unwritable' =>
      AppStrings.current.updateInstallLocationUnwritable,
    'replacement_blocked' => AppStrings.current.updateReplacementBlocked,
    'open_failed' => AppStrings.current.updateReleasePageOpenFailed,
    _ => AppStrings.current.updateInstallFailed,
  };

  void _fail(String message) {
    if (_disposed) return;
    _message = message;
    _setPhase(AppUpdatePhase.error);
  }

  void _setPhase(AppUpdatePhase value) {
    if (_disposed) return;
    if (value != AppUpdatePhase.error) _errorCode = null;
    if (value != _phase) _onPhase?.call(value);
    _phase = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _schedule?.cancel();
    _downloadInBackground?.removeListener(_prefetchAvailable);
    _repository.dispose();
    super.dispose();
  }
}
