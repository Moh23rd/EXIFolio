import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_template.dart';
import '../frames/photo_crop.dart';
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
}

/// Renders a frame at full size and returns the image bytes.
///
/// The photo keeps its own resolution up to [maxLongEdge]; the frame is vector
/// text and shapes, so the output stays sharp. The file is written in the same
/// format as the photo: JPEG stays JPEG, PNG stays PNG, WebP stays WebP, GIF
/// stays GIF and HEIC stays HEIC when the phone can write one.
class FrameExporter {
  const FrameExporter({this.maxLongEdge = 3600, this.jpegQuality = 92});

  final int maxLongEdge;
  final int jpegQuality;

  Future<ExportResult> export({
    required String photoPath,
    required FrameTemplate template,
    required FrameCaption caption,
    PhotoCrop crop = PhotoCrop.original,
    CaptionAlignment? alignment,
    ui.Color? paper,
  }) async {
    final bytes = await File(photoPath).readAsBytes();
    final format = ImageFormat.fromBytes(bytes);
    final photo = await decodeImageBytes(bytes, maxLongEdge: maxLongEdge);
    final composition = FrameComposition(
      template: template,
      caption: caption,
      photo: photo,
      crop: crop,
      alignment: alignment,
      paper: paper,
    );

    ui.Image? rendered;
    ui.Picture? picture;
    try {
      final imageSize = ui.Size(photo.width.toDouble(), photo.height.toDouble());
      var scale = crop.sourceRect(imageSize).width / composition.contentWidth;
      final longEdge = math.max(composition.size.width, composition.size.height);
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

      // Release the frame before the encoder needs its own copy of the pixels.
      rendered.dispose();
      rendered = null;

      final pixels = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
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
      composition.dispose();
      photo.dispose();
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
      ImageFormat.webp => img.encodeWebP(
        raster,
        lossless: false,
        quality: 90,
      ),
      ImageFormat.gif => img.encodeGif(raster, singleFrame: true),
      ImageFormat.heic => throw StateError(
        'HEIC needs the phone encoder; it is handled before this call.',
      ),
    };
  }
}
