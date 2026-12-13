import 'dart:io';

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/frame_exporter.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

const _caption = FrameCaption(
  details: 'Nikon COOLPIX P6000 · 24mm · f/5.9 · 1/75 · ISO 64',
);

void main() {
  test('the exporter keeps every pixel and the top quality by default', () {
    const exporter = FrameExporter();
    expect(exporter.maxLongEdge, isNull);
    expect(exporter.maxPhotoLongEdge, 5000);
    expect(exporter.maxOutputPixels, 28000000);
    expect(exporter.jpegQuality, 100);
  });

  testWidgets('a very large photo is held under both caps', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('exifframe_cap_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      // A 1600 x 1200 photo stands in for a 48 MP file: the caps scale it the
      // same way, without a 192 MB decode in the test runner.
      final image = img.Image(width: 1600, height: 1200);
      img.fillRect(
        image,
        x1: 0,
        y1: 0,
        x2: 1599,
        y2: 1199,
        color: img.ColorRgb8(120, 100, 80),
      );
      final path = '${dir.path}/large.jpg';
      await File(path).writeAsBytes(img.encodeJpg(image, quality: 90));

      final result =
          await const FrameExporter(
            maxPhotoLongEdge: 800,
            maxOutputPixels: 500000,
          ).export(
            photoPath: path,
            template: wallPlacardTemplate,
            caption: _caption,
          );

      expect(
        result.width * result.height,
        lessThanOrEqualTo(500000 + result.width),
      );
      // The full-size frame would be about 2100 px wide; the caps keep it
      // well under that.
      expect(result.width, lessThan(1000));
    });
  });

  testWidgets('a 12 MP photo exports at its own resolution, losslessly', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('exifframe_quality_');
      addTearDown(() async {
        if (await dir.exists()) await dir.delete(recursive: true);
      });

      // A 3000 x 2000 PNG with four solid quarters, so any resampling or loss
      // shows up as a wrong colour.
      const width = 3000;
      const height = 2000;
      final image = img.Image(width: width, height: height);
      img.fillRect(
        image,
        x1: 0,
        y1: 0,
        x2: width ~/ 2 - 1,
        y2: height ~/ 2 - 1,
        color: img.ColorRgb8(214, 138, 58),
      );
      img.fillRect(
        image,
        x1: width ~/ 2,
        y1: 0,
        x2: width - 1,
        y2: height ~/ 2 - 1,
        color: img.ColorRgb8(28, 82, 132),
      );
      img.fillRect(
        image,
        x1: 0,
        y1: height ~/ 2,
        x2: width ~/ 2 - 1,
        y2: height - 1,
        color: img.ColorRgb8(60, 124, 64),
      );
      img.fillRect(
        image,
        x1: width ~/ 2,
        y1: height ~/ 2,
        x2: width - 1,
        y2: height - 1,
        color: img.ColorRgb8(176, 52, 44),
      );
      final path = '${dir.path}/photo.png';
      await File(path).writeAsBytes(img.encodePng(image));

      final result = await const FrameExporter().export(
        photoPath: path,
        template: paperTemplate,
        caption: _caption,
      );
      expect(result.format, ImageFormat.png);

      // The photo is drawn at one output pixel per source pixel.
      final photo = await decodeImageFile(path);
      final composition = FrameComposition(
        template: paperTemplate,
        caption: _caption,
        photo: photo,
      );
      final scale = result.width / composition.size.width;
      final rect = composition.photoRect;
      expect(scale * rect.width, closeTo(width, 1.5));
      expect(scale * rect.height, closeTo(height, 1.5));
      composition.dispose();
      photo.dispose();

      // The saved file is lossless: the photo quarters keep their exact colour.
      final saved = img.decodePng(result.bytes);
      expect(saved, isNotNull);
      expect(saved!.width, result.width);
      expect(saved.height, result.height);

      final left = rect.left * scale;
      final top = rect.top * scale;
      final samples = <(double, double, List<int>)>[
        (0.25, 0.25, [214, 138, 58]),
        (0.75, 0.25, [28, 82, 132]),
        (0.25, 0.75, [60, 124, 64]),
        (0.75, 0.75, [176, 52, 44]),
      ];
      for (final (fx, fy, rgb) in samples) {
        final x = (left + rect.width * scale * fx).round();
        final y = (top + rect.height * scale * fy).round();
        final pixel = saved.getPixel(x, y);
        expect(
          [pixel.r, pixel.g, pixel.b],
          rgb,
          reason: 'photo pixel at $x, $y',
        );
      }
    });
  });
}
