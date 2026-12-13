// Measures the Shape animation. Run with:
//
//   flutter test tool/frame_animation_profile_test.dart
//
// It prints the time of one frame layout and the time of one animation tick.
// This is a tool, not part of the app tests.

import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/animated_frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _caption = FrameCaption(
  headline: 'Lake Bled, in the early morning',
  details: 'Nikon D850 · 50 mm · f/1.8 · 1/250 s · ISO 100',
  year: '2026',
  monthDay: 'June 14',
  signature: 'Ana Novak',
);

Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 1200, 900),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(80, 90, 500, 300),
    ui.Paint()..color = const ui.Color(0xFFB9C3AC),
  );
  return recorder.endRecording().toImage(1200, 900);
}

void main() {
  testWidgets('profile the Shape animation', (tester) async {
    tester.view.physicalSize = const Size(1200, 2000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = (await tester.runAsync(_photo))!;

    // The cost of one frame layout. The preview runs this on every shape
    // change, so an animation must not run it on every tick. The first pass
    // warms the JIT, so the second pass is the number to read.
    for (var i = 0; i < 40; i++) {
      FrameComposition(
        template: paperTemplate,
        caption: _caption,
        photo: image,
        aspect: 1,
      ).dispose();
    }
    final layout = Stopwatch()..start();
    for (var i = 0; i < 60; i++) {
      FrameComposition(
        template: paperTemplate,
        caption: _caption,
        photo: image,
        aspect: 1,
      ).dispose();
    }
    layout.stop();
    // ignore: avoid_print
    print(
      'frame layout: ${(layout.elapsedMicroseconds / 60).toStringAsFixed(1)} '
      'us',
    );

    var aspect = 9 / 16;
    late StateSetter setOuter;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 620,
              child: StatefulBuilder(
                builder: (context, setState) {
                  setOuter = setState;
                  return AnimatedFramePreview(
                    photo: image,
                    caption: _caption,
                    template: paperTemplate,
                    aspect: aspect,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // One warm animation, so the second one reports the steady cost.
    setOuter(() => aspect = 3 / 2);
    await tester.pumpAndSettle();
    setOuter(() => aspect = 9 / 16);
    await tester.pumpAndSettle();

    setOuter(() => aspect = 3 / 2);
    const frames = 28;
    final tick = Stopwatch()..start();
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    tick.stop();
    // ignore: avoid_print
    print(
      'animation tick: ${(tick.elapsedMicroseconds / frames).toStringAsFixed(1)}'
      ' us over $frames frames',
    );
  });
}
