// Draws the frame that the app banner is built from, at twice the print size:
//
//   flutter test tool/render_banner_test.dart
//
// Writes preview/banner/frame-instax.png. This is a tool, not part of the app.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _photo = '/tmp/exifsample/tokyo-photo.jpg';
const _outDir = 'preview/banner';
const _scale = 1.7;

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
  headline: 'Tokyo, Japan',
  details: 'Google Pixel 10 · 14.2mm · f/3 · 1/120 · ISO 107',
  dateLine: '13 December 2026 · 17:56',
  monthDay: 'December 13',
  weekday: 'Sunday',
  year: '2026',
);

void main() {
  testWidgets('render the banner frame', (tester) async {
    await tester.runAsync(_loadFonts);

    late ui.Image photo;
    await tester.runAsync(() async {
      final bytes = await File(_photo).readAsBytes();
      photo = await decodeImageBytes(bytes, maxLongEdge: 1800);
    });

    Directory(_outDir).createSync(recursive: true);

    await tester.runAsync(() async {
      final template = frameTemplates.firstWhere(
        (item) => item.id == 'instax',
      );
      final composition = FrameComposition(
        template: template,
        caption: _caption,
        photo: photo,
      );
      try {
        final width = (composition.size.width * _scale).round();
        final height = (composition.size.height * _scale).round();
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.scale(_scale);
        composition.paint(canvas);
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, height);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_outDir/frame-instax.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
      } finally {
        composition.dispose();
      }
    });

    photo.dispose();
  });
}
