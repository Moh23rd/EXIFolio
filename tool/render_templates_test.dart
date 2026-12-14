// Draws every frame template at print size and writes a PNG to
// preview/templates/, so the designs can be reviewed side by side:
//
//   flutter test tool/render_templates_test.dart

import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _photo = '/tmp/exifsample/val-dorcia.jpg';
const _quadPhotos = [
  '/tmp/exifsample/val-dorcia-left.jpg',
  '/tmp/exifsample/val-dorcia-house.jpg',
  '/tmp/exifsample/val-dorcia-valley.jpg',
];
const _outDir = 'preview/templates';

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
  await load('Newsreader', ['assets/fonts/Newsreader-400.ttf']);
  await load('DMSans', ['assets/fonts/DMSans-400.ttf']);
  await load('Inter', ['assets/fonts/Inter-500.ttf']);
  await load('GeistMono', ['assets/fonts/GeistMono-400.ttf']);
  await load('CormorantGaramond', ['assets/fonts/CormorantGaramond-500.ttf']);
  await load('IBMPlexMono', ['assets/fonts/IBMPlexMono-300.ttf']);
  await load('SpaceMono', [
    'assets/fonts/SpaceMono-400.ttf',
    'assets/fonts/SpaceMono-700.ttf',
  ]);
  await load('Oswald', ['assets/fonts/Oswald-300.ttf']);
  await load('Archivo', ['assets/fonts/Archivo-400.ttf']);
  await load('JetBrainsMono', ['assets/fonts/JetBrainsMono-400.ttf']);
}

const _caption = FrameCaption(
  headline: 'Val d’Orcia, Italy',
  details: 'Canon EOS 7D Mark II · 105mm · f/11 · 2s · ISO 100',
  dateLine: '14 April 2018 · 06:12',
  monthDay: 'April 14',
  weekday: 'Saturday',
  year: '2018',
);

void main() {
  testWidgets('render every template', (tester) async {
    await tester.runAsync(_loadFonts);

    late ui.Image photo;
    await tester.runAsync(() async {
      final bytes = await File(_photo).readAsBytes();
      photo = await decodeImageBytes(bytes, maxLongEdge: 1400);
    });

    final extraPhotos = <ui.Image>[];
    await tester.runAsync(() async {
      for (final path in _quadPhotos) {
        final bytes = await File(path).readAsBytes();
        extraPhotos.add(await decodeImageBytes(bytes, maxLongEdge: 900));
      }
    });

    Directory(_outDir).createSync(recursive: true);

    // The image encode needs real async, or the test clock blocks it.
    await tester.runAsync(() async {
      for (final template in frameTemplates) {
        final composition = FrameComposition(
          template: template,
          caption: _caption,
          photo: photo,
          extraPhotos: extraPhotos,
        );
        try {
          const scale = 0.72;
          final width = (composition.size.width * scale).round();
          final height = (composition.size.height * scale).round();
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder);
          canvas.scale(scale);
          composition.paint(canvas);
          final picture = recorder.endRecording();
          final image = await picture.toImage(width, height);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$_outDir/${template.id}.png')
              .writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
          picture.dispose();
        } finally {
          composition.dispose();
        }
      }
    });

    for (final image in extraPhotos) {
      image.dispose();
    }
    photo.dispose();
  });
}
