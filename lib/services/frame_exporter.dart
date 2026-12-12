import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_look.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import 'blur_backdrop.dart';
import 'heic_encoder.dart';
import 'image_decoding.dart';
import 'image_format.dart';

class ExportResult {
  const ExportResult({
    required this.bytes,
    required this.width,
    required this.height,
    required this.format,
  });

  final Uint8List bytes;
  final int width;
  final int height;

  /// The format of the saved file. It is the format of the source photo.
  final ImageFormat format;

  String get pixelLabel => '$width × $height';

  String get sizeLabel {
    final length = bytes.length;
    if (length < 1024 * 1024) return '${(length / 1024).round()} KB';
    return '${(length / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

/// Renders a frame at full size and returns the image bytes.
///
/// The photo keeps its own resolution up to [maxLongEdge]; the frame is vector
/// text and shapes, so the output stays sharp. The file is written in the same
/// format as the photo: JPEG stays JPEG, PNG stays PNG, WebP stays WebP, GIF
/// stays GIF and HEIC stays HEIC when the phone can write one.
class FrameExporter {
  const FrameExporter({this.maxLongEdge = 2400, this.jpegQuality = 92});

  /// The long edge of a saved frame. 2400 px keeps a 4:5 frame at 1920 × 2400,
  /// which is sharp for sharing and print, and holds the peak memory of a low
  /// end phone far below the old 3600 px render.
  final int maxLongEdge;
  final int jpegQuality;

  Future<ExportResult> export({
    required String photoPath,
    List<String> extraPhotoPaths = const [],
    required FrameTemplate template,
    required FrameCaption caption,
    CaptionAlignment? alignment,
    FramePaper? paper,
    double? aspect,
    FrameLook look = FrameLook.none,
  }) async {
    // Read the format from the header and decode from the file. The source
    // file is never loaded into the Dart heap.
    final format = await ImageFormat.fromFile(photoPath);
    final photo = await decodeImageFile(photoPath, maxLongEdge: maxLongEdge);

    final paperValue = paper ?? template.defaultPaper;
    final usesBlur = paperValue?.blur ?? false;
    final extras = <ui.Image>[];
    ui.Image? backdrop;
    FrameComposition? composition;
    ui.Image? rendered;
    ui.Picture? picture;

    try {
      if (usesBlur) {
        try {
          backdrop = await makeBlurBackdrop(
            photo,
            strength: paperValue?.strength ?? FramePaper.defaultBlurStrength,
          );
        } on Object {
          // The composer then uses its filter fallback.
          backdrop = null;
        }
      }

      // The other photos of a multi-slot template, in reading order.
      for (final path in extraPhotoPaths.take(template.slotCount - 1)) {
        extras.add(await decodeImageFile(path, maxLongEdge: maxLongEdge));
      }

      composition = FrameComposition(
        template: template,
        caption: caption,
        photo: photo,
        extraPhotos: extras,
        blurPhoto: backdrop,
        alignment: alignment,
        paper: paper,
        aspect: aspect,
        look: look,
      );

      var scale = photo.width / composition.contentWidth;
      final longEdge = math.max(
        composition.size.width,
        composition.size.height,
      );
      if (longEdge * scale > maxLongEdge) {
        scale = maxLongEdge / longEdge;
      }
      if (!scale.isFinite || scale <= 0) scale = 1;

      final width = (composition.size.width * scale).round();
      final height = (composition.size.height * scale).round();

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      // Fill first: a scaled frame can leave a sub-pixel edge unpainted, and a
      // half-transparent edge would spoil the saved file.
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = composition.paperColor,
      );
      canvas.scale(scale);
      composition.paint(canvas);
      picture = recorder.endRecording();
      rendered = await picture.toImage(width, height);

      final data = await rendered.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      if (data == null) {
        throw StateError('The renderer did not return image data.');
      }

      final pixels = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      // Never hand a blank page to the gallery. This is the last check before
      // the bytes are encoded.
      _ensureNotBlank(pixels, width, height);

      // Release the frame before the encoder needs its own copy of the pixels.
      rendered.dispose();
      rendered = null;

      final raster = img.Image.fromBytes(
        width: width,
        height: height,
        bytes: pixels.buffer,
        bytesOffset: pixels.offsetInBytes,
        numChannels: 4,
        order: img.ChannelOrder.rgba,
      );

      if (format == ImageFormat.heic) {
        final heic = await const HeicEncoder().encode(
          pixels,
          width,
          height,
          quality: jpegQuality,
        );
        if (heic != null) {
          return ExportResult(
            bytes: heic,
            width: width,
            height: height,
            format: ImageFormat.heic,
          );
        }
        // This phone cannot write HEIF. Save a JPEG and name it as one.
        return ExportResult(
          bytes: _encodeRaster(raster, ImageFormat.jpeg),
          width: width,
          height: height,
          format: ImageFormat.jpeg,
        );
      }

      return ExportResult(
        bytes: _encodeRaster(raster, format),
        width: width,
        height: height,
        format: format,
      );
    } finally {
      rendered?.dispose();
      picture?.dispose();
      composition?.dispose();
      backdrop?.dispose();
      for (final extra in extras) {
        extra.dispose();
      }
      photo.dispose();
    }
  }

  /// A frame that is a single white page means the renderer drew nothing. Stop
  /// here, with a message, instead of saving a white file.
  static void _ensureNotBlank(Uint8List rgba, int width, int height) {
    if (width <= 0 || height <= 0) return;
    final stepX = math.max(1, width ~/ 120);
    final stepY = math.max(1, height ~/ 120);
    var white = 0;
    var total = 0;
    var minLuma = 255;
    var maxLuma = 0;
    for (var y = 0; y < height; y += stepY) {
      for (var x = 0; x < width; x += stepX) {
        final index = (y * width + x) * 4;
        final r = rgba[index];
        final g = rgba[index + 1];
        final b = rgba[index + 2];
        final luma = (r * 299 + g * 587 + b * 114) ~/ 1000;
        if (luma < minLuma) minLuma = luma;
        if (luma > maxLuma) maxLuma = luma;
        if (r >= 245 && g >= 245 && b >= 245) white++;
        total++;
      }
    }
    if (total > 0 && white / total > 0.995 && maxLuma - minLuma < 8) {
      throw StateError(
        'The frame came out as an empty white page. Please try again.',
      );
    }
  }

  Uint8List _encodeRaster(img.Image raster, ImageFormat format) {
    return switch (format) {
      ImageFormat.png => img.encodePng(raster, level: 6),
      ImageFormat.jpeg => img.encodeJpg(
        raster,
        quality: jpegQuality,
        chroma: img.JpegChroma.yuv420,
      ),
      ImageFormat.webp => img.encodeWebP(raster, lossless: false, quality: 90),
      ImageFormat.gif => img.encodeGif(raster, singleFrame: true),
      ImageFormat.heic => throw StateError(
        'HEIC needs the phone encoder; it is handled before this call.',
      ),
    };
  }
}
