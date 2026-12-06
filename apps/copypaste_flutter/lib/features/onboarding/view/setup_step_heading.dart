import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';

/// The title of the platform setup step, with one line on how copied content
/// is kept.
class SetupStepHeading extends StatelessWidget {
  const SetupStepHeading({super.key, required this.title, this.detail});

  final String title;

  /// A line about this platform's setup, under the shared one.
  final String? detail;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: Theme.of(context).typography.h1),
      const Gap(AppSpacing.sm),
      Text(
        context.l10n.onboardingTrustLine,
        key: const ValueKey<String>('onboarding-trust-line'),
      ).muted(),
      if (detail case final detail?) ...[
        const Gap(AppSpacing.sm),
        Text(detail).muted(),
      ],
      const Gap(AppSpacing.xxl),
    ],
  );
}
