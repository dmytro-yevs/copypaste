import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../controller/android_onboarding_setup.dart';
import '../repository/android_onboarding_store.dart';
import '../../../shared/setup_setting_row.dart';
import '../../../shared/android_access_setup.dart';
import '../../../platform/android/android_capture_setup_gateway.dart';
import 'android_access_companion_setup.dart';

class AndroidSetupStep extends StatelessWidget {
  const AndroidSetupStep({super.key, required this.setup});
  final AndroidOnboardingSetup setup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = setup.setupState;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          setup.mode == AndroidCaptureMode.full
              ? l10n.onboardingAndroidFullCapture
              : l10n.onboardingAndroidBackgroundCapture,
          style: Theme.of(context).typography.h1,
        ),
        const Gap(AppSpacing.xxl),
        RadioGroup<AndroidCaptureMode>(
          value: setup.selectedMode,
          onChanged: (mode) => unawaited(setup.selectMode(mode)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RadioCard<AndroidCaptureMode>(
                value: AndroidCaptureMode.full,
                child: _Choice(
                  title: l10n.onboardingAndroidFullCapture,
                  description: l10n.onboardingAndroidFullCaptureDescription,
                ),
              ),
              const Gap(AppSpacing.sm),
              RadioCard<AndroidCaptureMode>(
                value: AndroidCaptureMode.limited,
                child: _Choice(
                  title: l10n.onboardingAndroidLimitedCapture,
                  description: l10n.onboardingAndroidLimitedCaptureDescription,
                ),
              ),
            ],
          ),
        ),
        if (setup.selectedMode == AndroidCaptureMode.full) ...[
          const Gap(AppSpacing.lg),
          Card(
            child: Column(
              children: [
                SetupSettingRow(
                  icon: LucideIcons.bell,
                  title: l10n.onboardingAndroidNotification,
                  description: l10n.onboardingAndroidNotificationDescription,
                  statusIcon: state?.notificationGranted == true
                      ? LucideIcons.circleCheck
                      : null,
                  action: state?.notificationGranted == true
                      ? null
                      : Button.ghost(
                          onPressed: setup.busy
                              ? null
                              : setup.requestNotifications,
                          child: Text(l10n.sharedAllow),
                        ),
                ),
                const Gap(AppSpacing.md),
                SetupSettingRow(
                  icon: LucideIcons.batteryCharging,
                  title: l10n.onboardingAndroidBackgroundActivity,
                  description:
                      l10n.onboardingAndroidBackgroundActivityDescription,
                  statusIcon: state?.batteryExempt == true
                      ? LucideIcons.circleCheck
                      : null,
                  action: state?.batteryExempt == true
                      ? null
                      : Button.ghost(
                          onPressed: setup.busy
                              ? null
                              : setup.requestBatteryExemption,
                          child: Text(l10n.onboardingAndroidOpen),
                        ),
                ),
              ],
            ),
          ),
          if (state?.restrictedSettings == true) ...[
            const Gap(AppSpacing.lg),
            Card(
              child: SetupSettingRow(
                icon: LucideIcons.lock,
                title: l10n.onboardingAndroidRestrictedSettings,
                description:
                    l10n.onboardingAndroidRestrictedSettingsDescription,
                action: Button.ghost(
                  onPressed: setup.busy ? null : setup.openAppInfo,
                  child: Text(l10n.onboardingAndroidAppInfo),
                ),
              ),
            ),
          ],
          const Gap(AppSpacing.lg),
          _CaptureMethodChoice(setup: setup),
          const Gap(AppSpacing.lg),
          if (state != null &&
              setup.captureMethod ==
                  AndroidBackgroundCaptureMethod.accessibility)
            AndroidAccessCompanionSetup(setup: setup, access: state.access)
          else if (state != null &&
              setup.captureMethod == AndroidBackgroundCaptureMethod.polling)
            Card(
              child: SetupSettingRow(
                icon: LucideIcons.layers,
                title: l10n.onboardingAndroidOverlay,
                description: l10n.onboardingAndroidOverlayDescription,
                statusIcon: state.overlayGranted
                    ? LucideIcons.circleCheck
                    : null,
                action: state.overlayGranted
                    ? null
                    : Button.ghost(
                        onPressed: setup.busy
                            ? null
                            : setup.requestOverlayPermission,
                        child: Text(l10n.sharedAllow),
                      ),
              ),
            )
          else if (state != null)
            AndroidAccessSetup(
              methodIndex: setup.method.index,
              onMethodChanged: (index) => unawaited(
                setup.selectMethod(AndroidCaptureSetupMethod.values[index]),
              ),
              shizuku: state.shizuku,
              granted: state.privilegedGrants,
              busy: setup.busy,
              adbCommands: setup.adbCommandText,
              applyAccessLabel: l10n.onboardingAndroidApplyAccess,
              applyAccessDescription:
                  l10n.onboardingAndroidApplyAccessDescription,
              onOpenShizuku: setup.openShizuku,
              onApplyAccess: setup.applyShizukuGrants,
              onCopyCommands: setup.copyAdbCommands,
            ),
          if (state != null &&
              setup.captureMethod ==
                  AndroidBackgroundCaptureMethod.logTrigger &&
              (state.logAccess == AndroidLogAccess.asking ||
                  state.logAccess == AndroidLogAccess.denied)) ...[
            const Gap(AppSpacing.lg),
            Card(
              child: SetupSettingRow(
                icon: LucideIcons.scrollText,
                title: l10n.onboardingAndroidLogAccess,
                description: state.logAccess == AndroidLogAccess.denied
                    ? l10n.onboardingAndroidLogAccessDenied
                    : l10n.onboardingAndroidLogAccessAsking,
                action: state.logAccess == AndroidLogAccess.denied
                    ? Button.ghost(
                        onPressed: setup.busy ? null : setup.retryLogAccess,
                        child: Text(l10n.commonTryAgain),
                      )
                    : null,
              ),
            ),
          ],
          const Gap(AppSpacing.lg),
          _Verification(setup: setup),
        ] else ...[
          const Gap(AppSpacing.lg),
          Text(l10n.onboardingAndroidFullCaptureLater).muted().textSmall(),
        ],
        if (setup.screenshots case final screenshots?
            when screenshots.enabled) ...[
          const Gap(AppSpacing.lg),
          Card(
            child: SetupSettingRow(
              icon: LucideIcons.image,
              title: l10n.settingsSaveScreenshotsTitle,
              description: l10n.settingsScreenshotAccessDescription,
              statusIcon: screenshots.needsPermission
                  ? null
                  : LucideIcons.circleCheck,
              action: screenshots.needsPermission
                  ? Button.ghost(
                      onPressed: setup.busy
                          ? null
                          : setup.requestScreenshotAccess,
                      child: Text(l10n.sharedAllow),
                    )
                  : null,
            ),
          ),
        ],
      ],
    );
  }
}

class _CaptureMethodChoice extends StatelessWidget {
  const _CaptureMethodChoice({required this.setup});
  final AndroidOnboardingSetup setup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.onboardingAndroidCaptureMethod).medium(),
        const Gap(AppSpacing.sm),
        RadioGroup<AndroidBackgroundCaptureMethod>(
          value: setup.captureMethod,
          onChanged: setup.busy
              ? null
              : (method) => unawaited(setup.selectCaptureMethod(method)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RadioCard<AndroidBackgroundCaptureMethod>(
                value: AndroidBackgroundCaptureMethod.logTrigger,
                child: _Choice(
                  title: l10n.onboardingAndroidLogTrigger,
                  description: l10n.onboardingAndroidLogTriggerDescription,
                ),
              ),
              const Gap(AppSpacing.sm),
              RadioCard<AndroidBackgroundCaptureMethod>(
                value: AndroidBackgroundCaptureMethod.polling,
                child: _Choice(
                  title: l10n.onboardingAndroidPolling,
                  description: l10n.onboardingAndroidPollingDescription,
                ),
              ),
              const Gap(AppSpacing.sm),
              RadioCard<AndroidBackgroundCaptureMethod>(
                value: AndroidBackgroundCaptureMethod.accessibility,
                child: _Choice(
                  title: l10n.onboardingAndroidAccessibility,
                  description: l10n.onboardingAndroidAccessibilityDescription,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.title, required this.description});
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title).medium(),
      const Gap(AppSpacing.xs),
      Text(description, style: Theme.of(context).typography.xSmall).muted(),
    ],
  );
}

class _Verification extends StatelessWidget {
  const _Verification({required this.setup});
  final AndroidOnboardingSetup setup;

  @override
  Widget build(BuildContext context) {
    final state = setup.setupState;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SetupSettingRow(
            icon: setup.verified ? LucideIcons.circleCheck : LucideIcons.circle,
            title: setup.verified
                ? context.l10n.onboardingAndroidCaptureWorking
                : context.l10n.onboardingAndroidVerifyCopy,
            description: setup.verified
                ? context.l10n.onboardingAndroidCopyReached
                : context.l10n.onboardingAndroidCopyInstruction,
          ),
          if (!setup.verified && !setup.verifying) ...[
            const Gap(AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: Button.primary(
                onPressed:
                    !setup.busy &&
                        state?.captureReady == true &&
                        state?.notificationGranted == true
                    ? setup.beginVerification
                    : null,
                child: Text(context.l10n.onboardingAndroidStartCapture),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
