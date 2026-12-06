import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_toast.dart';
import 'package:copypaste_flutter/shared/failure_toasts.dart';
import 'package:copypaste_flutter/shared/recent_problems.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  late List<String> announced;

  setUp(() {
    announced = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
          message,
        ) async {
          final event = message! as Map<Object?, Object?>;
          if (event['type'] == 'announce') {
            final data = event['data']! as Map<Object?, Object?>;
            announced.add(data['message']! as String);
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        );
  });

  /// Pumps an application and returns a context inside it; [wrap] puts a
  /// widget around that context.
  Future<BuildContext> pumpApp(
    WidgetTester tester, {
    Widget Function(Widget child)? wrap,
  }) async {
    late BuildContext context;
    final content = Builder(
      builder: (value) {
        context = value;
        return const SizedBox.shrink();
      },
    );
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Scaffold(child: wrap?.call(content) ?? content),
      ),
    );
    return context;
  }

  final liveRegions = find.descendant(
    of: find.byType(AppToast),
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.liveRegion == true,
    ),
  );

  testWidgets('a toast is announced as it appears', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(supportsAnnounce: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final context = await pumpApp(tester);

    AppToast.show(context, title: 'Copied');
    AppToast.show(
      context,
      title: 'Action failed',
      message: 'The clip is gone.',
      tone: AppToastTone.error,
    );
    await tester.pumpAndSettle();

    expect(announced, ['Copied', 'Action failed\nThe clip is gone.']);
    // The announcement is not repeated by a live region.
    expect(liveRegions, findsNothing);

    await tester.pump(AppMotion.toastFailureHold);
    await tester.pumpAndSettle();
  });

  testWidgets('a failure stays in the recent problems after its toast', (
    tester,
  ) async {
    RecentProblems.instance.clear();
    addTearDown(RecentProblems.instance.clear);
    final context = await pumpApp(tester);

    AppToast.show(context, title: 'Copied');
    AppToast.show(
      context,
      title: 'Export failed',
      message: 'The folder is read-only.',
      tone: AppToastTone.error,
    );
    // The hold starts once the toasts are shown.
    await tester.pump();
    await tester.pump(AppMotion.toastFailureHold);
    await tester.pumpAndSettle();

    expect(find.byType(AppToast), findsNothing);
    expect(
      RecentProblems.instance.entries.map(
        (entry) => (entry.title, entry.message),
      ),
      [('Export failed', 'The folder is read-only.')],
    );
  });

  testWidgets('a toast is a live region where announcements are discouraged', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final context = await pumpApp(tester);

    AppToast.show(context, title: 'Copied');
    await tester.pumpAndSettle();

    expect(announced, isEmpty);
    expect(liveRegions, findsOneWidget);

    await tester.pump(AppMotion.toastHold);
    await tester.pumpAndSettle();
  });

  testWidgets('a failure stays on screen longer than other toasts', (
    tester,
  ) async {
    final failure = ValueNotifier<String?>(null);
    addTearDown(failure.dispose);
    final context = await pumpApp(
      tester,
      wrap: (child) => FailureToasts(
        listenable: failure,
        failure: () => failure.value,
        title: (context) => 'Paste failed',
        child: child,
      ),
    );

    AppToast.show(context, title: 'Copied');
    failure.value = 'The clip is gone.';
    await tester.pumpAndSettle();
    expect(find.text('Copied'), findsOneWidget);
    expect(find.text('The clip is gone.'), findsOneWidget);

    await tester.pump(AppMotion.toastHold);
    await tester.pumpAndSettle();
    expect(find.text('Copied'), findsNothing);
    expect(find.text('The clip is gone.'), findsOneWidget);

    await tester.pump(AppMotion.toastFailureHold - AppMotion.toastHold);
    await tester.pumpAndSettle();
    expect(find.text('The clip is gone.'), findsNothing);
  });
}
