// Renders the real screens to PNG files for design review:
//
//   flutter test tool/capture_screens_test.dart
//
// The files land in preview/screens/. This is a tool, not part of the app.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/app.dart';
import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/services/exif_service.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _outDir = 'preview/screens';
const _photo = '/tmp/exifsample/DSCN0010.jpg';

/// Returns the same session every time, so the editor shows real metadata.
class _Preloaded extends PhotoSessionLoader {
  _Preloaded(this.session);

  final PhotoSession session;

  @override
  Future<PhotoSession> load(String path) async => session;
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = await File(file).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('InstrumentSerif', [
    'assets/fonts/InstrumentSerif-Regular.ttf',
    'assets/fonts/InstrumentSerif-Italic.ttf',
  ]);
  await load('InstrumentSans', ['assets/fonts/InstrumentSans.ttf']);

  // The icon font, so icons show as glyphs and not as empty boxes.
  const icons = '/tmp/dl/sdk/flutter/bin/cache/artifacts/material_fonts/';
  final iconFont = File('${icons}MaterialIcons-Regular.otf');
  if (iconFont.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(iconFont.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _capture(WidgetTester tester, String name) async {
  final element = find.byType(MaterialApp).evaluate().single;
  final image = await captureImage(element);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  Directory(_outDir).createSync(recursive: true);
  File('$_outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
}

Future<PhotoSession> _session() async {
  final bytes = await File(_photo).readAsBytes();
  final exif = await const ExifService().readBytes(bytes);
  final preview = await decodeImageBytes(bytes, maxLongEdge: 1600);
  final enriched = exif.withPlace('Kamakura, Japan');
  return PhotoSession(
    path: _photo,
    preview: preview,
    exif: enriched,
    caption: FrameCaption.fromExif(enriched),
  );
}

void main() {
  testWidgets('render home and editor screens', (tester) async {
    debugDisableShadows = false;

    await tester.runAsync(_loadFonts);

    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await tester.pumpAndSettle();
    await tester.runAsync(() => _capture(tester, '01-home'));

    late PhotoSession session;
    await tester.runAsync(() async => session = await _session());

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            EditorScreen(photoPath: _photo, loader: _Preloaded(session)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => _capture(tester, '02-editor-phone'));

    tester.view.physicalSize = const Size(1080, 3720);
    await tester.pumpAndSettle();
    await tester.runAsync(() => _capture(tester, '03-editor-full'));

    // Narrow phone, to catch tight label columns.
    tester.view.physicalSize = const Size(960, 3300);
    await tester.pumpAndSettle();
    await tester.runAsync(() => _capture(tester, '04-editor-narrow'));

    // Let the editor dispose the session it owns.
    navigator.pop();
    await tester.pumpAndSettle();

    debugDisableShadows = true;
  });
}
