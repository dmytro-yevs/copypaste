import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../devices/devices_controller.dart';
import '../../../shared/failure_toasts.dart';
import '../controller/android_onboarding_setup.dart';
import '../controller/linux_onboarding_setup.dart';
import '../controller/macos_onboarding_setup.dart';
import '../controller/onboarding_controller.dart';
import '../controller/onboarding_setup.dart';
import '../controller/windows_onboarding_setup.dart';
import 'android_setup_step.dart';
import 'linux_setup_step.dart';
import 'macos_setup_step.dart';
import 'onboarding_pairing_step.dart';
import 'onboarding_scaffold.dart';
import 'onboarding_space_step.dart';
import 'windows_setup_step.dart';

/// Platform setup and space steps for every platform.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.controller,
    required this.onFinished,
    this.onPairingHandOff,
    this.devices,
    this.unifiedTitleBar = false,
  });

  final OnboardingController controller;

  /// Called once onboarding completes, whichever way the last step was left.
  final Future<void> Function() onFinished;

  /// Called after [onFinished] when the user chose to pair now but the tour
  /// could not pair inline.
  final VoidCallback? onPairingHandOff;

  /// Renders the inline pairing ceremony; the same controller backs the
  /// tour's [OnboardingController.attachPairing].
  final DevicesController? devices;
  final bool unifiedTitleBar;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  OnboardingController get controller => widget.controller;
  bool _complete = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _complete = controller.complete;
    controller.addListener(_leaveWhenComplete);
    controller.setAttached(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.removeListener(_leaveWhenComplete);
    controller.setAttached(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    controller.setForeground(state == AppLifecycleState.resumed);
  }

  /// Pairing in the tour completes onboarding without a press here, so the
  /// screen follows the controller instead of its own buttons.
  void _leaveWhenComplete() {
    final complete = controller.complete;
    if (complete == _complete) return;
    _complete = complete;
    if (complete) unawaited(_leave());
  }

  Future<void> _leave() async {
    // Devices takes over a pairing the tour could not run inline.
    final handOff = controller.handsOffPairing ? widget.onPairingHandOff : null;
    await widget.onFinished();
    handOff?.call();
  }

  @override
  Widget build(BuildContext context) => FailureToasts(
    listenable: controller,
    failure: () => controller.errorMessage,
    title: (context) => context.l10n.onboardingSetupErrorTitle,
    child: AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final step = controller.step;
        final setup = controller.setup;
        // Devices is a step only where this device can pair with others.
        final steps = [
          for (final each in OnboardingStep.values)
            if (each != OnboardingStep.space || controller.offersSpace) each,
        ];
        // Set while the Devices controller renders an open ceremony.
        final ceremony = controller.pairingOpen ? widget.devices : null;
        final decisionInFlight = ceremony?.decisionInFlight ?? false;
        return OnboardingScaffold(
          steps: [
            for (final each in steps)
              switch (each) {
                OnboardingStep.setup => context.l10n.onboardingBadgeSetup,
                OnboardingStep.space => context.l10n.onboardingBadgeDevices,
              },
          ],
          stepIndex: steps.indexOf(step).clamp(0, steps.length - 1),
          unifiedTitleBar: widget.unifiedTitleBar,
          busy: controller.busy,
          onBack: controller.canGoBack && !decisionInFlight
              ? controller.showPreviousStep
              : null,
          action: switch (step) {
            OnboardingStep.setup => Button.primary(
              onPressed: controller.canContinue
                  ? controller.continueFromSetup
                  : null,
              child: Text(setup.continueLabel ?? context.l10n.commonContinue),
            ),
            OnboardingStep.space when ceremony != null => Button.secondary(
              key: const ValueKey<String>('onboarding-pairing-skip'),
              onPressed: controller.canContinue && !decisionInFlight
                  ? controller.skipPairing
                  : null,
              child: Text(context.l10n.onboardingPairSkip),
            ),
            OnboardingStep.space => Button.secondary(
              onPressed: controller.canContinue ? controller.finish : null,
              child: Text(context.l10n.onboardingSpaceLater),
            ),
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              switch (step) {
                OnboardingStep.setup => _SetupStep(setup: setup),
                OnboardingStep.space when ceremony != null =>
                  OnboardingPairingStep(
                    joinMethod: controller.joinMethod,
                    devices: ceremony,
                    onJoinMethod: controller.useJoinMethod,
                    onClose: controller.leavePairing,
                  ),
                OnboardingStep.space => OnboardingSpaceStep(
                  onFirstDevice: controller.canContinue
                      ? controller.finish
                      : null,
                  onPair: controller.canContinue ? controller.pair : null,
                ),
              },
              if (controller.pairingInterrupted && ceremony == null) ...[
                const Gap(AppSpacing.lg),
                OnboardingPairingNotice(issue: controller.pairingIssue),
              ],
              if (controller.noticeMessage case final message?) ...[
                const Gap(AppSpacing.lg),
                Alert(
                  title: Text(context.l10n.onboardingOptionalSetupTitle),
                  content: Text(message),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

class _SetupStep extends StatelessWidget {
  const _SetupStep({required this.setup});

  final OnboardingSetup setup;

  @override
  Widget build(BuildContext context) => switch (setup) {
    final MacosOnboardingSetup setup => MacosSetupStep(setup: setup),
    final WindowsOnboardingSetup setup => WindowsSetupStep(setup: setup),
    final LinuxOnboardingSetup setup => LinuxSetupStep(setup: setup),
    final AndroidOnboardingSetup setup => AndroidSetupStep(setup: setup),
    _ => throw UnsupportedError('No setup view for ${setup.platformLabel}.'),
  };
}
