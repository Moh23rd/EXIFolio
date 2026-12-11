// Runs the real editor on a low-RAM Android phone:
//
//   1. open a 12 MP photo in the editor,
//   2. choose the blur paper,
//   3. export the frame to the gallery,
//   4. write the memory peak to a file next to the photo.
//
// The photo is made on the host (tool/make_test_photo.dart) and pushed to
// /sdcard/Android/data/app.exifframe/files/ before the test. The test needs a
// device:
//
//   flutter drive --driver=test_driver/integration_test.dart \
//     --target=integration_test/low_ram_test.dart --profile \
//     --dart-define=PHOTO=/storage/emulated/0/Android/data/app.exifframe/files/photo12mp.jpg
//
// The Android workflow runs this on a 2 GB emulator.

import 'dart:io';

import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _photoPath = String.fromEnvironment(
  'PHOTO',
  defaultValue:
      '/storage/emulated/0/Android/data/app.exifframe/files/photo12mp.jpg',
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('12 MP photo: editor, blur and export on low RAM', (tester) async {
    final report = StringBuffer();
    final photo = File(_photoPath);

    void record(String stage) {
      final rss = _procKb('/proc/self/status', 'VmRSS');
      final hwm = _procKb('/proc/self/status', 'VmHWM');
      final peak = _procKb('/proc/self/status', 'VmPeak');
      final dartMax = ProcessInfo.maxRss;
      final line =
          '$stage rss_kb=$rss hwm_kb=$hwm vm_peak_kb=$peak '
          'dart_max_rss=$dartMax';
      debugPrint('MEM $line');
      report.writeln(line);
    }

    try {
      report.writeln(
        'total_ram_kb=${_procKb('/proc/meminfo', 'MemTotal')}',
      );
      report.writeln('photo=$_photoPath exists=${photo.existsSync()}');
      if (photo.existsSync()) {
        report.writeln('photo_bytes=${photo.lengthSync()}');
      }
      expect(
        photo.existsSync(),
        isTrue,
        reason: 'The 12 MP photo is missing at $_photoPath',
      );

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          home: EditorScreen(photoPath: _photoPath),
        ),
      );

      await _waitFor(
        tester,
        find.byKey(const Key('editor-preview')),
        'the editor preview',
        seconds: 90,
      );
      record('editor_open');

      // Colour -> Blur.
      await tester.tap(find.text('COLOUR'));
      await _waitFor(tester, find.text('BLUR'), 'the colour screen');
      await tester.tap(find.text('BLUR'));
      await tester.pump(const Duration(milliseconds: 600));
      record('blur_selected');

      await tester.tap(find.text('DONE'));
      await _waitFor(tester, find.text('Blur'), 'the editor with blur paper');
      record('editor_blur');

      // Export writes the frame to the phone gallery.
      await tester.tap(find.text('EXPORT'));
      final saved = find.textContaining('Saved to Photos');
      await _waitFor(tester, saved, 'the saved message', seconds: 180);
      report.writeln('gallery_message=${tester.widget<Text>(saved).data}');
      record('export_saved');

      expect(tester.takeException(), isNull);
    } finally {
      record('end');
      try {
        final out = File('${photo.parent.path}/memory_report.txt');
        out.writeAsStringSync(report.toString());
      } on Object catch (error) {
        debugPrint('MEM could not write the report: $error');
      }
    }
  });
}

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

/// Reads one value in kB from /proc. A missing value is 0.
int _procKb(String path, String key) {
  try {
    for (final line in File(path).readAsLinesSync()) {
      if (!line.startsWith('$key:')) continue;
      final match = RegExp(r'\d+').firstMatch(line);
      if (match != null) return int.parse(match.group(0)!);
    }
  } on Object {
    return 0;
  }
  return 0;
}
