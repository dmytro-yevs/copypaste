import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../platform/android/android_capture_setup_gateway.dart';
import '../../../shared/setup_setting_row.dart';
import '../controller/android_onboarding_setup.dart';

/// Steps for capture through the separate CopyPaste Access app: install it,
/// allow restricted settings where Android asks, and turn its service on
/// after the disclosure of what it reads.
class AndroidAccessCompanionSetup extends StatelessWidget {
  const AndroidAccessCompanionSetup({
    super.key,
    required this.setup,
    required this.access,
  });

  final AndroidOnboardingSetup setup;
  final AndroidAccessCompanionState access;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final idle = !setup.busy;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SetupSettingRow(
            key: const ValueKey('android-access-app'),
            icon: LucideIcons.package,
            title: l10n.onboardingAndroidAccessApp,
            description: l10n.onboardingAndroidAccessAppDescription,
            statusIcon: access.installed ? LucideIcons.circleCheck : null,
            action: access.installed
                ? null
                : Button.ghost(
                    onPressed: idle ? setup.installAccessApp : null,
                    child: Text(l10n.modulesInstall),
                  ),
          ),
          if (access.installed &&
              !access.enabled &&
              access.restrictedSettings) ...[
            const Gap(AppSpacing.md),
            SetupSettingRow(
              key: const ValueKey('android-access-restricted'),
              icon: LucideIcons.shieldCheck,
              title: l10n.onboardingAndroidAccessRestricted,
              description: l10n.onboardingAndroidAccessRestrictedDescription,
              action: Button.ghost(
                onPressed: idle ? setup.openAccessAppInfo : null,
                child: Text(l10n.onboardingAndroidOpen),
              ),
            ),
          ],
          const Gap(AppSpacing.md),
          SetupSettingRow(
            key: const ValueKey('android-access-service'),
            icon: LucideIcons.accessibility,
            title: l10n.onboardingAndroidAccessService,
            description: l10n.onboardingAndroidAccessServiceDescription,
            statusIcon: access.enabled ? LucideIcons.circleCheck : null,
            action: access.enabled
                ? null
                : Button.ghost(
                    onPressed: idle && access.installed
                        ? () => unawaited(_disclose(context))
                        : null,
                    child: Text(l10n.onboardingAndroidAccessTurnOn),
                  ),
          ),
          const Gap(AppSpacing.md),
          Text(l10n.onboardingAndroidAccessLimits).muted().textSmall(),
        ],
      ),
    );
  }

  /// Android settings open only after the user has read what is accessed.
  Future<void> _disclose(BuildContext context) async {
    final l10n = context.l10n;
    await AppOverlays.showActionDialog(
      context,
      icon: LucideIcons.eye,
      title: Text(l10n.onboardingAndroidAccessDisclosureTitle),
      actionLabel: l10n.commonContinue,
      destructive: false,
      failureMessage: () =>
          AppStrings.current.onboardingAndroidAccessSettingsFailed,
      onConfirm: () async {
        await setup.openAccessibilitySettings();
        return true;
      },
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final line in [
            l10n.onboardingAndroidAccessDisclosureApp,
            l10n.onboardingAndroidAccessDisclosureLabels,
            l10n.onboardingAndroidAccessDisclosureNotices,
            l10n.onboardingAndroidAccessDisclosureNothingElse,
            l10n.onboardingAndroidAccessDisclosureDevice,
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(line),
            ),
        ],
      ),
    );
  }
}
