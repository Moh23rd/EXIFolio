import 'dart:async';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/settings/template_favourites.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A plain green photo, so the frame has pixels to draw.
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

/// Gives the editor the same session every time, with no file on disk.
class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

/// Says if the panel marks a template card as the chosen one.
void _expectSelected(
  WidgetTester tester,
  String name, {
  required bool selected,
}) {
  final card = tester.getSemantics(
    find.bySemanticsLabel(RegExp('^$name template')),
  );
  expect(
    card.flagsCollection.isSelected,
    selected ? ui.Tristate.isTrue : ui.Tristate.isFalse,
    reason: 'the $name card should ${selected ? '' : 'not '}be selected',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pinned templates are stored on the phone', () async {
    SharedPreferences.setMockInitialValues({
      'favourite_templates': ['gallery'],
    });
    expect(await TemplateFavourites.load(), {'gallery'});

    await TemplateFavourites.save({'paper', 'gallery'});
    expect(await TemplateFavourites.load(), {'paper', 'gallery'});
  });

  testWidgets('a card picks the template, and the undo button takes it back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();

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

    // The editor opens on the first template, in the template panel.
    expect(find.text('Paper'), findsWidgets);
    expect(find.text('Templates'), findsOneWidget);
    _expectSelected(tester, 'Paper', selected: true);

    // A tap on a card picks that template.
    await tester.tap(find.bySemanticsLabel(RegExp('^Gallery template')));
    await tester.pumpAndSettle();
    expect(find.text('Gallery'), findsWidgets);
    _expectSelected(tester, 'Gallery', selected: true);
    _expectSelected(tester, 'Paper', selected: false);

    // Undo brings the first template back.
    await tester.tap(find.byKey(const Key('editor-undo')));
    await tester.pumpAndSettle();
    expect(find.text('Paper'), findsWidgets);
    _expectSelected(tester, 'Paper', selected: true);

    // The panel shows every design, with no filter row above it.
    expect(find.text('All'), findsNothing);
    expect(find.text('Outside Photo'), findsNothing);
    expect(find.text('Inside Photo'), findsNothing);
    _expectSelected(tester, 'Paper', selected: true);
    semantics.dispose();
  });

  testWidgets('a long press pins templates to the top, and unpinning works', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({});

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

    final paper = find.bySemanticsLabel(RegExp('^Paper template'));
    final gallery = find.bySemanticsLabel(RegExp('^Gallery template'));
    final instax = find.bySemanticsLabel(RegExp('^Instax template'));
    final paperTop = tester.getTopLeft(paper).dy;
    // Instax starts on the second row.
    expect(tester.getTopLeft(instax).dy, greaterThan(paperTop));
    expect(find.byIcon(Icons.star_rounded), findsNothing);

    // Pin a design from the second row: it takes the first place.
    await tester.longPress(instax);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(tester.getTopLeft(instax).dy, closeTo(paperTop, 0.5));
    expect(tester.getTopLeft(instax).dx, lessThan(tester.getTopLeft(paper).dx));

    // A second pin joins it at the top, before the first favourite.
    await tester.longPress(gallery);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(2));
    final galleryTop = tester.getTopLeft(gallery);
    final instaxTop = tester.getTopLeft(instax);
    expect(galleryTop.dy, closeTo(instaxTop.dy, 0.5));
    expect(galleryTop.dx, lessThan(instaxTop.dx));

    // A second long press unpins, and the choice is saved.
    await tester.longPress(gallery);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 20));
    final saved = await tester.runAsync(TemplateFavourites.load);
    expect(saved, contains('instax'));
    expect(saved, isNot(contains('gallery')));
    semantics.dispose();
  });

  testWidgets('a quick pin before the saved pins load keeps every pin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({
      'favourite_templates': ['paper', 'gallery'],
    });
    final savedPins = Completer<Set<String>>();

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
        home: EditorScreen(
          photoPath: 'test.jpg',
          loader: _Preloaded(session),
          favouritesLoader: () => savedPins.future,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The saved pins are still on their way. A quick long press pins Instax.
    final instax = find.bySemanticsLabel(RegExp('^Instax template'));
    await tester.longPress(instax);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    // No early save may wipe the saved pins while the read is open.
    final before = await tester.runAsync(TemplateFavourites.load);
    expect(before, {'paper', 'gallery'});

    // The saved pins arrive. The quick pin stays, and Paper and Gallery are
    // not lost.
    savedPins.complete({'paper', 'gallery'});
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    final paperTop = tester
        .getTopLeft(find.bySemanticsLabel(RegExp('^Paper template')))
        .dy;
    expect(
      tester.getTopLeft(find.bySemanticsLabel(RegExp('^Gallery template'))).dy,
      closeTo(paperTop, 0.5),
    );
    expect(tester.getTopLeft(instax).dy, closeTo(paperTop, 0.5));

    // The merged set is written to the phone.
    await tester.pump(const Duration(milliseconds: 20));
    final written = await tester.runAsync(TemplateFavourites.load);
    expect(written, {'paper', 'gallery', 'instax'});
    semantics.dispose();
  });

  testWidgets('a failed read leaves the saved pins alone', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    SharedPreferences.setMockInitialValues({
      'favourite_templates': ['paper', 'gallery'],
    });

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
        home: EditorScreen(
          photoPath: 'test.jpg',
          loader: _Preloaded(session),
          favouritesLoader: () async => throw StateError('no read'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The read failed, so no saved pins show. A pin in this visit still
    // shows, but it must not write over the saved pins.
    await tester.longPress(find.bySemanticsLabel(RegExp('^Instax template')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 20));
    final stored = await tester.runAsync(TemplateFavourites.load);
    expect(stored, {'paper', 'gallery'});
    semantics.dispose();
  });
}
