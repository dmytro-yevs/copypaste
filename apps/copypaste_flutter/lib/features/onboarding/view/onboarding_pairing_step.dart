import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_icon_frame.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/failure_toasts.dart';
import '../../../shared/state_view.dart';
import '../../devices/devices_controller.dart';
import '../../devices/devices_gateway.dart';
import '../../devices/view/pairing_inspector.dart';
import '../controller/onboarding_controller.dart';

/// The Devices pairing ceremony inside the space step: entering a code or
/// scanning the QR shown on the other device.
class OnboardingPairingStep extends StatelessWidget {
  const OnboardingPairingStep({
    super.key,
    required this.joinMethod,
    required this.devices,
    required this.onJoinMethod,
    required this.onClose,
  });

  final OnboardingJoinMethod joinMethod;
  final DevicesController devices;
  final ValueChanged<OnboardingJoinMethod> onJoinMethod;
  final Future<void> Function() onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = devices.pairingEntryMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.onboardingDevicesPairTitle,
          style: Theme.of(context).typography.h3,
        ),
        const Gap(AppSpacing.xxl),
        // The method is fixed once a ceremony has started.
        if (devices.pairing == null) ...[
          Tabs(
            key: const ValueKey<String>('onboarding-join-method'),
            index: joinMethod.index,
            onChanged: (index) {
              if (devices.canChangePairingMode) {
                onJoinMethod(OnboardingJoinMethod.values[index]);
              }
            },
            children: [
              TabItem(child: Text(l10n.devicesEnterCode)),
              TabItem(child: Text(l10n.devicesScanQr)),
            ],
          ),
          const Gap(AppSpacing.lg),
        ],
        if (mode == null)
          StateView.loading(message: l10n.pairingConnectingDevice)
        else
          FailureToasts(
            listenable: devices,
            failure: () => PairingInspector.showsFailure(devices)
                ? null
                : devices.pairingFailure,
            title: (_) => devices.errorTitle,
            child: PairingInspector(
              key: ValueKey<PairingEntryMode>(mode),
              controller: devices,
              inDrawer: false,
              fillsHeight: false,
              onClose: onClose,
            ),
          ),
      ],
    );
  }
}

/// What to do after a ceremony failed or could not start.
class OnboardingPairingNotice extends StatelessWidget {
  const OnboardingPairingNotice({super.key, this.issue});

  final String? issue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Alert(
      key: const ValueKey<String>('onboarding-pairing-notice'),
      leading: const AppIconFrame(child: Icon(LucideIcons.circleAlert)),
      title: Text(l10n.onboardingPairInterruptedTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (issue case final issue?) ...[
            Text(issue),
            const Gap(AppSpacing.xxs),
          ],
          Text(l10n.onboardingPairInterruptedMessage),
        ],
      ),
    );
  }
}
