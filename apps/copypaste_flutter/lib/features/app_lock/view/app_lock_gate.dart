import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/state_view.dart';
import '../controller/app_lock_controller.dart';

/// Shows [child] only while the app lock is open; otherwise the unlock
/// state. The hidden content keeps its state but neither paints nor takes
/// input.
class AppLockGate extends StatelessWidget {
  const AppLockGate({
    super.key,
    required this.controller,
    required this.child,
    this.compact = false,
  });

  final AppLockController controller;
  final Widget child;

  /// For small windows such as Quick Paste.
  final bool compact;

  /// The surface the hidden content would paint, so the theme's text stays
  /// readable on it. Quick Paste keeps its window shape.
  BoxDecoration _background(BuildContext context) => compact
      ? BoxDecoration(
          color: AppTheme.quickPasteSurface(context),
          borderRadius: defaultTargetPlatform == TargetPlatform.windows
              ? null
              : const BorderRadius.all(Radius.circular(AppRadius.lg)),
        )
      : BoxDecoration(color: AppTheme.windowSurface(context));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = context.l10n;
      return Stack(
        fit: StackFit.expand,
        children: [
          Visibility(
            visible: !controller.hidesContent,
            maintainState: true,
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => controller.noteActivity(),
              child: child,
            ),
          ),
          if (controller.hidesContent)
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: Theme.of(context).brightness == Brightness.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              child: DecoratedBox(decoration: _background(context)),
            ),
          if (controller.locked)
            StateView.empty(
              key: const ValueKey<String>('app-lock'),
              compact: compact,
              icon: LucideIcons.lock,
              title: l10n.appLockTitle,
              message: l10n.appLockMessage,
              actionLabel: l10n.appLockUnlock,
              onAction: () => unawaited(controller.unlock()),
            ),
        ],
      );
    },
  );
}
