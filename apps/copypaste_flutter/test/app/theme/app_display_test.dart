import 'dart:async';

import 'package:copypaste_flutter/app/theme/app_accent.dart';
import 'package:copypaste_flutter/app/theme/app_appearance.dart';
import 'package:copypaste_flutter/app/theme/app_overlays.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/platform/accessibility_display.dart';
import 'package:copypaste_flutter/shared/preference_choice.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

class _FakeDisplayHost implements AccessibilityDisplayHost {
  AccessibilityDisplay value = const AccessibilityDisplay();
  ValueChanged<AccessibilityDisplay>? listener;

  @override
  Future<AccessibilityDisplay> read() async => value;

  @override
  set onChanged(ValueChanged<AccessibilityDisplay>? listener) =>
      this.listener = listener;
}

void main() {
  testWidgets('system display settings reach the app and pick its theme', (
    tester,
  ) async {
    final host = _FakeDisplayHost();
    final appearance = AppAppearance(
      themeMode: PreferenceChoice.memory(
        ThemeMode.light,
        values: ThemeMode.values,
      ),
      accent: PreferenceChoice.memory(
        AppAccent.system,
        values: AppAccent.values,
      ),
      accessibilityDisplay: host,
    );
    addTearDown(appearance.dispose);
    await appearance.start();

    late BuildContext inside;
    await tester.pumpWidget(
      AppTheme.withAppearance(
        appearance,
        (mode, light, dark) => ShadcnApp(
          theme: light,
          darkTheme: dark,
          themeMode: mode,
          builder: AppTheme.builder,
          home: Builder(
            builder: (context) {
              inside = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(MediaQuery.disableAnimationsOf(inside), isFalse);
    expect(MediaQuery.highContrastOf(inside), isFalse);
    expect(
      Theme.of(inside).colorScheme.border,
      AppTheme.light.colorScheme.border,
    );

    host.listener!(
      const AccessibilityDisplay(reduceMotion: true, increaseContrast: true),
    );
    await tester.pumpAndSettle();
    expect(MediaQuery.disableAnimationsOf(inside), isTrue);
    expect(MediaQuery.highContrastOf(inside), isTrue);
    expect(
      Theme.of(inside).colorScheme.border,
      AppTheme.lightHighContrast.colorScheme.border,
    );
  });

  testWidgets('dialogs and drawers open in place when motion is reduced', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: Scaffold(
            child: Builder(
              builder: (value) {
                context = value;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );

    unawaited(
      AppOverlays.showDialog<void>(
        context,
        builder: (context) => const AlertDialog(title: Text('Dialog')),
      ),
    );
    await tester.pump();
    final fade = tester.widget<FadeTransition>(
      find
          .ancestor(
            of: find.text('Dialog'),
            matching: find.byType(FadeTransition),
          )
          .first,
    );
    expect(fade.opacity.value, 1);
    Navigator.of(tester.element(find.text('Dialog'))).pop();
    await tester.pump();
    expect(find.text('Dialog'), findsNothing);

    unawaited(
      showOverlay<void>(
        context,
        AppOverlays.drawerConfiguration(context),
        builder: (context) => const Text('Drawer'),
      ).future,
    );
    await tester.pump();
    expect(find.text('Drawer'), findsOneWidget);
    // Focus moves into the drawer after its first frame, which rebuilds it
    // once more; no time passes, so a running transition would still tick.
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    AppOverlays.dismissDrawer(context);
    await tester.pump();
    await tester.pump();
    expect(find.text('Drawer'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
