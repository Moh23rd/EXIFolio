import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the choices that outlive one visit to a screen, and saves them to the
/// phone: the brightness.
class SettingsController extends ChangeNotifier {
  SettingsController({ThemeMode mode = ThemeMode.system}) : _themeMode = mode;

  static const _themeKey = 'theme_mode';

  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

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
      if (mode != _themeMode) {
        _themeMode = mode;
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
