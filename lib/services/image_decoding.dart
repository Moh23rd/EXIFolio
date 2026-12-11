import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Decodes image bytes to a [ui.Image] with a limit on the long edge.
///
/// The limit keeps a 48 megapixel photo from taking all the memory of the
/// phone. The engine applies the EXIF orientation, so the result is upright.
Future<ui.Image> decodeImageBytes(Uint8List bytes, {int? maxLongEdge}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  return _decodeBuffer(buffer, maxLongEdge: maxLongEdge);
}

/// Decodes an image file without reading the whole file into the Dart heap.
///
/// A 20 MB camera file stays on disk; the engine reads only what the decoder
/// needs. This is the path the editor and the exporter use, so the app does not
/// hold the source file and the decoded photo at the same time.
Future<ui.Image> decodeImageFile(String path, {int? maxLongEdge}) async {
  final buffer = await ui.ImmutableBuffer.fromFilePath(path);
  return _decodeBuffer(buffer, maxLongEdge: maxLongEdge);
}

Future<ui.Image> _decodeBuffer(
  ui.ImmutableBuffer buffer, {
  int? maxLongEdge,
}) async {
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final sourceWidth = descriptor.width;
  final sourceHeight = descriptor.height;
  final sourceLongEdge = math.max(sourceWidth, sourceHeight);
  final scale = maxLongEdge == null
      ? 1.0
      : math.min(1.0, maxLongEdge / sourceLongEdge);
  final targetWidth = math.max(1, (sourceWidth * scale).round());

  // Ask for a resize only when there is one. A codec told to scale an image to
  // its own width can change the height by a pixel on odd sizes.
  final codec = scale < 1.0
      ? await descriptor.instantiateCodec(targetWidth: targetWidth)
      : await descriptor.instantiateCodec();
  try {
    final frame = await codec.getNextFrame();
    return frame.image;
  } finally {
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}
