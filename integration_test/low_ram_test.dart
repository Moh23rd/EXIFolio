// Runs the real editor on a low-RAM Android phone:
//
//   1. open a 12 MP photo in the editor,
//   2. choose the blur paper,
//   3. export the frame to the gallery,
//   4. write the memory peak to a file next to the photo.
//
// The photo is made on the host (tool/make_test_photo.dart) and copied into
// the app sandbox with `adb run-as` before the test. The test needs a device:
//
//   flutter test integration_test/low_ram_test.dart -d <device> \
//     --dart-define=PHOTO=/data/user/0/app.exifframe/files/photo12mp.jpg
//
// The Android low RAM workflow runs this on a 2 GB emulator.

import 'dart:io';

import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

const _photoPath = String.fromEnvironment(
  'PHOTO',
  defaultValue: '/data/user/0/app.exifframe/files/photo12mp.jpg',
);

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('12 MP photo: editor, blur and export on low RAM', (tester) async {
    final report = StringBuffer();
    final provided = File(_photoPath);
    final photo = provided.existsSync()
        ? provided
        : File('${Directory.systemTemp.path}/photo12mp.jpg');
    if (photo.existsSync()) {
      report.writeln('photo_source=provided');
    } else {
      _writePhoto(photo);
      report.writeln('photo_source=generated_in_test');
    }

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
      report.writeln('photo=${photo.path} bytes=${photo.lengthSync()}');

      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          home: EditorScreen(photoPath: photo.path),
        ),
      );

      await _waitFor(
        tester,
        find.byKey(const Key('editor-preview')),
        'the editor preview',
        seconds: 90,
      );
      record('editor_open');

      // The Colour tab holds the paper colour and the blur.
      await tester.tap(find.text('Colour'));
      await _waitFor(
        tester,
        find.byKey(const Key('editor-colour')),
        'the colour panel',
        seconds: 90,
      );
      await tester.tap(find.text('Blur'));
      await _waitFor(
        tester,
        find.textContaining('blurred copy of the photo'),
        'the blur note',
        seconds: 180,
      );
      record('blur_selected');

      // Export writes the frame to the phone gallery.
      await tester.tap(find.byKey(const Key('editor-save')));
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

/// Writes a 12 MP JPEG when the host did not push one. This is a fallback so
/// the test still runs; the report says when it is used.
void _writePhoto(File file) {
  const width = 4000;
  const height = 3000;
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
  file
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(img.encodeJpg(image, quality: 92));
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
