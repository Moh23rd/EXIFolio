import 'package:flutter/services.dart';

/// Writes a HEIC file with the encoder of the phone.
///
/// Dart has no HEIF encoder, so the Android side does this work with the media
/// stack of the phone. A phone without a HEIF encoder, and the test runner,
/// return null, and the exporter then writes a JPEG.
class HeicEncoder {
  const HeicEncoder();

  static const channel = MethodChannel('app.exifframe/heif');

  Future<Uint8List?> encode(
    Uint8List rgba,
    int width,
    int height, {
    int quality = 90,
  }) async {
    if (width <= 0 || height <= 0 || rgba.length < width * height * 4) {
      return null;
    }
    try {
      final bytes = await channel.invokeMethod<Uint8List>('encodeHeic', {
        'width': width,
        'height': height,
        'quality': quality,
        'rgba': rgba,
      });
      if (bytes == null || bytes.length < 12) return null;
      return bytes;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
