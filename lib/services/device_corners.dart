import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Reads the corner radius of the phone display, in logical pixels.
///
/// Android 12 and later report the radius of the glass corner. The mono theme
/// uses it, so the on-screen curves turn at the same rate as the hardware
/// corner and the controls sit concentric with it. Older phones, and the test
/// runner, get a typical phone radius.
abstract final class DeviceCorners {
  static const channel = MethodChannel('app.exifframe/display');

  /// A typical phone corner, used when the phone does not report one.
  static const fallback = 24.0;

  static Future<double> read() async {
    try {
      final pixels = await channel.invokeMethod<double>('displayCornerRadius');
      if (pixels == null || pixels <= 0) return fallback;
      final ratio = WidgetsBinding
          .instance
          .platformDispatcher
          .views
          .first
          .devicePixelRatio;
      if (ratio <= 0) return fallback;
      return (pixels / ratio).clamp(20.0, 30.0);
    } on Object {
      return fallback;
    }
  }
}
