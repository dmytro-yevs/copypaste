import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../app/theme/app_theme.dart';
import '../app/theme/app_tokens.dart';
import '../l10n/l10n.dart';
import 'announcement.dart';

enum StateViewKind { loading, empty, error }

/// The application's single state presentation for loading, empty, and errors.
///
/// Assistive technology hears a state as it replaces content and whenever it
/// changes; a compact state inside a page only when it changes.
class StateView extends StatefulWidget {
  const StateView.loading({super.key, this.message})
    : kind = StateViewKind.loading,
      title = null,
      compact = false,
      icon = LucideIcons.inbox,
      actionLabel = null,
      onAction = null,
      _retry = false;

  const StateView.empty({
    super.key,
    required String this.title,
    this.message,
    this.compact = false,
    this.icon = LucideIcons.inbox,
    this.actionLabel,
    this.onAction,
  }) : kind = StateViewKind.empty,
       _retry = false,
       assert((actionLabel == null) == (onAction == null));

  /// A view or section that failed to load, shown in place of its content.
  ///
  /// [title] says what failed; [message] is an optional, different line on
  /// why (see `ErrorText.reason`). [onRetry] offers the standard "Try
  /// again"; [actionLabel] with [onAction] offers any other recovery.
  const StateView.error({
    super.key,
    required String this.title,
    this.message,
    VoidCallback? onRetry,
    String? actionLabel,
    VoidCallback? onAction,
  }) : kind = StateViewKind.error,
       compact = false,
       icon = LucideIcons.circleAlert,
       _retry = onRetry != null,
       actionLabel = actionLabel,
       onAction = onRetry ?? onAction,
       assert(onRetry == null || actionLabel == null),
       assert(onRetry != null || (actionLabel == null) == (onAction == null));

  final StateViewKind kind;
  final bool compact;
  final IconData icon;
  final String? title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool _retry;

  @override
  State<StateView> createState() => _StateViewState();
}

class _StateViewState extends State<StateView> {
  String? _spoken;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _announce();
  }

  @override
  void didUpdateWidget(StateView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _announce();
  }

  String get _title => widget.title ?? context.l10n.commonLoading;

  String? get _shownMessage {
    final message = widget.message;
    return message != null && message.trim().isNotEmpty && message != _title
        ? message
        : null;
  }

  void _announce() {
    final message = _shownMessage;
    final text = message == null ? _title : '$_title\n$message';
    final previous = _spoken;
    _spoken = text;
    if (text == previous || (previous == null && widget.compact)) return;
    Announcement.send(context, text);
  }

  @override
  Widget build(BuildContext context) {
    final content = _contentFor(
      context,
      _title,
      widget._retry ? context.l10n.commonTryAgain : widget.actionLabel,
    );
    final compact = widget.compact;
    return LayoutBuilder(
      builder: (context, constraints) {
        final child = ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppOverlaySize.dialogMaxWidth,
          ),
          child: content,
        );
        final paddedChild = Padding(
          padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xxl),
          child: Center(child: child),
        );
        if (!constraints.hasBoundedHeight) return paddedChild;
        final bottomPadding = MediaQuery.paddingOf(context).bottom;
        return SingleChildScrollView(
          padding: EdgeInsets.only(bottom: bottomPadding),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - bottomPadding).clamp(
                0.0,
                double.infinity,
              ),
            ),
            child: paddedChild,
          ),
        );
      },
    );
  }

  Widget _contentFor(BuildContext context, String title, String? action) {
    final compact = widget.compact;
    final icon = widget.icon;
    return switch (widget.kind) {
      StateViewKind.loading => _standardContent(
        title: title,
        action: action,
        leading: const AppIconFrame(
          size: AppIconSize.sm,
          child: CircularProgressIndicator(),
        ),
      ),
      StateViewKind.empty => _standardContent(
        title: title,
        action: action,
        leading: AppIconFrame(
          size: compact ? AppIconSize.lg : AppIconSize.state,
          child: Icon(icon, size: compact ? AppIconSize.lg : AppIconSize.state),
        ),
      ),
      StateViewKind.error => _standardContent(
        title: title,
        action: action,
        leading: AppIconFrame(
          size: AppIconSize.state,
          child: Icon(
            icon,
            size: AppIconSize.state,
            color: AppTheme.statusColor(context, AppStatusTone.error),
          ),
        ),
      ),
    };
  }

  Widget _standardContent({
    required String title,
    required Widget leading,
    required String? action,
  }) {
    final compact = widget.compact;
    final message = _shownMessage;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(child: leading),
        Gap(compact ? AppSpacing.md : AppSpacing.lg),
        Announcement.region(
          context,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (compact)
                Text(title, textAlign: TextAlign.center).small().muted()
              else
                Text(title, textAlign: TextAlign.center).h3(),
              if (message != null) ...[
                const Gap(AppSpacing.sm),
                Text(message, textAlign: TextAlign.center).muted(),
              ],
            ],
          ),
        ),
        if (action != null) ...[
          const Gap(AppSpacing.lg),
          Button.primary(
            onPressed: widget.onAction,
            child: Text(action, textAlign: TextAlign.center),
          ),
        ],
      ],
    );
  }
}
