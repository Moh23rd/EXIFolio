// Renders the six museum presets at full size for design review:
//
//   flutter test tool/preset_proofs_test.dart
//
// The files land in preview/templates/. This is a tool, not part of the app.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/blur_backdrop.dart';
import 'package:exifframe/services/exif_service.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _outDir = 'preview/templates';
const _photo = '/tmp/exifsample/DSCN0010.jpg';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = await File(file).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('PlusJakartaSans', [
    'assets/fonts/PlusJakartaSans.ttf',
    'assets/fonts/PlusJakartaSans-Italic.ttf',
  ]);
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

void main() {
  setUpAll(_loadFonts);

  testWidgets('museum presets', (tester) async {
    await tester.runAsync(() async {
      final bytes = await File(_photo).readAsBytes();
      final exif = await const ExifService().readBytes(bytes);
      final photo = await decodeImageBytes(bytes);
      final caption = FrameCaption.fromExif(
        exif.withPlace('Kamakura, Japan'),
      );
      final blur = await makeBlurBackdrop(photo, strength: 1);

      Directory(_outDir).createSync(recursive: true);
      for (final template in const [
        opticalMatTemplate,
        wallPlacardTemplate,
        monographTemplate,
        obsidianLoupeTemplate,
        proofSheetTemplate,
        ambientGlassTemplate,
      ]) {
        final composition = FrameComposition(
          template: template,
          caption: caption,
          photo: photo,
          blurPhoto: blur,
          referenceWidth: 1080,
        );
        final width = composition.size.width.round();
        final height = composition.size.height.round();
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..color = composition.paperColor,
        );
        composition.paint(canvas);
        final picture = recorder.endRecording();
        final image = await picture.toImage(width, height);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$_outDir/${template.id}.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
        picture.dispose();
        composition.dispose();
        // ignore: avoid_print
        print('${template.name}: $width x $height');
      }

      photo.dispose();
      blur.dispose();
    });
  });
}
