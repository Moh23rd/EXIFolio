import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/screen_bar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

/// The template name in the top bar.
Finder _title(String name) => find.descendant(
  of: find.byType(ScreenBar),
  matching: find.text(name),
);

/// Says if the strip marks a template card as the chosen one.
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

/// Opacity of one strip arrow: 1 is live, 0.3 is the end of the row.
double _arrowOpacity(WidgetTester tester, String tooltip) {
  final opacity = tester.widget<AnimatedOpacity>(
    find.descendant(
      of: find.byTooltip(tooltip),
      matching: find.byType(AnimatedOpacity),
    ),
  );
  return opacity.opacity;
}

void main() {
  testWidgets('the strip arrows step the row and a card picks the template', (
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

    // The editor opens on the first template.
    expect(find.text('1 / 9'), findsOneWidget);
    expect(_title('Paper'), findsOneWidget);
    expect(_arrowOpacity(tester, 'Previous template'), 0.3);
    _expectSelected(tester, 'Paper', selected: true);

    // A step forward moves the row one card and keeps the pick as it was, so
    // the counter still names the first template.
    await tester.tap(find.byTooltip('Next template'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 9'), findsOneWidget);
    expect(_title('Paper'), findsOneWidget);
    expect(_arrowOpacity(tester, 'Previous template'), 1);

    // A step back returns the row to the start, and the arrow goes dim.
    await tester.tap(find.byTooltip('Previous template'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 9'), findsOneWidget);
    expect(_arrowOpacity(tester, 'Previous template'), 0.3);

    // A tap on a card picks that template.
    await tester.tap(find.bySemanticsLabel(RegExp('^Gallery template')));
    await tester.pumpAndSettle();
    expect(_title('Gallery'), findsOneWidget);
    expect(find.text('2 / 9'), findsOneWidget);
    _expectSelected(tester, 'Gallery', selected: true);
    _expectSelected(tester, 'Paper', selected: false);
    semantics.dispose();
  });
}
