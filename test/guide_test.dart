import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/guide/guide_controller.dart';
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

class _FailingLoader extends PhotoSessionLoader {
  const _FailingLoader();

  @override
  Future<PhotoSession> load(String path) async =>
      throw StateError('This photo could not be opened.');
}

/// The card must never sit on the control it talks about.
void _expectCardClear(WidgetTester tester) {
  final hole = tester.getRect(find.byKey(const Key('guide-hole')));
  final card = tester.getRect(find.byKey(const Key('guide-card')));
  expect(card.overlaps(hole), isFalse, reason: 'card $card hole $hole');
}

void main() {
  testWidgets('the tour walks the editor and finishes on the bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2160);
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

    // The saved answer is missing in tests, so the tour is started by hand.
    final guide = GuideController();
    guide.replay();
    guide.next(); // step 1 is the home page; the editor starts at step 2.

    await tester.pumpWidget(
      GuideScope(
        controller: guide,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: EditorScreen(
            photoPath: 'test.jpg',
            loader: _Preloaded(session),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The preview step: a card, and the frame under it.
    expect(find.text('This is your frame'), findsOneWidget);
    expect(find.text('STEP 2 OF 9'), findsOneWidget);
    _expectCardClear(tester);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Four tools'), findsOneWidget);
    _expectCardClear(tester);

    // A tap on a tab moves the tour on and the tour opens the next panel.
    await tester.tap(find.text('Layout'));
    await tester.pumpAndSettle();
    expect(find.text('Pick a design'), findsOneWidget);
    _expectCardClear(tester);

    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Pin a favourite'), findsOneWidget);
    _expectCardClear(tester);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Place the details'), findsOneWidget);
    _expectCardClear(tester);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Type over the lines'), findsOneWidget);
    _expectCardClear(tester);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Set the paper'), findsOneWidget);
    _expectCardClear(tester);

    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Finish the frame'), findsOneWidget);
    expect(find.text('STEP 9 OF 9'), findsOneWidget);
    _expectCardClear(tester);

    // A tap on a bar action ends the tour.
    await tester.tap(find.byKey(const Key('editor-full-preview')));
    await tester.pumpAndSettle();
    expect(guide.isActive, isFalse);
    expect(find.text('STEP 9 OF 9'), findsNothing);
  });

  testWidgets('the tour stays reachable when a photo fails to open', (
    tester,
  ) async {
    final guide = GuideController();
    guide.replay();
    guide.next();

    await tester.pumpWidget(
      GuideScope(
        controller: guide,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: EditorScreen(
            photoPath: 'bad.jpg',
            loader: const _FailingLoader(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No frame yet'), findsOneWidget);
    expect(find.text('This is your frame'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(guide.isActive, isFalse);
    expect(find.text('This is your frame'), findsNothing);
  });

  testWidgets('skip closes the tour and remembers it', (tester) async {
    final guide = GuideController();
    guide.replay();
    guide.next();

    await tester.pumpWidget(
      GuideScope(
        controller: guide,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.dark),
          home: const Scaffold(body: SizedBox()),
        ),
      ),
    );
    guide.skip();
    await tester.pump();
    expect(guide.isActive, isFalse);
  });
}
