import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:shadcn_flutter/shadcn_flutter.dart';
import 'package:flutter/services.dart';

import '../../../app/shell/header_action_content.dart';
import '../../../app/shell/header_fit.dart';
import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_tooltip.dart';
import '../../../shared/inspector_table.dart';
import '../../../shared/state_view.dart';
import '../../../shared/system_date_time.dart';
import '../../devices/device_label.dart';
import '../../devices/device_presentation.dart';
import '../../devices/devices_controller.dart';
import '../../devices/devices_gateway.dart';
import '../controller/settings_controller.dart';
import '../controller/settled_sync_status.dart';
import '../models/sync_status.dart';

class SyncHeaderAction extends StatefulWidget {
  const SyncHeaderAction({
    super.key,
    required this.controller,
    this.devices,
    this.onOpenDevices,
    this.onDrawerVisibilityChanged,
  });

  final SettingsController controller;
  final DevicesController? devices;

  /// Shows the Devices screen, which presents a pairing started here.
  final VoidCallback? onOpenDevices;
  final ValueChanged<bool>? onDrawerVisibilityChanged;

  @override
  State<SyncHeaderAction> createState() => _SyncHeaderActionState();
}

class _SyncHeaderActionState extends State<SyncHeaderAction> {
  final _drawerFocus = FocusNode();
  OverlayCompleter<void>? _drawer;
  bool _opening = false;
  late final _settled = SettledSyncStatus(_status);

  SyncStatus get _status => widget.controller.syncStatus;

  void _reportStatus() => _settled.report(_status);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_reportStatus);
  }

  @override
  void didUpdateWidget(SyncHeaderAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_reportStatus);
    widget.controller.addListener(_reportStatus);
    _reportStatus();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_reportStatus);
    _settled.dispose();
    if (_drawer?.isCompleted == false) _drawer!.remove();
    _drawerFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final worded = HeaderFit.stageOf(context).showsStatusText;
    return AnimatedBuilder(
      animation: Listenable.merge([_settled, ?widget.devices]),
      builder: (context, _) {
        final status = _settled.value;
        final onPressed = widget.devices?.pairingInspectorOpen == true
            ? null
            : _open;
        final content = Semantics(
          label: context.l10n.syncHeaderSemanticsLabel(status.label),
          child: ExcludeSemantics(
            child: HeaderActionContent(
              icon: AppIconFrame(
                child: Icon(
                  LucideIcons.network,
                  color: _toneColor(context, status.tone),
                ),
              ),
              label: status.label,
              detail: status.peers.isEmpty
                  ? null
                  : ' · ${context.l10n.syncHeaderDeviceCount(status.peers.length)}',
            ),
          ),
        );
        return AppTooltip(
          tooltip: (context) => TooltipContainer(
            child: Text(worded ? context.l10n.syncDetailsTitle : status.label),
          ),
          child: Button.ghost(
            key: const ValueKey<String>('sync-header-open'),
            style: AppTheme.headerStatusCellStyle,
            onPressed: onPressed,
            child: content,
          ),
        );
      },
    );
  }

  Future<void> _open() async {
    if (_opening) return;
    _opening = true;
    widget.onDrawerVisibilityChanged?.call(true);
    try {
      unawaited(widget.devices?.start());
      final drawer = _drawer = showOverlay<void>(
        context,
        AppOverlays.drawerConfiguration(context),
        builder: (context) => ConstrainedBox(
          key: const ValueKey<String>('sync-details-drawer'),
          constraints: AppOverlays.drawerContentConstraints(context),
          child: CallbackShortcuts(
            bindings: <ShortcutActivator, VoidCallback>{
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  unawaited(closeDrawer<void>(context)),
            },
            child: Focus(
              focusNode: _drawerFocus,
              autofocus: true,
              skipTraversal: true,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  widget.controller,
                  ?widget.devices,
                ]),
                builder: (context, _) => _SyncDetails(
                  status: _status,
                  devices: widget.devices,
                  onClose: () => unawaited(closeDrawer<void>(context)),
                  onPairDevice: _pairDevice(context),
                ),
              ),
            ),
          ),
        ),
      );
      // The backdrop navigator can take focus as the drawer mounts.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_drawer, drawer) && !drawer.isCompleted) {
          _drawerFocus.requestFocus();
        }
      });
      await drawer.future;
    } finally {
      _drawer = null;
      _opening = false;
      widget.onDrawerVisibilityChanged?.call(false);
    }
  }

  /// The add-device flow of the Devices screen; null while it cannot start.
  VoidCallback? _pairDevice(BuildContext drawer) {
    final devices = widget.devices;
    final openDevices = widget.onOpenDevices;
    if (devices == null ||
        openDevices == null ||
        devices.loadState != DevicesLoadState.ready ||
        devices.pairingInspectorOpen ||
        !devices.canChangePairingMode) {
      return null;
    }
    return () {
      unawaited(closeDrawer<void>(drawer));
      openDevices();
      unawaited(devices.openInvitation());
    };
  }
}

AppStatusTone _statusTone(SyncTone tone) => switch (tone) {
  SyncTone.muted => AppStatusTone.muted,
  SyncTone.info => AppStatusTone.info,
  SyncTone.success => AppStatusTone.success,
  SyncTone.warning => AppStatusTone.warning,
  SyncTone.error => AppStatusTone.error,
};
Color _toneColor(BuildContext context, SyncTone tone) =>
    AppTheme.statusColor(context, _statusTone(tone));

class _SyncDetails extends StatelessWidget {
  const _SyncDetails({
    required this.status,
    required this.devices,
    required this.onClose,
    required this.onPairDevice,
  });

  final SyncStatus status;
  final DevicesController? devices;
  final VoidCallback onClose;
  final VoidCallback? onPairDevice;

  @override
  Widget build(BuildContext context) => Scaffold(
    headers: [
      AppBar(
        title: Text(context.l10n.syncDetailsTitle),
        subtitle: Text(
          status.label,
          style: AppTheme.deviceMetadataTextStyle(context),
        ),
        trailing: [
          AppTooltip(
            tooltip: (context) =>
                TooltipContainer(child: Text(context.l10n.syncDetailsClose)),
            child: Semantics(
              label: context.l10n.syncDetailsClose,
              button: true,
              child: Button.ghost(
                key: const ValueKey<String>('close-sync-details'),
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
      const Divider(),
    ],
    child: status.peers.isEmpty
        ? status.phase == SyncPhase.unavailable
              ? StateView.error(title: context.l10n.syncStatusUnavailable)
              : StateView.empty(
                  title: context.l10n.syncStatusNoPairedDevices,
                  message: context.l10n.syncNoPairedDevicesMessage,
                  icon: DevicePresentation.unpairedIcon,
                  actionLabel: onPairDevice == null
                      ? null
                      : context.l10n.pairingPairDevice,
                  onAction: onPairDevice,
                )
        : LayoutBuilder(
            builder: (context, constraints) => Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.zero,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Devices stay in view; they scroll only when they cannot
                  // fit beside the room kept for the activity list.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        constraints.maxHeight / 2,
                        constraints.maxHeight -
                            AppLayoutSize.syncActivityMinHeight,
                      ),
                    ),
                    child: _devices(context),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.xxl,
                      bottom: AppSpacing.md,
                    ),
                    child: Text(
                      context.l10n.syncDetailsActivityHeading,
                      style: AppTheme.deviceCardTextStyle(context, muted: true),
                    ).semiBold(),
                  ),
                  Expanded(child: _activity(context)),
                ],
              ),
            ),
          ),
  );

  Widget _devices(BuildContext context) => ListView(
    key: const ValueKey<String>('sync-details-devices'),
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    children: [
      if (!status.diagnosticsAvailable)
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: Alert(
            title: Text(context.l10n.syncActivityLogUnavailableTitle),
            content: Text(context.l10n.syncActivityLogUnavailableMessage),
          ),
        ),
      Text(
        context.l10n.syncDetailsDevicesHeading,
        style: AppTheme.deviceCardTextStyle(context, muted: true),
      ).semiBold(),
      for (final peer in status.peers) _peer(context, peer),
    ],
  );

  Widget _peer(BuildContext context, PeerSyncStatus peer) {
    final device = devices?.snapshot?.peers
        .where((device) => device.id == peer.id)
        .firstOrNull;
    return _SyncPeerRow(
      key: ValueKey('sync-peer-${peer.id}'),
      peer: peer,
      deviceClass: device?.details?.profile?.deviceClass ?? DeviceClass.unknown,
      phase: status.phase == SyncPhase.unavailable
          ? SyncPhase.unavailable
          : peer.phase,
      ping: device == null
          ? context.l10n.devicesPingUnavailable
          : devices!.peerLatencyLabel(device),
      presence: peer.connectionLabel,
      endpoint: device?.details?.endpoint?.lanEndpoint,
      lastSeen: device?.lastSeen,
    );
  }

  Widget _activity(BuildContext context) {
    if (status.log.isEmpty) {
      return Align(
        alignment: AlignmentDirectional.topStart,
        child: Text(
          context.l10n.syncDetailsNoRecentProblems,
          style: AppTheme.deviceMetadataTextStyle(context),
        ),
      );
    }
    return ListView.builder(
      key: const ValueKey<String>('sync-details-activity'),
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      itemCount: status.log.length,
      itemBuilder: (context, index) {
        final entry = status.log[index];
        final peer = status.peers
            .where((peer) => peer.id == entry.peerId)
            .firstOrNull;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: _SyncLogRow(
            entry: entry,
            name: peer?.name ?? context.l10n.syncDetailsUnknownPeer,
          ),
        );
      },
    );
  }
}

class _SyncPeerRow extends StatelessWidget {
  const _SyncPeerRow({
    super.key,
    required this.peer,
    required this.deviceClass,
    required this.phase,
    required this.ping,
    required this.presence,
    this.endpoint,
    this.lastSeen,
  });

  final PeerSyncStatus peer;
  final DeviceClass deviceClass;
  final SyncPhase phase;
  final String ping;
  final String presence;
  final String? endpoint;
  final DateTime? lastSeen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = <({String label, String value})>[
      (label: l10n.syncPeerConnection, value: presence),
      (label: l10n.devicesDetailPing, value: ping),
      if (endpoint case final value?)
        (label: l10n.devicesDetailLanEndpoint, value: value),
      if (peer.startedAt case final value?)
        (
          label: l10n.syncPeerLastCheckStarted,
          value: formatSystemDateTime(context, value),
        ),
      for (final issue in peer.issues)
        (
          label: issue.title,
          value: l10n.joinDetails([
            issue.message,
            formatSystemDateTime(context, issue.since),
          ]),
        ),
      if (peer.skippedTooLarge > 0)
        (
          label: l10n.syncPeerItemsOverSizeLimit,
          value: '${peer.skippedTooLarge}',
        ),
    ];
    final statusLabel = peer.blocker != null
        ? peer.connectionLabel
        : phase == SyncPhase.unavailable
        ? phase.label
        : peer.label;
    final time = peer.offline
        ? lastSeen == null
              ? null
              : l10n.syncPeerLastSeen(
                  formatSystemRecentTime(context, lastSeen!),
                )
        : peer.lastSuccess == null
        ? null
        : l10n.syncPeerLastSynced(
            formatSystemRecentTime(context, peer.lastSuccess!),
          );
    if (peer.lastSuccess case final success?) {
      rows.add((
        label: l10n.syncPeerLastSuccessfulSync,
        value: formatSystemDateTime(context, success),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Collapsible(
            children: [
              Builder(
                builder: (context) {
                  final expanded = Data.of<CollapsibleStateData>(context);
                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DeviceLabel(
                              name: peer.name,
                              deviceClass: deviceClass,
                            ).semiBold(),
                            const Gap(AppSpacing.xs),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: statusLabel,
                                    style: AppTheme.deviceCardTextStyle(context)
                                        .copyWith(
                                          color: _toneColor(
                                            context,
                                            peer.blocker != null
                                                ? SyncTone.muted
                                                : peer.tone,
                                          ),
                                        ),
                                  ),
                                  if (time != null)
                                    TextSpan(
                                      text: ' · $time',
                                      style: AppTheme.deviceMetadataTextStyle(
                                        context,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(AppSpacing.sm),
                      AppTooltip(
                        tooltip: (context) => TooltipContainer(
                          child: Text(l10n.syncPeerConnectionDetails),
                        ),
                        child: Semantics(
                          label: l10n.syncPeerConnectionDetailsFor(peer.name),
                          button: true,
                          expanded: expanded.isExpanded,
                          child: Button.ghost(
                            key: ValueKey('sync-peer-details-${peer.id}'),
                            style: AppTheme.controlButtonStyle(
                              const ButtonStyle.ghostIcon(),
                            ),
                            onPressed: expanded.handleTap,
                            child: AppIconFrame(
                              child: Icon(
                                expanded.isExpanded
                                    ? LucideIcons.chevronUp
                                    : LucideIcons.chevronDown,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              for (final issue in peer.visibleIssues) ...[
                const Gap(AppSpacing.md),
                Alert(
                  destructive: issue.blocking,
                  theme: AppTheme.statusAlertTheme(
                    context,
                    _statusTone(issue.tone),
                  ),
                  leading: AppIconFrame(
                    child: Icon(
                      LucideIcons.circleAlert,
                      color: _toneColor(context, issue.tone),
                    ),
                  ),
                  title: Text(
                    '${issue.title}${issue.count > 0 ? ' (${issue.count})' : ''}',
                    style: AppTheme.deviceCardTextStyle(
                      context,
                    ).copyWith(color: _toneColor(context, issue.tone)),
                  ).semiBold(),
                  content: issue.blocking || issue.pending
                      ? Text(
                          issue.message,
                          style: AppTheme.deviceCardTextStyle(context).copyWith(
                            color: Theme.of(context).colorScheme.foreground,
                          ),
                        )
                      : null,
                ),
              ],
              if (peer.legacyProblem) ...[
                const Gap(AppSpacing.md),
                Alert(
                  content: Text(
                    peer.error!,
                    style: AppTheme.deviceCardTextStyle(context),
                  ),
                ),
              ],
              CollapsibleContent(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: InspectorTable(
                    tableKey: ValueKey('sync-peer-metadata-${peer.id}'),
                    rows: [
                      for (final row in rows)
                        (label: row.label, value: SelectableText(row.value)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const Divider(),
      ],
    );
  }
}

class _SyncLogRow extends StatelessWidget {
  const _SyncLogRow({required this.entry, required this.name});
  final SyncLogEntry entry;
  final String name;

  @override
  Widget build(BuildContext context) {
    final period = switch (entry.resolved) {
      final ended? => formatSystemRecentPeriod(context, entry.timestamp, ended),
      null => formatSystemRecentTime(context, entry.timestamp),
    };
    final style = AppTheme.deviceCardTextStyle(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$period · $name',
          style: AppTheme.deviceMetadataTextStyle(context),
        ),
        const Gap(AppSpacing.xs),
        // A problem that is still active carries the tone of its device card.
        Text(
          entry.message,
          style: entry.open
              ? style.copyWith(color: _toneColor(context, entry.tone))
              : style,
        ),
      ],
    );
  }
}
