import 'package:shadcn_flutter/shadcn_flutter.dart';

enum AppStatusTone { muted, info, success, warning, error }

abstract final class AppStatusColor {
  static const warningLight = Color(0xFFB45309);
  static const warningDark = Color(0xFFFBBF24);
  static const infoLight = Color(0xFF2563EB);
  static const infoDark = Color(0xFF60A5FA);
  static const successLight = Color(0xFF15803D);
  static const successDark = Color(0xFF4ADE80);
}

/// Shared layout and icon sizing tokens for CopyPaste UI.
///
/// Values follow a compact 4px rhythm so every supported platform uses the
/// same visual cadence.
abstract final class AppSpacing {
  static const double zero = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 40;
  static const double massive = 48;
  static const double navigationIconLabelGap = 1 / 3;
  static const double navigationShadowBlur = 8 / 3;
  static const double navigationShadowOffset = 0.85;
}

/// Standard Lucide icon sizes for CopyPaste UI.
abstract final class AppIconSize {
  static const double statusIndicator = 8;
  static const double xs = 12;
  static const double sm = 16;
  static const double md = 20;
  static const double lg = 24;
  static const double xl = 32;
  static const double state = 48;
  static const double hero = 64;
}

/// Shared corner radii for CopyPaste UI.
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double navigation = 28;
  static const double full = 999;
}

/// Standard interactive control heights for CopyPaste UI.
abstract final class AppControlSize {
  static const double compact = 32;
  static const double regular = 36;
  static const double large = 40;
  static const double touch = 48;
  static const double navigation = 56;

  /// One key of an in-app text keypad, such as a template fill-in form.
  static const double keypadKey = touch;
  static const double navigationLabelHeight =
      touch -
      AppSpacing.xs * 2 -
      AppIconSize.lg -
      AppSpacing.navigationIconLabelGap;
}

/// Shared compact metadata and desktop menu typography.
abstract final class AppTypographySize {
  static const double historyMetadata = 12;
  static const double captionLetterSpacing = 0.6;
  static const double codeLetterSpacing = 6;
  static const double menu = 13;
  static const double menuMetadata = menu - 2;
  static const double inspectorMetadata = 10;
  static const double inspectorCompactMetadata = menuMetadata - 2;
  static const double navigation = 12;
  static const double navigationCompact = 10;
}

/// Shared dimensions for application layouts.
abstract final class AppLayoutSize {
  static const double deviceCardInlinePingMinWidth = 288;
  static const double inspectorLabelMaxWidth = 160;
  static const double inspectorLabelWidthFactor = 1 / 3;
  static const double historySearchMinWidth = 160;
  static const double onboardingContentMaxWidth = 440;
  static const double marketplaceCardMinWidth = 280;
  static const double quickPasteMenuWidth = 448;
  static const double quickPasteTransferStatusWidth = 64;
  static const double quickPasteInspectorWidth = 360;
  static const double transformPaletteWidth = 640;
  static const double settingsStackedControlWidth = 420;

  /// Room the sync details keep for activity below a long device list.
  static const double syncActivityMinHeight = 240;
  static const double settingsNavigationWidth = 240;
  static const double settingsContentMaxWidth = 900;
  static const double mobileNavigationMaxWidth = 328;
}

/// Dimensions of the step indicator of a multi-step operation.
abstract final class AppStepSize {
  /// Diameter of one step marker.
  static const double marker = AppIconSize.sm;

  /// Check or cross inside a finished or failed marker.
  static const double markerIcon = 10;

  /// Dot inside the marker of the current step.
  static const double currentDot = 6;

  /// Outline of the current and upcoming markers.
  static const double markerBorder = 1.5;

  /// Thickness of the line that joins two markers.
  static const double connector = 2;
}

/// Shared dimensions for application-owned overlays.
abstract final class AppOverlaySize {
  /// Share of the window a preview fills at most.
  static const double previewFactor = 0.8;

  static const double selectMaxHeight = 240;
  static const double dialogMaxWidth = 480;
  static const double compactEditorMaxWidth = 320;
  static const double compactEditorMinWidth = 240;
  static const double dialogActionMinWidth = 160;
  static const double dialogContentHeightFactor = 0.5;
  static const double drawerHeightFactor = 0.86;
  static const double drawerPanelWidth = 480;

  /// Smallest height of a multi-line body field in an editor drawer.
  static const double editorBodyMinHeight = 160;

  /// Widest editor drawer; wide windows show its body and preview side by
  /// side from [editorSideBySideMinWidth].
  static const double editorPanelMaxWidth = 880;
  static const double editorSideBySideMinWidth = 640;

  /// Every toast takes this width, clamped on narrower windows, so a short
  /// toast keeps to the window edge instead of shrinking to its text.
  static const double toastWidth = 360;
  static const double dragHandleWidth = 36;
  static const double dragHandleHeight = 4;
}
