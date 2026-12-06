import 'package:copypaste_flutter/app/navigation/navigation.dart';
import 'package:copypaste_flutter/app/shell/shell.dart';
import 'package:copypaste_flutter/app/theme/app_overlays.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/platform/macos/macos_menu_commands.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  const channel = MethodChannel('test/menu_commands');

  testWidgets(
    'menu bar commands navigate, wait behind a dialog, and get state',
    (tester) async {
      final updates = <Object?>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'update') updates.add(call.arguments);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      Future<void> choose(String command) async {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall('perform', command)),
          (_) {},
        );
        await tester.pumpAndSettle();
      }

      final navigation = AppNavigationController();
      addTearDown(navigation.dispose);
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: AppMenuCommands(
            navigation: navigation,
            menu: const MacosMenuCommands(channel: channel),
            child: AppShell(
              controller: navigation,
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
      expect(updates, [
        {'capture': 'unavailable', 'transform': false, 'newClip': false},
      ]);

      await choose('devices');
      expect(navigation.selectedDestination, AppDestination.devices);

      AppOverlays.showDialog<void>(
        tester.element(find.byType(AppShell)),
        builder: (context) => const Text('Modal'),
      ).ignore();
      await tester.pumpAndSettle();
      await choose('settings');
      expect(navigation.selectedDestination, AppDestination.devices);
      Navigator.of(tester.element(find.text('Modal'))).pop();
      await tester.pumpAndSettle();

      await choose('keyboardShortcuts');
      expect(find.byKey(const ValueKey('keyboard-shortcuts')), findsOneWidget);
    },
    variant: const TargetPlatformVariant({TargetPlatform.macOS}),
  );
}
