import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/theme_style.dart';

/// Holds the choices that outlive one visit to a screen, and saves them to the
/// phone: the theme style and the brightness.
class SettingsController extends ChangeNotifier {
  SettingsController({
    ThemeMode mode = ThemeMode.system,
    ThemeStyle style = ThemeStyle.mono,
  }) : _themeMode = mode,
       _themeStyle = style;

  static const _themeKey = 'theme_mode';
  static const _styleKey = 'theme_style';

  ThemeMode _themeMode;
  ThemeStyle _themeStyle;

  ThemeMode get themeMode => _themeMode;

  ThemeStyle get themeStyle => _themeStyle;

  /// Reads the saved choices. A missing plugin or a broken value keeps the
  /// defaults, so the app always starts.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mode = switch (prefs.getString(_themeKey)) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
      final style = switch (prefs.getString(_styleKey)) {
        'paper' => ThemeStyle.paper,
        _ => ThemeStyle.mono,
      };
      if (mode != _themeMode || style != _themeStyle) {
        _themeMode = mode;
        _themeStyle = style;
        notifyListeners();
      }
    } on Object {
      // Keep the defaults.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, mode.name);
    } on Object {
      // The choice still applies for this session.
    }
  }

  Future<void> setThemeStyle(ThemeStyle style) async {
    if (style == _themeStyle) return;
    _themeStyle = style;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_styleKey, style.name);
    } on Object {
      // The choice still applies for this session.
    }
  }
}

/// Makes the controller reachable from any screen.
class SettingsScope extends InheritedNotifier<SettingsController> {
  const SettingsScope({
    super.key,
    required SettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static SettingsController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SettingsScope>();
    assert(scope != null, 'No SettingsScope above this widget.');
    return scope!.notifier!;
  }
}
