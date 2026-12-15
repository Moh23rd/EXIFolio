import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_template.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/screens/editor_text_sheet.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/editor_panels.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A small solid photo, enough to lay out and paint a frame.
Future<ui.Image> _photo({int width = 400, int height = 300}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    ui.Paint()..color = const ui.Color(0xFF6B8E5A),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

/// Paints [composition] and returns its RGBA pixels.
Future<Uint8List> _paint(FrameComposition composition) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  composition.paint(canvas);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    composition.size.width.round(),
    composition.size.height.round(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

/// Counts pixels in the box that are not the paper colour.
int _ink(
  Uint8List pixels,
  int width,
  int x0,
  int x1,
  int y0,
  int y1,
  ui.Color paper,
) {
  final r = (paper.r * 255).round();
  final g = (paper.g * 255).round();
  final b = (paper.b * 255).round();
  var count = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final i = (y * width + x) * 4;
      final diff =
          (pixels[i] - r).abs() +
          (pixels[i + 1] - g).abs() +
          (pixels[i + 2] - b).abs();
      if (diff > 60) count++;
    }
  }
  return count;
}

class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);
  final PhotoSession session;
  @override
  Future<PhotoSession> load(String path) async => session;
}

void main() {
  test(
    'the handwritten template is a square print with the photo centred',
    () async {
      // A portrait 3:4 photo gives the square print of the reference.
      final photo = await _photo(width: 300, height: 400);
      addTearDown(photo.dispose);

      expect(handwrittenTemplate.captionStyle, CaptionStyle.handwritten);
      expect(handwrittenTemplate.defaultHeadline, 'Typical of Me');
      expect(handwrittenTemplate.defaultSignature, 'hanfey');
      expect(handwrittenTemplate.paper, const ui.Color(0xFFFEFEF2));
      expect(handwrittenTemplate.ink, const ui.Color(0xFF5C2A24));

      final composition = FrameComposition(
        template: handwrittenTemplate,
        caption: const FrameCaption(details: 'No EXIF camera data'),
        photo: photo,
        paper: handwrittenTemplate.defaultPaper,
      );
      addTearDown(composition.dispose);

      final width = composition.size.width;
      final rect = composition.photoRect;
      expect(width, 1000);
      expect(composition.size.height, closeTo(width, 10));
      // Same margin left and right, and the same margin above and below.
      expect(rect.left, closeTo(width - rect.right, 0.5));
      expect(rect.top, closeTo(composition.size.height - rect.bottom, 0.5));
      expect(rect.width / rect.height, closeTo(3 / 4, 0.01));
    },
  );

  test('the defaults write a caption in the top margin and a signature at '
      'the foot', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    final composition = FrameComposition(
      template: handwrittenTemplate,
      caption: const FrameCaption(details: 'No EXIF camera data'),
      photo: photo,
      paper: handwrittenTemplate.defaultPaper,
    );
    addTearDown(composition.dispose);
    final pixels = await _paint(composition);
    final w = composition.size.width.round();
    final h = composition.size.height.round();
    final paper = handwrittenTemplate.paper;
    final rect = composition.photoRect;
    final top = rect.top.floor() - 2;
    final foot = rect.bottom.ceil() + 2;

    // The caption is in the top margin on the left, above the photo.
    expect(_ink(pixels, w, 0, w, 0, top, paper), greaterThan(60));
    expect(_ink(pixels, w, (w * 0.85).round(), w, 0, top, paper), 0);
    // The signature is in the bottom margin on the right, below the photo.
    expect(_ink(pixels, w, 0, w, foot, h, paper), greaterThan(60));
    expect(_ink(pixels, w, 0, (w * 0.45).round(), foot, h, paper), 0);
  });

  test('typed words replace the defaults and empty lines clear them', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    final base = FrameCaption.fromExif(PhotoExif.empty);
    final typed = base
        .withText(const FrameText(headline: 'Summer 2026'))
        .withNotes(signature: 'Moh');
    expect(typed.headline, 'Summer 2026');
    expect(typed.signature, 'Moh');

    final cleared = base
        .withText(const FrameText(headline: ''))
        .withNotes(signature: '');
    expect(cleared.headline, '');
    expect(cleared.signature, '');

    // Untouched, both lines stay null so the template's own words show.
    expect(base.headline, isNull);
    expect(base.signature, isNull);
    expect(base.withText(const FrameText()).headline, isNull);
    expect(base.withNotes().signature, isNull);

    final composition = FrameComposition(
      template: handwrittenTemplate,
      caption: cleared,
      photo: photo,
      paper: handwrittenTemplate.defaultPaper,
    );
    addTearDown(composition.dispose);
    final pixels = await _paint(composition);
    final w = composition.size.width.round();
    final h = composition.size.height.round();
    final paper = handwrittenTemplate.paper;
    final rect = composition.photoRect;
    expect(
      _ink(pixels, w, 0, w, 0, rect.top.floor() - 2, paper),
      0,
      reason: 'a cleared caption leaves the top margin blank',
    );
    expect(
      _ink(pixels, w, 0, w, rect.bottom.ceil() + 2, h, paper),
      0,
      reason: 'a cleared signature leaves the bottom margin blank',
    );
  });

  test(
    'a text box leaves the handwritten signature at the right edge',
    () async {
      final photo = await _photo();
      addTearDown(photo.dispose);

      final caption = const FrameCaption(details: 'No EXIF camera data')
          .withNotes(textBox: 'A note');
      final composition = FrameComposition(
        template: handwrittenTemplate,
        caption: caption,
        photo: photo,
        paper: handwrittenTemplate.defaultPaper,
      );
      addTearDown(composition.dispose);
      final pixels = await _paint(composition);
      final w = composition.size.width.round();
      final h = composition.size.height.round();
      final paper = handwrittenTemplate.paper;
      final foot = composition.photoRect.bottom.ceil() + 2;

      expect(
        _ink(pixels, w, (w * 0.5).round(), w, foot, h, paper),
        greaterThan(30),
        reason: 'the signature stays under the right edge of the photo',
      );
    },
  );

  testWidgets(
    'a place in the file shows in the Handwritten caption and returns on Use the file',
    (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      const exif = PhotoExif(placeName: 'Tokyo, Japan', tagCount: 12);
      final image = await tester.runAsync(_photo);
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
          ),
        ),
      );
      await tester.pumpAndSettle();

      final grid = find.descendant(
        of: find.byKey(const Key('editor-templates')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Handwritten'),
        300,
        scrollable: grid,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Handwritten'));
      await tester.pumpAndSettle();

      FrameCaption caption() => tester
          .widget<FramePreview>(
            find.descendant(
              of: find.byKey(const Key('editor-preview')),
              matching: find.byType(FramePreview),
            ),
          )
          .caption;
      expect(caption().headline, 'Tokyo, Japan');

      await tester.tap(find.text('Content'));
      await tester.pumpAndSettle();
      expect(find.text('Tokyo, Japan'), findsOneWidget);
      expect(find.text('Typical of Me'), findsNothing);
      expect(find.text('Alignment'), findsNothing);
      expect(find.text('Caption'), findsNothing);
      expect(find.text('Date'), findsNothing);
      expect(find.text('Text box'), findsOneWidget);

      await tester.tap(find.text('Tokyo, Japan'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Tokyo, Japan'), findsOneWidget);
      await tester.tap(find.text('SAVE'));
      await tester.pumpAndSettle();
      expect(caption().headline, 'Tokyo, Japan');

      await tester.tap(find.text('Tokyo, Japan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('USE THE FILE'));
      await tester.pumpAndSettle();
      expect(caption().headline, 'Tokyo, Japan');

      // Clearing the field hides the place; Use the file brings it back.
      await tester.tap(find.text('Tokyo, Japan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text('SAVE'));
      await tester.pumpAndSettle();
      expect(caption().headline, '');
      expect(find.text('Cleared'), findsOneWidget);
      await tester.tap(find.text('Cleared'));
      await tester.pumpAndSettle();
      expect(find.text('USE THE FILE'), findsOneWidget);
      await tester.tap(find.text('USE THE FILE'));
      await tester.pumpAndSettle();
      expect(caption().headline, 'Tokyo, Japan');
      expect(find.text('Tokyo, Japan'), findsOneWidget);
    },
  );

  testWidgets('the content panel edits the handwritten caption and signature', (
    tester,
  ) async {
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
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(photoPath: 'test.jpg', loader: _Preloaded(session)),
      ),
    );
    await tester.pumpAndSettle();

    // Pick the handwritten template at the end of the templates grid.
    final grid = find.descendant(
      of: find.byKey(const Key('editor-templates')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Handwritten'),
      300,
      scrollable: grid,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Handwritten'));
    await tester.pumpAndSettle();

    FramePreview preview() => tester.widget<FramePreview>(
      find.descendant(
        of: find.byKey(const Key('editor-preview')),
        matching: find.byType(FramePreview),
      ),
    );
    FrameCaption caption() => preview().caption;
    expect(preview().template.id, 'handwritten');

    await tester.tap(find.text('Content'));
    await tester.pumpAndSettle();

    // Both lines start with the template's words in the tiles.
    expect(find.text('Typical of Me'), findsOneWidget);
    expect(find.text('hanfey'), findsOneWidget);

    await tester.ensureVisible(find.text('Typical of Me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Typical of Me'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Typical of Me'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Beach day');
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(caption().headline, 'Beach day');
    expect(find.text('Beach day'), findsOneWidget);

    await tester.ensureVisible(find.text('hanfey'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('hanfey'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'hanfey'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Moh');
    await tester.tap(find.text('SAVE'));
    await tester.pumpAndSettle();
    expect(caption().signature, 'Moh');
    expect(find.text('Moh'), findsOneWidget);

    // Clear takes the caption off the frame, and the default stays off.
    await tester.tap(find.text('Beach day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CLEAR'));
    await tester.pumpAndSettle();
    expect(caption().headline, '');
    expect(find.text('Beach day'), findsNothing);
    expect(find.text('Cleared'), findsOneWidget);

    // Clear does the same for the signature.
    await tester.tap(find.text('Moh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CLEAR'));
    await tester.pumpAndSettle();
    expect(caption().signature, '');
    expect(find.text('Moh'), findsNothing);
    expect(find.text('Cleared'), findsNWidgets(2));

    // Reset puts the template's own caption and signature back.
    await tester.tap(find.byKey(const Key('editor-reset')));
    await tester.pumpAndSettle();
    expect(caption().headline, isNull);
    expect(caption().signature, isNull);
    expect(find.text('Typical of Me'), findsOneWidget);
    expect(find.text('hanfey'), findsOneWidget);
  });

  testWidgets('every template edits the text fields it prints', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final edited = <EditorTextField>[];

    for (final template in frameTemplates) {
      edited.clear();
      final handwritten = template.captionStyle == CaptionStyle.handwritten;
      final expected = handwritten
          ? const [
              EditorTextField.headline,
              EditorTextField.signature,
              EditorTextField.textBox,
            ]
          : EditorTextField.values;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: Scaffold(
            body: EditorContentPanel(
              text: const FrameText(
                headline: 'Typed headline',
                details: 'Typed caption',
              ),
              signature: 'Typed signature',
              textBox: 'Typed note',
              baseHeadline: 'From file place',
              baseDetails: 'From file caption',
              baseDate: 'From file date',
              defaultHeadline: template.defaultHeadline,
              defaultSignature: template.defaultSignature,
              alignment: template.captionAlignment,
              noExif: false,
              showDetails: !handwritten,
              showDate: !handwritten,
              showAlignment: !handwritten,
              onEdit: edited.add,
              onAlignment: (_) {},
              onHideNoExif: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final field in EditorTextField.values) {
        final tile = find.text(field.label);
        if (expected.contains(field)) {
          expect(
            tile,
            findsOneWidget,
            reason: '${template.id}: ${field.label}',
          );
          await tester.ensureVisible(tile);
          await tester.pumpAndSettle();
          await tester.tap(tile);
          await tester.pumpAndSettle();
        } else {
          expect(tile, findsNothing, reason: '${template.id}: ${field.label}');
        }
      }
      expect(edited, expected, reason: template.id);
    }
  });
}
