import 'package:copypaste_flutter/app/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  test('the default schemes keep their look', () {
    expect(AppTheme.light.colorScheme.border, const Color(0x141A1C1F));
    expect(AppTheme.dark.colorScheme.border, const Color(0x14DFDFDF));
    expect(AppTheme.light.colorScheme.mutedForeground, const Color(0xFF5D5D5D));
    expect(AppTheme.dark.colorScheme.mutedForeground, const Color(0xFFAFAFAF));
  });

  for (final theme in [AppTheme.lightHighContrast, AppTheme.darkHighContrast]) {
    test('increased contrast reads on every ${theme.brightness.name} '
        'surface', () {
      final colors = theme.colorScheme;
      for (final surface in [
        colors.background,
        colors.card,
        colors.popover,
        colors.muted,
        colors.secondary,
        colors.accent,
        colors.input,
      ]) {
        expect(_contrast(colors.border, surface), greaterThanOrEqualTo(3));
        expect(
          _contrast(colors.mutedForeground, surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          _contrast(colors.foreground, surface),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  }
}
