import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/aspect_ratio_screen.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/screens/frame_color_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/frame_preview.dart';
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

const _caption = FrameCaption(details: 'ISO 100');

/// Gives the editor the same session every time, with no file on disk.
class _Preloaded extends PhotoSessionLoader {
  const _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

void main() {
  test('caption position only applies to the standard layouts', () {
    expect(paperTemplate.usesCaptionAlignment, isTrue);
    expect(galleryTemplate.usesCaptionAlignment, isTrue);
    expect(editorialTemplate.usesCaptionAlignment, isTrue);
    expect(phoneTemplate.usesCaptionAlignment, isFalse);
    expect(hazeTemplate.usesCaptionAlignment, isFalse);
    expect(collageTemplate.usesCaptionAlignment, isFalse);
    expect(journalTemplate.usesCaptionAlignment, isFalse);
  });

  testWidgets('the aspect screen returns the chosen shape', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    AspectRatioResult? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<AspectRatioResult>(
                    MaterialPageRoute(
                      builder: (_) => AspectRatioScreen(
                        photo: image!,
                        caption: _caption,
                        template: paperTemplate,
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1:1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));

    // The preview is between the old shape and 1:1, so the frame resizes and
    // does not swap in one step.
    var preview = tester.widget<FramePreview>(find.byType(FramePreview));
    expect(preview.aspect, isNotNull);
    expect(preview.aspect, isNot(closeTo(1, 0.0001)));

    await tester.pumpAndSettle();
    preview = tester.widget<FramePreview>(find.byType(FramePreview));
    expect(preview.aspect, closeTo(1, 0.0001));

    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.aspect, 1);
  });

  testWidgets('the template-colour reset returns the template colour', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    FrameColorResult? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<FrameColorResult>(
                    MaterialPageRoute(
                      builder: (_) => FrameColorScreen(
                        photo: image!,
                        caption: _caption,
                        template: hazeTemplate,
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Haze starts with a blurred border; the reset must choose the paper
    // colour, not that blur.
    expect(find.text('BLUR'), findsOneWidget);
    final reset = find.text('USE THE TEMPLATE COLOUR');
    await tester.scrollUntilVisible(
      reset,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.paper.blur, isFalse);
    expect(result!.paper.color, hazeTemplate.paper);
  });

  testWidgets('the colour screen returns a blurred paper', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    FrameColorResult? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<FrameColorResult>(
                    MaterialPageRoute(
                      builder: (_) => FrameColorScreen(
                        photo: image!,
                        caption: _caption,
                        template: paperTemplate,
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BLUR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.paper.blur, isTrue);
  });

  testWidgets('the editor applies the aspect and blur choices', (tester) async {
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

    await tester.tap(find.text('ASPECT'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1:1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();

    var preview = tester.widget<FramePreview>(find.byType(FramePreview).first);
    expect(preview.aspect, 1);

    await tester.tap(find.text('COLOUR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BLUR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DONE'));
    await tester.pumpAndSettle();

    preview = tester.widget<FramePreview>(find.byType(FramePreview).first);
    expect(preview.paper?.blur, isTrue);

    // The standard Paper template shows the caption position control.
    expect(find.text('CAPTION POSITION'), findsOneWidget);

    // A split-caption template sets its own positions, so the control goes.
    for (var step = 0; step < 6; step++) {
      await tester.tap(find.byTooltip('Next template'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('HAZE'));
    await tester.pumpAndSettle();
    expect(find.text('CAPTION POSITION'), findsNothing);
  });
}
