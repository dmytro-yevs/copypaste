import 'dart:async';

import 'package:shadcn_flutter/shadcn_flutter.dart';

import '../../platform/accessibility_display.dart';
import '../../platform/system_accent.dart';
import '../../shared/preference_choice.dart';
import 'app_accent.dart';
import 'app_theme.dart';

/// The theme mode, accent and system display settings every application
/// root of one engine follows.
class AppAppearance extends ChangeNotifier {
  AppAppearance({
    required this.themeMode,
    required this.accent,
    SystemAccentHost? systemAccent,
    AccessibilityDisplayHost? accessibilityDisplay,
  }) : _systemAccent = systemAccent,
       _accessibilityDisplay = accessibilityDisplay;

  final PreferenceChoice<ThemeMode> themeMode;
  final PreferenceChoice<AppAccent> accent;
  final SystemAccentHost? _systemAccent;
  final AccessibilityDisplayHost? _accessibilityDisplay;
  AppLifecycleListener? _lifecycle;
  Color? _systemColor;
  AccessibilityDisplay _display = const AccessibilityDisplay();
  Color? _themedAccent;
  ThemeData? _light;
  ThemeData? _dark;
  ThemeData? _lightContrast;
  ThemeData? _darkContrast;
  bool _started = false;
  bool _disposed = false;

  /// The system's accent, once read; null where the platform has none.
  Color? get systemColor => _systemColor;

  /// The accent in use; the standard one when the system has none.
  Color get accentColor => switch (accent.value) {
    AppAccent.system => _systemColor ?? AppTheme.navigationAccent,
    final preset => preset.color!,
  };

  /// What the system asks of motion and contrast where the engine does not
  /// report it.
  AccessibilityDisplay get display => _display;

  ThemeData get light => themes(highContrast: false).light;

  ThemeData get dark => themes(highContrast: false).dark;

  /// The high-contrast pair is built only once contrast is first asked for.
  ({ThemeData light, ThemeData dark}) themes({required bool highContrast}) {
    final color = accentColor;
    if (color != _themedAccent) {
      _themedAccent = color;
      _light = AppTheme.lightWith(color);
      _dark = AppTheme.darkWith(color);
      _lightContrast = null;
      _darkContrast = null;
    }
    if (!highContrast) return (light: _light!, dark: _dark!);
    return (
      light: _lightContrast ??= AppTheme.lightWith(color, highContrast: true),
      dark: _darkContrast ??= AppTheme.darkWith(color, highContrast: true),
    );
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;
    await Future.wait([themeMode.load(), accent.load()]);
    if (_disposed) return;
    themeMode.addListener(notifyListeners);
    accent.addListener(notifyListeners);
    _systemAccent?.onChanged = _setSystemColor;
    _accessibilityDisplay?.onChanged = _setDisplay;
    if (_systemAccent != null || _accessibilityDisplay != null) {
      // A platform that reports no change is read again on return.
      _lifecycle = AppLifecycleListener(
        onResume: () => unawaited(_readSystem()),
      );
      await _readSystem();
    }
    notifyListeners();
  }

  Future<void> _readSystem() async {
    final accent = _systemAccent?.read();
    final display = _accessibilityDisplay?.read();
    if (accent != null) _setSystemColor(await accent);
    if (display != null) _setDisplay(await display);
  }

  void _setDisplay(AccessibilityDisplay display) {
    if (_disposed || display == _display) return;
    _display = display;
    notifyListeners();
  }

  void _setSystemColor(Color? color) {
    if (_disposed || color == _systemColor) return;
    _systemColor = color;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lifecycle?.dispose();
    if (_started) {
      themeMode.removeListener(notifyListeners);
      accent.removeListener(notifyListeners);
      _systemAccent?.onChanged = null;
      _accessibilityDisplay?.onChanged = null;
    }
    super.dispose();
  }
}
