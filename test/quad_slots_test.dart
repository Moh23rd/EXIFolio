import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_importer.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// One colour of a photo, in 0..255 values.
typedef _Pixel = ({int red, int green, int blue});

/// A flat photo, so each box has a colour the test can find.
Future<ui.Image> _solid(Color color) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(
    recorder,
  ).drawRect(const ui.Rect.fromLTWH(0, 0, 400, 300), ui.Paint()..color = color);
  final picture = recorder.endRecording();
  final image = await picture.toImage(400, 300);
  picture.dispose();
  return image;
}

const _exif = PhotoExif(
  make: 'Nikon',
  model: 'COOLPIX P6000',
  focalLength: '24mm',
  aperture: 'f/2.7',
  shutterSpeed: '1/60',
  iso: '100',
  dateTaken: null,
  tagCount: 12,
);

PhotoSession _session(String path, ui.Image image) => PhotoSession(
  path: path,
  preview: image,
  exif: _exif,
  caption: FrameCaption.fromExif(_exif),
  format: ImageFormat.jpeg,
);

/// A picker that returns the given paths in turn and counts each open.
class _Picked extends PhotoImporter {
  _Picked(this.paths);

  final List<String> paths;
  int calls = 0;

  @override
  Future<String?> pickFromGallery() async {
    calls += 1;
    return paths.isEmpty ? null : paths.removeAt(0);
  }
}

class _Loaded extends PhotoSessionLoader {
  const _Loaded(this.sessions);

  final Map<String, PhotoSession> sessions;

  @override
  Future<PhotoSession> load(String path) async => sessions[path]!;
}

/// The colour under the middle of one box, away from the plus of an empty box.
Future<_Pixel> _slotPixel(WidgetTester tester, int slot) async {
  final boundaryFinder = find.byKey(const Key('editor-preview-canvas'));
  final boundary = tester.renderObject<RenderRepaintBoundary>(boundaryFinder);
  final origin = tester.getTopLeft(boundaryFinder);
  final cell = tester.getRect(find.byKey(ValueKey('editor-slot-$slot')));
  final point =
      Offset(cell.left + cell.width * 0.8, cell.top + cell.height * 0.75) -
      origin;
  final pixel = await tester.runAsync(() async {
    final image = await boundary.toImage();
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final x = point.dx.round().clamp(0, image.width - 1);
      final y = point.dy.round().clamp(0, image.height - 1);
      final offset = (y * image.width + x) * 4;
      return (
        red: data!.getUint8(offset),
        green: data.getUint8(offset + 1),
        blue: data.getUint8(offset + 2),
      );
    } finally {
      image.dispose();
    }
  });
  return pixel!;
}

void _expectColour(
  _Pixel pixel,
  String where, {
  required int red,
  required int green,
  required int blue,
}) {
  expect(pixel.red, closeTo(red, 36), reason: '$where: red');
  expect(pixel.green, closeTo(green, 36), reason: '$where: green');
  expect(pixel.blue, closeTo(blue, 36), reason: '$where: blue');
}

/// An empty box shows the plain paper, so its channels stay close together.
void _expectEmpty(_Pixel pixel, String where) {
  var max = pixel.red;
  var min = pixel.red;
  for (final value in [pixel.green, pixel.blue]) {
    if (value > max) max = value;
    if (value < min) min = value;
  }
  expect(
    max - min,
    lessThan(45),
    reason: '$where should be empty, not a photo: $pixel',
  );
}

void main() {
  testWidgets('each box opens the picker and keeps the photo it gets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final images = <String, ui.Image>{};
    await tester.runAsync(() async {
      images['test.jpg'] = await _solid(const Color(0xFF00B000));
      images['/picked/1.jpg'] = await _solid(const Color(0xFFFF0000));
      images['/picked/2.jpg'] = await _solid(const Color(0xFF0000FF));
      images['/picked/3.jpg'] = await _solid(const Color(0xFFFF00FF));
      images['/picked/4.jpg'] = await _solid(const Color(0xFFFFFF00));
    });
    final sessions = {
      for (final entry in images.entries)
        entry.key: _session(entry.key, entry.value),
    };
    final importer = _Picked([
      '/picked/1.jpg',
      '/picked/2.jpg',
      '/picked/4.jpg',
      '/picked/3.jpg',
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(
          photoPath: 'test.jpg',
          loader: _Loaded(sessions),
          importer: importer,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The four-photo design, at the end of the template grid.
    final grid = find.byKey(const Key('editor-templates'));
    await tester.scrollUntilVisible(
      find.text('Four'),
      120,
      scrollable: find
          .descendant(of: grid, matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Four'));
    await tester.pumpAndSettle();

    // A plain paper, so an empty box is a grey tile and not a blurred photo.
    await tester.tap(find.text('Colour'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Colour').last);
    await tester.pumpAndSettle();

    // One photo fills the first box, and the other three are empty.
    _expectColour(
      await _slotPixel(tester, 0),
      'box 1',
      red: 0,
      green: 176,
      blue: 0,
    );
    for (final slot in [1, 2, 3]) {
      _expectEmpty(await _slotPixel(tester, slot), 'box ${slot + 1}');
    }

    // Box 1 keeps the photo in the box that was tapped.
    await tester.tap(find.byKey(const ValueKey('editor-slot-0')));
    await tester.pumpAndSettle();
    expect(importer.calls, 1);
    _expectColour(
      await _slotPixel(tester, 0),
      'box 1 after the pick',
      red: 255,
      green: 0,
      blue: 0,
    );

    // Box 2.
    await tester.tap(find.byKey(const ValueKey('editor-slot-1')));
    await tester.pumpAndSettle();
    expect(importer.calls, 2);
    _expectColour(
      await _slotPixel(tester, 1),
      'box 2 after the pick',
      red: 0,
      green: 0,
      blue: 255,
    );
    _expectEmpty(await _slotPixel(tester, 2), 'box 3');
    _expectEmpty(await _slotPixel(tester, 3), 'box 4');

    // Box 4, while box 3 is still empty. The photo must not slide into box 3.
    await tester.tap(find.byKey(const ValueKey('editor-slot-3')));
    await tester.pumpAndSettle();
    expect(importer.calls, 3);
    _expectEmpty(await _slotPixel(tester, 2), 'box 3 stays empty');
    _expectColour(
      await _slotPixel(tester, 3),
      'box 4 after the pick',
      red: 255,
      green: 255,
      blue: 0,
    );

    // Box 3 fills the hole, and the other boxes keep their photos.
    await tester.tap(find.byKey(const ValueKey('editor-slot-2')));
    await tester.pumpAndSettle();
    expect(importer.calls, 4);
    _expectColour(
      await _slotPixel(tester, 2),
      'box 3 after the pick',
      red: 255,
      green: 0,
      blue: 255,
    );
    _expectColour(
      await _slotPixel(tester, 0),
      'box 1 at the end',
      red: 255,
      green: 0,
      blue: 0,
    );
    _expectColour(
      await _slotPixel(tester, 1),
      'box 2 at the end',
      red: 0,
      green: 0,
      blue: 255,
    );
    _expectColour(
      await _slotPixel(tester, 3),
      'box 4 at the end',
      red: 255,
      green: 255,
      blue: 0,
    );

    // Closing the editor frees each photo once.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the same photo in two boxes closes cleanly', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final image = await tester.runAsync(() => _solid(const Color(0xFF00B000)));
    final session = _session('same.jpg', image!);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(
          photoPath: 'same.jpg',
          loader: _Loaded({'same.jpg': session}),
          importer: _Picked(['same.jpg']),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final grid = find.byKey(const Key('editor-templates'));
    await tester.scrollUntilVisible(
      find.text('Four'),
      120,
      scrollable: find
          .descendant(of: grid, matching: find.byType(Scrollable))
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Four'));
    await tester.pumpAndSettle();

    // Put the same photo in a second box, then leave the editor.
    await tester.tap(find.byKey(const ValueKey('editor-slot-1')));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
