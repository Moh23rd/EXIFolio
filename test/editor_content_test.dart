import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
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
  testWidgets('content panel can hide the no-EXIF line', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    final session = PhotoSession(
      path: 'test.jpg',
      preview: image!,
      exif: PhotoExif.empty,
      caption: FrameCaption.fromExif(PhotoExif.empty),
      format: ImageFormat.jpeg,
    );
    expect(session.caption.details, 'No EXIF camera data');

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(photoPath: 'test.jpg', loader: _Preloaded(session)),
      ),
    );
    await tester.pumpAndSettle();

    FrameCaption caption() => tester
        .widget<FramePreview>(
          find.descendant(
            of: find.byKey(const Key('editor-preview')),
            matching: find.byType(FramePreview),
          ),
        )
        .caption;

    await tester.tap(find.text('Content'));
    await tester.pumpAndSettle();
    final option = find.byKey(const Key('no-exif-option'));
    expect(option, findsOneWidget);
    bool toggled() => tester
        .widget<Semantics>(
          find.descendant(of: option, matching: find.byType(Semantics)).first,
        )
        .properties
        .toggled!;
    expect(toggled(), isFalse);

    await tester.ensureVisible(option);
    await tester.pumpAndSettle();
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(caption().details, '');
    expect(toggled(), isTrue);
    expect(find.text('Hidden'), findsOneWidget);

    // Undo brings the line back.
    await tester.tap(find.byKey(const Key('editor-undo')));
    await tester.pumpAndSettle();
    expect(caption().details, 'No EXIF camera data');
    expect(toggled(), isFalse);

    // And the switch puts it back after a hide.
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(caption().details, '');
    await tester.tap(option);
    await tester.pumpAndSettle();
    expect(caption().details, 'No EXIF camera data');
  });

  testWidgets('no option when the photo has camera data', (tester) async {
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
    await tester.tap(find.text('Content'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('no-exif-option')), findsNothing);
  });

  testWidgets('use the file restores a line instead of clearing it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    final exif = PhotoExif(
      make: 'Nikon',
      model: 'COOLPIX P6000',
      focalLength: '24mm',
      aperture: 'f/2.7',
      shutterSpeed: '1/60',
      iso: '100',
      dateTaken: DateTime(2008, 10, 22, 16, 28),
      placeName: 'Kamakura, Japan',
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

    FrameCaption caption() => tester
        .widget<FramePreview>(
          find.descendant(
            of: find.byKey(const Key('editor-preview')),
            matching: find.byType(FramePreview),
          ),
        )
        .caption;

    await tester.tap(find.text('Content'));
    await tester.pumpAndSettle();
    expect(find.text('Kamakura, Japan'), findsOneWidget);
    expect(find.textContaining('Nikon COOLPIX P6000'), findsOneWidget);
    expect(find.textContaining('22 October 2008'), findsOneWidget);

    // Opening the sheet starts from the value on the frame, and Save with no
    // typing keeps that line.
    await tester.tap(find.text('Kamakura, Japan'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Kamakura, Japan'), findsOneWidget);
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(caption().headline, 'Kamakura, Japan');

    // Type over it, then use the file to put the place back.
    await tester.tap(find.text('Kamakura, Japan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Kyoto');
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(caption().headline, 'Kyoto');
    expect(find.text('Kyoto'), findsOneWidget);

    await tester.tap(find.text('Kyoto'));
    await tester.pumpAndSettle();
    expect(find.text('USE THE FILE'), findsOneWidget);
    await tester.tap(find.text('USE THE FILE'));
    await tester.pumpAndSettle();
    expect(caption().headline, 'Kamakura, Japan');
    expect(find.text('Kamakura, Japan'), findsOneWidget);

    // Clearing the field hides the place; reopening still offers the file line.
    await tester.tap(find.text('Kamakura, Japan'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(caption().headline, '');
    expect(find.text('Cleared'), findsOneWidget);
    await tester.tap(find.text('Cleared'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('USE THE FILE'));
    await tester.pumpAndSettle();
    expect(caption().headline, 'Kamakura, Japan');
  });
}
