import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_tooltip.dart';
import '../../../shared/inspector_table.dart';
import '../../../shared/system_date_time.dart';
import '../../settings/view/settings_section.dart';
import '../device_presentation.dart';
import '../devices_controller.dart';
import '../devices_gateway.dart';
import 'device_dialogs.dart';

/// The selected device: its sync, its details and what can be done to it.
class DeviceDetailsInspector extends StatelessWidget {
  const DeviceDetailsInspector({
    super.key,
    required this.controller,
    required this.snapshot,
    required this.inDrawer,
    required this.onClose,
    required this.onRename,
    required this.onRemove,
  });

  final DevicesController controller;
  final DevicesSnapshot snapshot;
  final bool inDrawer;
  final VoidCallback onClose;
  final Future<void> Function(String name) onRename;
  final Future<void> Function(DevicePeer peer) onRemove;

  @override
  Widget build(BuildContext context) {
    final target = controller.deviceDetailsTarget;
    final device = _selectedDevice(context.l10n, target);
    if (device == null) return const SizedBox.shrink();
    final content = FocusTraversalGroup(
      child: Card(
        key: ValueKey<String>(
          inDrawer
              ? 'devices-details-drawer-card'
              : 'devices-details-inspector',
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppIconFrame(
                  size: AppIconSize.xl,
                  child: Icon(
                    DevicePresentation.icon(
                      device.details?.profile?.deviceClass,
                    ),
                    size: AppIconSize.xl,
                  ),
                ),
                const Gap(AppSpacing.md),
                Expanded(
                  child: Text(
                    device.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ).h3(),
                ),
                AppTooltip(
                  tooltip: (context) => TooltipContainer(
                    child: Text(context.l10n.devicesCloseDetails),
                  ),
                  child: Semantics(
                    label: context.l10n.devicesCloseDetails,
                    button: true,
                    child: Button.ghost(
                      key: const ValueKey<String>('close-device-details'),
                      style: AppTheme.controlButtonStyle(
                        const ButtonStyle.ghostIcon(),
                      ),
                      onPressed: onClose,
                      child: const AppIconFrame(child: Icon(LucideIcons.x)),
                    ),
                  ),
                ),
              ],
            ),
            const Gap(AppSpacing.md),
            Expanded(
              child: AppOverlays.focusRingClip(
                child: SingleChildScrollView(
                  key: const ValueKey<String>('device-details-scroll-content'),
                  clipBehavior: Clip.none,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SecondaryBadge(child: Text(device.relationship)),
                      ),
                      const Gap(AppSpacing.xl),
                      _DeviceSyncSection(
                        controller: controller,
                        snapshot: snapshot,
                        device: device,
                      ),
                      const Gap(AppSpacing.xl),
                      _DeviceDetailsTable(
                        tableKey: const ValueKey<String>(
                          'device-details-metadata',
                        ),
                        rows: _detailRows(context, device),
                      ),
                      const Gap(AppSpacing.md),
                      _AdvancedDetails(
                        key: ValueKey<String>(
                          'device-details-advanced-${device.id}',
                        ),
                        rows: _advancedRows(context, device),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Gap(AppSpacing.xxl),
            _actions(context, device),
          ],
        ),
      ),
    );
    if (!inDrawer) return content;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.zero,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      child: content,
    );
  }

  _DetailsDevice? _selectedDevice(
    AppLocalizations l10n,
    DeviceDetailsTarget? target,
  ) {
    if (target == null) return null;
    if (target.isThisDevice) {
      final device = snapshot.thisDevice;
      return _DetailsDevice.thisDevice(l10n, device);
    }
    for (final peer in snapshot.peers) {
      if (peer.id == target.id) {
        return _DetailsDevice.peer(
          l10n,
          peer,
          state: controller.peerStateLabel(peer),
          latency: controller.peerLatencyLabel(peer),
          latencyObservedAt: controller.isLatencyFresh(peer.details?.latency)
              ? peer.details?.latency?.observedAt
              : null,
        );
      }
    }
    return null;
  }

  List<_DeviceDetailRow> _detailRows(
    BuildContext context,
    _DetailsDevice device,
  ) {
    final l10n = context.l10n;
    return [
      (
        label: l10n.devicesDetailType,
        value: DevicePresentation.classLabel(
          device.details?.profile?.deviceClass,
        ),
      ),
      (
        label: l10n.devicesDetailOperatingSystem,
        value: DevicePresentation.osLabel(device.details?.profile),
      ),
      if (device.details?.profile?.model case final model?)
        (label: l10n.devicesDetailModel, value: model),
      if (device.appVersion case final appVersion?)
        (label: l10n.devicesDetailAppVersion, value: appVersion),
      if (!device.isThisDevice)
        (label: l10n.devicesDetailStatus, value: device.state),
      if (!device.isThisDevice)
        (label: l10n.devicesDetailPing, value: device.latency),
      if (device.lastSeen case final lastSeen?)
        (
          label: l10n.devicesDetailLastSeen,
          value: formatSystemDateTime(context, lastSeen),
        ),
    ];
  }

  /// Details only needed to diagnose a connection, shown on request.
  List<_DeviceDetailRow> _advancedRows(
    BuildContext context,
    _DetailsDevice device,
  ) {
    final l10n = context.l10n;
    return [
      if (device.protocolVersion case final protocolVersion?)
        (label: l10n.devicesDetailProtocolVersion, value: '$protocolVersion'),
      if (device.latencyObservedAt case final measuredAt?)
        (
          label: l10n.devicesDetailMeasured,
          value: formatSystemDateTime(context, measuredAt),
        ),
      if (device.endpoint case final endpoint?)
        (label: l10n.devicesDetailLanEndpoint, value: endpoint),
      (label: device.idLabel, value: device.id ?? l10n.devicesValueUnavailable),
      (
        label: l10n.devicesDetailProfileProvenance,
        value: _provenanceLabel(l10n, device.details?.profile?.provenance),
      ),
      if (!device.isThisDevice)
        (
          label: l10n.devicesDetailProfileTrust,
          value: _trustLabel(l10n, device.details?.profile?.trust),
        ),
      if (device.details?.profile?.observedAt case final observedAt?)
        (
          label: l10n.devicesDetailProfileUpdated,
          value: formatSystemDateTime(context, observedAt),
        ),
    ];
  }

  Widget _actions(BuildContext context, _DetailsDevice device) {
    final l10n = context.l10n;
    return Wrap(
      key: const ValueKey<String>('device-details-actions'),
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: device.isThisDevice
          ? [
              Button.secondary(
                style: AppTheme.actionButtonStyle(
                  const ButtonStyle.secondary(),
                ),
                key: const ValueKey<String>('rename-device'),
                onPressed: controller.actionInFlight
                    ? null
                    : () => onRename(device.name),
                leading: const AppIconFrame(child: Icon(LucideIcons.pencil)),
                child: Text(l10n.devicesRenameDevice),
              ),
              if ((controller.space?.member ?? false) &&
                  snapshot.peers.isNotEmpty)
                Button.destructive(
                  style: AppTheme.actionButtonStyle(
                    const ButtonStyle.destructive(),
                  ),
                  key: const ValueKey<String>('leave-space'),
                  onPressed: controller.actionInFlight
                      ? null
                      : () => confirmLeaveSpace(context, controller),
                  leading: const AppIconFrame(child: Icon(LucideIcons.logOut)),
                  child: Text(l10n.devicesLeaveSpace),
                ),
            ]
          : [
              Button.secondary(
                style: AppTheme.actionButtonStyle(
                  const ButtonStyle.secondary(),
                ),
                onPressed: controller.actionInFlight
                    ? null
                    : () => controller.sync(peerId: device.id),
                leading: const AppIconFrame(child: Icon(LucideIcons.refreshCw)),
                child: Text(l10n.devicesSyncNow),
              ),
              Button.destructive(
                style: AppTheme.actionButtonStyle(
                  const ButtonStyle.destructive(),
                ),
                key: const ValueKey<String>('remove-from-space'),
                onPressed: controller.actionInFlight
                    ? null
                    : () => onRemove(device.peer!),
                leading: const AppIconFrame(child: Icon(LucideIcons.userMinus)),
                child: Text(l10n.devicesRemoveFromSpace),
              ),
            ],
    );
  }

  static String _trustLabel(
    AppLocalizations l10n,
    DeviceObservationTrust? trust,
  ) => switch (trust) {
    DeviceObservationTrust.local => l10n.devicesLocal,
    DeviceObservationTrust.authenticated => l10n.devicesTrustAuthenticated,
    DeviceObservationTrust.unverified => l10n.devicesTrustUnverified,
    null => l10n.devicesValueUnavailable,
  };

  static String _provenanceLabel(
    AppLocalizations l10n,
    DeviceObservationProvenance? provenance,
  ) => switch (provenance) {
    DeviceObservationProvenance.selfReported =>
      l10n.devicesProvenanceSelfReported,
    DeviceObservationProvenance.observed => l10n.devicesProvenanceObserved,
    DeviceObservationProvenance.measured => l10n.devicesProvenanceMeasured,
    null => l10n.devicesValueUnavailable,
  };
}

typedef _DeviceDetailRow = ({String label, String value});

/// Whether the selected device syncs, and which content kinds.
class _DeviceSyncSection extends StatelessWidget {
  const _DeviceSyncSection({
    required this.controller,
    required this.snapshot,
    required this.device,
  });

  final DevicesController controller;
  final DevicesSnapshot snapshot;
  final _DetailsDevice device;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final deviceId = device.isThisDevice ? null : device.peer?.deviceId;
    final known = device.isThisDevice || deviceId != null;
    final policy = deviceId == null
        ? snapshot.sync.thisDevice
        : snapshot.sync.forDevice(deviceId);
    Switch toggle(
      String name,
      bool value,
      DeviceSyncPolicy Function(bool value) next, {
      bool enabled = true,
    }) => Switch(
      key: ValueKey<String>('device-sync-$name'),
      value: value,
      onChanged: controller.actionInFlight || !enabled
          ? null
          : (value) =>
                unawaited(controller.setSyncPolicy(deviceId, next(value))),
    );
    return Column(
      key: const ValueKey<String>('device-sync-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.devicesSyncTitle).h4(),
        const Gap(AppSpacing.xs),
        Text(
          known ? l10n.devicesSyncDescription : l10n.devicesSyncAfterFirstSync,
        ).muted().textSmall(),
        if (known) ...[
          const Gap(AppSpacing.md),
          SettingsGroup(
            children: [
              SettingRow(
                title: device.isThisDevice
                    ? l10n.devicesSyncThisDevice
                    : l10n.devicesSyncPeer,
                trailing: toggle(
                  'enabled',
                  policy.enabled,
                  (value) => policy.copyWith(enabled: value),
                ),
              ),
              SettingRow(
                title: l10n.devicesSyncPause,
                trailing: toggle(
                  'paused',
                  policy.paused,
                  (value) => policy.copyWith(paused: value),
                  enabled: policy.enabled,
                ),
              ),
              SettingRow(
                title: l10n.devicesSyncText,
                trailing: toggle(
                  'text',
                  policy.text,
                  (value) => policy.copyWith(text: value),
                  enabled: policy.enabled,
                ),
              ),
              SettingRow(
                title: l10n.devicesSyncImages,
                trailing: toggle(
                  'images',
                  policy.images,
                  (value) => policy.copyWith(images: value),
                  enabled: policy.enabled,
                ),
              ),
              SettingRow(
                title: l10n.devicesSyncFiles,
                trailing: toggle(
                  'files',
                  policy.files,
                  (value) => policy.copyWith(files: value),
                  enabled: policy.enabled,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _DeviceDetailsTable extends StatelessWidget {
  const _DeviceDetailsTable({required this.tableKey, required this.rows});

  final Key tableKey;
  final List<_DeviceDetailRow> rows;

  @override
  Widget build(BuildContext context) {
    return InspectorTable(
      tableKey: tableKey,
      rows: [
        for (final row in rows)
          (label: row.label, value: SelectableText(row.value)),
      ],
    );
  }
}

/// Technical details, collapsed until the user asks for them.
class _AdvancedDetails extends StatelessWidget {
  const _AdvancedDetails({super.key, required this.rows});

  final List<_DeviceDetailRow> rows;

  @override
  Widget build(BuildContext context) => Collapsible(
    children: [
      Builder(
        builder: (context) {
          final state = Data.of<CollapsibleStateData>(context);
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: Semantics(
              expanded: state.isExpanded,
              child: Button.ghost(
                key: const ValueKey<String>('device-details-advanced-toggle'),
                style: AppTheme.controlButtonStyle(const ButtonStyle.ghost()),
                onPressed: state.handleTap,
                trailing: AppIconFrame(
                  child: Icon(
                    state.isExpanded
                        ? LucideIcons.chevronUp
                        : LucideIcons.chevronDown,
                  ),
                ),
                child: Text(context.l10n.devicesDetailAdvanced),
              ),
            ),
          );
        },
      ),
      CollapsibleContent(
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: _DeviceDetailsTable(
            tableKey: const ValueKey<String>('device-details-advanced'),
            rows: rows,
          ),
        ),
      ),
    ],
  );
}

class _DetailsDevice {
  const _DetailsDevice({
    required this.name,
    required this.relationship,
    required this.state,
    required this.latency,
    required this.details,
    required this.id,
    required this.idLabel,
    required this.isThisDevice,
    this.endpoint,
    this.peer,
    this.lastSeen,
    this.latencyObservedAt,
    this.appVersion,
    this.protocolVersion,
  });

  factory _DetailsDevice.thisDevice(AppLocalizations l10n, ThisDevice device) =>
      _DetailsDevice(
        name: device.name,
        relationship: l10n.devicesThisDevice,
        state: l10n.devicesLocal,
        latency: l10n.devicesLocal,
        details: device.details,
        id: device.id,
        idLabel: l10n.devicesDetailDeviceId,
        isThisDevice: true,
        endpoint: device.details?.endpoint?.lanEndpoint ?? device.listenAddress,
        appVersion: device.details?.profile?.appVersion ?? device.appVersion,
        protocolVersion:
            device.details?.profile?.protocolVersion ?? device.protocolVersion,
      );

  factory _DetailsDevice.peer(
    AppLocalizations l10n,
    DevicePeer peer, {
    required String state,
    required String latency,
    required DateTime? latencyObservedAt,
  }) => _DetailsDevice(
    name: peer.name,
    relationship: l10n.devicesTrusted,
    state: state,
    latency: latency,
    details: peer.details,
    id: peer.id,
    idLabel: l10n.devicesDetailPairingId,
    isThisDevice: false,
    endpoint: peer.details?.endpoint?.lanEndpoint,
    peer: peer,
    lastSeen: peer.details?.presence?.lastSeen ?? peer.lastSeen,
    latencyObservedAt: latencyObservedAt,
    appVersion: peer.details?.profile?.appVersion,
    protocolVersion: peer.details?.profile?.protocolVersion,
  );

  final String name;
  final String relationship;
  final String state;
  final String latency;
  final DeviceDetails? details;
  final String? id;
  final String idLabel;
  final bool isThisDevice;
  final String? endpoint;
  final DevicePeer? peer;
  final DateTime? lastSeen;
  final DateTime? latencyObservedAt;
  final String? appVersion;
  final int? protocolVersion;
}
