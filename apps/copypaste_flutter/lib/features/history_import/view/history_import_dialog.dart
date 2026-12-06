import 'dart:async';

import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_icon_frame.dart';
import '../../../app/theme/app_overlays.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../generated/api/error.dart' as runtime;
import '../../../l10n/l10n.dart';
import '../../../shared/error_text.dart';
import '../../../shared/state_view.dart';
import '../../../shared/system_date_time.dart';
import '../../applications/controller/application_directory.dart';
import '../../applications/models/application_models.dart';
import '../../history/presentation/source_app_label.dart';
import '../controller/history_import_controller.dart';
import '../models/history_import_models.dart';
import '../repository/history_import_repository.dart';

/// Chooses a clipboard history, shows what it holds and imports it. Resolves
/// to how the import ended, or null when the dialog closed without one.
/// [path] is a file chosen before the dialog opened.
Future<HistoryImportOutcome?> showHistoryImportDialog(
  BuildContext context, {
  required HistoryImportRepository repository,
  required ApplicationDirectory applications,
  String? path,
}) => AppOverlays.showDialog<HistoryImportOutcome>(
  context,
  barrierDismissible: false,
  builder: (context) => HistoryImportDialog(
    controller: HistoryImportController(repository),
    applications: applications,
    path: path,
  ),
);

/// Owns [controller] and disposes it.
class HistoryImportDialog extends StatefulWidget {
  const HistoryImportDialog({
    super.key,
    required this.controller,
    required this.applications,
    this.path,
  });

  final HistoryImportController controller;
  final ApplicationDirectory applications;
  final String? path;

  @override
  State<HistoryImportDialog> createState() => _HistoryImportDialogState();
}

class _HistoryImportDialogState extends State<HistoryImportDialog> {
  HistoryImportController get _controller => widget.controller;

  @override
  void initState() {
    super.initState();
    unawaited(_controller.start(path: widget.path));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _close() {
    if (_controller.phase == HistoryImportPhase.importing) return;
    Navigator.of(context).pop();
  }

  Future<void> _import() async {
    final outcome = await _controller.run();
    if (outcome != null && mounted) Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final importing = _controller.phase == HistoryImportPhase.importing;
      return PopScope(
        canPop: !importing,
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): importing
                ? _controller.cancel
                : _close,
          },
          child: AppOverlays.alertDialog(
            icon: LucideIcons.fileInput,
            title: Text(context.l10n.settingsImportHistoryTitle),
            content: KeyedSubtree(
              key: const ValueKey('history-import-dialog'),
              child: _content(context),
            ),
            actions: _actions(context),
          ),
        ),
      );
    },
  );

  List<Widget> _actions(BuildContext context) {
    final l10n = context.l10n;
    Widget button(
      String label,
      ButtonStyle style,
      VoidCallback? onPressed, {
      Key? key,
    }) => Button(
      key: key,
      alignment: Alignment.center,
      style: AppTheme.dialogButtonStyle(style),
      onPressed: onPressed,
      child: Text(label),
    );
    if (_controller.phase == HistoryImportPhase.importing) {
      return [
        button(
          l10n.commonCancel,
          const ButtonStyle.secondary(),
          _controller.cancel,
          key: const ValueKey('history-import-cancel'),
        ),
      ];
    }
    return [
      button(l10n.commonCancel, const ButtonStyle.ghost(), _close),
      button(
        l10n.settingsImportAction,
        const ButtonStyle.primary(),
        _controller.canImport ? () => unawaited(_import()) : null,
        key: const ValueKey('history-import-start'),
      ),
    ];
  }

  Widget _content(BuildContext context) {
    final l10n = context.l10n;
    switch (_controller.phase) {
      case HistoryImportPhase.loading:
        return const StateView.loading();
      case HistoryImportPhase.importing:
        final total = _controller.total;
        return Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.historyImportProgress(_controller.processed, total)),
              const Gap(AppSpacing.md),
              LinearProgressIndicator(
                value: total == 0
                    ? null
                    : (_controller.processed / total).clamp(0.0, 1.0),
              ),
            ],
          ),
        );
      case HistoryImportPhase.choosing ||
          HistoryImportPhase.reading ||
          HistoryImportPhase.ready ||
          HistoryImportPhase.failed:
        final result = _result(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_controller.findsOtherApps) ...[
              _sources(context),
              const Gap(AppSpacing.md),
            ],
            Button.outline(
              key: const ValueKey('history-import-choose-file'),
              style: AppTheme.actionButtonStyle(const ButtonStyle.outline()),
              onPressed: _controller.phase == HistoryImportPhase.reading
                  ? null
                  : () => unawaited(_controller.chooseFile()),
              leading: const AppIconFrame(
                size: AppIconSize.sm,
                child: Icon(LucideIcons.folderOpen, size: AppIconSize.sm),
              ),
              child: Text(l10n.historyImportChooseFile),
            ),
            if (result != null) ...[const Gap(AppSpacing.lg), result],
          ],
        );
    }
  }

  Widget _sources(BuildContext context) {
    final sources = _controller.sources;
    if (sources.isEmpty) {
      return StateView.empty(
        compact: true,
        icon: LucideIcons.clipboardList,
        title: context.l10n.historyImportNoSources,
      );
    }
    final reading = _controller.phase == HistoryImportPhase.reading;
    return RadioGroup<String>(
      value: _controller.selectedSource,
      enabled: !reading,
      onChanged: (id) {
        final source = sources.firstWhere((source) => source.id == id);
        unawaited(_controller.select(source));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, source) in sources.indexed) ...[
            if (index > 0) const Gap(AppSpacing.sm),
            RadioCard<String>(
              key: ValueKey('history-import-source-${source.id}'),
              value: source.id,
              child: _sourceLabel(source),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sourceLabel(HistoryImportSource source) {
    final app = ApplicationChoice(
      id: source.appId ?? source.id,
      name: source.name,
    );
    return SourceAppLabel(
      name: source.name,
      icon: source.appId == null
          ? Future.value()
          : widget.applications.icon(app),
      iconSize: AppIconSize.md,
    );
  }

  /// What the chosen history holds, or why it could not be read.
  Widget? _result(BuildContext context) {
    final l10n = context.l10n;
    switch (_controller.phase) {
      case HistoryImportPhase.reading:
        return StateView.loading(message: l10n.historyImportReading);
      case HistoryImportPhase.failed:
        return StateView.error(
          title: l10n.historyImportFailed,
          message: _reason(_controller.error),
        );
      case HistoryImportPhase.ready:
        final preview = _controller.preview!;
        if (preview.count == 0) {
          return Text(
            l10n.historyImportNothing,
            key: const ValueKey('history-import-count'),
          );
        }
        return Column(
          key: const ValueKey('history-import-count'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.historyImportClipCount(preview.count)).medium(),
            if (preview.oldest != null || preview.newest != null)
              Text(
                formatSystemDateRange(context, preview.oldest, preview.newest),
              ).small().muted(),
          ],
        );
      case HistoryImportPhase.loading ||
          HistoryImportPhase.choosing ||
          HistoryImportPhase.importing:
        return null;
    }
  }

  String? _reason(Object? error) {
    final l10n = context.l10n;
    return switch (error) {
      null => null,
      runtime.RuntimeError(code: 'not_found') => l10n.historyImportNotFound,
      runtime.RuntimeError(
        code: 'unsupported_content' || 'import_unreadable',
      ) =>
        l10n.historyImportUnsupported,
      runtime.RuntimeError(code: 'forbidden') => l10n.historyImportPermission,
      _ => ErrorText.describe(error),
    };
  }
}
