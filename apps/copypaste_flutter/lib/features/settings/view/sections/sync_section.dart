import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/settings_models.dart';
import '../../models/sync_status.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// Sync, how devices find each other and the relay.
class SyncSettingsSection extends BuiltInSettingsSection {
  const SyncSettingsSection({
    required super.keys,
    required this.screen,
    required this.controller,
    required this.relayDraft,
    required this.onRelayDraftChanged,
  });

  static const _sync = 'result-sync';
  static const _instantClipboard = 'result-instant-clipboard';
  static const _lanVisibility = 'result-lan-visibility';
  static const _backgroundSync = 'result-background-sync';
  static const _relay = 'result-relay';
  static const _portMapping = 'result-port-mapping';

  /// The settings screen, which keeps the relay draft.
  final BuildContext screen;
  final SettingsController controller;

  /// The relay address being typed, until it is saved; `null` while the
  /// field shows the saved address.
  final ValueGetter<String?> relayDraft;
  final ValueChanged<String?> onRelayDraftChanged;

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
        _relay,
        label: l10n.settingsRelayTitle,
        description: l10n.settingsRelayDescription,
        keywords: l10n.settingsRelayKeywords,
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
      children: [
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
                  onPressed:
                      controller.canStart(SettingsOperation.backgroundSync)
                      ? () => controller.setBackgroundSyncEnabled(true)
                      : null,
                  child: Text(l10n.settingsBackgroundSyncResume),
                ),
              ),
            ),
        ],
        SettingRow(
          key: keys[_relay],
          highlighted: scope.isHighlighted(_relay),
          title: l10n.settingsRelayTitle,
          description: l10n.settingsRelayDescription,
          status: _relayStatus(l10n, settings),
          footer: _relayField(l10n, settings),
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
      ],
    );
  }

  Widget? _relayStatus(AppLocalizations l10n, RuntimeSettings settings) {
    if (!settings.syncEnabled || settings.relayUrl.isEmpty) return null;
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
    final draft = (relayDraft() ?? settings.relayUrl).trim();
    final canSave =
        draft != settings.relayUrl &&
        (draft.isEmpty ||
            draft.startsWith('ws://') ||
            draft.startsWith('wss://')) &&
        controller.canStart(SettingsOperation.relayUrl);
    Future<void> save() async {
      if (!canSave) return;
      if (await controller.setRelayUrl(draft) && screen.mounted) {
        onRelayDraftChanged(null);
      }
    }

    return Row(
      children: [
        Expanded(
          child: TextField(
            key: ValueKey<String>('settings-relay-url-${settings.relayUrl}'),
            initialValue: settings.relayUrl,
            placeholder: Text(l10n.settingsRelayPlaceholder),
            keyboardType: TextInputType.url,
            onChanged: onRelayDraftChanged,
            onSubmitted: (_) => save(),
          ),
        ),
        const Gap(AppSpacing.sm),
        Button.secondary(
          key: const ValueKey<String>('settings-relay-save'),
          onPressed: canSave ? save : null,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
