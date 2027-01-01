import 'package:copypaste_flutter/platform/permissions/linux_integration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('typed capability reports backend and guarantee independently', () {
    final status = LinuxIntegrationStatus.fromMap({
      'session': 'wayland',
      'globalShortcuts': true,
      'remoteDesktop': 'consentRequired',
      'companion': 'unavailable',
      'clipboard': false,
      'quickPaste': false,
      'screenshotProtection': false,
      'startAtLogin': false,
      'uriRegistered': false,
      'capabilities': {
        'globalShortcuts': {
          'state': 'available',
          'backend': 'xdgPortal',
          'guarantee': 'verified',
          'reason': null,
          'permissions': <String>[],
        },
        'quickPaste': {
          'state': 'needs_permission',
          'backend': null,
          'guarantee': 'none',
          'reason': 'Remote Desktop consent is required.',
          'permissions': <String>['remoteDesktop'],
        },
      },
    });

    expect(
      status.capability(LinuxCapabilityKind.globalShortcuts).backend,
      'xdgPortal',
    );
    expect(
      status.capability(LinuxCapabilityKind.globalShortcuts).guarantee,
      LinuxCapabilityGuarantee.verified,
    );
    expect(
      status.capability(LinuxCapabilityKind.quickPaste).state,
      LinuxCapabilityState.needsPermission,
    );
    expect(
      status.capability(LinuxCapabilityKind.quickPaste).permissions,
      <String>['remoteDesktop'],
    );
    expect(
      status.capability(LinuxCapabilityKind.secureStorage).state,
      LinuxCapabilityState.error,
    );
  });

  test('available status requires a concrete backend guarantee', () {
    expect(
      () => LinuxCapabilityStatus.fromMap({
        'state': 'available',
        'backend': null,
        'guarantee': 'none',
        'permissions': <String>[],
      }),
      throwsFormatException,
    );
  });

  test('capture blocker follows the daemon reason code', () {
    LinuxIntegrationStatus withCapture(
      LinuxCapabilityState state, {
      String? reason,
      bool clipboard = false,
      LinuxCompanionState companion = LinuxCompanionState.unavailable,
    }) => LinuxIntegrationStatus(
      session: LinuxDesktopSession.wayland,
      globalShortcuts: false,
      remoteDesktop: LinuxRemoteDesktopState.unsupported,
      companion: companion,
      clipboard: clipboard,
      quickPaste: false,
      screenshotProtection: false,
      capabilities: {
        LinuxCapabilityKind.clipboardCapture: LinuxCapabilityStatus(
          state: state,
          backend: 'linux-wayland-data-control',
          guarantee: state == LinuxCapabilityState.available
              ? LinuxCapabilityGuarantee.verified
              : LinuxCapabilityGuarantee.none,
          reason: reason,
        ),
        LinuxCapabilityKind.sourceAttribution: const LinuxCapabilityStatus(
          state: LinuxCapabilityState.unsupported,
          backend: 'linux-gnome-wayland-clipboard',
          guarantee: LinuxCapabilityGuarantee.none,
        ),
      },
    );

    expect(
      withCapture(
        LinuxCapabilityState.needsCompanion,
        reason: 'linux-companion-required',
      ).captureBlocker,
      LinuxCaptureBlocker.companionRequired,
    );
    expect(
      withCapture(LinuxCapabilityState.error, reason: 'gone').captureBlocker,
      LinuxCaptureBlocker.unknown,
    );
    expect(
      withCapture(
        LinuxCapabilityState.needsCompanion,
        clipboard: true,
      ).captureBlocker,
      LinuxCaptureBlocker.exclusionsNeedCompanion,
    );
    final paused = withCapture(
      LinuxCapabilityState.needsCompanion,
      clipboard: true,
      companion: LinuxCompanionState.active,
    );
    expect(paused.captureBlocker, LinuxCaptureBlocker.exclusionsUnsupported);
    expect(paused.basicCapture, isFalse);
    final capturing = withCapture(
      LinuxCapabilityState.available,
      clipboard: true,
      companion: LinuxCompanionState.disabled,
    );
    expect(capturing.basicCapture, isTrue);
    expect(capturing.awaitsNextLogin, isFalse);
    expect(
      withCapture(
        LinuxCapabilityState.available,
        clipboard: true,
      ).captureBlocker,
      isNull,
    );
  });

  test('wire guarantee uses the shared snake case spelling', () {
    final status = LinuxCapabilityStatus.fromMap({
      'state': 'available',
      'backend': 'x11',
      'guarantee': 'best_effort',
      'permissions': <String>[],
    });
    expect(status.guarantee, LinuxCapabilityGuarantee.bestEffort);
  });
}
