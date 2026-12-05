import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_icon_frame.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';

/// Whether this is the first device or it pairs with another one. Choosing a
/// card moves on at once; "Later" lives in the footer.
class OnboardingSpaceStep extends StatelessWidget {
  const OnboardingSpaceStep({
    super.key,
    required this.onFirstDevice,
    required this.onPair,
  });

  /// Null while the step cannot advance.
  final VoidCallback? onFirstDevice;
  final VoidCallback? onPair;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.onboardingSpaceTitle, style: Theme.of(context).typography.h3),
        const Gap(AppSpacing.sm),
        Text(l10n.onboardingSpaceSubtitle).muted(),
        const Gap(AppSpacing.xxl),
        _SpaceChoice(
          key: const ValueKey<String>('onboarding-first-device'),
          icon: LucideIcons.sparkles,
          title: l10n.onboardingDevicesFirstTitle,
          description: l10n.onboardingDevicesFirstDescription,
          onPressed: onFirstDevice,
        ),
        const Gap(AppSpacing.sm),
        _SpaceChoice(
          key: const ValueKey<String>('onboarding-pair-device'),
          icon: LucideIcons.link,
          title: l10n.onboardingDevicesPairTitle,
          description: l10n.onboardingDevicesPairDescription,
          onPressed: onPair,
        ),
      ],
    );
  }
}

class _SpaceChoice extends StatelessWidget {
  const _SpaceChoice({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Button.card(
    onPressed: onPressed,
    child: Row(
      children: [
        AppIconFrame(
          size: AppIconSize.lg,
          child: Icon(icon, size: AppIconSize.md),
        ),
        const Gap(AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title).medium(),
              const Gap(AppSpacing.xs),
              Text(
                description,
                style: Theme.of(context).typography.xSmall,
              ).muted(),
            ],
          ),
        ),
        const Gap(AppSpacing.md),
        const Icon(LucideIcons.chevronRight, size: AppIconSize.sm),
      ],
    ),
  );
}
