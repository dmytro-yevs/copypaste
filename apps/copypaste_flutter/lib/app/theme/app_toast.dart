import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:flutter/semantics.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import 'app_motion.dart';
import 'app_theme.dart';

enum AppToastTone { information, success, error }

/// The single application-owned toast component.
///
/// Every toast uses this component so presentation and behavior remain
/// consistent across macOS, Android, and Windows.
class AppToast extends StatelessWidget {
  const AppToast({
    super.key,
    required this.title,
    this.message,
    this.tone = AppToastTone.information,
    this.actionLabel,
    this.onAction,
  }) : assert((actionLabel == null) == (onAction == null));

  final String title;

  /// What the title leaves unsaid; omitted when the title says it all.
  final String? message;
  final AppToastTone tone;

  /// One action, such as Undo, that also closes the toast.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Every toast is announced to assistive technology as it appears. A
  /// failure stays twice as long as other toasts; so does a toast with an
  /// action while assistive technology is active, so the action can still be
  /// reached.
  static ToastOverlay show(
    BuildContext context, {
    required String title,
    String? message,
    AppToastTone tone = AppToastTone.information,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final shown = _lastError;
    final window = Navigator.maybeOf(context, rootNavigator: true);
    final failure = message ?? title;
    if (tone == AppToastTone.error &&
        shown != null &&
        shown.isShowing &&
        _lastErrorMessage == failure &&
        identical(_lastErrorWindow?.target, window)) {
      return shown;
    }
    final accessible =
        actionLabel != null &&
        MediaQuery.maybeAccessibleNavigationOf(context) == true;
    final overlay = showToast(
      context: context,
      showDuration: tone == AppToastTone.error
          ? AppMotion.toastFailureHold
          : accessible
          ? AppMotion.toastActionHoldAccessible
          : AppMotion.toastHold,
      builder: (context, overlay) => AppToast(
        title: title,
        message: message,
        tone: tone,
        actionLabel: actionLabel,
        onAction: onAction == null
            ? null
            : () {
                overlay.close();
                onAction();
              },
      ),
    );
    // Where the platform discourages direct announcements, the toast is a
    // live region instead.
    if (MediaQuery.supportsAnnounceOf(context)) {
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          message == null ? title : '$title\n$message',
          Directionality.of(context),
        ),
      );
    }
    if (tone == AppToastTone.error) {
      _lastError = overlay;
      _lastErrorMessage = failure;
      _lastErrorWindow = window == null ? null : WeakReference(window);
    }
    return overlay;
  }

  /// The visible error toast; the same failure reported twice while it
  /// shows, for example by a dialog and by its screen, appears once.
  static ToastOverlay? _lastError;
  static String? _lastErrorMessage;
  static WeakReference<NavigatorState>? _lastErrorWindow;

  @override
  Widget build(BuildContext context) {
    final icon = switch (tone) {
      AppToastTone.information => LucideIcons.info,
      AppToastTone.success => LucideIcons.circleCheck,
      AppToastTone.error => LucideIcons.circleAlert,
    };
    final content = switch (message) {
      final message? => Text(message),
      null => null,
    };
    final action = actionLabel == null
        ? null
        : Button.ghost(
            style: AppTheme.controlButtonStyle(const ButtonStyle.ghost()),
            onPressed: onAction,
            child: Text(actionLabel!),
          );
    final alert = tone == AppToastTone.error
        ? Alert.destructive(
            leading: AppIconFrame(child: Icon(icon)),
            title: Text(title),
            content: content,
            trailing: action,
          )
        : Alert(
            leading: AppIconFrame(child: Icon(icon)),
            title: Text(title),
            content: content,
            trailing: action,
          );
    return MediaQuery.supportsAnnounceOf(context)
        ? alert
        : Semantics(container: true, liveRegion: true, child: alert);
  }
}
