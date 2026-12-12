import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

/// Makes the soft photo paper used by the Blur choice.
///
/// One small copy of the photo is made once, then blurred with a real Gaussian
/// pass. Drawing that copy at any size is smooth: there are no repeated tiles
/// and no tile edges. A 160 px copy takes about 100 KB, so a low-end phone can
/// keep it in memory without trouble. The preview and the saved file draw the
/// same copy, so they match.
Future<ui.Image> makeBlurBackdrop(
  ui.Image photo, {
  int extent = 160,
  double strength = 0.55,
}) async {
  if (extent < 8) throw ArgumentError.value(extent, 'extent');
  final size = extent.toDouble();
  final softness = strength.isFinite ? strength.clamp(0.0, 1.0) : 0.55;

  // The photo fills the whole square. The blur removes the detail, so the
  // small stretch on the way in does not show, and every pixel of the backdrop
  // holds a colour. A letterboxed copy would blur its transparent bands into
  // the frame edge, and the border would show paper instead of photo.
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawImageRect(
    photo,
    ui.Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
    ui.Rect.fromLTWH(0, 0, size, size),
    ui.Paint()
      ..filterQuality = ui.FilterQuality.medium
      ..isAntiAlias = true,
  );
  final picture = recorder.endRecording();
  final small = await picture.toImage(extent, extent);
  picture.dispose();

  final Uint8List rgba;
  try {
    final data = await small.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) throw StateError('The blur layer returned no pixels.');
    final pixels = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final raster = img.Image.fromBytes(
      width: extent,
      height: extent,
      bytes: pixels.buffer,
      bytesOffset: pixels.offsetInBytes,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    // The slider spans no blur to a very soft wash. The radius is a share of
    // the small copy, so the result looks the same at any preview size.
    final radius = (extent * 0.11 * softness).round();
    final blurred = radius <= 0
        ? raster
        : img.gaussianBlur(raster, radius: radius);
    rgba = blurred.getBytes(order: img.ChannelOrder.rgba);
  } finally {
    small.dispose();
  }
  return _decode(rgba, extent);
}

Future<ui.Image> _decode(Uint8List rgba, int extent) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    rgba,
    extent,
    extent,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}
