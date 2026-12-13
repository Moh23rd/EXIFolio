import 'dart:io';

/// Removes the copies the Android photo picker leaves in the app cache.
///
/// The picker copies each chosen photo into a cache folder named with a UUID.
/// This app reads that copy and never needs it again, so the folder is removed
/// when the editor closes. A start-up sweep also removes copies left behind by
/// a crash or a force stop, and old share folders. Only picker and share
/// folders are touched: the rest of the cache belongs to Flutter and the phone.
abstract final class TempStorage {
  /// Picker cache folders use the name of a random UUID.
  static final RegExp _pickerFolder = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// Deletes picker folders older than [age] at app start.
  ///
  /// The age check keeps a copy that another part of the app may still be
  /// reading safe. A failed clean is silent: it must never stop the app.
  static Future<void> cleanPickerCache({
    Duration age = const Duration(hours: 1),
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final cache = Directory.systemTemp;
      if (!cache.existsSync()) return;
      final cutoff = DateTime.now().subtract(age);
      await for (final entry in cache.list(followLinks: false)) {
        if (entry is! Directory) continue;
        if (!_isPickerFolder(entry)) continue;
        final modified = (await entry.stat()).modified;
        if (modified.isAfter(cutoff)) continue;
        await entry.delete(recursive: true);
      }
    } on Object {
      // A cache clean is best effort.
    }
  }

  /// Deletes share folders older than [age] at app start.
  static Future<void> cleanShareCache({
    Duration age = const Duration(hours: 1),
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final cache = Directory.systemTemp;
      if (!cache.existsSync()) return;
      final cutoff = DateTime.now().subtract(age);
      await for (final entry in cache.list(followLinks: false)) {
        if (entry is! Directory) continue;
        final name = entry.path.split(Platform.pathSeparator).last;
        if (!name.startsWith('exifolio_share')) continue;
        final modified = (await entry.stat()).modified;
        if (modified.isAfter(cutoff)) continue;
        await entry.delete(recursive: true);
      }
    } on Object {
      // A cache clean is best effort.
    }
  }

  /// Deletes the picker copy behind [path], and its folder, when the editor
  /// closes. A path outside the app cache is left alone.
  static Future<void> releasePickedFile(String path) async {
    if (!Platform.isAndroid) return;
    try {
      final file = File(path);
      final folder = file.parent;
      if (!_isPickerFolder(folder)) return;
      final cache = Directory.systemTemp.absolute.path;
      if (!folder.absolute.path.startsWith(cache)) return;
      if (await folder.exists()) await folder.delete(recursive: true);
    } on Object {
      // A cache clean is best effort.
    }
  }

  static bool _isPickerFolder(Directory folder) {
    final name = folder.path.split(Platform.pathSeparator).last;
    return _pickerFolder.hasMatch(name);
  }
}
