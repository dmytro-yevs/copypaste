import 'package:copypaste_flutter/app/theme/app_icon_frame.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../../app/shell/header_fit.dart';
import '../../../app/theme/app_theme.dart';

import '../../../app/theme/app_tokens.dart';
import '../../../app/theme/app_tooltip.dart';
import '../../../platform/capture/capture_control_state.dart';
import '../controller/settings_controller.dart';
import '../models/settings_models.dart';

/// Capture status cell: one control that pauses or resumes capture, showing
/// the state glyph and word while the header has room and the action glyph
/// in every stage. While something holds capture back, it opens the cause.
class CaptureHeaderAction extends StatelessWidget {
  const CaptureHeaderAction({
    super.key,
    required this.controller,
    required this.onShowCause,
  });

  final SettingsController controller;

  /// Opens the settings that say why capture is held.
  final VoidCallback onShowCause;

  @override
  Widget build(BuildContext context) {
    final worded = HeaderFit.stageOf(context).showsStatusText;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final capture = controller.capture;
        final state = capture?.controlState ?? CaptureControlState.unavailable;
        final stopped = state == CaptureControlState.stopped;
        final held = state == CaptureControlState.held;
        final problemColor = stopped || held
            ? AppTheme.statusColor(context, AppStatusTone.error)
            : null;
        final onPressed = held
            ? onShowCause
            : capture == null || !controller.canStart(SettingsOperation.capture)
            ? null
            : controller.toggleCapture;
        // The state word follows the action here, so the action leaves it out.
        final actionLabel = held
            ? context.l10n.platformCaptureActionShowCause
            : stopped
            ? context.l10n.platformCaptureActionResume
            : state.actionLabel;
        return AppTooltip(
          tooltip: (context) =>
              TooltipContainer(child: Text('$actionLabel · ${state.label}')),
          child: Button.ghost(
            key: const ValueKey<String>('capture-header-toggle'),
            style: AppTheme.headerStatusCellStyle,
            onPressed: onPressed,
            child: Semantics(
              label: actionLabel,
              value: state.label,
              child: ExcludeSemantics(
                child: SizedBox(
                  height: AppTheme.controlHeight(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HeaderCollapsible(
                        until: HeaderStage.compact,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: AppSpacing.sm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIconFrame(
                                child: Icon(
                                  key: const ValueKey<String>(
                                    'capture-header-state',
                                  ),
                                  switch (state) {
                                    CaptureControlState.running =>
                                      LucideIcons.circleDot,
                                    CaptureControlState.paused =>
                                      LucideIcons.circlePause,
                                    CaptureControlState.held ||
                                    CaptureControlState.stopped =>
                                      LucideIcons.circleAlert,
                                    CaptureControlState.unavailable =>
                                      LucideIcons.circleOff,
                                  },
                                  color: problemColor,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Text(state.label, maxLines: 1),
                            ],
                          ),
                        ),
                      ),
                      // Without the state word the action glyph also reports
                      // a stopped or held capture.
                      AppIconFrame(
                        child: Icon(
                          (stopped || held) && !worded
                              ? LucideIcons.circleAlert
                              : held
                              ? LucideIcons.chevronRight
                              : state.canResume
                              ? LucideIcons.play
                              : LucideIcons.pause,
                          color: worded ? null : problemColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
