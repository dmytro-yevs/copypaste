import 'dart:async';
import 'dart:io';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../platform/desktop/quick_paste_host.dart';
import '../../../../platform/permissions/linux_integration.dart';
import '../../../../shared/failure_toasts.dart';
import '../../../../shared/state_view.dart';
import '../../controller/quick_paste_settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';
import 'settings_section_parts.dart';

/// How Quick Paste pastes, with the setup it needs on this desktop.
class QuickPasteSettingsSection extends BuiltInSettingsSection {
  const QuickPasteSettingsSection({required super.keys, this.quickPaste});

  static const _autoPaste = 'result-quick-paste-auto-paste';
  static const _maskPasswordFields = 'result-quick-paste-mask-password-fields';
  static const _queueTab = 'result-quick-paste-queue-tab';
  static const _placement = 'result-quick-paste-placement';

  final QuickPasteSettingsController? quickPaste;

  @override
  SettingsSectionId get id => SettingsSectionId.quickPaste;

  @override
  bool isAvailable({required bool hasContributions}) => quickPaste != null;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      if (quickPaste != null) ...[
        target(
          _autoPaste,
          label: l10n.settingsAutoPasteTitle,
          description: l10n.settingsAutoPasteSearchDescription,
          keywords: l10n.settingsAutoPasteKeywords,
        ),
        target(
          _maskPasswordFields,
          label: l10n.settingsMaskPasswordFieldsTitle,
          description: l10n.settingsMaskPasswordFieldsDescription,
        ),
        target(
          _queueTab,
          label: l10n.settingsQuickPasteQueueTabTitle,
          description: l10n.settingsQuickPasteQueueTabDescription,
        ),
        target(
          _placement,
          label: l10n.settingsQuickPastePlacementTitle,
          description: l10n.settingsQuickPastePlacementDescription,
        ),
      ],
    ];
  }

  @override
  Widget build(
    BuildContext context,
    SettingsSectionScope scope, {
    required bool showHeading,
  }) => _QuickPasteView(
    key: sectionKey,
    controller: quickPaste!,
    showHeading: showHeading,
    autoPasteKey: keys[_autoPaste],
    autoPasteHighlighted: scope.isHighlighted(_autoPaste),
    maskPasswordFieldsKey: keys[_maskPasswordFields],
    maskPasswordFieldsHighlighted: scope.isHighlighted(_maskPasswordFields),
    queueTabKey: keys[_queueTab],
    queueTabHighlighted: scope.isHighlighted(_queueTab),
    placementKey: keys[_placement],
    placementHighlighted: scope.isHighlighted(_placement),
  );
}

class _QuickPasteView extends StatelessWidget {
  const _QuickPasteView({
    super.key,
    required this.controller,
    required this.showHeading,
    required this.autoPasteKey,
    required this.autoPasteHighlighted,
    required this.maskPasswordFieldsKey,
    required this.maskPasswordFieldsHighlighted,
    required this.queueTabKey,
    required this.queueTabHighlighted,
    required this.placementKey,
    required this.placementHighlighted,
  });

  final QuickPasteSettingsController controller;
  final bool showHeading;
  final Key autoPasteKey;
  final bool autoPasteHighlighted;
  final Key maskPasswordFieldsKey;
  final bool maskPasswordFieldsHighlighted;
  final Key queueTabKey;
  final bool queueTabHighlighted;
  final Key placementKey;
  final bool placementHighlighted;

  static String _placementLabel(
    BuildContext context,
    QuickPastePlacement placement,
  ) => switch (placement) {
    QuickPastePlacement.caret => context.l10n.settingsQuickPastePlacementCaret,
    QuickPastePlacement.pointer =>
      context.l10n.settingsQuickPastePlacementPointer,
    QuickPastePlacement.center =>
      context.l10n.settingsQuickPastePlacementCenter,
  };

  @override
  Widget build(BuildContext context) {
    return FailureToasts(
      listenable: controller,
      failure: () => controller.failureMessage,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          return SettingsSection(
            showHeading: showHeading,
            icon: SettingsSectionId.quickPaste.icon,
            title: context.l10n.settingsSectionQuickPaste,
            description: context.l10n.settingsQuickPasteDescription,
            children: [
              if (controller.linuxIntegration case final integration?)
                if (integration.session == LinuxDesktopSession.wayland &&
                    !integration.quickPaste)
                  Alert(
                    leading: const AppIconFrame(
                      child: Icon(LucideIcons.keyboard),
                    ),
                    title: Text(context.l10n.settingsQuickPasteSetupTitle),
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          integration.awaitsNextLogin
                              ? context.l10n.onboardingLinuxCompanionNextLogin
                              : integration.companion ==
                                    LinuxCompanionState.unsupported
                              ? context.l10n.sharedLinuxCaptureGnomeUnsupported
                              : context.l10n.settingsQuickPasteSetupMessage,
                        ),
                        const Gap(AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            if (integration.companion ==
                                    LinuxCompanionState.unavailable ||
                                (integration.captureBlocker ==
                                        LinuxCaptureBlocker.companionOutdated &&
                                    !integration.awaitsNextLogin))
                              Button.secondary(
                                key: const ValueKey('linux-companion-setup'),
                                onPressed: controller.busy
                                    ? null
                                    : controller.openLinuxCompanionSetup,
                                child: Text(
                                  context
                                      .l10n
                                      .settingsQuickPasteDesktopIntegration,
                                ),
                              ),
                            if (integration.remoteDesktop ==
                                    LinuxRemoteDesktopState.consentRequired &&
                                integration.companion !=
                                    LinuxCompanionState.unsupported)
                              Button.secondary(
                                key: const ValueKey(
                                  'linux-keyboard-permission',
                                ),
                                onPressed: controller.busy
                                    ? null
                                    : controller.requestLinuxRemoteDesktop,
                                child: Text(
                                  context.l10n.settingsQuickPasteAllowKeyboard,
                                ),
                              ),
                            Button.ghost(
                              key: const ValueKey('linux-integration-refresh'),
                              onPressed: controller.busy
                                  ? null
                                  : controller.refreshLinuxIntegration,
                              child: Text(
                                context.l10n.settingsQuickPasteCheckAgain,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              if (!controller.initialized && controller.busy)
                const StateView.loading()
              else if (!controller.supported && !controller.startFailed)
                Alert(
                  leading: const AppIconFrame(
                    child: Icon(LucideIcons.circleAlert),
                  ),
                  title: Text(context.l10n.settingsQuickPasteUnavailableTitle),
                  content: Text(
                    context.l10n.settingsQuickPasteUnavailableMessage,
                  ),
                )
              else ...[
                if (controller.supported) ...[
                  SettingRow(
                    key: autoPasteKey,
                    highlighted: autoPasteHighlighted,
                    title: context.l10n.settingsAutoPasteTitle,
                    description: context.l10n.settingsAutoPasteDescription,
                    trailing: Switch(
                      value: controller.autoPaste,
                      onChanged: controller.busy
                          ? null
                          : controller.setAutoPaste,
                    ),
                  ),
                  // A failed start never read the permission.
                  if (Platform.isMacOS &&
                      controller.autoPaste &&
                      !controller.accessibilityGranted &&
                      !controller.startFailed)
                    Alert(
                      leading: const AppIconFrame(
                        child: Icon(LucideIcons.accessibility),
                      ),
                      title: Text(
                        context.l10n.settingsAccessibilityRequiredTitle,
                      ),
                      content: settingsMessageWithAction(
                        context.l10n.settingsAccessibilityRequiredMessage,
                        Button.secondary(
                          onPressed: controller.busy
                              ? null
                              : controller.requestAccessibility,
                          child: Text(context.l10n.commonEnable),
                        ),
                      ),
                    ),
                  SettingRow(
                    key: placementKey,
                    highlighted: placementHighlighted,
                    title: context.l10n.settingsQuickPastePlacementTitle,
                    description:
                        context.l10n.settingsQuickPastePlacementDescription,
                    trailing: Select<QuickPastePlacement>(
                      key: const ValueKey('settings-quick-paste-placement'),
                      value: controller.placement,
                      enabled: !controller.busy,
                      onChanged: (next) {
                        if (next != null) {
                          unawaited(controller.setPlacement(next));
                        }
                      },
                      popup: SelectPopup<QuickPastePlacement>.noVirtualization(
                        items: SelectItemList(
                          children: [
                            for (final option in QuickPastePlacement.values)
                              SelectItemButton<QuickPastePlacement>(
                                value: option,
                                child: Text(_placementLabel(context, option)),
                              ),
                          ],
                        ),
                      ).call,
                      itemBuilder: (context, selected) =>
                          Text(_placementLabel(context, selected)),
                    ),
                  ),
                  SettingRow(
                    key: maskPasswordFieldsKey,
                    highlighted: maskPasswordFieldsHighlighted,
                    title: context.l10n.settingsMaskPasswordFieldsTitle,
                    trailing: Switch(
                      value: controller.maskPasswordFields,
                      onChanged: controller.busy
                          ? null
                          : controller.setMaskPasswordFields,
                    ),
                  ),
                  SettingRow(
                    key: queueTabKey,
                    highlighted: queueTabHighlighted,
                    title: context.l10n.settingsQuickPasteQueueTabTitle,
                    description:
                        context.l10n.settingsQuickPasteQueueTabDescription,
                    trailing: Switch(
                      value: controller.queueTab,
                      onChanged: controller.busy
                          ? null
                          : controller.setQueueTab,
                    ),
                  ),
                ],
                if (controller.startFailed)
                  Alert(
                    key: const ValueKey<String>('quick-paste-error'),
                    leading: AppTheme.attentionAlertIcon(context),
                    title: Text(context.l10n.settingsQuickPasteAttentionTitle),
                    content: settingsMessageWithAction(
                      context.l10n.settingsQuickPasteStartFailed,
                      Button.secondary(
                        key: const ValueKey<String>('quick-paste-retry'),
                        onPressed: controller.busy ? null : controller.retry,
                        child: Text(context.l10n.commonTryAgain),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
