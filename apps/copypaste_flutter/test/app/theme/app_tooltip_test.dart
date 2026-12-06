import 'dart:async';
import 'dart:ui' as ui;

import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_overlays.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tooltip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../support/focus_traversal.dart';

void main() {
  Future<void> pumpTooltip(WidgetTester tester, Widget anchor) async {
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: (context, child) => AppTheme.builder(context, child!),
        home: Scaffold(
          child: Center(
            child: AppTooltip(
              tooltip: (context) => const TooltipContainer(child: Text('Hint')),
              child: anchor,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<TestGesture> addMouse(WidgetTester tester) async {
    final pointer = await tester.createGesture(
      kind: ui.PointerDeviceKind.mouse,
    );
    addTearDown(pointer.removePointer);
    await pointer.addPointer(location: Offset.zero);
    return pointer;
  }

  /// Waits out the opening delay and whatever the tooltip animates.
  Future<void> rest(WidgetTester tester) async {
    await tester.pump(AppMotion.tooltipDelay);
    await tester.pumpAndSettle();
  }

  testWidgets('an open tooltip schedules no frames', (tester) async {
    await pumpTooltip(tester, const Text('Anchor'));
    final pointer = await addMouse(tester);
    await pointer.moveTo(tester.getCenter(find.text('Anchor')));
    await tester.pump();
    expect(find.text('Hint'), findsNothing);

    await tester.pump(AppMotion.tooltipDelay);
    // A tooltip that polled its anchor on every frame would never settle.
    await tester.pumpAndSettle();
    expect(find.text('Hint'), findsOneWidget);
    expect(tester.binding.transientCallbackCount, 0);

    await pointer.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('Hint'), findsNothing);
    // The touch presentation stays open until a tap elsewhere.
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a pressed control shows no tooltip until the pointer returns', (
    tester,
  ) async {
    var presses = 0;
    await pumpTooltip(
      tester,
      Button.primary(onPressed: () => presses++, child: const Text('Anchor')),
    );
    final pointer = await addMouse(tester);
    final anchor = tester.getCenter(find.text('Anchor'));

    await pointer.moveTo(anchor);
    await tester.pump(AppMotion.tooltipDelay ~/ 2);
    await pointer.down(anchor);
    await pointer.up();
    await rest(tester);
    expect(presses, 1);
    expect(find.text('Hint'), findsNothing);

    // An overlay that covers and uncovers the control moves no pointer.
    unawaited(
      AppOverlays.showDialog<void>(
        tester.element(find.text('Anchor')),
        builder: (context) => const AlertDialog(title: Text('Cover')),
      ),
    );
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Cover'))).pop();
    await tester.pumpAndSettle();
    await rest(tester);
    expect(find.text('Cover'), findsNothing);
    expect(find.text('Hint'), findsNothing);

    await pointer.moveTo(Offset.zero);
    await pointer.moveTo(anchor);
    await rest(tester);
    expect(find.text('Hint'), findsOneWidget);

    await pointer.down(anchor);
    await pointer.up();
    await rest(tester);
    expect(presses, 2);
    expect(find.text('Hint'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a key that activates the control closes its tooltip', (
    tester,
  ) async {
    var activations = 0;
    await pumpTooltip(
      tester,
      Button.primary(
        onPressed: () => activations++,
        child: const Text('Anchor'),
      ),
    );
    final pointer = await addMouse(tester);
    await pointer.moveTo(tester.getCenter(find.text('Anchor')));
    await rest(tester);
    expect(find.text('Hint'), findsOneWidget);

    Focus.of(tester.element(find.text('Anchor'))).requestFocus();
    await tester.pump();
    expect(focusInside(tester, find.byType(AppTooltip)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await rest(tester);
    expect(activations, 1);
    expect(find.text('Hint'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('keyboard focus opens the tooltip and Escape closes it', (
    tester,
  ) async {
    await pumpTooltip(
      tester,
      Button.primary(onPressed: () {}, child: const Text('Anchor')),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(focusInside(tester, find.byType(AppTooltip)), isTrue);
    expect(find.text('Hint'), findsNothing);

    await rest(tester);
    expect(find.text('Hint'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Hint'), findsNothing);
    expect(focusInside(tester, find.byType(AppTooltip)), isTrue);

    // Leaving and coming back by keyboard shows it again; blur closes it.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await rest(tester);
    expect(find.text('Hint'), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.text('Hint'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('the pointer can move onto an open tooltip', (tester) async {
    await pumpTooltip(tester, const Text('Anchor'));
    final pointer = await addMouse(tester);
    await pointer.moveTo(tester.getCenter(find.text('Anchor')));
    await rest(tester);
    expect(find.text('Hint'), findsOneWidget);

    await pointer.moveTo(tester.getCenter(find.text('Hint')));
    await tester.pumpAndSettle();
    expect(find.text('Hint'), findsOneWidget);

    await pointer.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('Hint'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
