import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 300),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  final picture = recorder.endRecording();
  return picture.toImage(400, 300);
}

class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

void main() {
  testWidgets('the preview stays fixed while the template grid scrolls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    const exif = PhotoExif(
      make: 'Nikon',
      model: 'COOLPIX P6000',
      focalLength: '24mm',
      aperture: 'f/2.7',
      shutterSpeed: '1/60',
      iso: '100',
      dateTaken: null,
      tagCount: 12,
    );
    final session = PhotoSession(
      path: 'test.jpg',
      preview: image!,
      exif: exif,
      caption: FrameCaption.fromExif(exif),
      format: ImageFormat.jpeg,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(photoPath: 'test.jpg', loader: _Preloaded(session)),
      ),
    );
    await tester.pumpAndSettle();

    // A short phone: the template grid has more than one screen of designs.
    tester.view.physicalSize = const Size(1080, 1600);
    await tester.pumpAndSettle();

    final preview = find.byKey(const Key('editor-preview'));
    final grid = find.byKey(const Key('editor-templates'));
    expect(preview, findsOneWidget);
    expect(grid, findsOneWidget);

    final scrollable = find
        .descendant(of: grid, matching: find.byType(Scrollable))
        .first;

    // Portrait: the preview is above the grid.
    var previewRect = tester.getRect(preview);
    var gridRect = tester.getRect(grid);
    expect(previewRect.bottom, lessThanOrEqualTo(gridRect.top + 1));

    var previewTop = tester.getTopLeft(preview);
    await tester.dragFrom(
      gridRect.center + const Offset(0, 20),
      const Offset(0, -160),
    );
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    expect(tester.getTopLeft(preview), previewTop);

    // Landscape: the preview is to the left of the grid.
    tester.view.physicalSize = const Size(2400, 1440);
    await tester.pumpAndSettle();
    previewRect = tester.getRect(preview);
    gridRect = tester.getRect(grid);
    expect(previewRect.right, lessThanOrEqualTo(gridRect.left + 1));

    previewTop = tester.getTopLeft(preview);
    await tester.dragFrom(gridRect.center, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(
      tester.state<ScrollableState>(scrollable).position.pixels,
      greaterThan(0),
    );
    expect(tester.getTopLeft(preview), previewTop);

    // A small phone held sideways still fits the frame and the controls.
    tester.view.physicalSize = const Size(1920, 1080);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    previewRect = tester.getRect(preview);
    gridRect = tester.getRect(grid);
    expect(previewRect.right, lessThanOrEqualTo(gridRect.left + 1));
    expect(previewRect.width, greaterThan(120));
    expect(gridRect.width, greaterThan(280));
  });

  testWidgets('the panel content keeps its top across the tabs and modes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final image = await tester.runAsync(_photo);
    const exif = PhotoExif(
      make: 'Nikon',
      model: 'COOLPIX P6000',
      focalLength: '24mm',
      aperture: 'f/2.7',
      shutterSpeed: '1/60',
      iso: '100',
      dateTaken: null,
      tagCount: 12,
    );
    final session = PhotoSession(
      path: 'test.jpg',
      preview: image!,
      exif: exif,
      caption: FrameCaption.fromExif(exif),
      format: ImageFormat.jpeg,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(photoPath: 'test.jpg', loader: _Preloaded(session)),
      ),
    );
    await tester.pumpAndSettle();

    // A tab change fades through. The new content must sit at its final top
    // from the moment it appears, not slide up as the old panel leaves.
    await tester.tap(find.text('Layout'));
    await tester.pump(const Duration(milliseconds: 150));
    final layoutMid = tester.getTopLeft(find.text('Caption')).dy;
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Caption')).dy, closeTo(layoutMid, 1));

    await tester.tap(find.text('Content'));
    await tester.pump(const Duration(milliseconds: 150));
    final contentMid = tester.getTopLeft(find.text('Alignment').first).dy;
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Alignment').first).dy,
      closeTo(contentMid, 1),
    );

    await tester.tap(find.text('Colour'));
    await tester.pump(const Duration(milliseconds: 150));
    final colourMid = tester
        .getTopLeft(find.byKey(const Key('colour-modes')))
        .dy;
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byKey(const Key('colour-modes'))).dy,
      closeTo(colourMid, 1),
    );

    // Blur and Adaptive start at the same top as the colour page.
    final colourPageTop = tester
        .getTopLeft(find.byKey(const Key('colour-page')))
        .dy;
    final colourPanel = find.byKey(const Key('editor-colour'));
    await tester.tap(
      find.descendant(of: colourPanel, matching: find.text('Blur')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    final blurMid = tester.getTopLeft(find.byKey(const Key('blur-page'))).dy;
    await tester.pumpAndSettle();
    final blurTop = tester.getTopLeft(find.byKey(const Key('blur-page'))).dy;
    expect(blurMid, closeTo(blurTop, 1));

    await tester.tap(
      find.descendant(of: colourPanel, matching: find.text('Adaptive')),
    );
    await tester.pump(const Duration(milliseconds: 150));
    final adaptiveMid = tester
        .getTopLeft(find.byKey(const ValueKey('adaptive')))
        .dy;
    await tester.pumpAndSettle();
    final adaptiveTop = tester
        .getTopLeft(find.byKey(const ValueKey('adaptive')))
        .dy;
    expect(adaptiveMid, closeTo(adaptiveTop, 1));

    expect(blurTop, closeTo(colourPageTop, 1));
    expect(adaptiveTop, closeTo(colourPageTop, 1));
  });
}
