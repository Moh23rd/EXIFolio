import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_template.dart';
import 'package:exifframe/frames/photo_crop.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/frame_exporter.dart';
import 'package:exifframe/services/heic_encoder.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

const _caption = FrameCaption(
  headline: 'Kamakura, Japan',
  details: 'Nikon COOLPIX P6000 · 24mm · f/5.9 · 1/75 · ISO 64',
  dateLine: '22 October 2008 · 16:28',
);

const _crop = PhotoCrop(aspect: 1, zoom: 1.35, offsetX: 0.4, offsetY: -0.3);
const _paper = Color(0xFF2F4636);

late Directory _dir;

/// A photo with four colour quarters, so a crop and a pan are visible.
Future<String> _writePhoto(ImageFormat format) async {
  final image = img.Image(width: 800, height: 600);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final left = x < image.width ~/ 2;
      final top = y < image.height ~/ 2;
      image.setPixelRgb(
        x,
        y,
        left ? 214 : 24,
        top ? 138 : 96,
        left ? 58 : 142,
      );
    }
  }
  final bytes = switch (format) {
    ImageFormat.png => img.encodePng(image),
    ImageFormat.jpeg => img.encodeJpg(image, quality: 95),
    ImageFormat.webp => img.encodeWebP(image, lossless: true),
    ImageFormat.gif => img.encodeGif(image),
    ImageFormat.heic => throw UnsupportedError(
      'The test set has no HEIF encoder, by design.',
    ),
  };
  final file = File('${_dir.path}/sample.${format.extension}');
  await file.writeAsBytes(bytes);
  return file.path;
}

void main() {
  setUpAll(() async {
    _dir = await Directory.systemTemp.createTemp('exifframe_export_test');
  });

  tearDownAll(() async {
    if (_dir.existsSync()) await _dir.delete(recursive: true);
  });

  test('reads the source format from the file header', () {
    expect(
      ImageFormat.fromBytes(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0])),
      ImageFormat.jpeg,
    );
    expect(
      ImageFormat.fromBytes(
        Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      ),
      ImageFormat.png,
    );
    expect(
      ImageFormat.fromBytes(
        Uint8List.fromList('RIFF....WEBPVP8 '.codeUnits),
      ),
      ImageFormat.webp,
    );
    expect(
      ImageFormat.fromBytes(Uint8List.fromList('GIF89a'.codeUnits)),
      ImageFormat.gif,
    );
    // A HEIC file keeps its own name for the camera brands.
    expect(
      ImageFormat.fromBytes(Uint8List.fromList('....ftypheic'.codeUnits)),
      ImageFormat.heic,
    );
    expect(
      ImageFormat.fromBytes(Uint8List.fromList('....ftypmif1'.codeUnits)),
      ImageFormat.heic,
    );
    // An unknown header still becomes a JPEG, so the frame stays usable.
    expect(
      ImageFormat.fromBytes(Uint8List.fromList('....ftypzzzz'.codeUnits)),
      ImageFormat.jpeg,
    );
  });

  test('the HEIC encoder reports no encoder in the test runner', () async {
    final bytes = await const HeicEncoder().encode(
      Uint8List(4 * 4 * 4),
      4,
      4,
    );
    expect(bytes, isNull);
  });

  testWidgets('the saved PNG matches the preview with crop, colour and right '
      'text', (tester) async {
    await tester.runAsync(() async {
      final path = await _writePhoto(ImageFormat.png);
      const exporter = FrameExporter(maxLongEdge: 2000);

      final result = await exporter.export(
        photoPath: path,
        template: paperTemplate,
        caption: _caption,
        crop: _crop,
        alignment: CaptionAlignment.right,
        paper: _paper,
      );

      expect(result.format, ImageFormat.png);
      expect(
        result.bytes.sublist(0, 8),
        [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
      );

      // Draw the same frame the preview shows, at the size of the saved file.
      final photo = await decodeImageBytes(await File(path).readAsBytes());
      final composition = FrameComposition(
        template: paperTemplate,
        caption: _caption,
        photo: photo,
        crop: _crop,
        alignment: CaptionAlignment.right,
        paper: _paper,
      );
      var scale =
          _crop.sourceRect(ui.Size(photo.width.toDouble(), photo.height.toDouble()))
                  .width /
              composition.contentWidth;
      final longEdge = math.max(
        composition.size.width,
        composition.size.height,
      );
      if (longEdge * scale > exporter.maxLongEdge) {
        scale = exporter.maxLongEdge / longEdge;
      }
      final width = (composition.size.width * scale).round();
      final height = (composition.size.height * scale).round();

      expect(width, result.width);
      expect(height, result.height);

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawRect(
        ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        ui.Paint()..color = composition.paperColor,
      );
      canvas.scale(scale);
      composition.paint(canvas);
      final picture = recorder.endRecording();
      final preview = await picture.toImage(width, height);
      picture.dispose();
      composition.dispose();

      final saved = await decodeImageBytes(result.bytes);
      final previewPixels = await preview.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );
      final savedPixels = await saved.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      );

      final a = previewPixels!.buffer.asUint8List(
        previewPixels.offsetInBytes,
        previewPixels.lengthInBytes,
      );
      final b = savedPixels!.buffer.asUint8List(
        savedPixels.offsetInBytes,
        savedPixels.lengthInBytes,
      );
      expect(b.length, a.length);

      var different = 0;
      for (var index = 0; index < a.length; index += 4) {
        if (a[index] != b[index] ||
            a[index + 1] != b[index + 1] ||
            a[index + 2] != b[index + 2] ||
            a[index + 3] != b[index + 3]) {
          different++;
        }
      }

      preview.dispose();
      saved.dispose();
      photo.dispose();

      expect(
        different,
        0,
        reason: 'The saved PNG must match the preview pixel for pixel, but '
            '$different pixels differ.',
      );
    });
  });

  testWidgets('a GIF photo is saved as a GIF', (tester) async {
    await tester.runAsync(() async {
      final path = await _writePhoto(ImageFormat.gif);
      final result = await const FrameExporter().export(
        photoPath: path,
        template: filmTemplate,
        caption: _caption,
        crop: _crop,
        alignment: CaptionAlignment.right,
        paper: _paper,
      );

      expect(result.format, ImageFormat.gif);
      expect(String.fromCharCodes(result.bytes.sublist(0, 6)), 'GIF89a');
      expect(result.format.extension, 'gif');

      final saved = await decodeImageBytes(result.bytes);
      expect(saved.width, result.width);
      expect(saved.height, result.height);
      final pixels = await saved.toByteData(format: ui.ImageByteFormat.rawRgba);
      expect(pixels!.getUint8(0), closeTo(0x2F, 12));
      saved.dispose();
    });
  });

  testWidgets('a WebP photo is saved as a valid WebP of the right size',
      (tester) async {
    await tester.runAsync(() async {
      final path = await _writePhoto(ImageFormat.webp);
      final result = await const FrameExporter().export(
        photoPath: path,
        template: instaxTemplate,
        caption: _caption,
        crop: _crop,
        alignment: CaptionAlignment.right,
        paper: _paper,
      );

      expect(result.format, ImageFormat.webp);
      expect(result.bytes.length, greaterThan(12));
      expect(String.fromCharCodes(result.bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(result.bytes.sublist(8, 12)), 'WEBP');
      // The RIFF size field counts the bytes after the first 8.
      expect(
        result.bytes[4] |
            (result.bytes[5] << 8) |
            (result.bytes[6] << 16) |
            (result.bytes[7] << 24),
        result.bytes.length - 8,
      );

      final decoded = img.decodeWebP(result.bytes);
      expect(decoded, isNotNull);
      expect(decoded!.width, result.width);
      expect(decoded.height, result.height);

      // Flutter's own decoder must accept it too, because the gallery and the
      // phone read the file this way.
      final saved = await decodeImageBytes(result.bytes);
      expect(saved.width, result.width);
      expect(saved.height, result.height);
      saved.dispose();
    });
  });

  testWidgets('a JPEG photo is saved as a JPEG', (tester) async {
    await tester.runAsync(() async {
      final path = await _writePhoto(ImageFormat.jpeg);
      final result = await const FrameExporter().export(
        photoPath: path,
        template: galleryTemplate,
        caption: _caption,
        crop: _crop,
        alignment: CaptionAlignment.right,
        paper: _paper,
      );

      expect(result.format, ImageFormat.jpeg);
      expect(result.bytes[0], 0xFF);
      expect(result.bytes[1], 0xD8);
      expect(result.format.extension, 'jpg');

      final saved = await decodeImageBytes(result.bytes);
      expect(saved.width, result.width);
      expect(saved.height, result.height);

      final pixels = await saved.toByteData(format: ui.ImageByteFormat.rawRgba);
      // The top-left corner is frame paper, so it must be close to the colour
      // the user picked. JPEG may move a value by a few levels.
      expect(pixels!.getUint8(0), closeTo(0x2F, 12));
      expect(pixels.getUint8(1), closeTo(0x46, 12));
      expect(pixels.getUint8(2), closeTo(0x36, 12));
      saved.dispose();
    });
  });
}
