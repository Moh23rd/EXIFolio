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
  return recorder.endRecording().toImage(400, 300);
}

class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

void main() {
  testWidgets('blur closes the gap and grows the frame smoothly', (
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

    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    expect(find.text('Lightness'), findsOneWidget);

    final preview = tester.getRect(find.byKey(const Key('editor-preview')));
    final colour = tester.getRect(find.byKey(const Key('editor-colour')));

    await tester.tap(find.text('Blur'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));

    // Mid-way: the panel is between the two heights, so it never jumps.
    final mid = tester.getRect(find.byKey(const Key('editor-colour')));

    await tester.pumpAndSettle();
    final blur = tester.getRect(find.byKey(const Key('editor-colour')));

    // The blur page is shorter, and its words sit near the foot of the panel.
    expect(mid.height, lessThan(colour.height));
    expect(mid.height, greaterThan(colour.height - 60));
    expect(blur.height, lessThan(colour.height - 20));
    expect(blur.bottom, moreOrLessEquals(colour.bottom));
    final note = tester.getRect(
      find.textContaining('The border is a soft copy'),
    );
    // The words end at the foot of the panel: no band of empty paper.
    expect(blur.bottom - note.bottom, lessThan(18));

    // The bar and the top of the preview keep their place; only the frame
    // grows, and the top edge stays put.
    expect(
      tester.getRect(find.byKey(const Key('editor-preview'))).topLeft,
      preview.topLeft,
    );
    expect(
      tester.getRect(find.byKey(const Key('editor-preview'))).bottom,
      greaterThan(preview.bottom),
    );

    // And back again.
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('editor-colour')),
        matching: find.text('Colour'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lightness'), findsOneWidget);
    final back = tester.getRect(find.byKey(const Key('editor-colour')));
    expect(back.height, moreOrLessEquals(colour.height, epsilon: 1));
    expect(back.bottom, moreOrLessEquals(colour.bottom));
    expect(
      tester.getRect(find.byKey(const Key('editor-preview'))).topLeft,
      preview.topLeft,
    );
  });
}
