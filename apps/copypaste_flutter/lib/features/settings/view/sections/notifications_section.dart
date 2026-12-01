import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../l10n/l10n.dart';
import '../../controller/settings_controller.dart';
import '../../controller/settings_navigation_state.dart';
import '../../models/settings_models.dart';
import '../settings_search_target.dart';
import '../settings_section.dart';
import 'built_in_settings_section.dart';

/// What a capture tells the user.
class NotificationsSettingsSection extends BuiltInSettingsSection {
  const NotificationsSettingsSection({
    required super.keys,
    required this.controller,
  });

  static const _notificationOnCopy = 'result-notification-on-copy';
  static const _notificationPreview = 'result-notification-preview';
  static const _soundOnCopy = 'result-sound-on-copy';

  final SettingsController controller;

  @override
  SettingsSectionId get id => SettingsSectionId.notifications;

  @override
  List<SettingsSearchTarget> searchTargets(BuildContext context) {
    final l10n = context.l10n;
    return [
      target(
        _notificationOnCopy,
        label: l10n.settingsNotifyOnCopyTitle,
        description: l10n.settingsNotifyOnCopyDescription,
      ),
      target(
        _notificationPreview,
        label: l10n.settingsNotificationPreviewTitle,
        description: l10n.settingsNotificationPreviewDescription,
        keywords: l10n.settingsNotificationPreviewKeywords,
      ),
      target(
        _soundOnCopy,
        label: l10n.settingsSoundOnCopyTitle,
        description: l10n.settingsSoundOnCopyDescription,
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
      title: l10n.settingsSectionNotifications,
      children: [
        SettingRow(
          key: keys[_notificationOnCopy],
          highlighted: scope.isHighlighted(_notificationOnCopy),
          title: l10n.settingsNotifyOnCopyTitle,
          description: l10n.settingsNotifyOnCopyDescription,
          trailing: Switch(
            value: settings.notifyOnCopy,
            onChanged: controller.canStart(SettingsOperation.notifyOnCopy)
                ? controller.setNotifyOnCopy
                : null,
          ),
        ),
        SettingRow(
          key: keys[_notificationPreview],
          highlighted: scope.isHighlighted(_notificationPreview),
          title: l10n.settingsNotificationPreviewTitle,
          description: l10n.settingsNotificationPreviewDescription,
          trailing: Switch(
            value: settings.notificationPreview,
            enabled: settings.notifyOnCopy,
            onChanged:
                settings.notifyOnCopy &&
                    controller.canStart(SettingsOperation.notificationPreview)
                ? controller.setNotificationPreview
                : null,
          ),
        ),
        SettingRow(
          key: keys[_soundOnCopy],
          highlighted: scope.isHighlighted(_soundOnCopy),
          title: l10n.settingsSoundOnCopyTitle,
          trailing: Switch(
            value: settings.soundOnCopy,
            onChanged: controller.canStart(SettingsOperation.soundOnCopy)
                ? controller.setSoundOnCopy
                : null,
          ),
        ),
      ],
    );
  }
}
