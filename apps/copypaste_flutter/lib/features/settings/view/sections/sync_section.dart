import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../app/theme/app_tooltip.dart';
import '../../../../l10n/l10n.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/relay_address.dart';
import '../../models/settings_models.dart';
import '../../models/sync_status.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// Sync, how devices find each other, and the ways to sync away from home.
class SyncSettingsSection extends BuiltInSettingsSection {
  const SyncSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    required this.relayDraft,
    required this.onRelayDraftChanged,
    required this.onOpenModules,
  });

  static const _sync = 'result-sync';
  static const _instantClipboard = 'result-instant-clipboard';
  static const _lanVisibility = 'result-lan-visibility';
  static const _backgroundSync = 'result-background-sync';
  static const _away = 'result-away';
  static const _relay = 'result-relay';
  static const _cloudModule = 'result-cloud-module';
  static const _portMapping = 'result-port-mapping';

  /// The settings screen, which keeps the relay draft.
  final BuildContext screen;
  final SettingsController controller;

  /// The relay address being typed, until it is saved; `null` while the
  /// field shows the saved address.
  final ValueGetter<String?> relayDraft;
  final ValueChanged<String?> onRelayDraftChanged;

  /// Shows the Modules section, where the cloud module is set up.
  final VoidCallback onOpenModules;

  @override
  SettingsSectionId get id => SettingsSectionId.sync;

  @override
  bool get holdsInput {
    final draft = relayDraft();
    return draft != null && draft.trim() != controller.settings?.relayUrl;
  }

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      target(
        _sync,
        label: l10n.settingsSyncSwitchTitle,
        description: l10n.settingsSyncSearchDescription,
      ),
      target(
        _instantClipboard,
        label: l10n.settingsInstantClipboardTitle,
        description: l10n.settingsInstantClipboardSearchDescription,
        keywords: l10n.settingsInstantClipboardKeywords,
      ),
      target(
        _lanVisibility,
        label: l10n.settingsLanVisibilityTitle,
        description: l10n.settingsLanVisibilityDescription,
        keywords: l10n.settingsLanVisibilityKeywords,
      ),
      if (controller.backgroundSyncSupported)
        target(
          _backgroundSync,
          label: l10n.settingsBackgroundSyncTitle,
          description: l10n.settingsBackgroundSyncDescription,
          keywords: l10n.settingsBackgroundSyncKeywords,
        ),
      target(
        _away,
        label: l10n.settingsAwayTitle,
        description: l10n.settingsAwayDescription,
        keywords: l10n.settingsAwayKeywords,
      ),
      target(
        _relay,
        label: l10n.settingsRelayTitle,
        description: l10n.settingsRelayDescription,
        keywords: l10n.settingsRelayKeywords,
      ),
      target(
        _cloudModule,
        label: l10n.settingsCloudModuleTitle,
        description: l10n.settingsCloudModuleDescription,
        keywords: l10n.settingsCloudModuleKeywords,
      ),
      target(
        _portMapping,
        label: l10n.settingsPortMappingTitle,
        description: l10n.settingsPortMappingDescription,
        keywords: l10n.settingsPortMappingKeywords,
      ),
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) {
    final settings = controller.settings!;
    final l10n = context.l10n;
    return SettingsSection(
      showHeading: showHeading,
      icon: id.icon,
      key: sectionKey,
      title: l10n.settingsSectionSync,
      groupContent: false,
      children: [
        SettingsGroup(children: _networkRows(context, scope, settings)),
        const Gap(AppSpacing.xxxl),
        ListenableBuilder(
          listenable: controller.relaySetup,
          builder: (context, _) =>
              SettingsGroup(children: _awayRows(context, scope, settings)),
        ),
      ],
    );
  }

  List<Widget> _networkRows(
    BuildContext context,
    SettingsSectionScope scope,
    RuntimeSettings settings,
  ) {
    final l10n = context.l10n;
    return [
      SettingRow(
        key: keys[_sync],
        highlighted: scope.isHighlighted(_sync),
        title: l10n.settingsSyncSwitchTitle,
        description: l10n.settingsSyncSwitchDescription,
        trailing: Switch(
          value: settings.syncEnabled,
          onChanged: controller.canStart(SettingsOperation.syncEnabled)
              ? controller.setSyncEnabled
              : null,
        ),
      ),
      SettingRow(
        key: keys[_instantClipboard],
        highlighted: scope.isHighlighted(_instantClipboard),
        title: l10n.settingsInstantClipboardTitle,
        description: l10n.settingsInstantClipboardDescription,
        trailing: Switch(
          key: const ValueKey('instant-clipboard-switch'),
          value: settings.instantClipboard,
          onChanged: controller.canStart(SettingsOperation.instantClipboard)
              ? controller.setInstantClipboard
              : null,
        ),
      ),
      SettingRow(
        key: keys[_lanVisibility],
        highlighted: scope.isHighlighted(_lanVisibility),
        title: l10n.settingsLanVisibilityTitle,
        description: l10n.settingsLanVisibilityDescription,
        trailing: Switch(
          value: settings.lanVisibility,
          onChanged: controller.canStart(SettingsOperation.lanVisibility)
              ? controller.setLanVisibility
              : null,
        ),
      ),
      if (controller.backgroundSyncSupported) ...[
        SettingRow(
          key: keys[_backgroundSync],
          highlighted: scope.isHighlighted(_backgroundSync),
          title: l10n.settingsBackgroundSyncTitle,
          description: l10n.settingsBackgroundSyncDescription,
          trailing: Switch(
            key: const ValueKey('background-sync-switch'),
            value: controller.backgroundSync.enabled,
            onChanged: controller.canStart(SettingsOperation.backgroundSync)
                ? controller.setBackgroundSyncEnabled
                : null,
          ),
        ),
        if (controller.backgroundSync.stopped)
          Alert(
            leading: AppTheme.attentionAlertIcon(context),
            title: Text(l10n.settingsBackgroundSyncStoppedTitle),
            content: settingsMessageWithAction(
              l10n.settingsBackgroundSyncStoppedMessage,
              Button.secondary(
                onPressed: controller.canStart(SettingsOperation.backgroundSync)
                    ? () => controller.setBackgroundSyncEnabled(true)
                    : null,
                child: Text(l10n.settingsBackgroundSyncResume),
              ),
            ),
          ),
      ],
    ];
  }

  /// One line per way to sync across networks: a relay of the user's own,
  /// the cloud module, or a router port mapping.
  List<Widget> _awayRows(
    BuildContext context,
    SettingsSectionScope scope,
    RuntimeSettings settings,
  ) {
    final l10n = context.l10n;
    final proposal = controller.relaySetup.proposal(
      saved: settings.relayUrl,
      offer: controller.syncStatus.relayOffer,
    );
    return [
      SettingRow(
        key: keys[_away],
        highlighted: scope.isHighlighted(_away),
        title: l10n.settingsAwayTitle,
        description: l10n.settingsAwayDescription,
      ),
      if (proposal != null) _proposalAlert(l10n, proposal),
      SettingRow(
        key: keys[_relay],
        highlighted: scope.isHighlighted(_relay),
        title: l10n.settingsRelayTitle,
        description: l10n.settingsRelayDescription,
        status: _relayStatus(l10n, settings),
        footer: _relayField(l10n, settings),
      ),
      SettingRow(
        key: keys[_cloudModule],
        highlighted: scope.isHighlighted(_cloudModule),
        title: l10n.settingsCloudModuleTitle,
        description: l10n.settingsCloudModuleDescription,
        trailing: Button.secondary(
          key: const ValueKey<String>('settings-cloud-module-open'),
          onPressed: onOpenModules,
          child: Text(l10n.settingsCloudModuleOpen),
        ),
      ),
      SettingRow(
        key: keys[_portMapping],
        highlighted: scope.isHighlighted(_portMapping),
        title: l10n.settingsPortMappingTitle,
        description: l10n.settingsPortMappingDescription,
        trailing: Switch(
          key: const ValueKey('settings-port-mapping-switch'),
          value: settings.portMapping,
          onChanged: controller.canStart(SettingsOperation.portMapping)
              ? controller.setPortMapping
              : null,
        ),
      ),
    ];
  }

  Widget _proposalAlert(AppLocalizations l10n, RelayProposal proposal) {
    final relay = controller.relaySetup;
    Future<void> use() async {
      if (await controller.setRelayUrl(proposal.address) && screen.mounted) {
        relay.settle(proposal, accepted: true);
        onRelayDraftChanged(null);
      }
    }

    return Alert(
      key: const ValueKey<String>('settings-relay-proposal'),
      leading: const AppIconFrame(child: Icon(LucideIcons.server)),
      title: Text(
        proposal.fromLink
            ? l10n.settingsRelayLinkTitle
            : l10n.settingsRelayOfferTitle,
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.settingsRelayProposalMessage(proposal.host)),
          const Gap(AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Button.secondary(
                key: const ValueKey<String>('settings-relay-proposal-use'),
                onPressed: controller.canStart(SettingsOperation.relayUrl)
                    ? use
                    : null,
                child: Text(l10n.settingsRelayProposalUse),
              ),
              Button.ghost(
                key: const ValueKey<String>('settings-relay-proposal-dismiss'),
                onPressed: () => relay.settle(proposal, accepted: false),
                child: Text(l10n.commonDismiss),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget? _relayStatus(AppLocalizations l10n, RuntimeSettings settings) {
    if (!settings.syncEnabled || settings.relayUrl.isEmpty) return null;
    // An address saved before plain ws:// was limited to the local network:
    // the runtime keeps the relay off and says why here.
    if (controller.relaySetup.check(settings.relayUrl).insecure) {
      return SettingWarning(message: l10n.settingsRelayInsecure);
    }
    return switch (controller.syncStatus.relay) {
      RelayState.connected => Text(
        l10n.settingsRelayConnected,
      ).muted().textSmall(),
      RelayState.off || RelayState.connecting => Text(
        l10n.settingsRelayConnecting,
      ).muted().textSmall(),
      RelayState.unauthorized => SettingWarning(
        message: l10n.settingsRelayUnauthorized,
      ),
      RelayState.unreachable => SettingWarning(
        message: l10n.settingsRelayUnreachable,
      ),
    };
  }

  Widget _relayField(AppLocalizations l10n, RuntimeSettings settings) {
    final relay = controller.relaySetup;
    final draft = (relayDraft() ?? settings.relayUrl).trim();
    final checked = draft.isEmpty ? null : relay.check(draft);
    final canEdit = controller.canStart(SettingsOperation.relayUrl);
    final canSave =
        draft != settings.relayUrl && (checked?.valid ?? true) && canEdit;
    final test = relay.test;
    final testing = test != null && test.input == draft && test.result == null;
    Future<void> save() async {
      if (!canSave) return;
      if (await controller.setRelayUrl(checked?.address ?? '') &&
          screen.mounted) {
        onRelayDraftChanged(null);
      }
    }

    final field = TextField(
      key: ValueKey<String>('settings-relay-url-${settings.relayUrl}'),
      initialValue: settings.relayUrl,
      placeholder: Text(l10n.settingsRelayPlaceholder),
      keyboardType: TextInputType.url,
      onChanged: (value) {
        relay.inputChanged(value);
        onRelayDraftChanged(value);
      },
      onSubmitted: (_) => save(),
    );
    final actions = [
      if (relay.canScan) ...[
        AppTooltip(
          tooltip: (context) =>
              TooltipContainer(child: Text(l10n.settingsRelayScan)),
          child: Semantics(
            label: l10n.settingsRelayScan,
            button: true,
            child: Button.secondary(
              key: const ValueKey<String>('settings-relay-scan'),
              style: AppTheme.controlButtonStyle(
                const ButtonStyle.secondaryIcon(),
              ),
              onPressed: canEdit ? relay.scan : null,
              child: const AppIconFrame(child: Icon(LucideIcons.scanLine)),
            ),
          ),
        ),
        const Gap(AppSpacing.sm),
      ],
      Button.secondary(
        key: const ValueKey<String>('settings-relay-test'),
        onPressed: draft.isNotEmpty && !testing
            ? () => relay.runTest(draft)
            : null,
        child: Text(l10n.settingsRelayTest),
      ),
      const Gap(AppSpacing.sm),
      Button.secondary(
        key: const ValueKey<String>('settings-relay-save'),
        onPressed: canSave ? save : null,
        child: Text(l10n.commonSave),
      ),
    ];
    final message = _relayFieldMessage(l10n, draft, checked);
    return LayoutBuilder(
      builder: (context, constraints) {
        final controls =
            constraints.maxWidth < AppLayoutSize.settingsStackedControlWidth
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field,
                  const Gap(AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: actions,
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(child: field),
                  const Gap(AppSpacing.sm),
                  ...actions,
                ],
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            controls,
            if (message != null) ...[const Gap(AppSpacing.xs), message],
          ],
        );
      },
    );
  }

  /// The outcome of a scan or a test of what the field holds, else a warning
  /// that it is plain ws:// outside the local network.
  Widget? _relayFieldMessage(
    AppLocalizations l10n,
    String draft,
    RelayAddress? checked,
  ) {
    final relay = controller.relaySetup;
    if (relay.scanFailure case final failure?) {
      return SettingWarning(
        message: switch (failure) {
          RelayScanFailure.notRelayLink => l10n.settingsRelayScanInvalid,
          RelayScanFailure.unavailable => l10n.settingsRelayScanUnavailable,
        },
      );
    }
    if (relay.test case final test? when test.input == draft) {
      return switch (test.result) {
        null => Text(l10n.settingsRelayTesting).muted().textSmall(),
        RelayTestResult.reachable => Text(
          l10n.settingsRelayWorks,
        ).muted().textSmall(),
        RelayTestResult.unauthorized => SettingWarning(
          message: l10n.settingsRelayUnauthorized,
        ),
        RelayTestResult.unreachable => SettingWarning(
          message: l10n.settingsRelayUnreachable,
        ),
        RelayTestResult.invalid => SettingWarning(
          message: l10n.settingsRelayInvalid,
        ),
        RelayTestResult.insecure => SettingWarning(
          message: l10n.settingsRelayInsecure,
        ),
      };
    }
    if (checked?.insecure ?? false) {
      return SettingWarning(message: l10n.settingsRelayInsecure);
    }
    return null;
  }
}
