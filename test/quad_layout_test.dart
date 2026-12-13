import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _caption = FrameCaption(details: 'NIKON Z f · 40mm');

Future<ui.Image> _flat(int width, int height, Color color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = color,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

void main() {
  testWidgets('each box fills with its own photo, whatever its shape', (
    tester,
  ) async {
    final images = <ui.Image>[];
    await tester.runAsync(() async {
      // Four different shapes: wide, small wide, tall, and a plain photo.
      images.add(await _flat(640, 480, const Color(0xFF00AA00)));
      images.add(await _flat(100, 68, const Color(0xFFFF0000)));
      images.add(await _flat(59, 100, const Color(0xFF0000FF)));
      images.add(await _flat(400, 300, const Color(0xFFFFFF00)));
    });

    final composition = FrameComposition(
      template: quadTemplate,
      caption: _caption,
      photo: images[0],
      extraPhotos: images.skip(1).toList(),
      // A plain page, so a missing photo shows as white and not as a blur.
      paper: const FramePaper.color(Color(0xFFFFFFFF)),
    );

    ui.Image? shot;
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.scale(2);
      composition.paint(canvas);
      final picture = recorder.endRecording();
      shot = await picture.toImage(
        (composition.size.width * 2).round(),
        (composition.size.height * 2).round(),
      );
      picture.dispose();
    });

    final data = await tester.runAsync(
      () => shot!.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    final pixels = data!;
    final width = shot!.width;

    ({int red, int green, int blue}) at(double x, double y) {
      final offset = (y.round() * width + x.round()) * 4;
      return (
        red: pixels.getUint8(offset),
        green: pixels.getUint8(offset + 1),
        blue: pixels.getUint8(offset + 2),
      );
    }

    // Sample the middle of each box. The page is white, so a wrong source
    // rect leaves white (or part of another photo) in the box.
    final cells = composition.cellRectsForShape(null);
    final expected = [
      (red: 0, green: 170, blue: 0),
      (red: 255, green: 0, blue: 0),
      (red: 0, green: 0, blue: 255),
      (red: 255, green: 255, blue: 0),
    ];
    for (var index = 0; index < 4; index++) {
      final cell = cells[index];
      final pixel = at(
        cell.center.dx * shot!.width,
        cell.center.dy * shot!.height,
      );
      expect(
        pixel.red,
        closeTo(expected[index].red, 20),
        reason: 'box $index red',
      );
      expect(
        pixel.green,
        closeTo(expected[index].green, 20),
        reason: 'box $index green',
      );
      expect(
        pixel.blue,
        closeTo(expected[index].blue, 20),
        reason: 'box $index blue',
      );
    }

    shot!.dispose();
    composition.dispose();
    for (final image in images) {
      image.dispose();
    }
  });
}
