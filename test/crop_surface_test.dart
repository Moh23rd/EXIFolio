import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/photo_crop.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/widgets/frame_crop_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<ui.Image> _square() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 400),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  final picture = recorder.endRecording();
  return picture.toImage(400, 400);
}

void main() {
  testWidgets('a corner drag gives the photo a wider or narrower border', (
    tester,
  ) async {
    final image = await tester.runAsync(_square);
    late PhotoCrop last;
    var crop = PhotoCrop.original;

    // The surface needs a real image, so wrap it with one.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: FrameCropSurface(
                photo: image!,
                caption: const FrameCaption(
                  headline: 'Kamakura, Japan',
                  details: 'Nikon COOLPIX P6000 · 24mm',
                  dateLine: '22 October 2008 · 16:28',
                ),
                template: paperTemplate,
                crop: crop,
                onCropChanged: (value) {
                  last = value;
                  crop = value;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    // The photo sits at the page margin; grab its top-left corner and pull it
    // out towards the paper edge.
    final box = tester.getRect(find.byType(FrameCropSurface));
    final margin = box.width * paperTemplate.pageMargin;
    final corner = box.topLeft + Offset(margin + 1, margin + 1);

    // Drag past the touch slop, then outwards in two steps.
    final gesture = await tester.startGesture(corner);
    await gesture.moveBy(const Offset(-18, -18));
    await tester.pump();
    await gesture.moveBy(const Offset(-22, -22));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(last.inset, lessThan(0));
    expect(last.inset, greaterThanOrEqualTo(PhotoCrop.minInset));
  });

  testWidgets('a drag with no zoom changes the border at once', (tester) async {
    final image = await tester.runAsync(_square);
    late PhotoCrop last;
    var crop = PhotoCrop.original;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: FrameCropSurface(
                photo: image!,
                caption: const FrameCaption(
                  headline: 'Kamakura, Japan',
                  details: 'Nikon COOLPIX P6000 · 24mm',
                ),
                template: paperTemplate,
                crop: crop,
                onCropChanged: (value) {
                  last = value;
                  crop = value;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final box = tester.getRect(find.byType(FrameCropSurface));
    final gesture = await tester.startGesture(box.center);
    await gesture.moveBy(const Offset(20, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(last.inset, lessThan(0));
    expect(last.inset, greaterThanOrEqualTo(PhotoCrop.minInset));
  });

  testWidgets('a drag on a zoomed photo moves it', (tester) async {
    final image = await tester.runAsync(_square);
    late PhotoCrop last;
    var crop = const PhotoCrop(zoom: 2);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: FrameCropSurface(
                photo: image!,
                caption: const FrameCaption(
                  headline: 'Kamakura, Japan',
                  details: 'Nikon COOLPIX P6000 · 24mm',
                ),
                template: paperTemplate,
                crop: crop,
                onCropChanged: (value) {
                  last = value;
                  crop = value;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final box = tester.getRect(find.byType(FrameCropSurface));
    final gesture = await tester.startGesture(box.center);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.up();
    await tester.pump();

    expect(last.offsetX, greaterThan(0.05));
    expect(last.inset, 0);
  });

  testWidgets('the surface still draws without a session', (tester) async {
    final image = await tester.runAsync(_square);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            child: FrameCropSurface(
              photo: image!,
              caption: const FrameCaption(
                headline: 'Kamakura, Japan',
                details: 'Nikon COOLPIX P6000 · 24mm',
                dateLine: '22 October 2008 · 16:28',
              ),
              template: filmTemplate,
              crop: PhotoCrop.original,
              onCropChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(FrameCropSurface), findsOneWidget);
  });
}
