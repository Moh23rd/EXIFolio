// Captures the six museum presets on a real Android device:
//
//   flutter drive --driver=test_driver/museum_shots_driver.dart \
//     --target=integration_test/museum_shots_test.dart -d <device>
//
// The shots land in preview/device/. The test uses the real editor, so the
// fonts, the preview and the paper are the real ones.

import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _photo = String.fromEnvironment(
  'PHOTO',
  defaultValue: '/data/user/0/app.exifframe/files/museum_photo.jpg',
);

const _presets = [
  'Optical Mat',
  'Wall Placard',
  'Monograph',
  'Obsidian Loupe',
  'Proof Sheet',
  'Ambient Glass',
];

Future<void> _waitFor(
  WidgetTester tester,
  Finder finder,
  String label, {
  int seconds = 90,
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
  int seconds = 90,
}) async {
  final end = DateTime.now().add(Duration(seconds: seconds));
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isEmpty) return;
  }
  throw TestFailure('Timed out after ${seconds}s waiting for $label.');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('museum presets on a device', (tester) async {
    await binding.convertFlutterSurfaceToImage();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        home: EditorScreen(photoPath: _photo),
      ),
    );
    await _waitFor(
      tester,
      find.byKey(const Key('editor-preview')),
      'the editor preview',
    );
    await _waitUntilGone(
      tester,
      find.byType(CircularProgressIndicator),
      'the photo to load',
    );
    await tester.pump(const Duration(milliseconds: 600));
    await binding.takeScreenshot('museum-00-editor');

    await tester.tap(find.text('Templates'));
    await tester.pump(const Duration(milliseconds: 600));
    await _waitFor(
      tester,
      find.byKey(const Key('editor-templates')),
      'the template grid',
    );
    await tester.pumpAndSettle();

    final grid = find.byKey(const Key('editor-templates'));
    final scrollable = find
        .descendant(of: grid, matching: find.byType(Scrollable))
        .first;

    for (final name in _presets) {
      await tester.scrollUntilVisible(
        find.text(name),
        120,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      // The first frame applies the new template and starts the title fade;
      // the second one lets the fade finish before the shot.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
      await binding.takeScreenshot(
        'museum-${name.toLowerCase().replaceAll(' ', '-')}',
      );
    }

    debugPrint('MUSEUM_READY');
    await Future<void>.delayed(const Duration(seconds: 5));
  });
}
