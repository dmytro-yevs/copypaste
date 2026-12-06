import 'dart:async';

import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_tokens.dart';
import '../devices_controller.dart';
import '../devices_gateway.dart';

/// Asks for a new name for this device and saves it.
Future<void> renameThisDevice(
  BuildContext context,
  DevicesController controller,
  String currentName,
) async {
  final l10n = context.l10n;
  final nameController = TextEditingController(text: currentName);
  try {
    await AppOverlays.showActionDialog(
      context,
      icon: LucideIcons.pencil,
      title: Text(l10n.devicesRenameDialogTitle),
      actionLabel: l10n.commonSave,
      destructive: false,
      changes: nameController,
      canConfirm: () =>
          nameController.text.trim().isNotEmpty && !controller.actionInFlight,
      content: TextField(
        controller: nameController,
        placeholder: Text(l10n.devicesNamePlaceholder),
        autofocus: true,
        decoration: AppOverlays.dialogFieldDecoration(context),
      ),
      onConfirm: () => controller.setThisDeviceName(nameController.text.trim()),
      failureMessage: () => controller.errorMessage ?? l10n.devicesRenameFailed,
    );
  } finally {
    nameController.dispose();
  }
}

/// Asks before [peer] leaves the space. With a signed-in cloud account the
/// removed device still knows the passphrase and may hold a session, so a new
/// passphrase is required and other sessions end unless the user opts out.
Future<void> confirmPeerRemoval(
  BuildContext context,
  DevicesController controller,
  DevicePeer peer,
) async {
  final l10n = context.l10n;
  // The cloud follow-ups only mean something with a signed-in account.
  final cloud = await controller.cloudSignedIn();
  if (!context.mounted) return;
  final passphrase = TextEditingController();
  final signOutOthers = ValueNotifier<bool>(true);
  bool passphraseValid() =>
      !cloud || passphrase.text.characters.length >= _minPassphraseLength;
  try {
    await AppOverlays.showActionDialog(
      context,
      icon: LucideIcons.userMinus,
      title: Text(l10n.devicesRemoveDialogTitle(peer.name)),
      content: _SpaceRemovalContent(
        cloud: cloud,
        removesWith: peer.removesWith,
        passphrase: passphrase,
        signOutOthers: signOutOthers,
        passphraseValid: passphraseValid,
      ),
      actionLabel: l10n.devicesRemoveFromSpace,
      changes: Listenable.merge([controller, passphrase, signOutOthers]),
      canConfirm: () => !controller.actionInFlight && passphraseValid(),
      onConfirm: () => controller.removeFromSpace(
        peer.id,
        newPassphrase: cloud ? passphrase.text : null,
        signOutOthers: cloud && signOutOthers.value,
      ),
      failureMessage: () =>
          controller.errorMessage ?? l10n.devicesActionFailedMessage,
    );
  } finally {
    passphrase.dispose();
    signOutOthers.dispose();
  }
}

/// Matches the sync provider's minimum, checked before anything is sent.
const _minPassphraseLength = 12;

/// Asks before this device leaves the space.
Future<void> confirmLeaveSpace(
  BuildContext context,
  DevicesController controller,
) async {
  final l10n = context.l10n;
  await AppOverlays.showActionDialog(
    context,
    icon: LucideIcons.logOut,
    title: Text(l10n.devicesLeaveDialogTitle),
    content: Text(l10n.devicesLeaveDialogMessage),
    actionLabel: l10n.devicesLeave,
    changes: controller,
    canConfirm: () => !controller.actionInFlight,
    onConfirm: controller.leaveSpace,
    failureMessage: () =>
        controller.errorMessage ?? l10n.devicesActionFailedMessage,
  );
}

class _SpaceRemovalContent extends StatelessWidget {
  const _SpaceRemovalContent({
    required this.cloud,
    required this.removesWith,
    required this.passphrase,
    required this.signOutOthers,
    required this.passphraseValid,
  });

  final bool cloud;

  /// Devices only the removed one confirmed, which leave with it.
  final List<String> removesWith;
  final TextEditingController passphrase;
  final ValueNotifier<bool> signOutOthers;
  final bool Function() passphraseValid;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.devicesRemoveDialogMessage),
        if (removesWith.isNotEmpty) ...[
          const Gap(AppSpacing.md),
          Text(l10n.devicesRemoveAlsoRemoves(removesWith.join(', '))),
        ],
        if (cloud) ...[
          const Gap(AppSpacing.lg),
          TextField(
            controller: passphrase,
            obscureText: true,
            placeholder: Text(l10n.devicesRemoveNewPassphrase),
            decoration: AppOverlays.dialogFieldDecoration(context),
          ),
          const Gap(AppSpacing.xs),
          ListenableBuilder(
            listenable: passphrase,
            builder: (context, _) => Text(
              passphrase.text.isEmpty || passphraseValid()
                  ? l10n.devicesRemoveNewPassphraseHint
                  : l10n.devicesPassphraseTooShort,
              style: Theme.of(context).typography.xSmall,
            ).muted(),
          ),
          const Gap(AppSpacing.md),
          ValueListenableBuilder<bool>(
            valueListenable: signOutOthers,
            builder: (context, value, _) => Checkbox(
              state: value ? CheckboxState.checked : CheckboxState.unchecked,
              onChanged: (state) =>
                  signOutOthers.value = state == CheckboxState.checked,
              trailing: Text(l10n.devicesRemoveSignOutOthers),
            ),
          ),
        ],
      ],
    );
  }
}
