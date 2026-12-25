import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_look.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _caption = FrameCaption(
  headline: 'Kamakura, Japan',
  details: 'Nikon COOLPIX P6000 · 24mm · f/2.7 · 1/60 · ISO 100',
);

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
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the template border defaults stay as designed', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    final editorial = FrameComposition(
      template: editorialTemplate,
      caption: _caption,
      photo: photo,
    );
    addTearDown(editorial.dispose);
    expect(editorial.size.height, closeTo(906, 0.01));

    final adaptive = FrameComposition(
      template: adaptiveTemplate,
      caption: _caption,
      photo: photo,
    );
    addTearDown(adaptive.dispose);
    expect(adaptive.photoRect.left, 0);
    expect(adaptive.photoRect.top, 0);
    expect(adaptive.photoRect.width, 1000);
    expect(adaptive.size.height, closeTo(835, 0.01));
  });

  test('a chosen border sets the same paper width on every side', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    for (final template in [paperTemplate, galleryTemplate]) {
      final composition = FrameComposition(
        template: template,
        caption: _caption,
        photo: photo,
        look: const FrameLook(border: 0.12),
      );
      addTearDown(composition.dispose);
      expect(
        composition.photoRect.left,
        closeTo(120, 0.01),
        reason: template.name,
      );
      expect(
        composition.photoRect.top,
        closeTo(120, 0.01),
        reason: template.name,
      );
      expect(
        composition.photoRect.width,
        closeTo(760, 0.01),
        reason: template.name,
      );
    }
  });

  test('a chosen border gives the full-bleed preset a real border', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    final composition = FrameComposition(
      template: adaptiveTemplate,
      caption: _caption,
      photo: photo,
      look: const FrameLook(border: 0.05),
    );
    addTearDown(composition.dispose);
    expect(composition.photoRect.left, closeTo(50, 0.01));
    expect(composition.photoRect.top, closeTo(50, 0.01));
    expect(composition.photoRect.width, closeTo(900, 0.01));
    // The band sits 50 units below the photo, so the border goes all round.
    expect(composition.size.height, closeTo(860, 0.01));
  });

  test('every template takes a border and still paints', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    const width = 0.2;
    for (final template in frameTemplates) {
      final plain = FrameComposition(
        template: template,
        caption: _caption,
        photo: photo,
      );
      final sized = FrameComposition(
        template: template,
        caption: _caption,
        photo: photo,
        look: const FrameLook(border: width),
      );
      addTearDown(plain.dispose);
      addTearDown(sized.dispose);

      expect(sized.photoRect.width, greaterThan(0));
      expect(sized.photoRect.height, greaterThan(0));
      expect(
        sized.photoRect.left,
        closeTo(width * 1000, 0.01),
        reason: '${template.name} must show the chosen border',
      );
      expect(
        sized.photoRect != plain.photoRect || sized.size != plain.size,
        isTrue,
        reason: '${template.name} must change with the border',
      );

      final recorder = ui.PictureRecorder();
      sized.paint(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      picture.dispose();
    }
  });

  testWidgets(
    'the layout border slider changes the frame and undo takes it back',
    (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});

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
          home: EditorScreen(
            photoPath: 'test.jpg',
            loader: _Preloaded(session),
          ),
        ),
      );
      await tester.pumpAndSettle();

      FramePreview preview() => tester.widget<FramePreview>(
        find.descendant(
          of: find.byKey(const Key('editor-preview')),
          matching: find.byType(FramePreview),
        ),
      );

      await tester.tap(find.text('Layout'));
      await tester.pumpAndSettle();
      final slider = find.descendant(
        of: find.byKey(const Key('border-slider')),
        matching: find.byType(Slider),
      );
      await tester.ensureVisible(slider);
      await tester.pumpAndSettle();
      expect(preview().look.border, isNull);
      final start = tester.widget<Slider>(slider).value;
      expect(start, closeTo(0.072 / maxBorderFraction, 0.001));

      await tester.drag(slider, const Offset(60, 0));
      await tester.pumpAndSettle();
      final chosen = preview().look.border;
      expect(chosen, isNotNull);
      expect(chosen!, greaterThan(0.072));

      await tester.tap(find.byKey(const Key('editor-undo')));
      await tester.pumpAndSettle();
      expect(preview().look.border, isNull);
    },
  );
}
