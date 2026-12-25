import 'dart:convert';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_look.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/frame_template.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/settings/custom_templates.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<PhotoSession> _session(ui.Image image) async => PhotoSession(
  path: 'test.jpg',
  preview: image,
  exif: const PhotoExif(
    make: 'Nikon',
    model: 'COOLPIX P6000',
    focalLength: '24mm',
    aperture: 'f/2.7',
    shutterSpeed: '1/60',
    iso: '100',
    dateTaken: null,
    tagCount: 12,
  ),
  caption: FrameCaption.fromExif(
    const PhotoExif(
      make: 'Nikon',
      model: 'COOLPIX P6000',
      focalLength: '24mm',
      aperture: 'f/2.7',
      shutterSpeed: '1/60',
      iso: '100',
      dateTaken: null,
      tagCount: 12,
    ),
  ),
  format: ImageFormat.jpeg,
);

const _saved = CustomTemplate(
  id: 'custom-1',
  name: 'Night Print',
  templateId: 'gallery',
  look: FrameLook(
    placement: CaptionPlacement.overlayBottom,
    mark: FrameMark.left,
    border: 0.09,
  ),
  paper: FramePaper.color(Color(0xFF203040)),
  aspect: 1.5,
  alignment: CaptionAlignment.right,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('user templates are stored with their look and paper', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await CustomTemplates.save([_saved]), isTrue);

    final loaded = await CustomTemplates.load();
    expect(loaded, hasLength(1));
    final item = loaded.single;
    expect(item.id, 'custom-1');
    expect(item.name, 'Night Print');
    expect(item.templateId, 'gallery');
    expect(item.look.placement, CaptionPlacement.overlayBottom);
    expect(item.look.mark, FrameMark.left);
    expect(item.look.border, closeTo(0.09, 1e-9));
    expect(item.paper?.color, const Color(0xFF203040));
    expect(item.aspect, 1.5);
    expect(item.alignment, CaptionAlignment.right);
  });

  test('a broken template record does not hide the good ones', () async {
    SharedPreferences.setMockInitialValues({
      'custom_templates': [
        'not json',
        jsonEncode(_saved.toJson()),
        jsonEncode({'id': 'bad'}),
      ],
    });
    final loaded = await CustomTemplates.load();
    expect(loaded.map((item) => item.name), ['Night Print']);
  });

  testWidgets('a custom template saves, applies, renames and deletes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});

    final image = await tester.runAsync(_photo);
    final session = await _session(image!);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(photoPath: 'test.jpg', loader: _Preloaded(session)),
      ),
    );
    await tester.pumpAndSettle();

    FramePreview preview() => tester.widget<FramePreview>(
      find.descendant(
        of: find.byKey(const Key('editor-preview')),
        matching: find.byType(FramePreview),
      ),
    );

    // Start from Gallery, pick a paper colour and move the border.
    await tester.tap(find.bySemanticsLabel(RegExp('^Gallery template')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('colour-hex')), '#203040');
    await tester.pumpAndSettle();
    expect(preview().paper?.color, const Color(0xFF203040));

    await tester.tap(find.text('Layout'));
    await tester.pumpAndSettle();
    final slider = find.descendant(
      of: find.byKey(const Key('border-slider')),
      matching: find.byType(Slider),
    );
    await tester.ensureVisible(slider);
    await tester.pumpAndSettle();
    await tester.drag(slider, const Offset(40, 0));
    await tester.pumpAndSettle();
    final chosenBorder = preview().look.border;
    expect(chosenBorder, isNotNull);

    // Save the design under a name.
    await tester.tap(find.byTooltip('Save as template'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('template-name-field')),
      'Night Print',
    );
    await tester.pump();
    await tester.tap(find.text('SAVE TEMPLATE'));
    await tester.pumpAndSettle();

    final stored = await tester.runAsync(CustomTemplates.load);
    expect(stored!.single.name, 'Night Print');
    expect(stored.single.templateId, 'gallery');
    expect(stored.single.look.border, closeTo(chosenBorder!, 1e-9));
    expect(stored.single.paper?.color, const Color(0xFF203040));

    // The saved card sits first in the template grid.
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('^Night Print template')),
      findsOneWidget,
    );

    // Switch to Paper, then tap the saved template: its settings come back.
    await tester.tap(find.bySemanticsLabel(RegExp('^Paper template')));
    await tester.pumpAndSettle();
    expect(preview().template.id, 'paper');
    // A border is one adjustment across templates, so it stays.
    expect(preview().look.border, closeTo(chosenBorder, 1e-9));
    // Change the paper, so the saved template has something to bring back.
    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('colour-hex')), '#AA5533');
    await tester.pumpAndSettle();
    expect(preview().paper?.color, const Color(0xFFAA5533));
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(RegExp('^Night Print template')));
    await tester.pumpAndSettle();
    expect(preview().template.id, 'gallery');
    expect(preview().paper?.color, const Color(0xFF203040));
    expect(preview().look.border, closeTo(chosenBorder, 1e-9));
    expect(find.text('Night Print'), findsWidgets);

    // Long press to rename it.
    await tester.longPress(
      find.bySemanticsLabel(RegExp('^Night Print template')),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('template-name-field')))
          .controller!
          .text,
      'Night Print',
    );
    await tester.enterText(
      find.byKey(const Key('template-name-field')),
      'Night Frame',
    );
    await tester.pump();
    await tester.tap(find.text('RENAME'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('^Night Frame template')),
      findsOneWidget,
    );
    expect(
      (await tester.runAsync(CustomTemplates.load))!.single.name,
      'Night Frame',
    );

    // Long press to delete it, with a confirmation.
    await tester.longPress(
      find.bySemanticsLabel(RegExp('^Night Frame template')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(find.text('Delete template?'), findsOneWidget);
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('^Night Frame template')),
      findsNothing,
    );
    expect(await tester.runAsync(CustomTemplates.load), isEmpty);
    // The frame stays, with the base design name back in the bar.
    expect(preview().template.id, 'gallery');
  });

  testWidgets('a saved template applies to a new photo without edits', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(_photo);
    final session = await _session(image!);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(
          photoPath: 'test.jpg',
          loader: _Preloaded(session),
          customTemplatesLoader: () async => [_saved],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(RegExp('^Night Print template')));
    await tester.pumpAndSettle();

    final preview = tester.widget<FramePreview>(
      find.descendant(
        of: find.byKey(const Key('editor-preview')),
        matching: find.byType(FramePreview),
      ),
    );
    expect(preview.template.id, 'gallery');
    expect(preview.paper?.color, const Color(0xFF203040));
    expect(preview.look.border, closeTo(0.09, 1e-9));
    expect(preview.alignment, CaptionAlignment.right);
    expect(preview.aspect, 1.5);
    // The photo's own words stay, with no template words saved.
    expect(preview.caption.details, contains('Nikon COOLPIX P6000'));
    expect(find.text('Night Print'), findsWidgets);
  });
}
