import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Decodes image bytes to a [ui.Image] with a limit on the long edge.
///
/// The limit keeps a 48 megapixel photo from taking all the memory of the
/// phone. The engine applies the EXIF orientation, so the result is upright.
Future<ui.Image> decodeImageBytes(Uint8List bytes, {int? maxLongEdge}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final sourceLongEdge = math.max(descriptor.width, descriptor.height);
  final scale = maxLongEdge == null
      ? 1.0
      : math.min(1.0, maxLongEdge / sourceLongEdge);
  final targetWidth = math.max(1, (descriptor.width * scale).round());
  descriptor.dispose();
  buffer.dispose();

  // Ask for a resize only when there is one. A codec told to scale an image to
  // its own width can change the height by a pixel on odd sizes.
  final codec = scale < 1.0
      ? await ui.instantiateImageCodec(bytes, targetWidth: targetWidth)
      : await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}
