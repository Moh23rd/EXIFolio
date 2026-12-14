import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../app_info.dart';

/// The name of the phone, as the phone settings show it.
///
/// The One Day frame sets this name at the head of the page, in place of a
/// fixed title. The name is read once at start and kept, so a frame paints
/// without a platform call.
abstract final class DeviceName {
  static const _channel = MethodChannel('app.exifframe/device');

  static String _name = '';

  /// The phone name, or the app name when the phone gives none.
  static String get name => _name.isEmpty ? AppInfo.name : _name;

  /// Reads the name. A slow or failed read leaves the fallback in place.
  static Future<void> load() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final name = await _channel
          .invokeMethod<String>('deviceName')
          .timeout(const Duration(seconds: 1));
      final trimmed = name?.trim() ?? '';
      if (trimmed.isNotEmpty) _name = trimmed;
    } on Object {
      // The fallback stays.
    }
  }
}
