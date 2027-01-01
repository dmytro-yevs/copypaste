import '../../devices/devices_gateway.dart';

import 'dart:async';
import 'dart:io';

import 'package:copypaste_flutter/generated/api/backup.dart' as runtime;
import 'package:copypaste_flutter/generated/api/clips.dart' as runtime;
import 'package:copypaste_flutter/generated/api/devices.dart' as runtime;
import 'package:copypaste_flutter/generated/api/relay.dart' as runtime;
import 'package:copypaste_flutter/generated/api/runtime.dart' as runtime;
import 'package:copypaste_flutter/generated/api/settings.dart' as runtime;
import 'package:copypaste_flutter/l10n/l10n.dart';

import '../../../platform/notifications/capture_notification_preview.dart';
import '../../../shared/runtime_event_service.dart';

import '../models/relay_address.dart';
import '../models/settings_models.dart';
import '../models/sync_status.dart';
import 'settings_repository.dart';

class RuntimeSettingsRepository
    implements
        SettingsRepository,
        CaptureEventsRepository,
        HistoryChangesRepository {
  RuntimeSettingsRepository();

  @override
  Stream<void> historyChanges() => RuntimeEventService.instance.events
      .where((event) => event.kind == RuntimeEventKind.items)
      .map((_) {});

  @override
  Stream<SyncStatus> syncEvents() => RuntimeEventService.instance.events
      .where((event) => event.syncStatus != null)
      .map((event) => _syncStatus(event.syncStatus!));

  @override
  Stream<String?> capturedEvents() {
    // Android feedback belongs to its capture service, including while Dart sleeps.
    if (Platform.isAndroid) return const Stream.empty();
    return RuntimeEventService.instance.events
        .where((event) => event.captured)
        .map((event) => event.capturedItemId);
  }

  @override
  Stream<CaptureSettingsState?> captureEvents() async* {
    final service = RuntimeEventService.instance;
    final pending = StreamController<CaptureSettingsState?>();
    var active = true;
    final subscription = service.events.listen((event) {
      if (event.kind == RuntimeEventKind.ready) {
        pending.add(null);
      } else if (event.capture case final capture?) {
        pending.add(_captureState(capture));
      }
    }, onError: pending.addError);
    // Another feature may have connected the shared watch before Settings
    // subscribed. Read the authoritative state after joining either way.
    unawaited(
      service.ready.then((_) {
        if (active) pending.add(null);
      }, onError: (Object _, StackTrace _) {}),
    );
    try {
      yield* pending.stream;
    } finally {
      active = false;
      await subscription.cancel();
      await pending.close();
    }
  }

  @override
  Future<CaptureNotificationPreview?> capturePreview(String id) async {
    final clip = await runtime.clipPreview(id: id);
    if (clip.secret) return null;
    switch (clip.contentClass) {
      case runtime.ClipContentClass.image:
        final image = await runtime.clipImagePreview(id: id, maxEdge: 256);
        final details = clip.imageDetails;
        return CaptureNotificationPreview(
          text: details == null
              ? AppStrings.current.settingsRuntimeNotificationImage
              : AppStrings.current.settingsRuntimeNotificationImageSize(
                  details.width,
                  details.height,
                ),
          imagePng: image.pngBytes,
        );
      case runtime.ClipContentClass.file:
        final details = clip.fileDetails;
        return CaptureNotificationPreview(
          text: CaptureNotificationPreview.textPreview(
            details?.filename ??
                details?.sourceReference ??
                AppStrings.current.settingsRuntimeNotificationFile,
          ),
        );
      case runtime.ClipContentClass.text:
      case runtime.ClipContentClass.other:
        return CaptureNotificationPreview(
          text: CaptureNotificationPreview.textPreview(clip.content),
        );
    }
  }

  @override
  Future<CaptureSettingsState> captureState() async =>
      _captureState(await runtime.captureState());

  @override
  Future<CaptureSettingsState> setCapturePaused(bool paused) async =>
      _captureState(await runtime.setCapturePaused(paused: paused));

  @override
  Future<RuntimeSettings> settings() async =>
      mapSettings(await runtime.getRuntimeSettings());

  @override
  Future<RuntimeSettings> updateSettings(RuntimeSettingsChange change) async {
    final updated = await runtime.updateRuntimeSettings(
      patch: runtime.RuntimeSettingsPatch(
        maxFileSizeBytes: change.maxFileSizeBytes == null
            ? null
            : BigInt.from(change.maxFileSizeBytes!),
        skipSecret: change.skipSecret,
        secretUnlock: switch (change.secretUnlock) {
          SecretUnlock.always => runtime.RuntimeSecretUnlock.always,
          SecretUnlock.session => runtime.RuntimeSecretUnlock.session,
          SecretUnlock.oneMinute => runtime.RuntimeSecretUnlock.oneMinute,
          SecretUnlock.fiveMinutes => runtime.RuntimeSecretUnlock.fiveMinutes,
          SecretUnlock.fifteenMinutes =>
            runtime.RuntimeSecretUnlock.fifteenMinutes,
          SecretUnlock.thirtyMinutes =>
            runtime.RuntimeSecretUnlock.thirtyMinutes,
          SecretUnlock.oneHour => runtime.RuntimeSecretUnlock.oneHour,
          SecretUnlock.never => runtime.RuntimeSecretUnlock.never,
          null => null,
        },
        appLock: switch (change.appLock) {
          AppLock.off => runtime.RuntimeAppLock.off,
          AppLock.immediately => runtime.RuntimeAppLock.immediately,
          AppLock.oneMinute => runtime.RuntimeAppLock.oneMinute,
          AppLock.fiveMinutes => runtime.RuntimeAppLock.fiveMinutes,
          AppLock.fifteenMinutes => runtime.RuntimeAppLock.fifteenMinutes,
          AppLock.oneHour => runtime.RuntimeAppLock.oneHour,
          null => null,
        },
        skipTransient: change.skipTransient,
        retentionDays: change.retentionDays,
        historyLimit: change.historyLimit,
        storageQuotaBytes: change.storageQuotaBytes == null
            ? null
            : BigInt.from(change.storageQuotaBytes!),
        excludedAppIds: change.excludedAppIds,
        lanVisibility: change.lanVisibility,
        syncEnabled: change.syncEnabled,
        relayUrl: change.relayUrl,
        portMapping: change.portMapping,
        instantClipboard: change.instantClipboard,
        notifyOnCopy: change.notifyOnCopy,
        notificationPreview: change.notificationPreview,
        soundOnCopy: change.soundOnCopy,
        fileStorage: switch (change.fileStorage) {
          FileStorageMode.link => runtime.RuntimeFileStorage.link,
          FileStorageMode.copy => runtime.RuntimeFileStorage.copy,
          null => null,
        },
        fileSaveFolder: change.fileSaveFolder,
        autoDownloadFiles: change.autoDownloadFiles,
        restoreClipboardOnStart: change.restoreClipboardOnStart,
        logLevel: switch (change.logLevel) {
          RuntimeLogLevel.error => runtime.RuntimeLogLevel.error,
          RuntimeLogLevel.warning => runtime.RuntimeLogLevel.warning,
          RuntimeLogLevel.info => runtime.RuntimeLogLevel.info,
          RuntimeLogLevel.debug => runtime.RuntimeLogLevel.debug,
          null => null,
        },
      ),
    );
    return mapSettings(updated);
  }

  @override
  Future<TextExportResult> exportTextHistory(
    String path, {
    DataTransferProgressCallback? onProgress,
  }) async {
    await for (final update in runtime.exportTextHistory(filePath: path)) {
      if (update.error case final error?) throw error;
      onProgress?.call(update.processed.toInt(), update.total.toInt());
      if (update.summary case final summary?) {
        return TextExportResult(
          exported: summary.exported,
          skippedNonText: summary.skippedNonText,
          skippedUndecryptable: summary.skippedUndecryptable,
        );
      }
    }
    throw StateError('The text export ended without a result.');
  }

  @override
  Future<BackupResult> backupHistory(
    String path, {
    DataTransferProgressCallback? onProgress,
  }) async {
    await for (final update in runtime.backupHistory(filePath: path)) {
      if (update.error case final error?) throw error;
      onProgress?.call(update.processed.toInt(), update.total.toInt());
      if (update.summary case final summary?) {
        return BackupResult(sizeBytes: summary.sizeBytes.toInt());
      }
    }
    throw StateError('The backup ended without a result.');
  }

  @override
  Future<void> restoreHistory(String path) =>
      runtime.restoreHistory(filePath: path);

  @override
  RelayAddress checkRelayAddress(String input) {
    final checked = runtime.checkRelayAddress(input: input);
    return RelayAddress(
      address: checked.address,
      host: checked.host,
      insecure: checked.insecure,
    );
  }

  @override
  Future<RelayTestResult> testRelay(String address) async =>
      switch (await runtime.testRelayAddress(input: address)) {
        runtime.RelayTestResult.reachable => RelayTestResult.reachable,
        runtime.RelayTestResult.unauthorized => RelayTestResult.unauthorized,
        runtime.RelayTestResult.unreachable => RelayTestResult.unreachable,
        runtime.RelayTestResult.invalid => RelayTestResult.invalid,
        runtime.RelayTestResult.insecure => RelayTestResult.insecure,
      };

  @override
  Future<void> dispose() async {}

  CaptureSettingsState _captureState(runtime.CaptureState state) =>
      CaptureSettingsState(
        syncStatus: _syncStatus(state.syncStatus),
        captureWatch: state.captureWatch && state.runtimeWatch,
        captureRevision: state.captureRevision.toInt(),
        rejectedTooLarge: state.rejectedTooLarge.toInt(),
        running: state.running,
        held: state.held,
        paused: state.paused,
        epoch: state.privateModeEpoch.toInt(),
        settingsHealth: switch (state.settingsHealth) {
          final health? => RuntimeSettingsHealth(
            recordUnreadable: health.recordUnreadable,
            unreadableFields: List.unmodifiable(health.unreadableFields),
          ),
          null => null,
        },
      );

  SyncStatus _syncStatus(runtime.RuntimeSyncStatus status) => SyncStatus(
    relay: switch (status.relay) {
      runtime.RelayConnectionState.off => RelayState.off,
      runtime.RelayConnectionState.connecting => RelayState.connecting,
      runtime.RelayConnectionState.connected => RelayState.connected,
      runtime.RelayConnectionState.unauthorized => RelayState.unauthorized,
      runtime.RelayConnectionState.unreachable => RelayState.unreachable,
    },
    relayOffer: status.relayOffer,
    diagnosticsAvailable: status.diagnosticsAvailable,
    log: status.log
        .map(
          (entry) => SyncLogEntry(
            peerId: entry.pairingId,
            timestamp: DateTime.fromMillisecondsSinceEpoch(
              entry.timestampMs.toInt(),
            ),
            kind: entry.kind,
            issueCode: switch (entry.issueCode) {
              final code? => _syncIssueCode(code),
              null => null,
            },
            issueSeverity: entry.issueSeverity,
            error: entry.error,
            sent: entry.sent.toInt(),
            received: entry.received.toInt(),
            resolved: switch (entry.resolvedMs) {
              final ended? => DateTime.fromMillisecondsSinceEpoch(
                ended.toInt(),
              ),
              null => null,
            },
          ),
        )
        .toList(growable: false),
    revision: status.revision.toInt(),
    phase: _syncPhase(status.phase),
    peers: status.peers
        .map(
          (peer) => PeerSyncStatus(
            connection: switch (peer.connection) {
              runtime.DevicePresenceState.online =>
                DeviceConnectionState.online,
              runtime.DevicePresenceState.offline =>
                DeviceConnectionState.offline,
              runtime.DevicePresenceState.unknown =>
                DeviceConnectionState.unknown,
            },
            checking: peer.checking,
            addressKnown: peer.addressKnown,
            issues: peer.issues
                .map(
                  (issue) => SyncIssue(
                    code: _syncIssueCode(issue.code),
                    scope: issue.scope,
                    severity: issue.severity,
                    blocking: issue.blocking,
                    pending: issue.pending,
                    since: DateTime.fromMillisecondsSinceEpoch(
                      issue.sinceMs.toInt(),
                    ),
                    count: issue.count.toInt(),
                  ),
                )
                .toList(growable: false),
            id: peer.pairingId,
            name: peer.name,
            phase: _syncPhase(peer.phase),
            startedAt: _syncTime(peer.startedAtMs?.toInt()),
            lastSuccess: _syncTime(peer.lastSuccessMs?.toInt()),
            sent: peer.sent.toInt(),
            received: peer.received.toInt(),
            skippedTooLarge: peer.skippedTooLarge.toInt(),
            error: peer.error,
          ),
        )
        .toList(growable: false),
  );

  DateTime? _syncTime(int? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value.toInt());

  SyncIssueCode _syncIssueCode(runtime.SyncIssueCode code) => switch (code) {
    runtime.SyncIssueCode.versionMismatch => SyncIssueCode.versionMismatch,
    runtime.SyncIssueCode.connectionLost => SyncIssueCode.connectionLost,
    runtime.SyncIssueCode.secureChannelInterrupted =>
      SyncIssueCode.secureChannelInterrupted,
    runtime.SyncIssueCode.timedOut => SyncIssueCode.timedOut,
    runtime.SyncIssueCode.historyBusy => SyncIssueCode.historyBusy,
    runtime.SyncIssueCode.resourcesUnavailable =>
      SyncIssueCode.resourcesUnavailable,
    runtime.SyncIssueCode.historyUnavailable =>
      SyncIssueCode.historyUnavailable,
    runtime.SyncIssueCode.storageFull => SyncIssueCode.storageFull,
    runtime.SyncIssueCode.storagePermissionDenied =>
      SyncIssueCode.storagePermissionDenied,
    runtime.SyncIssueCode.historyLocked => SyncIssueCode.historyLocked,
    runtime.SyncIssueCode.historyCorrupt => SyncIssueCode.historyCorrupt,
    runtime.SyncIssueCode.historyIncompatible =>
      SyncIssueCode.historyIncompatible,
    runtime.SyncIssueCode.localPayloadInvalid =>
      SyncIssueCode.localPayloadInvalid,
    runtime.SyncIssueCode.encryptionUnavailable =>
      SyncIssueCode.encryptionUnavailable,
    runtime.SyncIssueCode.membershipUnavailable =>
      SyncIssueCode.membershipUnavailable,
    runtime.SyncIssueCode.membershipRejected =>
      SyncIssueCode.membershipRejected,
    runtime.SyncIssueCode.invalidPeerData => SyncIssueCode.invalidPeerData,
    runtime.SyncIssueCode.protocolLimit => SyncIssueCode.protocolLimit,
    runtime.SyncIssueCode.localProtocolError =>
      SyncIssueCode.localProtocolError,
    runtime.SyncIssueCode.itemsTooLarge => SyncIssueCode.itemsTooLarge,
    runtime.SyncIssueCode.itemsUnavailable => SyncIssueCode.itemsUnavailable,
    runtime.SyncIssueCode.itemsRejected => SyncIssueCode.itemsRejected,
    runtime.SyncIssueCode.clockSkew => SyncIssueCode.clockSkew,
    runtime.SyncIssueCode.morePending => SyncIssueCode.morePending,
    runtime.SyncIssueCode.unknownFailure => SyncIssueCode.unknownFailure,
  };

  SyncPhase _syncPhase(runtime.SyncPhase phase) => switch (phase) {
    runtime.SyncPhase.unavailable => SyncPhase.unavailable,
    runtime.SyncPhase.disabled => SyncPhase.disabled,
    runtime.SyncPhase.waiting => SyncPhase.waiting,
    runtime.SyncPhase.syncing => SyncPhase.syncing,
    runtime.SyncPhase.synced => SyncPhase.synced,
    runtime.SyncPhase.failed => SyncPhase.failed,
  };

  /// Maps one settings reply, pairing reported usage with its own quota.
  static RuntimeSettings mapSettings(
    runtime.RuntimeSettingsData settings,
  ) => RuntimeSettings(
    storageUsage: switch (settings.storageUsage) {
      final usage? => StorageUsage(
        usedBytes: usage.usedBytes.toInt(),
        quotaBytes: usage.quotaBytes.toInt(),
        oldestUnpinnedAt: switch (usage.oldestUnpinnedAtMs) {
          final at? => DateTime.fromMillisecondsSinceEpoch(at.toInt()),
          null => null,
        },
      ),
      null => null,
    },
    maxFileSizeBytes: settings.maxFileSizeBytes.toInt(),
    retentionDays: settings.retentionDays,
    historyLimit: settings.historyLimit,
    storageQuotaBytes: settings.storageQuotaBytes.toInt(),
    skipSecret: settings.skipSecret,
    secretUnlock: switch (settings.secretUnlock) {
      runtime.RuntimeSecretUnlock.always => SecretUnlock.always,
      runtime.RuntimeSecretUnlock.session => SecretUnlock.session,
      runtime.RuntimeSecretUnlock.oneMinute => SecretUnlock.oneMinute,
      runtime.RuntimeSecretUnlock.fiveMinutes => SecretUnlock.fiveMinutes,
      runtime.RuntimeSecretUnlock.fifteenMinutes => SecretUnlock.fifteenMinutes,
      runtime.RuntimeSecretUnlock.thirtyMinutes => SecretUnlock.thirtyMinutes,
      runtime.RuntimeSecretUnlock.oneHour => SecretUnlock.oneHour,
      runtime.RuntimeSecretUnlock.never => SecretUnlock.never,
    },
    appLock: appLockFromRuntime(settings.appLock),
    skipTransient: settings.skipTransient,
    excludedAppIds: List.unmodifiable(settings.excludedAppIds),
    lanVisibility: settings.lanVisibility,
    syncEnabled: settings.syncEnabled,
    relayUrl: settings.relayUrl,
    portMapping: settings.portMapping,
    instantClipboard: settings.instantClipboard,
    notifyOnCopy: settings.notifyOnCopy,
    notificationPreview: settings.notificationPreview,
    soundOnCopy: settings.soundOnCopy,
    fileStorage: switch (settings.fileStorage) {
      runtime.RuntimeFileStorage.link => FileStorageMode.link,
      runtime.RuntimeFileStorage.copy => FileStorageMode.copy,
    },
    fileSaveFolder: settings.fileSaveFolder,
    autoDownloadFiles: settings.autoDownloadFiles,
    restoreClipboardOnStart: settings.restoreClipboardOnStart,
    logLevel: switch (settings.logLevel) {
      runtime.RuntimeLogLevel.error => RuntimeLogLevel.error,
      runtime.RuntimeLogLevel.warning => RuntimeLogLevel.warning,
      runtime.RuntimeLogLevel.info => RuntimeLogLevel.info,
      runtime.RuntimeLogLevel.debug => RuntimeLogLevel.debug,
    },
  );
}

AppLock appLockFromRuntime(runtime.RuntimeAppLock lock) => switch (lock) {
  runtime.RuntimeAppLock.off => AppLock.off,
  runtime.RuntimeAppLock.immediately => AppLock.immediately,
  runtime.RuntimeAppLock.oneMinute => AppLock.oneMinute,
  runtime.RuntimeAppLock.fiveMinutes => AppLock.fiveMinutes,
  runtime.RuntimeAppLock.fifteenMinutes => AppLock.fifteenMinutes,
  runtime.RuntimeAppLock.oneHour => AppLock.oneHour,
};
