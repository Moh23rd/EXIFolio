import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/services/blur_backdrop.dart';
import 'package:exifframe/services/frame_exporter.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/frame_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _caption = FrameCaption(
  headline: 'Kamakura, Japan',
  details: 'Nikon COOLPIX P6000 · 24mm · f/5.9 · 1/75 · ISO 64',
  dateLine: '22 October 2008 · 16:28',
);

const _previewKey = Key('blur-preview');

/// The colour at the centre of each photo quarter. The source image is a 2x2
/// colour board, so a blank or missing photo cannot pass the samples.
const _photoSamples = <_PhotoSample>[
  _PhotoSample('top left', 0.25, 0.25, [214, 138, 58]),
  _PhotoSample('top right', 0.75, 0.25, [28, 82, 132]),
  _PhotoSample('bottom left', 0.25, 0.75, [60, 124, 64]),
  _PhotoSample('bottom right', 0.75, 0.75, [176, 52, 44]),
];

class _PhotoSample {
  const _PhotoSample(this.name, this.x, this.y, this.rgb);

  final String name;
  final double x;
  final double y;
  final List<int> rgb;
}

/// The pixels of one rendered image, with the frame coordinate space kept so a
/// point in the composition can be read from the preview or the saved file.
class _Shot {
  const _Shot(this.width, this.height, this.pixels);

  final int width;
  final int height;
  final Uint8List pixels;

  List<int> rgbAt(ui.Offset point, ui.Size page) {
    final x = (point.dx / page.width * width).round().clamp(0, width - 1);
    final y = (point.dy / page.height * height).round().clamp(0, height - 1);
    final index = (y * width + x) * 4;
    return [pixels[index], pixels[index + 1], pixels[index + 2]];
  }

  int alphaAt(ui.Offset point, ui.Size page) {
    final x = (point.dx / page.width * width).round().clamp(0, width - 1);
    final y = (point.dy / page.height * height).round().clamp(0, height - 1);
    return pixels[(y * width + x) * 4 + 3];
  }
}

/// A bright 2x2 photo saved as a JPEG, like a camera file.
Future<String> _writePhoto(Directory dir) async {
  final image = img.Image(width: 800, height: 600);
  img.fillRect(
    image,
    x1: 0,
    y1: 0,
    x2: 399,
    y2: 299,
    color: img.ColorRgb8(214, 138, 58),
  );
  img.fillRect(
    image,
    x1: 400,
    y1: 0,
    x2: 799,
    y2: 299,
    color: img.ColorRgb8(28, 82, 132),
  );
  img.fillRect(
    image,
    x1: 0,
    y1: 300,
    x2: 399,
    y2: 599,
    color: img.ColorRgb8(60, 124, 64),
  );
  img.fillRect(
    image,
    x1: 400,
    y1: 300,
    x2: 799,
    y2: 599,
    color: img.ColorRgb8(176, 52, 44),
  );
  final file = File('${dir.path}/photo.jpg');
  await file.writeAsBytes(img.encodeJpg(image, quality: 96));
  return file.path;
}

Future<_Shot> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_previewKey),
  );
  final image = await boundary.toImage(pixelRatio: 2);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) {
      throw StateError('The preview did not return image data.');
    }
    return _Shot(
      image.width,
      image.height,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
  }
}

Future<_Shot> _decode(Uint8List bytes) async {
  final image = await decodeImageBytes(bytes);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) {
      throw StateError('The saved frame did not decode to pixels.');
    }
    return _Shot(
      image.width,
      image.height,
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  } finally {
    image.dispose();
  }
}

int _distance(List<int> a, List<int> b) =>
    (a[0] - b[0]).abs() + (a[1] - b[1]).abs() + (a[2] - b[2]).abs();

void _expectFrameShowsPhoto(String label, _Shot shot, FrameComposition layout) {
  expect(shot.width, greaterThan(100), reason: '$label is too small');
  expect(shot.height, greaterThan(100), reason: '$label is too small');

  var white = 0;
  var total = 0;
  var minLuma = 255;
  var maxLuma = 0;
  for (var y = 0; y < shot.height; y += 5) {
    for (var x = 0; x < shot.width; x += 5) {
      final index = (y * shot.width + x) * 4;
      final r = shot.pixels[index];
      final g = shot.pixels[index + 1];
      final b = shot.pixels[index + 2];
      final luma = (r * 299 + g * 587 + b * 114) ~/ 1000;
      if (luma < minLuma) minLuma = luma;
      if (luma > maxLuma) maxLuma = luma;
      if (r >= 245 && g >= 245 && b >= 245) white++;
      total++;
    }
  }

  final whiteShare = white / total;
  expect(
    whiteShare,
    lessThan(0.95),
    reason: '$label is blank white (${(whiteShare * 100).toStringAsFixed(1)}%)',
  );
  expect(
    maxLuma - minLuma,
    greaterThan(35),
    reason: '$label has no tone (luma $minLuma–$maxLuma)',
  );

  // The frame corner must be the blurred photo, not the template paper and not
  // a white page. This is the exact failure the emulator test protects against.
  final cornerPoint = ui.Offset(
    layout.size.width * 0.02,
    layout.size.height * 0.02,
  );
  final corner = shot.rgbAt(cornerPoint, layout.size);
  final paperDistance = _distance(corner, [0xF6, 0xF1, 0xE7]);
  expect(
    paperDistance,
    greaterThan(30),
    reason: '$label corner is paper instead of blur: $corner',
  );
  expect(
    shot.alphaAt(cornerPoint, layout.size),
    255,
    reason: '$label corner is transparent',
  );

  // A real blur is smooth. The old 25-draw border had hard steps where the
  // copies landed, so a row across the top border must not jump.
  var previousLuma = -1;
  var maxStep = 0;
  for (var step = 0; step <= 60; step++) {
    final point = ui.Offset(
      layout.size.width * (0.05 + 0.9 * step / 60),
      layout.size.height * 0.03,
    );
    final rgb = shot.rgbAt(point, layout.size);
    final luma = (rgb[0] * 299 + rgb[1] * 587 + rgb[2] * 114) ~/ 1000;
    if (previousLuma >= 0) {
      final delta = (luma - previousLuma).abs();
      if (delta > maxStep) maxStep = delta;
    }
    previousLuma = luma;
  }
  expect(
    maxStep,
    lessThan(40),
    reason: '$label has hard steps in the blur (largest jump $maxStep)',
  );

  // The sharp photo must be visible in all four quarters.
  final photo = layout.photoRect;
  for (final sample in _photoSamples) {
    final point = ui.Offset(
      photo.left + photo.width * sample.x,
      photo.top + photo.height * sample.y,
    );
    final rgb = shot.rgbAt(point, layout.size);
    expect(
      _distance(rgb, sample.rgb),
      lessThan(65),
      reason: '$label ${sample.name} is $rgb, expected ${sample.rgb}',
    );
  }

  debugPrint(
    '$label ${shot.width}x${shot.height}: '
    'white ${(whiteShare * 100).toStringAsFixed(1)}%, '
    'corner $corner, luma $minLuma–$maxLuma',
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('blur preview and saved export show the photo', (tester) async {
    final dir = await tester.runAsync(
      () => Directory.systemTemp.createTemp('exifframe_android_blur_'),
    );
    expect(dir, isNotNull);
    addTearDown(() async {
      if (await dir!.exists()) await dir.delete(recursive: true);
    });

    final photoPath = await tester.runAsync(() => _writePhoto(dir!));
    expect(photoPath, isNotNull);

    final photo = await tester.runAsync(
      () async => decodeImageBytes(await File(photoPath!).readAsBytes()),
    );
    expect(photo, isNotNull);
    addTearDown(photo!.dispose);

    final blurPhoto = await tester.runAsync(() => makeBlurBackdrop(photo));
    expect(blurPhoto, isNotNull);
    addTearDown(blurPhoto!.dispose);

    final layout = FrameComposition(
      template: paperTemplate,
      caption: _caption,
      photo: photo,
      blurPhoto: blurPhoto,
      paper: const FramePaper.blur(),
    );
    addTearDown(layout.dispose);

    // Draw the same FramePreview the editor shows, with the blur paper.
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          backgroundColor: const Color(0xFFD8D3C9),
          body: Center(
            child: RepaintBoundary(
              key: _previewKey,
              child: SizedBox(
                width: 300,
                child: FramePreview(
                  photo: photo,
                  blurPhoto: blurPhoto,
                  caption: _caption,
                  template: paperTemplate,
                  paper: const FramePaper.blur(),
                  shadow: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final preview = await tester.runAsync(() => _capture(tester));
    expect(preview, isNotNull);
    _expectFrameShowsPhoto('Blur preview', preview!, layout);

    // Export at full size, save the bytes to a file, and read the file back.
    // This is the same output the Export action gives to the gallery.
    const exporter = FrameExporter(maxLongEdge: 1400);
    final result = await tester.runAsync(
      () => exporter.export(
        photoPath: photoPath!,
        template: paperTemplate,
        caption: _caption,
        paper: const FramePaper.blur(),
      ),
    );
    expect(result, isNotNull);
    expect(result!.format, ImageFormat.jpeg);
    expect(result.width, greaterThan(300));
    expect(result.height, greaterThan(300));

    final savedPath = '${dir!.path}/saved.${result.format.extension}';
    final savedBytes = await tester.runAsync(() async {
      final file = File(savedPath);
      await file.writeAsBytes(result.bytes);
      return file.readAsBytes();
    });
    expect(savedBytes, isNotNull);
    expect(savedBytes!.length, result.bytes.length);

    final saved = await tester.runAsync(() => _decode(savedBytes));
    expect(saved, isNotNull);
    _expectFrameShowsPhoto('Saved export', saved!, layout);
  });
}
