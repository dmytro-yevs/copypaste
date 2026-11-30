import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../../app/theme/app_icon_frame.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../controller/settings_controller.dart';
import '../../models/settings_models.dart';

/// Whether a setting may change now: no other operation blocks it, or it is
/// the one already pending, which a new value replaces.
bool canChangeSetting(
  SettingsController controller,
  SettingsOperation operation,
) => controller.canStart(operation) || controller.isPending(operation);

/// An action button's icon, or a spinner while its operation runs.
Widget settingsActionIcon(
  SettingsController controller,
  SettingsOperation operation,
  IconData icon,
) => controller.isPending(operation)
    ? const SizedBox.square(
        dimension: AppIconSize.sm,
        child: AppIconFrame(
          size: AppIconSize.sm,
          child: CircularProgressIndicator(),
        ),
      )
    : AppIconFrame(child: Icon(icon));

/// An alert's message with its action below, aligned to the end.
Widget settingsMessageWithAction(String message, Widget action) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(message),
    const Gap(AppSpacing.sm),
    Align(alignment: Alignment.centerRight, child: action),
  ],
);

/// A warning about a row's own setting, under its description.
class SettingWarning extends StatelessWidget {
  const SettingWarning({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.statusColor(context, AppStatusTone.warning);
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
              child: AppIconFrame(
                size: AppIconSize.sm,
                child: Icon(
                  LucideIcons.triangleAlert,
                  size: AppIconSize.sm,
                  color: color,
                ),
              ),
            ),
          ),
          TextSpan(text: message),
        ],
      ),
      style: TextStyle(color: color),
    ).textSmall();
  }
}
