import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/animated_frame_preview.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 300),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  return recorder.endRecording().toImage(400, 300);
}

/// Maps a rect in unit coordinates of the frame into [box] on screen.
Rect _inBox(Rect box, Rect unit) => Rect.fromLTWH(
  box.left + unit.left * box.width,
  box.top + unit.top * box.height,
  unit.width * box.width,
  unit.height * box.height,
);

Future<Uint8List> _render(ui.Size box, void Function(ui.Canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(ui.Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(box.width.ceil(), box.height.ceil());
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

void main() {
  testWidgets('the Shape animation lays the frame out once', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = (await tester.runAsync(_photo))!;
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
                    caption: const FrameCaption(
                      headline: 'Lake Bled',
                      details: 'Nikon D850 · 50 mm · f/1.8',
                    ),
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
    expect(FrameComposition.debugLayouts, 1);

    FrameComposition.debugLayouts = 0;
    setOuter(() => aspect = 3 / 2);
    await tester.pump(const Duration(milliseconds: 16));
    // One layout for the new shape. A layout per tick would be 25 or more.
    expect(FrameComposition.debugLayouts, 1);

    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // The frame really moves from the old shape to the new one.
    final middle = tester.getSize(find.byType(FramePreview));
    final middleShape = middle.width / middle.height;
    expect(middleShape, greaterThan(9 / 16 + 0.01));
    expect(middleShape, lessThan(1.5 - 0.01));
    expect(FrameComposition.debugLayouts, 1);

    await tester.pumpAndSettle();
    final end = tester.getSize(find.byType(FramePreview));
    expect(end.width / end.height, closeTo(1.5, 0.01));
    expect(FrameComposition.debugLayouts, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a painted tween step matches a full layout of that shape', (
    tester,
  ) async {
    final photo = (await tester.runAsync(_photo))!;
    await tester.runAsync(() async {
      const caption = FrameCaption(
        headline: 'Lake Bled',
        details: 'Nikon D850 · 50 mm · f/1.8',
      );
      // The preview lays the frame out once, for the new shape.
      final shared = FrameComposition(
        template: paperTemplate,
        caption: caption,
        photo: photo,
        aspect: 3 / 2,
      );
      final natural = shared.naturalSize;
      final naturalShape = natural.width / natural.height;

      // Sample the tween from a tall frame, through the template shape, to a
      // wide one, so both fit branches are checked.
      for (var step = 0; step <= 6; step++) {
        final shape = naturalShape * (0.7 + step * 0.1);
        final box = ui.Size(300, 300 / shape);

        final laidOut = FrameComposition(
          template: paperTemplate,
          caption: caption,
          photo: photo,
          aspect: shape,
        );
        expect(laidOut.naturalSize, natural);

        // The old path: a layout for this shape, painted at the box width.
        final expected = await _render(box, (canvas) {
          canvas.scale(box.width / laidOut.size.width);
          laidOut.paint(canvas);
        });
        // The new path: the one layout, painted at the tweened shape.
        final painted = await _render(
          box,
          (canvas) => shared.paintAt(canvas, box, shape),
        );

        var different = 0;
        for (var index = 0; index < expected.length; index++) {
          if (expected[index] != painted[index]) different += 1;
        }
        expect(different, 0, reason: 'shape ${shape.toStringAsFixed(3)}');
        laidOut.dispose();
      }
      shared.dispose();
    });
  });

  testWidgets(
    'every box is tappable at its on-screen place through the tween',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final image = (await tester.runAsync(_photo))!;
      const caption = FrameCaption(
        headline: 'Four',
        details: 'Nikon Z f · 40 mm',
      );
      const paper = FramePaper.color(Color(0xFFFFFFFF));
      var aspect = 3 / 2;
      late StateSetter setShape;
      final tapped = <int>[];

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
                    setShape = setState;
                    return AnimatedFramePreview(
                      photo: image,
                      extraPhotos: [image, image, image],
                      caption: caption,
                      template: quadTemplate,
                      paper: paper,
                      aspect: aspect,
                      onSlotTap: tapped.add,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Resize from a wide frame to a tall one.
      setShape(() => aspect = 9 / 16);
      await tester.pump();

      final probe = FrameComposition(
        template: quadTemplate,
        caption: caption,
        photo: image,
        paper: paper,
      );
      addTearDown(probe.dispose);

      var taps = 0;
      Future<void> tapAt(Offset point, int index) async {
        await tester.tapAt(point);
        taps += 1;
        expect(tapped, hasLength(taps));
        expect(tapped.last, index);
      }

      // Eleven points cover the 460 ms tween, both fit branches and its ends.
      for (var step = 0; step <= 10; step++) {
        if (step > 0) await tester.pump(const Duration(milliseconds: 46));

        final box = tester.getRect(find.byType(FramePreview));
        final shape = box.width / box.height;
        final cells = probe.cellRectsForShape(shape);
        expect(cells, hasLength(4));

        // Each target sits exactly on the box the frame paints now.
        for (var index = 0; index < 4; index++) {
          final visible = _inBox(box, cells[index]);
          final target = tester.getRect(
            find.byKey(ValueKey('editor-slot-$index')),
          );
          expect(
            target,
            rectMoreOrLessEquals(visible, epsilon: 0.5),
            reason: 'box $index at step $step',
          );
        }

        // A tap at the middle of each box opens that box.
        for (var index = 0; index < 4; index++) {
          await tapAt(_inBox(box, cells[index]).center, index);
        }

        if (step == 0) expect(shape, closeTo(3 / 2, 0.01));
        if (step == 10) expect(shape, closeTo(9 / 16, 0.01));
        if (step == 5) {
          expect(shape, greaterThan(9 / 16 + 0.01));
          expect(shape, lessThan(3 / 2 - 0.01));

          // A point in box 0's on-screen place that no end-shape box covers.
          // A stale set of targets would let this tap fall through.
          final visible = _inBox(box, cells[0]);
          final point = Offset(
            visible.center.dx,
            visible.top + visible.height * 0.08,
          );
          expect(visible.contains(point), isTrue);
          final end = probe.cellRectsForShape(9 / 16);
          expect(end.any((cell) => _inBox(box, cell).contains(point)), isFalse);
          await tapAt(point, 0);
        }
      }

      expect(tapped, hasLength(45));
    },
  );
}
