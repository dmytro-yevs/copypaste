import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/features/app_lock/controller/app_lock_controller.dart';
import 'package:copypaste_flutter/features/app_lock/repository/app_lock_repository.dart';
import 'package:copypaste_flutter/features/app_lock/view/app_lock_gate.dart';
import 'package:copypaste_flutter/features/settings/models/settings_models.dart';
import 'package:copypaste_flutter/l10n/l10n.dart';
import 'package:copypaste_flutter/platform/security/device_authenticator.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets('the lock screen covers the window with the theme background', (
    tester,
  ) async {
    final controller = AppLockController(
      repository: _LockedRepository(),
      authenticator: MethodChannelDeviceAuthenticator(),
      visible: ValueNotifier(true),
    );
    addTearDown(controller.dispose);
    const secret = Color(0xFFFF0000);
    final boundary = GlobalKey();
    final theme = AppTheme.light;
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundary,
        child: ShadcnApp(
          theme: theme,
          localizationsDelegates: AppLocalization.delegates,
          supportedLocales: AppLocalization.supportedLocales,
          builder: (context, child) =>
              AppLockGate(controller: controller, child: child!),
          home: const ColoredBox(color: secret),
        ),
      ),
    );
    Future<Color> corner() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = await tester.runAsync(() async {
        final image = await render.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data!;
      });
      return Color.fromARGB(
        bytes!.getUint8(3),
        bytes.getUint8(0),
        bytes.getUint8(1),
        bytes.getUint8(2),
      );
    }

    // While the lock is still being read, and once it holds.
    expect(await corner(), theme.colorScheme.background);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('app-lock')), findsOneWidget);
    expect(await corner(), theme.colorScheme.background);
  });
}

class _LockedRepository implements AppLockRepository {
  @override
  Future<AppLock> mode() async => AppLock.immediately;
  @override
  Future<bool> locked() async => true;
  @override
  Future<bool> unlock() async => false;
  @override
  Future<void> activity() async {}
  @override
  Future<void> lock() async {}
  @override
  Stream<void> changes() => const Stream.empty();
}
