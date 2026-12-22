import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Removes the copies the Android photo picker leaves in the app cache.
///
/// The picker copies each chosen photo into a cache folder named with a UUID.
/// This app reads that copy and never needs it again, so the folder is removed
/// when the editor closes. A start-up sweep also removes every copy left behind
/// by a crash or a force stop, and old share folders. Only picker and share
/// folders are touched: the rest of the cache belongs to Flutter and the phone.
abstract final class TempStorage {
  /// Picker cache folders use the name of a random UUID.
  static final RegExp _pickerFolder = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  /// The app cache folder, read from the Android app.
  ///
  /// [Directory.systemTemp] is not the app cache on Android, so the app asks
  /// the platform once and keeps the answer. The update download and the share
  /// folder use this same folder.
  static const MethodChannel _storage = MethodChannel('app.exifframe/storage');
  static String? _androidCache;
  static String? _androidFiles;

  static Future<Directory> cacheDirectory() async {
    if (!Platform.isAndroid) return Directory.systemTemp;
    final known = _androidCache;
    if (known != null) return Directory(known);
    final path = await _androidPath('cacheDir');
    if (path == null) return Directory.systemTemp;
    _androidCache = path;
    return Directory(path);
  }

  /// The app files folder, for data that must outlive the cache.
  ///
  /// The editor session photos live here, because the cache clean at cold
  /// start removes every picker copy.
  static Future<Directory> filesDirectory() async {
    if (!Platform.isAndroid) return Directory.systemTemp;
    final known = _androidFiles;
    if (known != null) return Directory(known);
    final path = await _androidPath('filesDir');
    if (path == null) return Directory.systemTemp;
    _androidFiles = path;
    return Directory(path);
  }

  static Future<String?> _androidPath(String method) async {
    try {
      final path = await _storage.invokeMethod<String>(method);
      return path != null && path.isNotEmpty ? path : null;
    } on Object {
      // Fall back to the system temp folder.
      return null;
    }
  }

  /// Deletes picker folders older than [age].
  ///
  /// The app calls this at cold start with no [age], because no editor is open
  /// then. That removes every copy from the last run, even a copy made a minute
  /// before the app closed. A failed clean is silent: it must never stop the
  /// app.
  static Future<void> cleanPickerCache({
    Duration age = Duration.zero,
    Set<String> keep = const {},
  }) async {
    if (!Platform.isAndroid) return;
    await cleanPickerCacheIn(await cacheDirectory(), age: age, keep: keep);
  }

  /// The testable form of [cleanPickerCache]. [keep] holds source files that
  /// an open editor still needs; their folders are left alone.
  @visibleForTesting
  static Future<void> cleanPickerCacheIn(
    Directory cache, {
    Duration age = Duration.zero,
    Set<String> keep = const {},
  }) async {
    try {
      if (!cache.existsSync()) return;
      final cutoff = DateTime.now().subtract(age);
      final protected = <String>{
        for (final path in keep) ...[
          File(path).absolute.parent.path,
          Directory(path).absolute.path,
        ],
      };
      await for (final entry in cache.list(followLinks: false)) {
        if (entry is! Directory) continue;
        if (!_isPickerFolder(entry)) continue;
        if (protected.contains(entry.absolute.path)) continue;
        final modified = (await entry.stat()).modified;
        if (modified.isAfter(cutoff)) continue;
        await entry.delete(recursive: true);
      }
    } on Object {
      // A cache clean is best effort.
    }
  }

  /// Deletes share folders older than [age]. The app start uses zero, so no
  /// share copy from a past run stays behind.
  static Future<void> cleanShareCache({Duration age = Duration.zero}) async {
    if (!Platform.isAndroid) return;
    await cleanShareCacheIn(await cacheDirectory(), age: age);
  }

  /// The testable form of [cleanShareCache].
  @visibleForTesting
  static Future<void> cleanShareCacheIn(
    Directory cache, {
    Duration age = Duration.zero,
  }) async {
    try {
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
    await releasePickedFileIn(await cacheDirectory(), path);
  }

  /// The testable form of [releasePickedFile].
  @visibleForTesting
  static Future<void> releasePickedFileIn(Directory cache, String path) async {
    try {
      final file = File(path);
      final folder = file.parent;
      if (!_isPickerFolder(folder)) return;
      final root = cache.absolute.path.endsWith(Platform.pathSeparator)
          ? cache.absolute.path
          : '${cache.absolute.path}${Platform.pathSeparator}';
      if (!folder.absolute.path.startsWith(root)) return;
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
