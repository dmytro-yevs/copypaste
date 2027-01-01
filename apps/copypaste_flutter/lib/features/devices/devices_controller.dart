import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../platform/android/local_network_permission.dart';
import '../../platform/camera/system_pairing_scanner.dart';
import '../../shared/error_text.dart';

import 'admission_acknowledgements.dart';
import 'device_presentation.dart';
import 'devices_gateway.dart';
import 'pairing_progress.dart';
import '../../shared/ignored_failure.dart';

enum DevicesLoadState { loading, ready, error }

/// Schedules one refresh at a declared observation freshness deadline.
abstract interface class DevicesFreshnessTimer {
  void cancel();
}

typedef DevicesFreshnessTimerFactory =
    DevicesFreshnessTimer Function(Duration delay, VoidCallback callback);

class _SystemDevicesFreshnessTimer implements DevicesFreshnessTimer {
  _SystemDevicesFreshnessTimer(Duration delay, VoidCallback callback)
    : _timer = Timer(delay, callback);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}

/// A device selected for the ordinary device-details surface.
///
/// Pairing remains a separate, capture-protected flow. A selected device never
/// exposes pairing data and is cleared when a pairing inspector is opened.
class DeviceDetailsTarget {
  const DeviceDetailsTarget._({required this.id, required this.isThisDevice});

  const DeviceDetailsTarget.thisDevice()
    : this._(id: 'this-device', isThisDevice: true);

  const DeviceDetailsTarget.peer(String id)
    : this._(id: id, isThisDevice: false);

  final String id;
  final bool isThisDevice;

  @override
  bool operator ==(Object other) =>
      other is DeviceDetailsTarget &&
      other.id == id &&
      other.isThisDevice == isThisDevice;

  @override
  int get hashCode => Object.hash(id, isThisDevice);
}

/// Owns devices data and pairing lifecycle outside presentation widgets.
class DevicesController extends ChangeNotifier {
  DevicesController({
    required DevicesGateway gateway,
    required PairingCaptureProtection captureProtection,
    this.disposeGateway = false,
    DateTime Function()? now,
    DevicesFreshnessTimerFactory? freshnessTimerFactory,
    SystemPairingScanner? systemScanner,
    AdmissionAcknowledgementStore? admissionAcknowledgements,
    LocalNetworkPermission? localNetwork,
  }) : _gateway = gateway,
       _admissionAcknowledgements =
           admissionAcknowledgements ?? MemoryAdmissionAcknowledgementStore(),
       _localNetwork = localNetwork,
       _captureProtection = captureProtection,
       _now = now ?? (() => DateTime.now().toUtc()),
       _systemScanner = systemScanner ?? SystemPairingScanner.forPlatform(),
       _freshnessTimerFactory =
           freshnessTimerFactory ?? _SystemDevicesFreshnessTimer.new;

  final DevicesGateway _gateway;
  final AdmissionAcknowledgementStore _admissionAcknowledgements;
  Set<String>? _acknowledgedAdmissions;
  final PairingCaptureProtection _captureProtection;
  final DateTime Function() _now;
  final DevicesFreshnessTimerFactory _freshnessTimerFactory;
  final SystemPairingScanner? _systemScanner;
  final LocalNetworkPermission? _localNetwork;
  LocalNetworkStatus? _localNetworkStatus;
  bool _systemScanInFlight = false;
  String? _systemScanError;
  bool _systemScanCodeInvalid = false;
  bool get usesSystemScanner => _systemScanner != null;

  /// Android blocks pairing and LAN sync until Nearby devices is allowed.
  bool get localNetworkBlocked => _localNetworkStatus?.blocked ?? false;
  bool get systemScanInFlight => _systemScanInFlight;

  /// Set only when this controller owns the app-wide runtime gateway.
  final bool disposeGateway;
  StreamSubscription<void>? _changesSubscription;
  StreamSubscription<void>? _presenceSubscription;
  StreamSubscription<PairingCeremony>? _pairingSubscription;
  DevicesFreshnessTimer? _freshnessTimer;
  DevicesFreshnessTimer? _invitationExpiryTimer;
  Future<void>? _refreshInFlight;
  bool _refreshQueued = false;
  bool _presenceQueued = false;
  DevicesPairingSession? _pairingSession;
  DevicesSnapshot? _snapshot;
  PairingCeremony? _pairingCeremony;
  PairingEntryMode? _pairingEntryMode;
  bool _pairingInspectorVisible = false;
  DeviceDetailsTarget? _deviceDetailsTarget;
  DevicesLoadState _loadState = DevicesLoadState.loading;
  String? _errorMessage;
  bool _lastErrorWasAction = false;
  bool _errorIsPairingFailure = false;
  bool _actionInFlight = false;
  bool _rescanInFlight = false;
  bool _pairingInFlight = false;
  bool _captureProtectionActive = false;
  bool _captureProtectionInFlight = false;
  bool _decisionInFlight = false;
  bool _pairingModeChangeInFlight = false;
  int _pairingEpoch = 0;
  PairingInvitation? _invitation;
  String? _verificationCode;
  Object? _verificationCodeRequest;
  bool _disposed = false;
  bool _presentationActive = true;
  bool _listShown = false;
  bool _changedWhileInactive = false;
  bool _incomingPairing = false;
  bool _locallyConfirmed = false;
  PairingState? _furthestPairingState;
  bool? _decisionRequest;
  bool get locallyConfirmed => _locallyConfirmed;
  bool get incomingPairing => _incomingPairing;

  DevicesLoadState get loadState => _loadState;
  DevicesSnapshot? get snapshot => _snapshot;
  List<DiscoveredDevice> get nearbyDevices =>
      _snapshot?.discovered
          .where((device) => !device.paired)
          .toList(growable: false) ??
      const [];
  String? get errorMessage => _systemScanError ?? _errorMessage;

  /// The error to show while a pairing flow is open outside Devices, where a
  /// failed device refresh or action does not belong.
  String? get pairingFailure => _errorIsPairingFailure ? _errorMessage : null;
  String get errorTitle {
    final strings = AppStrings.current;
    if (_systemScanError != null) {
      return _systemScanCodeInvalid
          ? strings.devicesScanInvalidTitle
          : strings.devicesScannerUnavailableTitle;
    }
    if (_errorIsPairingFailure) return strings.pairingStateFailed;
    return _lastErrorWasAction
        ? strings.devicesActionFailedTitle
        : strings.devicesRefreshFailedTitle;
  }

  PairingCeremony? get pairing => _pairingCeremony;
  PairingEntryMode? get pairingEntryMode => _pairingEntryMode;
  DeviceDetailsTarget? get deviceDetailsTarget => _deviceDetailsTarget;
  bool get decisionInFlight => _decisionInFlight;
  bool get actionInFlight => _actionInFlight;
  bool get rescanInFlight => _rescanInFlight;
  bool get pairingInFlight => _pairingInFlight;
  bool get pairingInspectorOpen =>
      _pairingEntryMode != null && _pairingInspectorVisible;
  bool get deviceDetailsOpen => _deviceDetailsTarget != null;
  bool get canClosePairing => !_decisionInFlight && !_pairingModeChangeInFlight;
  bool get canChangePairingMode =>
      !_disposed &&
      !_decisionInFlight &&
      !_pairingInFlight &&
      !_captureProtectionInFlight &&
      !_pairingModeChangeInFlight &&
      !_systemScanInFlight;
  PairingInvitation? get invitation => _invitation;
  String? get verificationCode => _verificationCode;
  bool get canConfirmPairing => _verificationCode != null && !_locallyConfirmed;

  /// Step and decision state of the open pairing flow, for display only.
  PairingProgress? get pairingProgress {
    final mode = _pairingEntryMode;
    if (mode == null) return null;
    return PairingProgress.resolve(
      mode: mode,
      state: _pairingCeremony?.state,
      furthestState: _furthestPairingState,
      starting: _pairingInFlight || _pairingModeChangeInFlight,
      hasError: errorMessage != null,
      systemScanner: usesSystemScanner,
      decisionInFlight: _decisionInFlight,
      decisionRequest: _decisionRequest,
    );
  }

  /// Keep confirmed Offline during renewal; positive presence must be current.
  DeviceConnectionState peerConnectionState(DevicePeer peer) =>
      _connectionState(peer.details?.presence, fallbackOnline: peer.online);

  String peerStateLabel(DevicePeer peer) =>
      DevicePresentation.connectionLabel(peerConnectionState(peer));

  /// Display-safe RTT. A missing or expired observation is never rendered.
  String peerLatencyLabel(DevicePeer peer) => _latencyLabel(peer.details);

  bool isLatencyFresh(DeviceLatency? latency) =>
      latency != null &&
      latency.provenance == DeviceObservationProvenance.measured &&
      latency.trust == DeviceObservationTrust.authenticated &&
      _isFresh(latency.freshUntil);
  Future<void> start() async {
    unawaited(_readLocalNetwork());
    _changesSubscription ??= _gateway.changes.listen(
      (_) => unawaited(_changed()),
      onError: _setError,
    );
    if (_gateway case final DevicePresenceGateway gateway) {
      _presenceSubscription ??= gateway.presenceChanges.listen(
        (_) => unawaited(_presenceChanged()),
      );
    }
    await refresh();
  }

  /// While the application is hidden nothing shows device state, so changes
  /// only adopt an incoming pairing request and freshness timers stay off;
  /// becoming active again reloads once.
  void setPresentationActive(bool active) {
    if (_disposed || active == _presentationActive) return;
    _presentationActive = active;
    if (!active) {
      _freshnessTimer?.cancel();
      _freshnessTimer = null;
      return;
    }
    unawaited(_readLocalNetwork());
    if (_changedWhileInactive || _snapshot != null) {
      _changedWhileInactive = false;
      unawaited(refresh());
    }
  }

  /// Whether the Devices screen shows its list. Elsewhere only the state of
  /// paired devices is shown, so without any the nearby ones are not read.
  void setListShown(bool shown) {
    if (shown == _listShown) return;
    _listShown = shown;
    if (shown && _presentationActive && _changedWhileInactive) {
      _changedWhileInactive = false;
      unawaited(refresh());
    }
  }

  Future<void> _readLocalNetwork() async {
    final access = _localNetwork;
    if (access == null) return;
    try {
      _localNetworkStatus = await access.status();
    } catch (_) {
      _localNetworkStatus = LocalNetworkStatus.unrestricted;
      return;
    }
    _notify();
  }

  /// Asks Android for Nearby devices, which lets pairing and LAN sync work.
  Future<void> requestLocalNetwork() async {
    final access = _localNetwork;
    if (access == null) return;
    try {
      _localNetworkStatus = await access.request();
    } catch (_) {
      return;
    }
    _notify();
  }

  /// Pairing reaches the other device over the local network. A platform
  /// that cannot answer is not blocked here; Android enforces its own rule.
  Future<bool> _ensureLocalNetwork() async {
    final access = _localNetwork;
    if (access == null || _localNetworkStatus?.required == false) return true;
    final LocalNetworkStatus status;
    try {
      status = await access.request();
    } catch (_) {
      return true;
    }
    _localNetworkStatus = status;
    if (!status.blocked) return true;
    _pendingAddress = null;
    _errorMessage = AppStrings.current.pairingLocalNetworkDenied;
    _errorIsPairingFailure = false;
    _notify();
    return false;
  }

  Future<void> _changed() async {
    if (_presentationActive) return refresh();
    _changedWhileInactive = true;
    try {
      await _adoptIncomingPairing();
    } catch (error) {
      _setError(error);
    }
  }

  /// Reads again only what a probe can change. Reading it also keeps the
  /// probes running, so this stops with the first change while hidden.
  Future<void> _presenceChanged() async {
    final peers = _snapshot?.peers ?? const [];
    if (_presentationActive && (_listShown || peers.isNotEmpty)) {
      return _refresh(presenceOnly: true);
    }
    _changedWhileInactive = true;
  }

  Future<void> refresh() => _refresh();

  Future<void> _refresh({bool presenceOnly = false}) async {
    if (_disposed) return;
    final inFlight = _refreshInFlight;
    if (inFlight != null) {
      if (presenceOnly) {
        _presenceQueued = true;
      } else {
        _refreshQueued = true;
      }
      return inFlight;
    }
    final refresh = _performRefresh(presenceOnly: presenceOnly);
    _refreshInFlight = refresh;
    return refresh;
  }

  Future<void> _performRefresh({required bool presenceOnly}) async {
    if (_snapshot == null) {
      _loadState = DevicesLoadState.loading;
      _notify();
    }
    try {
      final gateway = _gateway;
      _snapshot = switch (_snapshot) {
        final current? when presenceOnly && gateway is DevicePresenceGateway =>
          await (gateway as DevicePresenceGateway).loadPresence(current),
        _ => await gateway.load(),
      };
      _acknowledgedAdmissions ??= await _admissionAcknowledgements
          .load()
          .catchError((Object _) => <String>{});
      _reconcileDeviceDetailsTarget(_snapshot!);
      _loadState = DevicesLoadState.ready;
      // The runtime reports every pairing state change, a failure included,
      // so the refresh that change triggers must not erase the failure before
      // the pairing pane shows it. The pairing flow clears it instead.
      if (!_errorIsPairingFailure) {
        _errorMessage = null;
        _lastErrorWasAction = false;
      }
      _scheduleFreshnessRefresh(_snapshot!);
      if (!presenceOnly) await _adoptIncomingPairing();
    } catch (error) {
      _loadState = _snapshot == null
          ? DevicesLoadState.error
          : DevicesLoadState.ready;
      _errorMessage = _snapshot == null
          ? ErrorText.reason(error)
          : devicesErrorMessage(error);
      _errorIsPairingFailure = false;
      _lastErrorWasAction = false;
    } finally {
      _refreshInFlight = null;
      if ((_refreshQueued || _presenceQueued) && !_disposed) {
        final presenceOnly = !_refreshQueued;
        _refreshQueued = _presenceQueued = false;
        unawaited(_refresh(presenceOnly: presenceOnly));
      }
    }
    _notify();
  }

  DeviceConnectionState _connectionState(
    DevicePresenceObservation? presence, {
    required bool fallbackOnline,
  }) {
    if (presence == null) {
      return fallbackOnline
          ? DeviceConnectionState.visible
          : DeviceConnectionState.notSeen;
    }
    if (_isConfirmedOffline(presence)) return DeviceConnectionState.offline;
    if (!_isFresh(presence.freshUntil)) return DeviceConnectionState.unknown;
    return switch (presence.state) {
      DevicePresence.online
          when presence.provenance == DeviceObservationProvenance.measured &&
              presence.trust == DeviceObservationTrust.authenticated =>
        DeviceConnectionState.online,
      DevicePresence.online => DeviceConnectionState.visible,
      _ => DeviceConnectionState.unknown,
    };
  }

  bool _isConfirmedOffline(DevicePresenceObservation presence) =>
      presence.state == DevicePresence.offline &&
      presence.provenance == DeviceObservationProvenance.measured &&
      presence.trust == DeviceObservationTrust.authenticated;

  String _latencyLabel(DeviceDetails? details) {
    final strings = AppStrings.current;
    final latency = details?.latency;
    if (!isLatencyFresh(latency)) return strings.devicesPingUnavailable;
    final milliseconds = latency!.roundTripLatency.inMilliseconds;
    return milliseconds == 0
        ? strings.devicesPingUnderOneMillisecond
        : strings.devicesPingMilliseconds(milliseconds);
  }

  bool _isFresh(DateTime? freshUntil) {
    if (freshUntil == null) return false;
    return _now().isBefore(freshUntil);
  }

  void _scheduleFreshnessRefresh(DevicesSnapshot snapshot) {
    _freshnessTimer?.cancel();
    _freshnessTimer = null;
    if (!_presentationActive) return;
    final now = _now();
    final deadlines = <DateTime>[
      ..._freshnessDeadlines(snapshot.thisDevice.details),
      for (final peer in snapshot.peers) ..._freshnessDeadlines(peer.details),
      for (final device in snapshot.discovered)
        ..._freshnessDeadlines(device.details),
    ].where((deadline) => deadline.isAfter(now));
    if (deadlines.isEmpty) return;
    final deadline = deadlines.reduce(
      (earliest, candidate) =>
          candidate.isBefore(earliest) ? candidate : earliest,
    );
    _freshnessTimer = _freshnessTimerFactory(deadline.difference(now), () {
      _freshnessTimer = null;
      if (!_disposed) {
        // Expiry only invalidates display state. The Rust monitor renews RTT.
        _scheduleFreshnessRefresh(snapshot);
        _notify();
      }
    });
  }

  Iterable<DateTime> _freshnessDeadlines(DeviceDetails? details) sync* {
    final presence = details?.presence;
    final presenceDeadline = presence?.freshUntil;
    if (presence != null &&
        presenceDeadline != null &&
        !_isConfirmedOffline(presence)) {
      yield presenceDeadline;
    }
    final latencyDeadline = details?.latency?.freshUntil;
    if (latencyDeadline != null) yield latencyDeadline;
  }

  void _reconcileDeviceDetailsTarget(DevicesSnapshot snapshot) {
    final target = _deviceDetailsTarget;
    if (target == null || target.isThisDevice) return;
    if (snapshot.peers.any((peer) => peer.id == target.id)) return;
    _deviceDetailsTarget = null;
  }

  Future<void> rescan() async {
    if (_rescanInFlight || _actionInFlight) return;
    _rescanInFlight = true;
    _notify();
    try {
      await _runAndRefresh(_gateway.rescan);
    } finally {
      _rescanInFlight = false;
      _notify();
    }
  }

  Future<void> sync({String? peerId}) =>
      _runAndRefresh(() => _gateway.sync(peerId: peerId));

  Future<bool> unpair(String peerId) =>
      _removePeer(peerId, () => _gateway.unpair(peerId));

  Future<bool> revoke(String peerId) =>
      _removePeer(peerId, () => _gateway.revoke(peerId));

  DeviceSpace? get space => _snapshot?.space;
  bool get supportsSpace => _gateway is SpaceGateway;

  /// Removes [peerId] on every member; the runtime rotates the cloud key.
  /// Other sessions end first, so the removed device's session goes even when
  /// the new passphrase is refused; the passphrase then protects recovery.
  Future<bool> removeFromSpace(
    String peerId, {
    List<String> keep = const [],
    String? newPassphrase,
    bool signOutOthers = false,
  }) => _removePeer(peerId, () async {
    await _gateway.revoke(peerId, keep: keep);
    final gateway = _gateway;
    if (gateway is! SpaceGateway) return;
    final space = gateway as SpaceGateway;
    if (signOutOthers) await space.signOutOtherDevices();
    if (newPassphrase case final passphrase? when passphrase.isNotEmpty) {
      await space.changeSyncPassphrase(passphrase);
    }
  });

  Future<bool> leaveSpace() => _runAndRefresh(() async {
    final gateway = _gateway;
    if (gateway is SpaceGateway) await (gateway as SpaceGateway).leaveSpace();
  });

  /// Whether the removal dialog offers the cloud follow-ups.
  Future<bool> cloudSignedIn() async {
    final gateway = _gateway;
    if (gateway is! SpaceGateway) return false;
    try {
      return await (gateway as SpaceGateway).cloudSignedIn();
    } catch (_) {
      return false;
    }
  }

  Future<bool> setThisDeviceName(String name) =>
      _runAndRefresh(() => _gateway.setThisDeviceName(name));

  /// Sets this device's policy for a null [deviceId], else one peer's.
  Future<bool> setSyncPolicy(String? deviceId, DeviceSyncPolicy policy) =>
      _runAndRefresh(() => _gateway.setSyncPolicy(deviceId, policy));

  /// Opens ordinary device details only while pairing is not active.
  ///
  /// An active pairing ceremony owns the secure inspector; replacing it from a
  /// regular device card would silently cancel a security-sensitive flow.
  void openThisDeviceDetails() =>
      _openDeviceDetails(const DeviceDetailsTarget.thisDevice());

  void openPeerDetails(String peerId) {
    _openDeviceDetails(DeviceDetailsTarget.peer(peerId));
    unawaited(_acknowledgeAdmission(peerId));
  }

  /// Whether another device, or the account, admitted [peer] and the user
  /// has not looked at it here yet.
  bool isNewAdmission(DevicePeer peer) {
    final key = peer.admissionKey;
    final acknowledged = _acknowledgedAdmissions;
    return key != null && acknowledged != null && !acknowledged.contains(key);
  }

  /// Peers admitted elsewhere that the user has not looked at yet.
  List<DevicePeer> get newAdmissions =>
      _snapshot?.peers.where(isNewAdmission).toList(growable: false) ??
      const [];

  Future<void> _acknowledgeAdmission(String peerId) async {
    final peers = _snapshot?.peers ?? const <DevicePeer>[];
    final peer = peers.where((candidate) => candidate.id == peerId).firstOrNull;
    final acknowledged = _acknowledgedAdmissions;
    if (peer == null || acknowledged == null || !isNewAdmission(peer)) return;
    // Only current admissions are kept, which bounds the stored set.
    final current = peers
        .map((candidate) => candidate.admissionKey)
        .nonNulls
        .toSet();
    final next = {...acknowledged.where(current.contains), peer.admissionKey!};
    _acknowledgedAdmissions = next;
    _notify();
    await _admissionAcknowledgements
        .save(next)
        .ignoreFailure('saving acknowledged device admissions');
  }

  void closeDeviceDetails() {
    if (_deviceDetailsTarget == null) return;
    _deviceDetailsTarget = null;
    _notify();
  }

  Future<void> _adoptIncomingPairing() async {
    final gateway = _gateway;
    if (gateway is! NearbyPairingGateway ||
        _pairingSession != null ||
        _pairingInFlight ||
        _disposed) {
      return;
    }
    final session = await (gateway as NearbyPairingGateway).incomingPairing();
    if (session == null) return;
    if (_disposed ||
        _pairingInFlight ||
        _pairingSession != null ||
        !await _openPairingInspector(PairingEntryMode.nearby)) {
      await session.cancel();
      await session.dispose();
      return;
    }
    _incomingPairing = true;
    await _startPairing(() async => session);
  }

  Future<void> connectNearby(DiscoveredDevice device) async {
    final gateway = _gateway;
    if (gateway is! NearbyPairingGateway) {
      _setError(
        StateError(
          AppStrings.current.devicesNearbyPairingUnavailableUseAddDevice,
        ),
      );
      return;
    }
    if (!await _openPairingInspector(PairingEntryMode.nearby)) return;
    _incomingPairing = false;
    await _startPairing(
      () => (gateway as NearbyPairingGateway).requestNearbyPairing(
        device.address,
      ),
    );
  }

  Future<void> openInvitation() async {
    if (!await _openPairingInspector(PairingEntryMode.invite)) return;
    await _startPairing(_gateway.createInvitation);
  }

  Future<void> openQrScanner() async {
    final scanner = _systemScanner;
    if (_systemScanInFlight ||
        !await _openPairingInspector(
          PairingEntryMode.scanQr,
          showInspector: scanner == null,
        )) {
      return;
    }
    if (scanner == null) return;
    final epoch = ++_pairingEpoch;
    _systemScanInFlight = true;
    _notify();
    String? scanError;
    var codeInvalid = false;
    try {
      final uri = await scanner.scan();
      if (_disposed ||
          epoch != _pairingEpoch ||
          _pairingEntryMode != PairingEntryMode.scanQr) {
        return;
      }
      if (uri == null) {
        await closePairing();
      } else {
        _pairingInspectorVisible = true;
        await _startPairing(() => _gateway.joinPairingUri(uri));
      }
    } on PlatformException catch (error) {
      if (!_disposed && epoch == _pairingEpoch) {
        codeInvalid = error.code == 'invalid_pairing_qr';
        scanError = codeInvalid
            ? AppStrings.current.pairingInvalidQr
            : AppStrings.current.pairingGoogleScannerUnavailable;
      }
    } catch (_) {
      if (!_disposed && epoch == _pairingEpoch) {
        scanError = AppStrings.current.pairingScannerCouldNotOpen;
      }
    } finally {
      _systemScanInFlight = false;
      if (scanError != null && !_disposed && epoch == _pairingEpoch) {
        await closePairing();
        if (!_disposed && _pairingEpoch == epoch + 1) {
          _systemScanError = scanError;
          _systemScanCodeInvalid = codeInvalid;
        }
      }
      _notify();
    }
  }

  Future<void> openCodeEntry({String? address}) async {
    await _openPairingInspector(PairingEntryMode.enterCode, address: address);
  }

  String? _pendingAddress;
  String? get pendingAddress => _pendingAddress;

  Future<void> joinFromProtectedInput({
    required String code,
    required String address,
  }) => _startPairing(
    () => _gateway.joinFromProtectedInput(code: code, address: address),
  );

  Future<void> joinPairingUri(String uri) async {
    if (!await _openPairingInspector(PairingEntryMode.scanQr)) return;
    await _startPairing(() => _gateway.joinPairingUri(uri));
  }

  Future<bool> _openPairingInspector(
    PairingEntryMode mode, {
    String? address,
    bool showInspector = true,
  }) async {
    if (!canChangePairingMode) return false;
    if (!_captureProtectionActive && !await _ensureLocalNetwork()) return false;
    if (!_captureProtectionActive) {
      if (_captureProtectionInFlight) return false;
      final epoch = _pairingEpoch;
      _captureProtectionInFlight = true;
      try {
        _captureProtectionActive = await _captureProtection.setEnabled(true);
      } catch (_) {
        _captureProtectionActive = false;
      } finally {
        _captureProtectionInFlight = false;
      }
      if (_disposed || epoch != _pairingEpoch) {
        if (_pairingEntryMode == null) await _disableCaptureProtection();
        return false;
      }
      if (!_captureProtectionActive) {
        _pendingAddress = null;
        _errorMessage = AppStrings.current.pairingSecurePresentationUnavailable;
        _errorIsPairingFailure = false;
        _notify();
        return false;
      }
    }
    if (_pairingEntryMode != mode) {
      _invitationExpiryTimer?.cancel();
      _invitationExpiryTimer = null;
      _pairingEpoch++;
      final session = _pairingSession;
      final subscription = _pairingSubscription;
      _pairingSession = null;
      _pairingSubscription = null;
      _pairingCeremony = null;
      _invitation = null;
      _clearVerificationCode();
      if (session != null) {
        _pairingModeChangeInFlight = true;
        _notify();
        try {
          await subscription?.cancel();
          try {
            if (!session.ceremony.state.isTerminal) await session.cancel();
          } finally {
            await session.dispose();
          }
        } catch (error) {
          _setError(error);
          return false;
        } finally {
          _pairingModeChangeInFlight = false;
          _notify();
        }
        if (_disposed) return false;
      }
    }
    _deviceDetailsTarget = null;
    _incomingPairing = false;
    _pairingEntryMode = mode;
    _pairingInspectorVisible = showInspector;
    _pendingAddress = address;
    _systemScanError = null;
    _errorMessage = null;
    _errorIsPairingFailure = false;
    _notify();
    return true;
  }

  void _openDeviceDetails(DeviceDetailsTarget target) {
    if (_pairingEntryMode != null || _deviceDetailsTarget == target) return;
    _deviceDetailsTarget = target;
    _notify();
  }

  Future<bool> _removePeer(
    String peerId,
    Future<void> Function() operation,
  ) async {
    final succeeded = await _runAndRefresh(operation);
    if (succeeded && _deviceDetailsTarget == DeviceDetailsTarget.peer(peerId)) {
      _deviceDetailsTarget = null;
      _notify();
    }
    return succeeded;
  }

  Future<void> revealInviteQr() async {
    final session = _pairingSession;
    if (session == null ||
        _pairingCeremony?.state != PairingState.waitingForPeer) {
      return;
    }
    try {
      final qr = await session.revealInvitation();
      if (_disposed ||
          !identical(_pairingSession, session) ||
          _pairingCeremony?.state != PairingState.waitingForPeer) {
        return;
      }
      _invitation = qr;
      _errorMessage = null;
      _errorIsPairingFailure = false;
      _notify();
    } catch (error) {
      if (_disposed || !identical(_pairingSession, session)) return;
      _recordPairingError(error);
      _notify();
    }
  }

  Future<void> _revealVerificationCode() async {
    final session = _pairingSession;
    if (session == null ||
        _pairingCeremony?.state != PairingState.awaitingConfirmation ||
        _verificationCodeRequest != null) {
      return;
    }
    final request = _verificationCodeRequest = Object();
    try {
      final code = await session.revealSas();
      if (_disposed ||
          !identical(_pairingSession, session) ||
          !identical(_verificationCodeRequest, request)) {
        return;
      }
      _verificationCode = code;
      _errorMessage = null;
      _errorIsPairingFailure = false;
      _notify();
    } catch (error) {
      if (_disposed ||
          !identical(_pairingSession, session) ||
          !identical(_verificationCodeRequest, request)) {
        return;
      }
      _recordPairingError(error);
      _notify();
    }
  }

  void _clearVerificationCode() {
    _verificationCode = null;
    _verificationCodeRequest = null;
  }

  Future<void> confirmPairing({required bool accept}) async {
    final session = _pairingSession;
    if (session == null ||
        _pairingCeremony?.state != PairingState.awaitingConfirmation ||
        !canConfirmPairing ||
        _decisionInFlight) {
      return;
    }
    _decisionInFlight = true;
    _decisionRequest = accept;
    _notify();
    try {
      await session.confirm(accept: accept);
      if (identical(_pairingSession, session)) _locallyConfirmed = accept;
      _clearPairingError();
    } catch (error) {
      _recordPairingError(error);
      // An unconfirmed request is not reported as this device's decision.
      _decisionRequest = null;
    } finally {
      _decisionInFlight = false;
      _notify();
    }
  }

  /// Cancels active Rust pairing and clears the local opaque session.
  Future<void> closePairing() async {
    if (!canClosePairing) return;
    _invitationExpiryTimer?.cancel();
    _invitationExpiryTimer = null;
    _systemScanError = null;
    // Dropped before any notification: the pane already showed it in place,
    // so it must not come back as a toast once the pane is gone.
    _clearPairingError();
    final closingEpoch = ++_pairingEpoch;
    _pairingInspectorVisible = false;
    _pairingInFlight = false;
    if (_systemScanInFlight) {
      unawaited(_systemScanner?.cancel().ignoreFailure('cancelling a scan'));
    }
    final session = _pairingSession;
    if (session == null) {
      _pairingCeremony = null;
      _pairingEntryMode = null;
      _pendingAddress = null;
      _invitation = null;
      _clearVerificationCode();
      _notify();
      await _releaseClosedPairingProtection(closingEpoch);
      return;
    }
    _pairingSession = null;
    _pairingCeremony = null;
    _pairingEntryMode = null;
    _pendingAddress = null;
    _invitation = null;
    _clearVerificationCode();
    await _pairingSubscription?.cancel();
    _pairingSubscription = null;
    _notify();
    try {
      if (!session.ceremony.state.isTerminal) await session.cancel();
    } finally {
      try {
        await session.dispose();
      } finally {
        await _releaseClosedPairingProtection(closingEpoch);
      }
    }
  }

  Future<void> _disableCaptureProtection() async {
    if (!_captureProtectionActive) return;
    _captureProtectionActive = false;
    await _captureProtection.setEnabled(false);
  }

  Future<void> _releaseClosedPairingProtection(int closingEpoch) async {
    if (closingEpoch == _pairingEpoch && _pairingEntryMode == null) {
      await _disableCaptureProtection();
    }
  }

  Future<void> _startPairing(
    Future<DevicesPairingSession> Function() operation,
  ) async {
    if (_pairingSession != null || _pairingInFlight) return;
    final epoch = ++_pairingEpoch;
    _pairingInFlight = true;
    _errorMessage = null;
    _errorIsPairingFailure = false;
    _notify();
    try {
      final session = await operation();
      if (_disposed || epoch != _pairingEpoch || _pairingEntryMode == null) {
        await session.cancel();
        await session.dispose();
        return;
      }
      _pairingSession = session;
      _locallyConfirmed = false;
      _decisionRequest = null;
      _pairingCeremony = session.ceremony;
      _furthestPairingState = PairingProgress.furthest(
        null,
        session.ceremony.state,
      );
      _invitation = null;
      _clearVerificationCode();
      _pairingSubscription = session.updates.listen(_onPairingUpdate);
      if (_pairingCeremony?.state == PairingState.awaitingConfirmation) {
        unawaited(_revealVerificationCode());
      }
      if (_pairingEntryMode == PairingEntryMode.invite &&
          _pairingCeremony?.state == PairingState.waitingForPeer) {
        final qr = await session.revealInvitation();
        if (!_disposed &&
            epoch == _pairingEpoch &&
            identical(_pairingSession, session) &&
            _pairingCeremony?.state == PairingState.waitingForPeer) {
          _invitation = qr;
          _scheduleInvitationRenewal(session);
        }
      }
      _notify();
    } catch (error) {
      if (!_disposed && epoch == _pairingEpoch) {
        // Settled first, so the failure is shown in place, not as a toast.
        _pairingInFlight = false;
        _recordPairingError(error);
        _notify();
      }
    } finally {
      if (!_disposed && epoch == _pairingEpoch) {
        _pairingInFlight = false;
        _notify();
      }
    }
  }

  void _onPairingUpdate(PairingCeremony ceremony) {
    if (_disposed) return;
    final session = _pairingSession;
    if (session != null &&
        _pairingEntryMode == PairingEntryMode.invite &&
        ceremony.state == PairingState.timedOut) {
      unawaited(_renewInvitation(session));
      return;
    }
    _pairingCeremony = ceremony;
    _furthestPairingState = PairingProgress.furthest(
      _furthestPairingState,
      ceremony.state,
    );
    _invitationExpiryTimer?.cancel();
    _invitationExpiryTimer = null;
    if (session != null && ceremony.state == PairingState.waitingForPeer) {
      _scheduleInvitationRenewal(session);
    }
    if (ceremony.state != PairingState.waitingForPeer) {
      _invitation = null;
    }
    if (ceremony.state != PairingState.awaitingConfirmation) {
      _clearVerificationCode();
    } else {
      unawaited(_revealVerificationCode());
    }
    if (ceremony.state.isTerminal) {
      unawaited(_disposeTerminalPairing());
    }
    _notify();
  }

  void _scheduleInvitationRenewal(DevicesPairingSession session) {
    _invitationExpiryTimer?.cancel();
    _invitationExpiryTimer = null;
    final remaining = _pairingCeremony?.expiresIn;
    if (_pairingEntryMode != PairingEntryMode.invite || remaining == null) {
      return;
    }
    final delay = remaining - const Duration(seconds: 1);
    _invitationExpiryTimer = _freshnessTimerFactory(
      delay.isNegative ? Duration.zero : delay,
      () => unawaited(_renewInvitation(session)),
    );
  }

  Future<void> _renewInvitation(DevicesPairingSession session) async {
    if (_disposed ||
        !identical(_pairingSession, session) ||
        _pairingEntryMode != PairingEntryMode.invite ||
        (session.ceremony.state != PairingState.timedOut &&
            (_pairingCeremony?.state != PairingState.waitingForPeer ||
                session.ceremony.state != PairingState.waitingForPeer))) {
      return;
    }
    final epoch = ++_pairingEpoch;
    _invitationExpiryTimer?.cancel();
    _invitationExpiryTimer = null;
    final subscription = _pairingSubscription;
    _pairingSubscription = null;
    _pairingSession = null;
    _pairingCeremony = null;
    _invitation = null;
    _clearVerificationCode();
    _pairingInFlight = true;
    _notify();
    try {
      await subscription?.cancel();
      try {
        if (!session.ceremony.state.isTerminal) await session.cancel();
      } finally {
        await session.dispose();
      }
      if (_disposed ||
          epoch != _pairingEpoch ||
          _pairingEntryMode != PairingEntryMode.invite) {
        return;
      }
      _pairingInFlight = false;
      await _startPairing(_gateway.createInvitation);
    } catch (error) {
      if (!_disposed && epoch == _pairingEpoch) {
        _recordPairingError(error);
        _pairingInFlight = false;
        _notify();
      }
    }
  }

  Future<void> _disposeTerminalPairing() async {
    final session = _pairingSession;
    if (session == null || !(_pairingCeremony?.state.isTerminal ?? false)) {
      return;
    }
    _pairingSession = null;
    await _pairingSubscription?.cancel();
    _pairingSubscription = null;
    await session.dispose();
    await refresh();
  }

  Future<bool> _runAndRefresh(Future<void> Function() operation) async {
    if (_actionInFlight) return false;
    _actionInFlight = true;
    _notify();
    try {
      await operation();
      await refresh();
      return true;
    } catch (error) {
      _errorMessage = devicesErrorMessage(error);
      _errorIsPairingFailure = false;
      _lastErrorWasAction = true;
      return false;
    } finally {
      _actionInFlight = false;
      _notify();
    }
  }

  void _setError(Object error, [StackTrace? _]) {
    _errorMessage = devicesErrorMessage(error);
    _errorIsPairingFailure = false;
    _lastErrorWasAction = false;
    _notify();
  }

  /// Records a failure of the pairing flow; it stays until that flow changes.
  void _recordPairingError(Object error) {
    _errorMessage = devicesErrorMessage(error);
    _errorIsPairingFailure = true;
  }

  void _clearPairingError() {
    if (!_errorIsPairingFailure) return;
    _errorMessage = null;
    _errorIsPairingFailure = false;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_systemScanInFlight) {
      unawaited(_systemScanner?.cancel().ignoreFailure('cancelling a scan'));
    }
    _freshnessTimer?.cancel();
    _freshnessTimer = null;
    _invitationExpiryTimer?.cancel();
    _invitationExpiryTimer = null;
    _refreshQueued = _presenceQueued = false;
    unawaited(_changesSubscription?.cancel());
    unawaited(_presenceSubscription?.cancel());
    unawaited(_pairingSubscription?.cancel());
    final session = _pairingSession;
    _pairingSession = null;
    if (session != null) {
      unawaited(session.cancel().whenComplete(session.dispose));
    }
    if (_captureProtectionActive) {
      _captureProtectionActive = false;
      unawaited(_captureProtection.setEnabled(false));
    }
    if (disposeGateway && _gateway is DisposableDevicesGateway) {
      unawaited((_gateway as DisposableDevicesGateway).dispose());
    }
    super.dispose();
  }
}
