import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the choices that outlive one visit to a screen, and saves them to the
/// phone: the brightness and the unsaved work reminders.
class SettingsController extends ChangeNotifier {
  SettingsController({ThemeMode mode = ThemeMode.system}) : _themeMode = mode;

  static const _themeKey = 'theme_mode';
  static const _notificationsKey = 'notifications_enabled';

  ThemeMode _themeMode;
  bool _notificationsEnabled = false;

  ThemeMode get themeMode => _themeMode;

  /// True when the user asked for reminders about unsaved editor work.
  bool get notificationsEnabled => _notificationsEnabled;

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
      final notifications = prefs.getBool(_notificationsKey) ?? false;
      var changed = false;
      if (mode != _themeMode) {
        _themeMode = mode;
        changed = true;
      }
      if (notifications != _notificationsEnabled) {
        _notificationsEnabled = notifications;
        changed = true;
      }
      if (changed) notifyListeners();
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

  /// Saves the reminder choice. The settings page asks for the phone
  /// permission before it turns this on.
  Future<void> setNotificationsEnabled(bool enabled) async {
    if (enabled == _notificationsEnabled) return;
    _notificationsEnabled = enabled;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notificationsKey, enabled);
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

  /// The settings above this widget, or null in a screen test with no scope.
  static SettingsController? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<SettingsScope>()
        ?.notifier;
  }
}
