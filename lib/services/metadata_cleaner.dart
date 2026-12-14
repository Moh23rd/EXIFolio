import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import 'image_decoding.dart';
import 'image_format.dart';

/// A clean copy of a photo: pixels only, with every other block removed.
class CleanPhoto {
  const CleanPhoto({
    required this.bytes,
    required this.width,
    required this.height,
    required this.format,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final ImageFormat format;

  String get pixelLabel => '$width × $height';

  String get sizeLabel {
    final length = bytes.length;
    if (length < 1024 * 1024) return '${(length / 1024).round()} KB';
    return '${(length / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Writes a copy of a photo that holds no hidden data.
///
/// The photo is decoded to pixels and written again from those pixels. No
/// block of the source file can survive: EXIF (camera, lens, settings, date,
/// place, maker notes, thumbnails), XMP, IPTC, comments, colour profiles and
/// any block another app added. The engine applies the EXIF orientation first,
/// so the copy stays upright with no orientation tag.
///
/// A PNG stays PNG, so its pixels stay exact. Every other photo becomes a high
/// quality JPEG. A photo larger than [maxLongEdge] keeps its shape and is
/// scaled to fit.
class MetadataCleaner {
  const MetadataCleaner({this.maxLongEdge = maxLongEdgePx});

  /// The long edge of the clean copy. A 48 MP photo is scaled to this, which
  /// keeps the memory of a full decode in check on a phone.
  static const int maxLongEdgePx = 6000;

  final int maxLongEdge;

  Future<CleanPhoto> cleanFile(String path) async {
    final source = await ImageFormat.fromFile(path);
    final format = source == ImageFormat.png
        ? ImageFormat.png
        : ImageFormat.jpeg;
    final photo = await decodeImageFile(path, maxLongEdge: maxLongEdge);
    try {
      final data = await photo.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) {
        throw StateError('The photo could not be read.');
      }
      final rgba = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final width = photo.width;
      final height = photo.height;
      final bytes = await Isolate.run(
        () => encodeCleanPhoto(
          rgba,
          width,
          height,
          png: format == ImageFormat.png,
        ),
      );
      return CleanPhoto(
        bytes: bytes,
        width: width,
        height: height,
        format: format,
      );
    } finally {
      photo.dispose();
    }
  }
}

/// Encodes pixels with no metadata.
///
/// It is a top-level function, so the app can run it in a separate isolate and
/// a test can call it directly. A raster built from raw bytes holds no EXIF,
/// no text and no colour profile, and the encoders write only what the raster
/// holds. The JPEG encoder writes no APP1 segment, and the PNG encoder writes
/// no text, eXIf or iCCP chunk.
Uint8List encodeCleanPhoto(
  Uint8List rgba,
  int width,
  int height, {
  required bool png,
}) {
  final raster = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: rgba.buffer,
    bytesOffset: rgba.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  // A raster from bytes has no EXIF. Set an empty one anyway, so a change in
  // the encoder or in this function can never bring a tag back.
  raster.exif = img.ExifData();
  if (png) return img.encodePng(raster, level: 6);
  return img.encodeJpg(raster, quality: 95, chroma: img.JpegChroma.yuv444);
}
