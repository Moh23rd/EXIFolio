import 'package:shared_preferences/shared_preferences.dart';

/// The template ids the user pinned. They live on the phone, like the theme
/// choice, so the order survives a new visit to the editor.
class TemplateFavourites {
  const TemplateFavourites._();

  static const _key = 'favourite_templates';

  /// Reads the pinned ids. A missing plugin or a broken value starts empty,
  /// so the editor always opens.
  static Future<Set<String>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_key) ?? const []).toSet();
    } on Object {
      return {};
    }
  }

  /// Saves the pinned ids. A failed save keeps the choice for this session.
  static Future<void> save(Set<String> ids) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, ids.toList());
    } on Object {
      // The pins still apply for this session.
    }
  }
}
