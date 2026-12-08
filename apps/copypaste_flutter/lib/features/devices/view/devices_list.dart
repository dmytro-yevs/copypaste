import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../shared/setup_setting_row.dart';
import '../../../shared/state_view.dart';
import '../device_presentation.dart';
import '../devices_controller.dart';
import '../devices_gateway.dart';
import '../devices_header_actions.dart';

/// This device and its paired devices, the space they share and the
/// devices nearby.
class DevicesList extends StatelessWidget {
  const DevicesList({
    super.key,
    required this.controller,
    required this.snapshot,
    required this.padding,
  });

  final DevicesController controller;
  final DevicesSnapshot snapshot;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: PrimaryScrollController.maybeOf(context),
      primary: false,
      padding: padding.add(
        EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      ),
      children: [
        if (controller.localNetworkBlocked) ...[
          _localNetwork(context, controller),
          const Gap(AppSpacing.lg),
        ],
        if (snapshot.space case final space? when !space.member) ...[
          _notInSpace(context, controller),
          const Gap(AppSpacing.lg),
        ] else if (snapshot.space case final space?
            when snapshot.peers.isNotEmpty) ...[
          _spaceSummary(context, snapshot, space),
          const Gap(AppSpacing.lg),
        ],
        _deviceCards(context, controller, snapshot),
        if (snapshot.peers.isEmpty && (snapshot.space?.member ?? true)) ...[
          const Gap(AppSpacing.md),
          _noPairedDevices(context, controller),
        ],
        const Gap(AppSpacing.xxl),
        _nearbyDevices(context, controller),
      ],
    );
  }

  /// Android blocks pairing and LAN sync until Nearby devices is allowed.
  Widget _localNetwork(BuildContext context, DevicesController controller) {
    final l10n = context.l10n;
    return Card(
      key: const ValueKey<String>('devices-local-network'),
      child: SetupSettingRow(
        icon: LucideIcons.wifi,
        title: l10n.devicesLocalNetworkTitle,
        description: l10n.devicesLocalNetworkDescription,
        action: Button.ghost(
          style: AppTheme.actionButtonStyle(const ButtonStyle.ghost()),
          onPressed: () => unawaited(controller.requestLocalNetwork()),
          child: Text(l10n.sharedAllow),
        ),
      ),
    );
  }

  Widget _spaceSummary(
    BuildContext context,
    DevicesSnapshot snapshot,
    DeviceSpace space,
  ) {
    final l10n = context.l10n;
    final summary = l10n.devicesSpaceSummary(snapshot.peers.length + 1);
    return Card(
      key: const ValueKey<String>('devices-space-summary'),
      child: SetupSettingRow(
        icon: LucideIcons.usersRound,
        title: l10n.devicesSpaceTitle,
        description: space.waitingPeerIds.isEmpty
            ? summary
            : '$summary · ${l10n.devicesSpaceKeyPending}',
      ),
    );
  }

  /// This device was removed or left; its history stays, sync waits for a
  /// new confirmed join.
  Widget _notInSpace(BuildContext context, DevicesController controller) {
    final l10n = context.l10n;
    return Card(
      key: const ValueKey<String>('devices-not-in-space'),
      child: StateView.empty(
        title: l10n.devicesSpaceRemovedTitle,
        message: l10n.devicesSpaceRemovedMessage,
        icon: LucideIcons.usersRound,
        actionLabel: controller.pairingInspectorOpen
            ? null
            : l10n.devicesSpaceJoin,
        onAction: controller.pairingInspectorOpen
            ? null
            : () => unawaited(controller.openCodeEntry()),
      ),
    );
  }

  /// Shown for every loaded snapshot without peers, whatever discovery finds,
  /// so it never appears or disappears while loading or scanning.
  Widget _noPairedDevices(BuildContext context, DevicesController controller) {
    return Card(
      key: const ValueKey<String>('devices-empty-state'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StateView.empty(
            title: context.l10n.devicesEmptyTitle,
            message: context.l10n.devicesEmptyMessage,
            icon: DevicePresentation.unpairedIcon,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: DevicesHeaderActions.labeledActions(
              context,
              controller,
              enabled: !controller.pairingInspectorOpen,
              keyPrefix: 'empty-',
            ),
          ),
        ],
      ),
    );
  }

  Widget _nearbyDevices(BuildContext context, DevicesController controller) {
    final devices = controller.nearbyDevices;
    return Card(
      key: const ValueKey<String>('nearby-devices'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  container: true,
                  header: true,
                  child: Text(context.l10n.devicesNearbyTitle).large().medium(),
                ),
              ),
              const Gap(AppSpacing.md),
              Button.text(
                key: const ValueKey<String>('rescan-devices'),
                style: const ButtonStyle.text(density: ButtonDensity.compact),
                onPressed:
                    controller.rescanInFlight || controller.actionInFlight
                    ? null
                    : controller.rescan,
                leading: const AppIconFrame(child: Icon(LucideIcons.radar)),
                child: Text(
                  controller.rescanInFlight
                      ? context.l10n.devicesScanning
                      : context.l10n.devicesScan,
                ),
              ),
            ],
          ),
          const Gap(AppSpacing.md),
          if (devices.isEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppControlSize.touch * 4,
              ),
              child: StateView.empty(
                title: context.l10n.devicesNoneNearby,
                compact: true,
                icon: DevicePresentation.collectionIcon,
              ),
            )
          else
            for (var index = 0; index < devices.length; index++) ...[
              if (index > 0) const Divider(),
              _discoveredRow(context, controller, devices[index]),
            ],
        ],
      ),
    );
  }

  Widget _deviceCards(
    BuildContext context,
    DevicesController controller,
    DevicesSnapshot snapshot,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 680 ? 2 : 1;
        final width =
            (constraints.maxWidth - (columns - 1) * AppSpacing.md) / columns;
        return Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.md,
          children: [
            SizedBox(
              width: width,
              child: _thisDeviceCard(context, controller, snapshot.thisDevice),
            ),
            for (final peer in snapshot.peers)
              SizedBox(
                width: width,
                child: _peerCard(context, controller, peer),
              ),
          ],
        );
      },
    );
  }

  Widget _thisDeviceCard(
    BuildContext context,
    DevicesController controller,
    ThisDevice device,
  ) {
    return _deviceCard(
      context,
      key: const ValueKey<String>('this-device-card'),
      name: device.name,
      details: device.details,
      statusLabel: context.l10n.devicesThisDevice,
      selected:
          controller.deviceDetailsTarget ==
          const DeviceDetailsTarget.thisDevice(),
      onPressed: controller.pairingInspectorOpen
          ? null
          : controller.openThisDeviceDetails,
    );
  }

  Widget _peerCard(
    BuildContext context,
    DevicesController controller,
    DevicePeer peer,
  ) {
    final state = controller.peerConnectionState(peer);
    // Only devices that still need the rotated key say so.
    final waiting = controller.space?.waitingPeerIds.contains(peer.id) ?? false;
    // A device added elsewhere stays marked until the user opens it here.
    final admitted = controller.isNewAdmission(peer) ? peer.admittedBy : null;
    return _deviceCard(
      context,
      key: ValueKey<String>('peer-device-card-${peer.id}'),
      name: peer.name,
      details: peer.details,
      badge: admitted == null ? null : context.l10n.devicesNewBadge,
      summary: admitted == null
          ? null
          : switch (admitted.by) {
              final by? => context.l10n.devicesAddedBy(by),
              null => context.l10n.devicesJoinedWithAccount,
            },
      statusLabel: waiting
          ? context.l10n.devicesSpaceWaitingForKey
          : DevicePresentation.connectionLabel(state),
      statusTone: waiting
          ? AppStatusTone.warning
          : DevicePresentation.connectionTone(state),
      ping: state == DeviceConnectionState.online
          ? controller.peerLatencyLabel(peer)
          : null,
      selected:
          controller.deviceDetailsTarget == DeviceDetailsTarget.peer(peer.id),
      onPressed: controller.pairingInspectorOpen
          ? null
          : () => controller.openPeerDetails(peer.id),
    );
  }

  Widget _discoveredRow(
    BuildContext context,
    DevicesController controller,
    DiscoveredDevice device,
  ) {
    return Basic(
      key: ValueKey<String>('discovered-device-row-${device.id}'),
      theme: AppTheme.deviceListRowTheme,
      leading: _deviceIconTile(
        context,
        device.details?.profile?.deviceClass,
        compact: true,
      ),
      title: Text(device.name),
      subtitle: Text(DevicePresentation.osLabel(device.details?.profile)),
      trailing: Button.primary(
        onPressed:
            !controller.pairingInspectorOpen && controller.canChangePairingMode
            ? () => controller.connectNearby(device)
            : null,
        child: Text(context.l10n.devicesConnect),
      ),
    );
  }

  Widget _deviceCard(
    BuildContext context, {
    required Key key,
    required String name,
    required DeviceDetails? details,
    required String statusLabel,
    AppStatusTone? statusTone,
    String? ping,
    String? badge,
    String? summary,
    required bool selected,
    required VoidCallback? onPressed,
  }) {
    final fill = AppTheme.borderFill(context);
    final style = selected
        ? const ButtonStyle.card().withBackgroundColor(
            color: fill,
            hoverColor: fill,
            focusColor: fill,
          )
        : const ButtonStyle.card();
    return Semantics(
      selected: selected,
      button: true,
      child: Button.card(
        key: key,
        onPressed: onPressed,
        enabled: onPressed != null,
        alignment: Alignment.centerLeft,
        style: style,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stackedPing =
                constraints.maxWidth <
                AppLayoutSize.deviceCardInlinePingMinWidth *
                    MediaQuery.textScalerOf(context).scale(1);
            return Row(
              children: [
                _deviceIconTile(context, details?.profile?.deviceClass),
                const Gap(AppSpacing.md),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (statusTone != null) ...[
                            Semantics(
                              label: statusLabel,
                              child: AvatarBadge(
                                size: AppIconSize.statusIndicator,
                                borderRadius: AppRadius.full,
                                color: AppTheme.statusColor(
                                  context,
                                  statusTone,
                                ),
                              ),
                            ),
                            const Gap(AppSpacing.xs),
                          ],
                          Expanded(
                            child: Text(
                              name,
                              style: AppTheme.deviceCardTextStyle(context),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ).semiBold(),
                          ),
                          if (badge != null) ...[
                            const Gap(AppSpacing.xs),
                            SecondaryBadge(child: Text(badge)),
                          ],
                        ],
                      ),
                      const Gap(AppSpacing.xs),
                      Text(
                        summary ?? DevicePresentation.summary(details),
                        style: AppTheme.deviceCardTextStyle(
                          context,
                          muted: true,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (ping != null || statusTone == null) ...[
                  const Gap(AppSpacing.md),
                  Text(
                    ping == null
                        ? statusLabel
                        : stackedPing
                        ? context.l10n.devicesCardPingStacked(ping)
                        : context.l10n.devicesCardPing(ping),
                    style: AppTheme.deviceCardTextStyle(context, muted: true),
                    maxLines: 2,
                    textAlign: TextAlign.end,
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _deviceIconTile(
    BuildContext context,
    DeviceClass? deviceClass, {
    bool compact = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox.square(
      dimension: compact ? AppControlSize.large : AppControlSize.touch,
      child: Card(
        theme: CardTheme(
          padding: EdgeInsets.zero,
          filled: true,
          fillColor: colors.secondary,
          borderRadius: const BorderRadius.all(Radius.circular(AppRadius.lg)),
          borderWidth: AppSpacing.zero,
        ),
        child: Center(
          child: AppIconFrame(
            size: compact ? AppIconSize.md : AppIconSize.lg,
            child: Icon(
              DevicePresentation.icon(deviceClass),
              size: compact ? AppIconSize.md : AppIconSize.lg,
            ),
          ),
        ),
      ),
    );
  }
}
