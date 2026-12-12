// Draws the Four template with four photos at print size, so the grid, the
// blur page and the caption can be judged next to the reference:
//
//   flutter test tool/render_quad_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _photos = [
  '/tmp/exifsample/DSCN0010.jpg',
  '/tmp/exifsample/Canon_40D.jpg',
  '/tmp/exifsample/Fujifilm_FinePix_E500.jpg',
  '/tmp/exifsample/DSCN0010.jpg',
];

const _caption = FrameCaption(
  headline: 'Kamakura, Japan',
  details: 'NIKON Z f · TTARTISAN 40mmF2.0Z',
  dateLine: '22 October 2008 · 16:28',
  monthDay: 'October 22',
  weekday: 'Wednesday',
  year: '2008',
);

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = await File(file).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('InstrumentSerif', [
    'assets/fonts/InstrumentSerif-Regular.ttf',
    'assets/fonts/InstrumentSerif-Italic.ttf',
  ]);
  await load('InstrumentSans', ['assets/fonts/InstrumentSans.ttf']);
}

void main() {
  testWidgets('render the four-photo template', (tester) async {
    await tester.runAsync(_loadFonts);

    final photos = <ui.Image>[];
    await tester.runAsync(() async {
      for (final path in _photos) {
        final bytes = await File(path).readAsBytes();
        photos.add(await decodeImageBytes(bytes, maxLongEdge: 1200));
      }
    });

    Directory('preview/templates').createSync(recursive: true);

    await tester.runAsync(() async {
      final composition = FrameComposition(
        template: quadTemplate,
        caption: _caption,
        photo: photos.first,
        extraPhotos: photos.skip(1).toList(),
      );
      try {
        const scale = 0.62;
        final width = (composition.size.width * scale).round();
        final height = (composition.size.height * scale).round();
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.scale(scale);
        composition.paint(canvas);
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, height);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          'preview/templates/four.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
      } finally {
        composition.dispose();
      }
    });

    for (final photo in photos) {
      photo.dispose();
    }
  });
}
