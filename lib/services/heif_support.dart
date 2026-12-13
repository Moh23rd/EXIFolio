import 'package:flutter/services.dart';

import 'heic_encoder.dart';

/// Reports whether the phone can decode HEIF images.
///
/// The home page shows HEIC in its format list only when this is true, and the
/// HEIC import test skips when it is false.
class HeifSupport {
  const HeifSupport();

  static bool? _cached;

  Future<bool> canDecode() async {
    final cached = _cached;
    if (cached != null) return cached;
    var supported = false;
    try {
      supported =
          await HeicEncoder.channel.invokeMethod<bool>('hasHeifDecoder') ??
          false;
    } on MissingPluginException {
      supported = false;
    } on PlatformException {
      supported = false;
    }
    _cached = supported;
    return supported;
  }
}
