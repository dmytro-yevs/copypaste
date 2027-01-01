import 'package:copypaste_flutter/l10n/l10n.dart';

/// Authoritative capture state shared by application and native controls.
enum CaptureControlState {
  unavailable,
  paused,
  running,

  /// Capture is on, but the session or the settings hold every copy back.
  /// Resuming does not help; pausing still works.
  held,
  stopped;

  bool get canResume => this == paused || this == stopped;
  bool get canPause => this == running || this == held;

  String get label => switch (this) {
    unavailable => AppStrings.current.platformCaptureStateUnavailable,
    paused => AppStrings.current.platformCaptureStatePaused,
    running => AppStrings.current.platformCaptureStateRunning,
    held => AppStrings.current.platformCaptureStateHeld,
    stopped => AppStrings.current.platformCaptureStateStopped,
  };

  String get actionLabel => switch (this) {
    unavailable => AppStrings.current.platformCaptureActionUnavailable,
    paused => AppStrings.current.platformCaptureActionResume,
    running || held => AppStrings.current.platformCaptureActionPause,
    stopped => AppStrings.current.platformCaptureActionResumeStopped,
  };
}
