import 'package:copypaste_flutter/features/quick_access/models/quick_access_capture_tier.dart';
import 'package:copypaste_flutter/platform/android/android_quick_access_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

AndroidQuickAccessState _state({
  bool backgroundCapture = false,
  bool accessibilityCapture = false,
  bool keyboardEnabled = false,
  bool keyboardSelected = false,
}) => AndroidQuickAccessState(
  keyboardEnabled: keyboardEnabled,
  keyboardSelected: keyboardSelected,
  backgroundCapture: backgroundCapture,
  accessibilityCapture: accessibilityCapture,
  tileRequestSupported: false,
  widgetPinSupported: false,
  widgetCount: 0,
  panelOptions: const {},
);

void main() {
  test('running capture through CopyPaste Access is its own tier', () {
    expect(
      QuickAccessCaptureTier.of(
        _state(backgroundCapture: true, accessibilityCapture: true),
      ),
      QuickAccessCaptureTier.accessibility,
    );
    // ADB, Shizuku and polling stay the full tier.
    expect(
      QuickAccessCaptureTier.of(_state(backgroundCapture: true)),
      QuickAccessCaptureTier.full,
    );
  });

  test(
    'a selected but stopped Accessibility method falls back to the keyboard tiers',
    () {
      expect(
        QuickAccessCaptureTier.of(
          _state(accessibilityCapture: true, keyboardEnabled: true),
        ),
        QuickAccessCaptureTier.panelCatchUp,
      );
      expect(
        QuickAccessCaptureTier.of(_state(accessibilityCapture: true)),
        QuickAccessCaptureTier.manual,
      );
    },
  );
}
