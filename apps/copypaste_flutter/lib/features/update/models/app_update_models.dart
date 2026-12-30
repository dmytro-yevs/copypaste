import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:pub_semver/pub_semver.dart';
import '../../../shared/error_text.dart';

enum AppUpdateTarget { macos, windows, android, linux }

enum AndroidAppUpdateArchitecture { arm64, armv7 }

enum LinuxAppUpdateArchitecture { x86_64, aarch64 }

enum LinuxAppUpdatePackage { appImage, deb, rpm }

enum MacosAppUpdateArchitecture { arm64, x86_64 }

/// Homebrew owns cask installations; other bundles replace themselves from a
/// verified release disk image.
enum MacosAppUpdateInstallation { homebrew, bundle }

/// The native runner identifies the installed package before an update is
/// selected, so the updater never substitutes another Linux package format.
class LinuxAppUpdateInstallation {
  const LinuxAppUpdateInstallation({
    required this.package,
    required this.architecture,
  });

  final LinuxAppUpdatePackage package;
  final LinuxAppUpdateArchitecture architecture;

  static LinuxAppUpdateInstallation? parse({
    required String? installationType,
    required String? architecture,
  }) {
    final package = switch (installationType) {
      'appimage' => LinuxAppUpdatePackage.appImage,
      'deb' => LinuxAppUpdatePackage.deb,
      'rpm' => LinuxAppUpdatePackage.rpm,
      _ => null,
    };
    final parsedArchitecture = switch (architecture) {
      'x86_64' => LinuxAppUpdateArchitecture.x86_64,
      'aarch64' => LinuxAppUpdateArchitecture.aarch64,
      _ => null,
    };
    if (package == null || parsedArchitecture == null) return null;
    return LinuxAppUpdateInstallation(
      package: package,
      architecture: parsedArchitecture,
    );
  }
}

enum AppUpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  preparingModules,
  installing,
  permissionRequired,
  restartRequired,
  unavailable,
  error,
}

class AppReleaseAsset {
  const AppReleaseAsset({
    required this.name,
    required this.downloadUri,
    required this.sha256,
    required this.sizeBytes,
    required this.signatureUri,
    required this.signatureSha256,
    required this.signatureSizeBytes,
  });

  final String name;
  final Uri downloadUri;
  final String sha256;
  final int sizeBytes;
  final Uri signatureUri;
  final String signatureSha256;
  final int signatureSizeBytes;
}

class AppRelease {
  const AppRelease({
    required this.version,
    required this.releaseUri,
    required this.prerelease,
    this.publishedAt,
    this.asset,
  });

  final Version version;
  final Uri releaseUri;
  final bool prerelease;
  final DateTime? publishedAt;
  final AppReleaseAsset? asset;
}

class DownloadedAppUpdate {
  const DownloadedAppUpdate({required this.path, required this.asset});

  final String path;
  final AppReleaseAsset asset;
}

class AppUpdateAvailability {
  const AppUpdateAvailability.available({
    this.linuxInstallation,
    this.macosInstallation,
  }) : available = true,
       reason = null;

  const AppUpdateAvailability.unavailable(this.reason)
    : available = false,
      linuxInstallation = null,
      macosInstallation = null;

  final bool available;
  final String? reason;
  final LinuxAppUpdateInstallation? linuxInstallation;
  final MacosAppUpdateInstallation? macosInstallation;
}

enum AppUpdateInstallResult {
  started,
  permissionRequired,
  restartRequired,
  installed,
}

/// The text for a stable code a native updater reports, or null when the
/// code is unknown. Native hosts send codes only; the wording lives here.
String? appUpdateCodeText(String code) {
  final strings = AppStrings.current;
  return switch (code) {
    'package_invalid' => strings.updatePackageInvalid,
    'signature_invalid' => strings.updateSignatureInvalid,
    'downgrade_refused' => strings.updateDowngradeRefused,
    'homebrew_unavailable' => strings.updateHomebrewRequired,
    'installation_cancelled' => strings.updateInstallationCancelled,
    'installation_blocked' => strings.updateInstallationBlocked,
    'auto_blocker' => strings.updateAutoBlockerBlocked,
    'developer_unverified' => strings.updateDeveloperUnverified,
    'verification_unavailable' => strings.updateVerificationUnavailable,
    'installation_conflict' => strings.updateInstallationConflict,
    'installation_incompatible' => strings.updateInstallationIncompatible,
    'installation_storage' => strings.updateInstallationStorage,
    'installation_interrupted' => strings.updateInstallationInterrupted,
    'installation_busy' || 'update_busy' => strings.updateInstallationBusy,
    'invalid_arguments' => strings.updatePackageDetailsInvalid,
    'unsupported_installation' => strings.updateLinuxAutomaticUnsupported,
    'verification_failed' => strings.updateIntegrityCheckFailed,
    'installer_launch_failed' => strings.updateInstallerLaunchFailed,
    'install_location_translocated' =>
      strings.updateInstallLocationTranslocated,
    'install_location_unwritable' => strings.updateInstallLocationUnwritable,
    'replacement_blocked' => strings.updateReplacementBlocked,
    'open_failed' => strings.updateReleasePageOpenFailed,
    'macos_installation_unsupported' => strings.platformUpdateMacosUnsupported,
    'unsigned_installation' => strings.platformUpdateUnsignedInstallation,
    'appimage_not_writable' => strings.platformUpdateAppImageNotWritable,
    'architecture_unsupported' => strings.platformUpdateArchitectureUnsupported,
    'package_provenance_missing' => strings.platformUpdatePackageSourceMissing,
    'package_provenance_invalid' => strings.platformUpdatePackageSourceInvalid,
    'packagekit_unavailable' => strings.platformUpdatePackageKitUnavailable,
    'packagekit_unsupported' => strings.platformUpdatePackageKitUnsupported,
    _ => null,
  };
}

class AppUpdateException implements UserFacingException {
  const AppUpdateException(this.message);

  @override
  final String message;

  @override
  String toString() => message;
}
