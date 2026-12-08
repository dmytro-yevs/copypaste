import 'package:flutter/scheduler.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../app/theme/app_toast.dart';
import '../l10n/l10n.dart';

/// Shows each new action failure that [listenable] reports as an error toast.
///
/// An action failure never takes space in the layout. [failure] reads the
/// current failure text (already user-facing, see `ErrorText`); a toast
/// appears when it changes to a new non-null value. Return null from
/// [failure] while the failure belongs to a load state that a `StateView`
/// already shows in place of the content.
class FailureToasts extends StatefulWidget {
  const FailureToasts({
    super.key,
    required this.listenable,
    required this.failure,
    this.title,
    this.showInitial = false,
    this.actionLabel,
    this.onAction,
    this.revision,
    required this.child,
  }) : assert((actionLabel == null) == (onAction == null));

  final Listenable listenable;
  final String? Function() failure;

  /// A new value shows the failure again even when its text is unchanged,
  /// for an event that recurs with the same message.
  final int Function()? revision;

  /// What failed; defaults to the generic "Action failed". A failure whose
  /// text is this title shows as the title alone.
  final String Function(BuildContext context)? title;

  /// Also shows a failure already reported before this widget appeared.
  final bool showInitial;

  /// One remedy offered on the toast, such as Retry.
  final String Function(BuildContext context)? actionLabel;
  final VoidCallback? onAction;
  final Widget child;

  @override
  State<FailureToasts> createState() => _FailureToastsState();
}

class _FailureToastsState extends State<FailureToasts> {
  String? _shown;
  int? _shownRevision;

  @override
  void initState() {
    super.initState();
    _shown = widget.failure();
    _shownRevision = widget.revision?.call();
    widget.listenable.addListener(_changed);
    final initial = _shown;
    if (widget.showInitial && initial != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _show(initial));
    }
  }

  @override
  void didUpdateWidget(FailureToasts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.listenable, widget.listenable)) return;
    oldWidget.listenable.removeListener(_changed);
    widget.listenable.addListener(_changed);
    _shown = widget.failure();
    _shownRevision = widget.revision?.call();
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    final failure = widget.failure();
    final revision = widget.revision?.call();
    if (failure == _shown && revision == _shownRevision) return;
    _shown = failure;
    _shownRevision = revision;
    if (failure == null || !mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _show(failure));
    } else {
      _show(failure);
    }
  }

  void _show(String failure) {
    if (!mounted) return;
    final title = widget.title?.call(context) ?? context.l10n.appActionFailed;
    AppToast.show(
      context,
      title: title,
      message: failure == title ? null : failure,
      tone: AppToastTone.error,
      actionLabel: widget.actionLabel?.call(context),
      onAction: widget.onAction,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
