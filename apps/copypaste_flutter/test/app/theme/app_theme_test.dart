import 'dart:io';

import 'package:copypaste_flutter/app/theme/app_filter_indicator.dart';
import 'package:copypaste_flutter/app/theme/app_motion.dart';
import 'package:copypaste_flutter/app/theme/app_overlays.dart';
import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:copypaste_flutter/app/theme/app_tokens.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

void main() {
  testWidgets(
    'mixed controls share a height at normal and enlarged text sizes',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1600, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final scale in [1.0, 1.5, 2.0]) {
        await tester.pumpWidget(
          ShadcnApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Builder(
                builder: (context) => AppTheme.builder(context, child),
              ),
            ),
            home: Scaffold(
              child: Row(
                children: [
                  Button.primary(
                    key: const ValueKey('text-control'),
                    onPressed: () {},
                    child: const Text('Copy'),
                  ),
                  Button.secondary(
                    key: const ValueKey('icon-control'),
                    style: AppTheme.controlButtonStyle(
                      const ButtonStyle.secondaryIcon(),
                    ),
                    onPressed: () {},
                    child: const Icon(LucideIcons.scanText),
                  ),
                  Button.primary(
                    key: const ValueKey('primary-icon-control'),
                    style: AppTheme.controlButtonStyle(
                      const ButtonStyle.primaryIcon(),
                    ),
                    onPressed: () {},
                    child: const Icon(LucideIcons.plus),
                  ),
                  const SizedBox(
                    width: 240,
                    child: TextField(
                      key: ValueKey('input-control'),
                      placeholder: Text('Search'),
                    ),
                  ),
                  Select<String>(
                    key: const ValueKey('select-control'),
                    value: 'All',
                    onChanged: (_) {},
                    itemBuilder: (context, value) => Text(value),
                    popup: const SelectPopup<String>.noVirtualization(
                      items: SelectItemList(
                        children: [
                          SelectItemButton(value: 'All', child: Text('All')),
                        ],
                      ),
                    ).call,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final height = tester
            .getSize(find.byKey(const ValueKey('text-control')))
            .height;
        for (final key in [
          'icon-control',
          'primary-icon-control',
          'input-control',
          'select-control',
        ]) {
          expect(
            tester.getSize(find.byKey(ValueKey(key))).height,
            closeTo(height, 0.01),
            reason: '$key at text scale $scale',
          );
        }
        for (final key in ['icon-control', 'primary-icon-control']) {
          final size = tester.getSize(find.byKey(ValueKey(key)));
          expect(
            size.width,
            closeTo(size.height, 0.01),
            reason: '$key must stay square at text scale $scale',
          );
        }
        expect(tester.takeException(), isNull);
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'icon button variants stay square at enlarged text sizes',
    (tester) async {
      for (final scale in [1.0, 2.0]) {
        final styles = <AbstractButtonStyle>[
          for (final style in const [
            ButtonStyle.primaryIcon(),
            ButtonStyle.secondaryIcon(),
            ButtonStyle.outlineIcon(),
            ButtonStyle.ghostIcon(),
            ButtonStyle.destructiveIcon(),
          ])
            AppTheme.controlButtonStyle(style),
          const ButtonStyle.secondaryIcon(density: ButtonDensity.iconDense),
          const ButtonStyle.destructiveIcon(density: ButtonDensity.iconDense),
          AppTheme.navigationIconButtonStyle,
          AppTheme.historyToolbarIconStyle,
          AppTheme.historyToolbarDestructiveIconStyle,
          AppTheme.inputFeatureButtonStyle,
          AppTheme.historyDragHandleStyle(dragging: false, touch: true),
          AppTheme.historyDragHandleStyle(dragging: false, touch: false),
        ];
        await tester.pumpWidget(
          ShadcnApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: Builder(
                builder: (context) => AppTheme.builder(context, child),
              ),
            ),
            home: Scaffold(
              child: Wrap(
                children: [
                  for (var index = 0; index < styles.length; index++)
                    Button(
                      key: ValueKey('square-icon-$index'),
                      style: styles[index],
                      onPressed: () {},
                      child: const Icon(LucideIcons.plus),
                    ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (var index = 0; index < styles.length; index++) {
          final size = tester.getSize(
            find.byKey(ValueKey('square-icon-$index')),
          );
          expect(
            size.width,
            closeTo(size.height, 0.01),
            reason: 'Icon style $index must stay square at text scale $scale',
          );
        }
        expect(tester.takeException(), isNull);
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  test('uses one system light and dark shadcn theme', () {
    expect(AppTheme.mode, ThemeMode.system);
    expect(AppTheme.light.colorScheme.brightness, Brightness.light);
    expect(AppTheme.dark.colorScheme.brightness, Brightness.dark);
  });

  test('uses the shared surface palette', () {
    final light = AppTheme.light.colorScheme;
    final dark = AppTheme.dark.colorScheme;

    expect(light.background, const Color(0xFFFFFFFF));
    expect(light.foreground, const Color(0xFF1A1C1F));
    expect(light.card, const Color(0xFFFFFFFF));
    expect(light.secondary, AppTheme.lightSidebarSurface);
    expect(light.muted, AppTheme.lightShellSurface);
    expect(light.accent, const Color(0xFFEDEDED));
    expect(AppTheme.navigationAccent, const Color(0xFF0285FF));
    expect(light.primary, const Color(0xFF1A1C1F));
    expect(light.mutedForeground, const Color(0xFF5D5D5D));
    expect(dark.background, const Color(0xFF181818));
    expect(dark.foreground, const Color(0xFFDFDFDF));
    expect(dark.card, const Color(0xFF181818));
    expect(dark.popover, AppTheme.darkShellSurface);
    expect(dark.secondary, AppTheme.darkSidebarSurface);
    expect(dark.muted, AppTheme.darkShellSurface);
    expect(dark.accent, const Color(0xFF282828));
    expect(dark.primary, const Color(0xFFDFDFDF));
    expect(dark.primaryForeground, const Color(0xFF181818));
    expect(dark.chart1, const Color(0xFFFA423E));
    expect(dark.chart2, const Color(0xFF04B84C));
    expect(dark.chart3, const Color(0xFFFB6A22));
    expect(dark.chart4, const Color(0xFF924FF7));
  });

  test('the keyboard focus ring reads on every surface', () {
    for (final colors in [
      AppTheme.light.colorScheme,
      AppTheme.dark.colorScheme,
    ]) {
      for (final surface in [
        colors.background,
        colors.card,
        colors.popover,
        colors.secondary,
        colors.muted,
        colors.accent,
      ]) {
        // The library paints the ring at half opacity over its surroundings.
        final ring = Color.alphaBlend(colors.ring.scaleAlpha(0.5), surface);
        expect(
          _contrast(ring, surface),
          greaterThanOrEqualTo(3),
          reason: '${colors.brightness} ring on $surface',
        );
      }
    }
  });

  test('keeps normal text color pairs at WCAG AA contrast', () {
    final light = AppTheme.light.colorScheme;
    final dark = AppTheme.dark.colorScheme;

    expect(_contrast(light.primary, light.primaryForeground), greaterThan(4.5));
    expect(_contrast(light.muted, light.mutedForeground), greaterThan(4.5));
    expect(_contrast(dark.primary, dark.primaryForeground), greaterThan(4.5));
    expect(_contrast(dark.muted, dark.mutedForeground), greaterThan(4.5));
  });

  test('dark destructive text and icons keep WCAG AA contrast', () {
    final light = AppTheme.light.colorScheme;
    final dark = AppTheme.dark.colorScheme;
    for (final surface in [
      dark.background,
      dark.card,
      dark.popover,
      dark.secondary,
      dark.muted,
      dark.accent,
      dark.input,
    ]) {
      expect(
        _contrast(dark.destructive, surface),
        greaterThanOrEqualTo(4.5),
        reason: 'destructive on $surface',
      );
    }
    // The dark red is the light scheme's red, only lighter.
    expect(
      HSLColor.fromColor(dark.destructive).hue,
      closeTo(HSLColor.fromColor(light.destructive).hue, 1),
    );
  });

  testWidgets('key hints use the platform legends', (tester) async {
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: KeyboardDisplay.fromActivator(
          activator: const SingleActivator(
            LogicalKeyboardKey.backspace,
            meta: true,
            shift: true,
          ),
        ),
      ),
    );

    expect(find.text('⌘'), findsOneWidget);
    expect(find.text('⇧'), findsOneWidget);
    expect(find.text('⌫'), findsOneWidget);
    expect(find.text('Shift'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('filled destructive buttons keep WCAG AA contrast', (
    tester,
  ) async {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      late BuildContext context;
      await tester.pumpWidget(
        ShadcnApp(
          // A new application per mode skips the animated theme change.
          key: ValueKey<ThemeMode>(mode),
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          builder: AppTheme.builder,
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      final colors = Theme.of(context).colorScheme;
      expect(
        colors.brightness,
        mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
      );
      for (final style in <AbstractButtonStyle>[
        const ButtonStyle.destructive(),
        const ButtonStyle.destructiveIcon(),
        AppTheme.dialogButtonStyle(const ButtonStyle.destructive()),
      ]) {
        for (final states in <Set<WidgetState>>[
          const {},
          const {WidgetState.hovered},
          const {WidgetState.focused},
          const {WidgetState.pressed},
        ]) {
          final fill =
              (style.decoration(context, states) as BoxDecoration).color!;
          for (final surface in [
            colors.background,
            colors.card,
            colors.popover,
            colors.secondary,
            colors.muted,
          ]) {
            final painted = Color.alphaBlend(fill, surface);
            for (final foreground in [
              style.textStyle(context, states).color!,
              style.iconTheme(context, states).color!,
            ]) {
              expect(
                _contrast(foreground, painted),
                greaterThanOrEqualTo(4.5),
                reason: '$mode $states on $surface',
              );
            }
          }
        }
      }
    }
  });

  testWidgets('a disabled primary button drops its active fill', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Builder(
          builder: (value) {
            context = value;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    final colors = Theme.of(context).colorScheme;
    const style = ButtonStyle.primary();
    const disabled = {WidgetState.disabled};
    expect(
      (style.decoration(context, const {}) as BoxDecoration).color,
      colors.primary,
    );
    expect(
      (style.decoration(context, disabled) as BoxDecoration).color,
      colors.muted,
    );
    expect(style.textStyle(context, disabled).color, colors.mutedForeground);
    expect(style.iconTheme(context, disabled).color, colors.mutedForeground);
  });

  test('uses native compact typography and standardized icon sizes', () {
    final typography = AppTheme.light.typography;
    final icons = AppTheme.light.iconTheme;

    expect(typography.sans.fontFamily, isNull);
    expect(typography.base.fontSize, 14);
    expect(typography.h1.fontSize, 24);
    expect(typography.h1.fontWeight, FontWeight.w600);
    expect(AppIconSize.xs, 12);
    expect(AppIconSize.sm, 16);
    expect(AppIconSize.md, 20);
    expect(AppIconSize.lg, 24);
    expect(AppIconSize.xl, 32);
    expect(AppIconSize.state, 48);
    expect(AppIconSize.hero, 64);
    expect(icons.xSmall.size, AppIconSize.xs);
    expect(icons.small.size, AppIconSize.sm);
    expect(icons.medium.size, AppIconSize.md);
    expect(icons.large.size, AppIconSize.lg);
    expect(icons.xLarge.size, AppIconSize.xl);
    expect(icons.x3Large.size, AppIconSize.state);
    expect(icons.x4Large.size, AppIconSize.hero);
  });

  testWidgets(
    'centers text line leading and button icons on every platform',
    (tester) async {
      await tester.pumpWidget(
        ShadcnApp(
          theme: AppTheme.light,
          builder: AppTheme.builder,
          home: Scaffold(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Shared label'),
                  Button.primary(
                    onPressed: () {},
                    leading: const Icon(LucideIcons.copy),
                    child: const Text('Copy label'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final labelStyle = DefaultTextStyle.of(
        tester.element(find.text('Shared label')),
      ).style;
      expect(labelStyle.leadingDistribution, TextLeadingDistribution.even);
      final buttonText = find.text('Copy label');
      final icon = find.byIcon(LucideIcons.copy);
      expect(
        tester.getRect(buttonText).center.dy,
        closeTo(tester.getRect(icon).center.dy, 0.01),
      );
      expect(
        DefaultTextStyle.of(
          tester.element(buttonText),
        ).style.leadingDistribution,
        TextLeadingDistribution.even,
      );
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  test('exposes the shared spacing, radius, and compact density contract', () {
    expect(AppSpacing.zero, 0);
    expect(AppSpacing.xxs, 2);
    expect(AppSpacing.xs, 4);
    expect(AppSpacing.sm, 8);
    expect(AppSpacing.md, 12);
    expect(AppSpacing.lg, 16);
    expect(AppSpacing.xl, 20);
    expect(AppSpacing.xxl, 24);
    expect(AppSpacing.xxxl, 32);
    expect(AppSpacing.huge, 40);
    expect(AppSpacing.massive, 48);
    expect(AppRadius.xs, 4);
    expect(AppRadius.sm, 6);
    expect(AppRadius.md, 8);
    expect(AppRadius.lg, 12);
    expect(AppRadius.xl, 16);
    expect(AppRadius.full, 999);
    expect(AppControlSize.compact, 32);
    expect(AppControlSize.regular, 36);
    expect(AppControlSize.large, 40);
    expect(AppControlSize.touch, 48);
    expect(AppOverlaySize.dialogMaxWidth, 480);
    expect(AppOverlaySize.drawerHeightFactor, 0.86);
    expect(AppOverlaySize.toastWidth, 360);
    expect(AppOverlaySize.dragHandleWidth, 36);
    expect(AppOverlaySize.dragHandleHeight, 4);
    expect(AppTheme.light.radius, 8 / 9);
    expect(AppTheme.light.radiusMd, AppRadius.md);
    expect(AppTheme.light.density.baseContainerPadding, AppSpacing.lg);
    expect(AppTheme.light.density.baseGap, AppSpacing.xs);
    expect(AppTheme.light.density.baseContentPadding, AppSpacing.md);
  });

  testWidgets('installs shared component themes for every state', (
    tester,
  ) async {
    TextFieldTheme? textFieldTheme;
    SelectTheme? selectTheme;
    InputOTPTheme? inputOtpTheme;
    TooltipTheme? tooltipTheme;
    DrawerTheme? drawerTheme;
    ToastTheme? toastTheme;
    PrimaryButtonTheme? primaryButtonTheme;
    SecondaryButtonTheme? secondaryButtonTheme;
    OutlineButtonTheme? outlineButtonTheme;
    GhostButtonTheme? ghostButtonTheme;
    LinkButtonTheme? linkButtonTheme;
    TextButtonTheme? textButtonTheme;
    DestructiveButtonTheme? destructiveButtonTheme;
    FixedButtonTheme? fixedButtonTheme;
    MenuButtonTheme? menuButtonTheme;
    MenubarButtonTheme? menubarButtonTheme;
    MutedButtonTheme? mutedButtonTheme;
    CardButtonTheme? cardButtonTheme;
    CardTheme? cardTheme;
    late BuildContext themedContext;

    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        builder: AppTheme.builder,
        home: Builder(
          builder: (context) {
            themedContext = context;
            textFieldTheme = ComponentTheme.maybeOf<TextFieldTheme>(context);
            selectTheme = ComponentTheme.maybeOf<SelectTheme>(context);
            inputOtpTheme = ComponentTheme.maybeOf<InputOTPTheme>(context);
            tooltipTheme = ComponentTheme.maybeOf<TooltipTheme>(context);
            drawerTheme = ComponentTheme.maybeOf<DrawerTheme>(context);
            toastTheme = ComponentTheme.maybeOf<ToastTheme>(context);
            primaryButtonTheme = ComponentTheme.maybeOf<PrimaryButtonTheme>(
              context,
            );
            secondaryButtonTheme = ComponentTheme.maybeOf<SecondaryButtonTheme>(
              context,
            );
            outlineButtonTheme = ComponentTheme.maybeOf<OutlineButtonTheme>(
              context,
            );
            ghostButtonTheme = ComponentTheme.maybeOf<GhostButtonTheme>(
              context,
            );
            linkButtonTheme = ComponentTheme.maybeOf<LinkButtonTheme>(context);
            textButtonTheme = ComponentTheme.maybeOf<TextButtonTheme>(context);
            destructiveButtonTheme =
                ComponentTheme.maybeOf<DestructiveButtonTheme>(context);
            fixedButtonTheme = ComponentTheme.maybeOf<FixedButtonTheme>(
              context,
            );
            menuButtonTheme = ComponentTheme.maybeOf<MenuButtonTheme>(context);
            menubarButtonTheme = ComponentTheme.maybeOf<MenubarButtonTheme>(
              context,
            );
            mutedButtonTheme = ComponentTheme.maybeOf<MutedButtonTheme>(
              context,
            );
            cardButtonTheme = ComponentTheme.maybeOf<CardButtonTheme>(context);
            cardTheme = ComponentTheme.maybeOf<CardTheme>(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(textFieldTheme?.filled, isTrue);
    expect(textFieldTheme?.border?.top.style, BorderStyle.none);
    for (final states in <Set<WidgetState>>[
      const {},
      const {WidgetState.hovered},
      const {WidgetState.focused},
      const {WidgetState.pressed},
    ]) {
      final decoration =
          selectTheme!.decoration!(themedContext, states, const BoxDecoration())
              as BoxDecoration;
      expect(decoration.border?.top.style, BorderStyle.none);
    }
    expect(inputOtpTheme?.spacing, AppSpacing.sm);
    expect(inputOtpTheme?.height, AppControlSize.regular);
    expect(selectTheme?.adaptiveOverlay, isFalse);
    final selectOverlay =
        selectTheme?.overlayConfiguration as PopoverConfiguration?;
    expect(selectOverlay?.alignment, Alignment.topLeft);
    expect(selectOverlay?.anchorAlignment, Alignment.bottomLeft);
    expect(selectOverlay?.offset, const Offset(0, AppSpacing.xs));
    expect(selectOverlay?.widthConstraint, PopoverConstraint.anchorMinSize);
    expect(drawerTheme?.barrierColor, AppOverlays.scrimColor);
    expect(drawerTheme?.surfaceOpacity, 1);
    expect(drawerTheme?.surfaceBlur, 0);
    expect(drawerTheme?.showDragHandle, isTrue);
    expect(
      drawerTheme?.dragHandleSize,
      const Size(
        AppOverlaySize.dragHandleWidth,
        AppOverlaySize.dragHandleHeight,
      ),
    );
    expect(toastTheme?.padding, const EdgeInsets.all(AppSpacing.lg));
    expect(toastTheme?.spacing, AppSpacing.sm);
    expect(
      toastTheme?.toastConstraints,
      const BoxConstraints.tightFor(width: AppOverlaySize.toastWidth),
    );
    expect(tooltipTheme?.surfaceOpacity, 1);
    expect(tooltipTheme?.surfaceBlur, 0);
    expect(
      tooltipTheme?.padding,
      const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
    );
    expect(tooltipTheme?.backgroundColor, AppTheme.light.colorScheme.primary);
    expect(
      tooltipTheme?.borderRadius,
      const BorderRadius.all(Radius.circular(AppRadius.sm)),
    );
    final buttonThemes = <ButtonTheme?>[
      primaryButtonTheme,
      secondaryButtonTheme,
      outlineButtonTheme,
      ghostButtonTheme,
      linkButtonTheme,
      textButtonTheme,
      destructiveButtonTheme,
      fixedButtonTheme,
      menuButtonTheme,
      menubarButtonTheme,
      mutedButtonTheme,
      cardButtonTheme,
    ];
    expect(buttonThemes, everyElement(isNotNull));
    for (final buttonTheme in buttonThemes.cast<ButtonTheme>()) {
      expect(
        buttonTheme.padding!(themedContext, const {}, EdgeInsets.zero),
        const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      );
      final textStyle = buttonTheme.textStyle!(
        themedContext,
        const {},
        const TextStyle(color: Color(0xFF123456)),
      );
      expect(textStyle.color, const Color(0xFF123456));
      expect(
        textStyle.fontSize,
        Theme.of(themedContext).typography.textSmall.fontSize,
      );
      expect(textStyle.fontWeight, FontWeight.w500);
      expect(
        buttonTheme
            .iconTheme!(themedContext, const {}, const IconThemeData())
            .size,
        AppIconSize.sm,
      );
      expect(
        buttonTheme.margin!(themedContext, const {}, const EdgeInsets.all(99)),
        EdgeInsets.zero,
      );
    }
    expect(cardTheme?.duration, AppMotion.quick);
  });

  testWidgets(
    'preserves stock button borders outside action surfaces',
    (tester) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        late BuildContext context;
        await tester.pumpWidget(
          ShadcnApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            builder: AppTheme.builder,
            home: Builder(
              builder: (value) {
                context = value;
                return const SizedBox.shrink();
              },
            ),
          ),
        );
        final buttonStyles = <AbstractButtonStyle>[
          ButtonVariance.primary,
          ButtonVariance.secondary,
          ButtonVariance.ghost,
          ButtonVariance.link,
          ButtonVariance.text,
          ButtonVariance.destructive,
          const ButtonStyle.secondaryIcon(),
          const ButtonStyle.ghostIcon(),
          AppTheme.historyToolbarIconStyle,
          AppTheme.historyClipButtonStyle(selected: false),
          AppTheme.clipboardMenuButtonStyle(),
        ];
        // A selected row carries the shared selection outline instead.
        final selectedRow = AppTheme.historyClipButtonStyle(selected: true);
        final navigationStyles = <AbstractButtonStyle>[
          AppTheme.navigationIconButtonStyle,
          AppTheme.mobileNavigationButtonStyle(selected: false),
          AppTheme.mobileNavigationButtonStyle(selected: true),
          AppTheme.settingsCategoryButtonStyle,
          AppTheme.settingsNavigationButtonStyle,
          AppTheme.settingsNavigationSelectedButtonStyle,
        ];
        for (final states in <Set<WidgetState>>[
          const {},
          const {WidgetState.hovered},
          const {WidgetState.focused},
          const {WidgetState.pressed},
          const {WidgetState.disabled},
        ]) {
          for (final style in buttonStyles) {
            final decoration =
                style.decoration(context, states) as BoxDecoration;
            expect(
              decoration.border?.top.style,
              anyOf(isNull, BorderStyle.none),
            );
          }
          for (final style in navigationStyles) {
            final decoration =
                style.decoration(context, states) as BoxDecoration;
            expect(decoration.border?.top.style, BorderStyle.none);
          }
          final selected =
              selectedRow.decoration(context, states) as BoxDecoration;
          expect(selected.border?.top.style, BorderStyle.solid);
          expect(selected.border?.top.width, AppTheme.rowSelectionOutlineWidth);
        }
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets(
    'action borders stay inside their declared scope',
    (tester) async {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          ShadcnApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode,
            builder: AppTheme.builder,
            home: Scaffold(
              child: Row(
                children: [
                  Button.secondary(
                    key: const ValueKey('toolbar-button'),
                    style: const ButtonStyle.secondaryIcon(),
                    onPressed: () {},
                    child: const Icon(LucideIcons.filter),
                  ),
                  Button.secondary(
                    key: const ValueKey('setting-action'),
                    style: AppTheme.actionButtonStyle(
                      const ButtonStyle.secondary(),
                    ),
                    onPressed: () {},
                    child: const Text('Export'),
                  ),
                  ButtonGroup(
                    children: [
                      Button.primary(
                        key: const ValueKey('group-action'),
                        style: AppTheme.actionButtonStyle(
                          const ButtonStyle.primary(),
                        ),
                        onPressed: () {},
                        child: const Text('Copy'),
                      ),
                      Button.primary(
                        onPressed: () {},
                        child: const Icon(LucideIcons.chevronDown),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
        for (final states in <Set<WidgetState>>[
          const {},
          const {WidgetState.hovered},
          const {WidgetState.focused},
          const {WidgetState.pressed},
          const {WidgetState.disabled},
        ]) {
          for (final key in [
            'toolbar-button',
            'setting-action',
            'group-action',
          ]) {
            final button = find.byKey(ValueKey(key));
            final clickable = tester.widget<Clickable>(
              find
                  .descendant(of: button, matching: find.byType(Clickable))
                  .first,
            );
            final decoration =
                clickable.decoration!.resolve(states) as BoxDecoration;
            if (key == 'toolbar-button') {
              expect(
                decoration.border?.top.style,
                anyOf(isNull, BorderStyle.none),
              );
            } else {
              expect(decoration.border?.top.style, BorderStyle.solid);
              expect(
                decoration.border?.top.color,
                Theme.of(tester.element(button)).colorScheme.border,
              );
            }
          }
        }
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
    }),
  );

  testWidgets('removes shared component motion when animations are disabled', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    CardTheme? cardTheme;

    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        builder: AppTheme.builder,
        home: Builder(
          builder: (context) {
            cardTheme = ComponentTheme.maybeOf<CardTheme>(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(cardTheme?.duration, Duration.zero);
  });

  testWidgets('renders the shared tooltip surface below its centered anchor', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        builder: AppTheme.builder,
        home: const Center(
          child: Tooltip(
            waitDuration: Duration.zero,
            tooltip: _testTooltip,
            child: SizedBox(
              key: ValueKey<String>('tooltip-anchor'),
              width: AppControlSize.regular,
              height: AppControlSize.regular,
              child: ColoredBox(color: Color(0x01000000)),
            ),
          ),
        ),
      ),
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      tester.getCenter(find.byKey(const ValueKey<String>('tooltip-anchor'))),
    );
    await tester.pumpAndSettle();

    final anchorRect = tester.getRect(
      find.byKey(const ValueKey<String>('tooltip-anchor')),
    );
    final tooltipFinder = find.byType(TooltipContainer);
    final tooltipRect = tester.getRect(tooltipFinder);
    final surface = tester.widget<Container>(
      find.descendant(of: tooltipFinder, matching: find.byType(Container)),
    );
    final decoration = surface.decoration! as BoxDecoration;

    expect(find.text('Tooltip label'), findsOneWidget);
    expect(decoration.color, AppTheme.light.colorScheme.primary);
    expect(tooltipRect.top, greaterThanOrEqualTo(anchorRect.bottom));
    expect(tooltipRect.center.dx, closeTo(anchorRect.center.dx, 0.5));
  });

  test('production buttons use the shared shadcn Button API', () {
    final forbiddenButton = RegExp(
      r'\b(?:PrimaryButton|SecondaryButton|OutlineButton|GhostButton|LinkButton|TextButton|DestructiveButton|IconButton|SelectedButton|ElevatedButton|FilledButton|FloatingActionButton|CupertinoButton)(?:\.[A-Za-z0-9_]+)?\s*\(',
    );
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (forbiddenButton.hasMatch(entity.readAsStringSync())) {
        offenders.add(entity.path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'All application buttons must use shadcn Button with a ButtonStyle modifier.',
    );
  });

  test('production UI keeps Lucide as its only application icon set', () {
    final forbiddenIconSet = RegExp(
      r'\b(?:Icons|CupertinoIcons|FontAwesomeIcons|RadixIcons|BootstrapIcons)\.',
    );
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (forbiddenIconSet.hasMatch(entity.readAsStringSync())) {
        offenders.add(entity.path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'Application UI icons must use LucideIcons from shadcn_flutter.',
    );
  });

  test('production overlays use the shared application contract', () {
    final localOverlayConstruction = RegExp(
      r'\b(?:AlertDialog|DialogConfiguration|DrawerConfiguration|PopoverConfiguration)\s*\(',
    );
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path
          .replaceAll('\\', '/')
          .endsWith('/app/theme/app_overlays.dart')) {
        continue;
      }
      if (localOverlayConstruction.hasMatch(entity.readAsStringSync())) {
        offenders.add(entity.path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'Application-owned overlays must use AppOverlays instead of local visual configuration.',
    );
  });

  test('production toasts use the single application toast component', () {
    final directToastCall = RegExp(r'\bshowToast\s*\(');
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path
          .replaceAll('\\', '/')
          .endsWith('/app/theme/app_toast.dart')) {
        continue;
      }
      if (directToastCall.hasMatch(entity.readAsStringSync())) {
        offenders.add(entity.path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'Application notifications must use AppToast.',
    );
  });

  testWidgets('shared builder installs palette, chip, code and step themes', (
    tester,
  ) async {
    late BuildContext themed;
    await tester.pumpWidget(
      ShadcnApp(
        theme: AppTheme.light,
        builder: AppTheme.builder,
        home: Scaffold(
          child: Builder(
            builder: (context) {
              themed = context;
              return const AppFilterIndicator.count(
                count: 120,
                child: SizedBox.square(dimension: AppControlSize.regular),
              );
            },
          ),
        ),
      ),
    );

    expect(
      ComponentTheme.maybeOf<ChipInputTheme>(themed),
      AppTheme.chipInputTheme,
    );
    expect(ComponentTheme.maybeOf<StepperTheme>(themed), AppTheme.stepperTheme);
    expect(
      ComponentTheme.maybeOf<CodeSnippetTheme>(themed)?.borderRadius,
      const BorderRadius.all(Radius.circular(AppRadius.md)),
    );
    expect(find.text('99+'), findsOneWidget);
  });
}

Widget _testTooltip(BuildContext context) {
  return const TooltipContainer(child: Text('Tooltip label'));
}

double _contrast(Color first, Color second) {
  final lightest = [first.computeLuminance(), second.computeLuminance()]
    ..sort();
  return (lightest.last + 0.05) / (lightest.first + 0.05);
}
