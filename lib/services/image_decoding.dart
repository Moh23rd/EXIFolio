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

  final codec = await ui.instantiateImageCodec(bytes, targetWidth: targetWidth);
  final frame = await codec.getNextFrame();
  codec.dispose();
  return frame.image;
}
