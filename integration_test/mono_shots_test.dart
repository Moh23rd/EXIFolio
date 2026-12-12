// Captures the Mono look on a real Android device:
//
//   flutter drive --driver=test_driver/mono_shots_driver.dart \
//     --target=integration_test/mono_shots_test.dart -d <device>
//
// The shots land in preview/device/. The test uses the real app, so the
// settings, the theme and the display corner radius are the real ones.

import 'dart:io';

import 'package:exifframe/app.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/screens/splash_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder,
  String label, {
  int seconds = 60,
}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) return;
  }
  throw TestFailure('Timed out after ${seconds}s waiting for $label.');
}

Future<void> _waitUntilGone(
  WidgetTester tester,
  Finder finder,
  String label, {
  int seconds = 60,
}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isEmpty) return;
  }
  throw TestFailure('Timed out after ${seconds}s waiting for $label.');
}

/// A new install opens the tour over the home. Its scrim takes every tap, so
/// close it before the test taps the settings button. A later run has no tour.
Future<void> _dismissTour(WidgetTester tester) async {
  final skip = find.text('Skip');
  final end = DateTime.now().add(const Duration(seconds: 5));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (skip.evaluate().isEmpty) continue;
    await tester.tap(skip);
    await tester.pump(const Duration(milliseconds: 500));
    return;
  }
}

/// A 4:3 photo with four colour bands, written to the app cache.
Future<String> _writePhoto() async {
  final file = File('${Directory.systemTemp.path}/mono_photo.jpg');
  if (file.existsSync()) return file.path;
  const width = 1600;
  const height = 1200;
  final image = img.Image(width: width, height: height);
  final bands = <img.Color>[
    img.ColorRgb8(214, 138, 58),
    img.ColorRgb8(28, 82, 132),
    img.ColorRgb8(60, 124, 64),
    img.ColorRgb8(176, 52, 44),
  ];
  final bandWidth = width ~/ bands.length;
  for (var i = 0; i < bands.length; i++) {
    img.fillRect(
      image,
      x1: i * bandWidth,
      y1: 0,
      x2: i == bands.length - 1 ? width - 1 : (i + 1) * bandWidth - 1,
      y2: height - 1,
      color: bands[i],
    );
  }
  file.writeAsBytesSync(img.encodeJpg(image, quality: 92));
  return file.path;
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Mono screens on a device', (tester) async {
    await binding.convertFlutterSurfaceToImage();

    await tester.pumpWidget(const ExifFrameApp());
    // The cold start shows the splash over the home. Wait for it to leave, so
    // the tap below lands on the home screen and not on the splash.
    await _waitFor(tester, find.byTooltip('Settings'), 'the home screen');
    await _waitUntilGone(tester, find.byType(SplashScreen), 'the splash');
    await tester.pump(const Duration(milliseconds: 300));
    await _dismissTour(tester);

    // Settings: look at both brightnesses. The app has one style only.
    await tester.tap(find.byTooltip('Settings'));
    await tester.pump(const Duration(milliseconds: 500));
    await _waitFor(tester, find.text('Appearance'), 'the settings screen');
    await tester.pump(const Duration(milliseconds: 400));
    await binding.takeScreenshot('mono-settings-light');

    await tester.tap(find.byTooltip('Dark theme'));
    await tester.pump(const Duration(milliseconds: 400));
    await binding.takeScreenshot('mono-settings-dark');

    await tester.tap(find.byTooltip('Light theme'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 600));

    // The home screen in Mono: white paper, black corner button.
    await _waitFor(tester, find.text('CHOOSE A PHOTO'), 'the home screen');
    await tester.pump(const Duration(milliseconds: 400));
    await binding.takeScreenshot('mono-home-light');

    // The editor, with the real Mono theme and the real display radius.
    final path = await tester.runAsync(_writePhoto);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => EditorScreen(photoPath: path!)),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await _waitFor(
      tester,
      find.byKey(const Key('editor-preview')),
      'the editor preview',
      seconds: 90,
    );
    await _waitUntilGone(
      tester,
      find.byType(CircularProgressIndicator),
      'the photo to load',
      seconds: 90,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await binding.takeScreenshot('mono-editor-light');

    // The Colour tab holds the paper colour and the blur.
    await tester.tap(find.text('Colour'));
    await tester.pump(const Duration(milliseconds: 600));
    await _waitFor(
      tester,
      find.byKey(const Key('editor-colour')),
      'the colour screen',
    );
    await _waitUntilGone(
      tester,
      find.byType(CircularProgressIndicator),
      'the colour preview to load',
      seconds: 90,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await binding.takeScreenshot('mono-colour-light');

    // The full preview is a dark page in every theme, so its system bar icons
    // must stay light. The Colour tab is a panel, not a page, so the editor is
    // still open. Leave the app on the preview, so the workflow can take a
    // real device shot that includes the status bar.
    await tester.tap(find.byKey(const Key('editor-full-preview')));
    await tester.pump(const Duration(milliseconds: 600));
    await _waitFor(tester, find.byTooltip('Close preview'), 'the full preview');
    await tester.pump(const Duration(milliseconds: 500));
    await binding.takeScreenshot('mono-fullview-light');

    // The Flutter screenshots convert the surface to an image, which stops the
    // app drawing to the display: a real `screencap` would show the launcher
    // behind it. Put the surface back, so the shot below shows the app.
    await const MethodChannel('plugins.flutter.io/integration_test')
        .invokeMethod<void>('revertFlutterImage');
    await tester.pump(const Duration(milliseconds: 400));

    // Hold the page and show a marker in logcat. The workflow waits for the
    // marker, then takes a real screen shot with the status bar.
    debugPrint('MONO_FULLVIEW_READY');
    await Future<void>.delayed(const Duration(seconds: 30));
  });
}
