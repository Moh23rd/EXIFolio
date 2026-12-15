import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<ui.Image> _photo() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 300),
    ui.Paint()..color = const ui.Color(0xFF6E7F64),
  );
  return recorder.endRecording().toImage(400, 300);
}

class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

void main() {
  testWidgets('the panel keeps its height on every paper mode', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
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

    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    expect(find.text('Lightness'), findsOneWidget);

    final preview = tester.getRect(find.byKey(const Key('editor-preview')));
    final panel = tester.getRect(find.byKey(const Key('editor-colour')));
    final tabs = tester.getRect(find.text('Templates'));

    // The blur page is shorter. The page keeps its frame, its tab row and its
    // panel top: only the content inside the panel changes.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('editor-colour')),
        matching: find.text('Blur'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Intensity'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('editor-colour'))).top,
      panel.top,
    );
    expect(tester.getRect(find.byKey(const Key('editor-preview'))), preview);
    expect(tester.getRect(find.text('Templates')), tabs);

    // The adaptive paper has its own page, at the same height.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('editor-colour')),
        matching: find.text('Adaptive'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Tap a photo colour'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('editor-colour'))).top,
      panel.top,
    );
    expect(tester.getRect(find.byKey(const Key('editor-preview'))), preview);
    expect(tester.getRect(find.text('Templates')), tabs);

    // Back to a solid colour.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('editor-colour')),
        matching: find.text('Colour'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lightness'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('editor-colour'))).top,
      panel.top,
    );
    expect(tester.getRect(find.byKey(const Key('editor-preview'))), preview);
    expect(tester.getRect(find.text('Templates')), tabs);
  });

  testWidgets('a photo colour and a hex code both set the paper', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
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

    FramePaper? paper() => tester
        .widget<FramePreview>(
          find.descendant(
            of: find.byKey(const Key('editor-preview')),
            matching: find.byType(FramePreview),
          ),
        )
        .paper;

    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    expect(paper(), isNull);

    final colourPanel = find.byKey(const Key('editor-colour'));
    await tester.tap(
      find.descendant(of: colourPanel, matching: find.text('Adaptive')),
    );
    await tester.pumpAndSettle();
    expect(paper()?.adaptive, isTrue);

    // Each swatch is a button that makes that photo colour the paper. The
    // adaptive page stays open and marks the chosen swatch, so the user can
    // pick another photo colour at once, or go to Colour for the sliders.
    final swatches = find.byKey(const Key('adaptive-swatches'));
    expect(swatches, findsOneWidget);
    Finder swatch(int index) => find
        .descendant(of: swatches, matching: find.byType(GestureDetector))
        .at(index);
    bool chosen(int index) => tester
        .widget<Semantics>(
          find.ancestor(of: swatch(index), matching: find.byType(Semantics)).first,
        )
        .properties
        .selected!;
    final colours = session.palette.swatches;
    expect(chosen(0), isFalse);

    await tester.tap(swatch(0));
    await tester.pumpAndSettle();
    expect(paper()?.adaptive, isFalse);
    expect(paper()?.color, colours[0]);
    expect(find.textContaining('Tap a photo colour'), findsOneWidget);
    expect(find.text('Lightness'), findsNothing);
    expect(chosen(0), isTrue);
    expect(chosen(1), isFalse);

    await tester.tap(swatch(1));
    await tester.pumpAndSettle();
    expect(paper()?.color, colours[1]);
    expect(chosen(0), isFalse);
    expect(chosen(1), isTrue);

    // The Colour tab opens the sliders on the colour picked here.
    await tester.tap(
      find.descendant(of: colourPanel, matching: find.text('Colour')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lightness'), findsOneWidget);
    expect(paper()?.color, colours[1]);

    // A typed hex code applies as soon as six digits are present.
    await tester.ensureVisible(find.byKey(const Key('colour-hex')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('colour-hex')), '#1E88E5');
    await tester.pumpAndSettle();
    expect(paper()?.color?.toARGB32(), 0xFF1E88E5);
  });
}
