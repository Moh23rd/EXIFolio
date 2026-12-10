import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_template.dart';
import '../frames/photo_crop.dart';
import 'image_decoding.dart';

class ExportResult {
  const ExportResult({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;

  String get pixelLabel => '$width × $height';
}

/// Renders a frame at full size and returns PNG bytes.
///
/// The photo keeps its own resolution up to [maxLongEdge]; the frame is vector
/// text and shapes, so the output stays sharp.
class FrameExporter {
  const FrameExporter({this.maxLongEdge = 3600});

  final int maxLongEdge;

  Future<ExportResult> export({
    required String photoPath,
    required FrameTemplate template,
    required FrameCaption caption,
    PhotoCrop crop = PhotoCrop.original,
    CaptionAlignment? alignment,
    ui.Color? paper,
  }) async {
    final bytes = await File(photoPath).readAsBytes();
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
      canvas.scale(scale);
      composition.paint(canvas);
      picture = recorder.endRecording();
      rendered = await picture.toImage(width, height);

      final data = await rendered.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('The renderer did not return image data.');
      }
      return ExportResult(
        bytes: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        width: width,
        height: height,
      );
    } finally {
      rendered?.dispose();
      picture?.dispose();
      composition.dispose();
      photo.dispose();
    }
  }
}
