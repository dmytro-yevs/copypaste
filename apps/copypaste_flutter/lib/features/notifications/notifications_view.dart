import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../app/shell/header_action_content.dart';
import '../../app/shell/header_fit.dart';
import '../../app/theme/app_overlays.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/app_tokens.dart';
import '../../app/theme/app_tooltip.dart';
import '../../shared/state_view.dart';
import 'notifications_controller.dart';

/// Uses the same responsive drawer and control sizing as Downloads.
class NotificationsHeaderAction extends StatefulWidget {
  const NotificationsHeaderAction({
    super.key,
    required this.controller,
    this.onDrawerVisibilityChanged,
  });
  final NotificationsController controller;
  final ValueChanged<bool>? onDrawerVisibilityChanged;
  @override
  State<NotificationsHeaderAction> createState() =>
      _NotificationsHeaderActionState();
}

class _NotificationsHeaderActionState extends State<NotificationsHeaderAction> {
  OverlayCompleter<void>? _drawer;
  @override
  void dispose() {
    if (_drawer?.isCompleted == false) _drawer!.remove();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => AppTooltip(
      tooltip: (_) => TooltipContainer(
        child: Text(
          context.l10n.notificationsTooltip(widget.controller.unread),
        ),
      ),
      child: Semantics(
        label: context.l10n.notificationsTooltip(widget.controller.unread),
        button: true,
        child: Button.secondary(
          key: const ValueKey('notifications-open'),
          style: AppTheme.headerActionButtonStyle(
            const ButtonStyle.secondaryIcon(),
          ),
          onPressed: _open,
          child: HeaderActionContent(
            icon: AppIconFrame(
              child: Icon(
                widget.controller.unread > 0
                    ? LucideIcons.bellDot
                    : LucideIcons.bell,
              ),
            ),
            label: widget.controller.unread > 0
                ? '${widget.controller.unread}'
                : null,
            labelUntil: HeaderStage.bottomNavigation,
          ),
        ),
      ),
    ),
  );
  Future<void> _open() async {
    if (_drawer?.isCompleted == false) return;
    widget.onDrawerVisibilityChanged?.call(true);
    widget.controller.markAllRead();
    try {
      final drawer = _drawer = showOverlay<void>(
        context,
        AppOverlays.drawerConfiguration(context),
        builder: (context) => ConstrainedBox(
          constraints: AppOverlays.drawerContentConstraints(context),
          child: _NotificationsDrawer(controller: widget.controller),
        ),
      );
      await drawer.future;
    } finally {
      _drawer = null;
      widget.onDrawerVisibilityChanged?.call(false);
    }
  }
}

class _NotificationsDrawer extends StatelessWidget {
  const _NotificationsDrawer({required this.controller});
  final NotificationsController controller;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) => Scaffold(
      headers: [
        AppBar(
          title: Text(context.l10n.notificationsTitle),
          trailing: [
            Semantics(
              label: context.l10n.commonClose,
              button: true,
              child: Button.ghost(
                style: AppTheme.controlButtonStyle(
                  const ButtonStyle.ghostIcon(),
                ),
                onPressed: () => closeDrawer<void>(context),
                child: const AppIconFrame(child: Icon(LucideIcons.x)),
              ),
            ),
          ],
        ),
        const Divider(),
      ],
      footers: [
        const Divider(),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          // The same footer shape as Downloads: the action keeps its width.
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              Button.outline(
                onPressed: controller.canClearRead
                    ? controller.clearRead
                    : null,
                leading: const AppIconFrame(child: Icon(LucideIcons.trash2)),
                child: Text(context.l10n.notificationsClearRead),
              ),
            ],
          ),
        ),
      ],
      child: controller.items.isEmpty
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (controller.deliveryFailure case final failure?)
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _deliveryAlert(context, failure),
                  ),
                Expanded(
                  child: StateView.empty(
                    title: context.l10n.notificationsEmptyTitle,
                    message: context.l10n.notificationsEmptyMessage,
                    icon: LucideIcons.bell,
                  ),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (controller.deliveryFailure case final failure?) ...[
                  _deliveryAlert(context, failure),
                  const Gap(AppSpacing.lg),
                ],
                for (final item in controller.items) ...[
                  Basic(
                    leading: AppIconFrame(
                      child: Icon(
                        item.actionable
                            ? LucideIcons.monitorSmartphone
                            : LucideIcons.info,
                      ),
                    ),
                    title: Text(item.title),
                    subtitle: Text(item.peerName),
                    trailing: controller.canOpen(item)
                        ? Button.primary(
                            onPressed: () {
                              unawaited(closeDrawer<void>(context));
                              controller.open(item.id);
                            },
                            child: Text(context.l10n.notificationsReview),
                          )
                        : null,
                  ),
                  const Gap(AppSpacing.md),
                  const Divider(),
                  const Gap(AppSpacing.md),
                ],
              ],
            ),
    ),
  );

  /// System notifications are off or failed: the user can allow them again.
  Widget _deliveryAlert(
    BuildContext context,
    NotificationDeliveryFailure failure,
  ) {
    final l10n = context.l10n;
    final (message, action) = switch (failure) {
      NotificationDeliveryFailure.permissionDenied => (
        l10n.notificationsPermissionDenied,
        l10n.notificationsAllow,
      ),
      NotificationDeliveryFailure.unavailable => (
        l10n.notificationsSystemUnavailable,
        l10n.commonTryAgain,
      ),
    };
    return Alert(
      leading: AppTheme.attentionAlertIcon(context),
      title: Text(l10n.notificationsSystemAlertTitle),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message),
          const Gap(AppSpacing.sm),
          Align(
            alignment: Alignment.centerRight,
            child: Button.secondary(
              onPressed: controller.enableSystemNotifications,
              child: Text(action),
            ),
          ),
        ],
      ),
    );
  }
}
