import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';

/// A passphrase for a backup. With [repeat] it is a new one, entered twice
/// and at least [minLength] characters, with a hint for what is still wrong.
class PassphraseFields extends StatelessWidget {
  const PassphraseFields({
    super.key,
    required this.passphrase,
    this.repeat,
    this.message,
  });

  /// Counted in characters, as the runtime counts them.
  static const minLength = 12;

  final TextEditingController passphrase;
  final TextEditingController? repeat;
  final String? message;

  /// Whether the fields hold a passphrase that may be used.
  static bool valid(
    TextEditingController passphrase,
    TextEditingController? repeat,
  ) => repeat == null
      ? passphrase.text.isNotEmpty
      : passphrase.text.runes.length >= minLength &&
            repeat.text == passphrase.text;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final repeat = this.repeat;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (message case final message?) ...[
          Text(message),
          const Gap(AppSpacing.lg),
        ],
        TextField(
          controller: passphrase,
          obscureText: true,
          autofocus: true,
          placeholder: Text(l10n.settingsPassphraseField),
          decoration: AppOverlays.dialogFieldDecoration(context),
        ),
        if (repeat != null) ...[
          const Gap(AppSpacing.sm),
          TextField(
            controller: repeat,
            obscureText: true,
            placeholder: Text(l10n.settingsPassphraseRepeatField),
            decoration: AppOverlays.dialogFieldDecoration(context),
          ),
          const Gap(AppSpacing.xs),
          ListenableBuilder(
            listenable: Listenable.merge([passphrase, repeat]),
            builder: (context, _) {
              final hint = passphrase.text.runes.length < minLength
                  ? l10n.devicesPassphraseTooShort
                  : repeat.text.isNotEmpty && repeat.text != passphrase.text
                  ? l10n.settingsPassphraseMismatch
                  : null;
              return hint == null
                  ? const SizedBox.shrink()
                  : Text(
                      hint,
                      style: Theme.of(context).typography.xSmall,
                    ).muted();
            },
          ),
        ],
      ],
    );
  }
}
