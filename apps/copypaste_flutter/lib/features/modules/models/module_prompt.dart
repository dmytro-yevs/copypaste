import '../../../l10n/app_localizations.dart';

/// The source of a question CopyPaste itself asks when another program on
/// this device, such as the command-line tool, wants something only the app
/// may approve. No module id starts with `@`.
const clientApprovalSource = '@client';

/// A question a module is waiting for the user to answer.
class ModulePrompt {
  const ModulePrompt({
    required this.id,
    required this.moduleId,
    required this.title,
    required this.body,
    required this.choices,
    required this.expiresAt,
  });

  /// A [clientApprovalSource] question in the app's words. The runtime names
  /// only the action in [title] and its one detail, a file name or a count
  /// of clips, in [body].
  factory ModulePrompt.forClientApproval(
    ModulePrompt asked,
    AppLocalizations strings,
  ) {
    final detail = asked.body;
    final action = switch (asked.title) {
      'import_file' => strings.clientApprovalImportFile(detail),
      'delete_all' => strings.clientApprovalDeleteAll,
      'backup' => strings.clientApprovalBackup(detail),
      'restore' => strings.clientApprovalRestore(detail),
      'restore_add' => strings.clientApprovalRestoreAdd(detail),
      'import_history' => strings.clientApprovalImportHistory(detail),
      'send_clips' => strings.clientApprovalSendClips(
        int.tryParse(detail) ?? 0,
      ),
      _ => null,
    };
    return ModulePrompt(
      id: asked.id,
      moduleId: asked.moduleId,
      title: strings.clientApprovalTitle,
      body: [?action, strings.clientApprovalHint].join('\n'),
      choices: [
        for (final choice in asked.choices)
          ModulePromptChoice(
            id: choice.id,
            title: choice.id == 'allow'
                ? strings.clientApprovalAllow
                : strings.clientApprovalDeny,
          ),
      ],
      expiresAt: asked.expiresAt,
    );
  }

  final String id;
  final String moduleId;
  final String title;
  final String body;
  final List<ModulePromptChoice> choices;
  final DateTime expiresAt;
}

class ModulePromptChoice {
  const ModulePromptChoice({
    required this.id,
    required this.title,
    this.destructive = false,
  });
  final String id;
  final String title;
  final bool destructive;
}
