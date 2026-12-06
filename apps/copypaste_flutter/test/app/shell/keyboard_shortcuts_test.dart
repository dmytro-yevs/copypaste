import 'package:copypaste_flutter/app/navigation/navigation.dart';
import 'package:copypaste_flutter/app/shell/shell.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets(
    'no key combination does two things in one part of the app',
    (tester) async {
      for (final group in appShortcutGroups(AppStrings.current)) {
        final seen = <String>{};
        for (final shortcut in group.shortcuts) {
          for (final keys in shortcut.combinations) {
            final combination = keys.map((key) => key.keyId).join('+');
            expect(
              seen.add(combination),
              isTrue,
              reason: '${group.title}: ${shortcut.label}',
            );
          }
        }
      }
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'F1 and the command key with slash open the reference',
    (tester) async {
      final navigation = AppNavigationController();
      addTearDown(navigation.dispose);
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: Builder(
            builder: (context) => AppShell(
              controller: navigation,
              onShowKeyboardShortcuts: () => showKeyboardShortcuts(context),
              destinations: const {
                AppDestination.history: SizedBox.expand(),
                AppDestination.devices: SizedBox.expand(),
                AppDestination.settings: SizedBox.expand(),
              },
            ),
          ),
        ),
      );
      await tester.pump();
      final reference = find.byKey(const ValueKey('keyboard-shortcuts'));

      await tester.sendKeyEvent(LogicalKeyboardKey.f1);
      await tester.pumpAndSettle();
      expect(reference, findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('keyboard-shortcuts-close')));
      await tester.pumpAndSettle();
      expect(reference, findsNothing);

      final modifier = defaultTargetPlatform == TargetPlatform.macOS
          ? LogicalKeyboardKey.metaLeft
          : LogicalKeyboardKey.controlLeft;
      await tester.sendKeyDownEvent(modifier);
      await tester.sendKeyEvent(LogicalKeyboardKey.slash);
      await tester.sendKeyUpEvent(modifier);
      await tester.pumpAndSettle();
      expect(reference, findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.macOS,
      TargetPlatform.linux,
    }),
  );
}
