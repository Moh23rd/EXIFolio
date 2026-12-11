// Renders the real screens to PNG files for design review:
//
//   flutter test tool/capture_screens_test.dart
//
// The files land in preview/screens/. This is a tool, not part of the app.

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/app.dart';
import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/screens/aspect_ratio_screen.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/screens/frame_color_screen.dart';
import 'package:exifframe/screens/metadata_edit_screen.dart';
import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/services/blur_backdrop.dart';
import 'package:exifframe/services/exif_service.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/settings/settings_controller.dart';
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
    blurPhoto: await makeBlurBackdrop(preview),
    exif: enriched,
    caption: FrameCaption.fromExif(enriched),
    format: ImageFormat.fromBytes(bytes),
  );
}

/// Pumps a few fixed frames. `pumpAndSettle` can wait forever on a screen that
/// animates, and a route only needs about 400 ms.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 400));
}

void _size(WidgetTester tester, double width, double height) {
  tester.view.physicalSize = Size(width * 3, height * 3);
  tester.view.devicePixelRatio = 3;
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('home and settings', (tester) async {
    debugDisableShadows = false;
    _size(tester, 360, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '01-home-light'));

    _size(tester, 800, 480);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '01b-home-landscape'));
    _size(tester, 360, 800);
    await _settle(tester);

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
    );
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '02-settings-light'));

    final settings = SettingsScope.of(
      tester.element(find.byType(SettingsScreen)),
    );
    unawaited(settings.setThemeMode(ThemeMode.dark));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '03-settings-dark'));
    unawaited(settings.setThemeMode(ThemeMode.light));
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('editor', (tester) async {
    debugDisableShadows = false;
    _size(tester, 360, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await _settle(tester);

    late PhotoSession session;
    await tester.runAsync(() async => session = await _session());

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            EditorScreen(photoPath: _photo, loader: _Preloaded(session)),
      ),
    );
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '04-editor-phone'));

    await tester.tap(find.byTooltip('Open full preview'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '04c-editor-fullscreen'));
    navigator.pop();
    await _settle(tester);

    _size(tester, 360, 1620);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '05-editor-full'));

    _size(tester, 720, 1100);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '06-editor-wide'));

    _size(tester, 800, 480);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '06b-editor-landscape'));

    final settings = SettingsScope.of(
      tester.element(find.byType(EditorScreen)),
    );
    unawaited(settings.setThemeMode(ThemeMode.dark));
    _size(tester, 360, 1620);
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '07-editor-dark'));
    unawaited(settings.setThemeMode(ThemeMode.light));
    await _settle(tester);

    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('editor scrolled', (tester) async {
    debugDisableShadows = false;
    _size(tester, 360, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await _settle(tester);

    late PhotoSession session;
    await tester.runAsync(() async => session = await _session());

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            EditorScreen(photoPath: _photo, loader: _Preloaded(session)),
      ),
    );
    await _settle(tester);

    final controls = find.byKey(const Key('editor-controls'));
    final scrollable = find
        .descendant(of: controls, matching: find.byType(Scrollable))
        .first;
    final page = tester.state<ScrollableState>(scrollable).position;
    await tester.dragFrom(
      tester.getTopLeft(controls) + const Offset(20, 20),
      const Offset(0, -560),
    );
    await _settle(tester);
    expect(page.pixels, greaterThan(0));
    await tester.runAsync(() => _capture(tester, '04b-editor-scrolled'));

    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('template strip steps', (tester) async {
    debugDisableShadows = false;
    _size(tester, 360, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await _settle(tester);

    late PhotoSession session;
    await tester.runAsync(() async => session = await _session());

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            EditorScreen(photoPath: _photo, loader: _Preloaded(session)),
      ),
    );
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '11-strip-start'));

    final next = find.byTooltip('Next template');
    await tester.tap(next);
    await _settle(tester);
    await tester.tap(next);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '12-strip-stepped'));

    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('colour and details screens', (tester) async {
    debugDisableShadows = false;
    _size(tester, 360, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await _settle(tester);

    late PhotoSession session;
    await tester.runAsync(() async => session = await _session());

    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    Future<void> push(Widget screen) async {
      navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
      await _settle(tester);
    }

    await push(
      AspectRatioScreen(
        photo: session.preview,
        caption: session.caption,
        template: paperTemplate,
        aspect: 1,
        paper: const FramePaper.color(Color(0xFF2F4636)),
      ),
    );
    await tester.runAsync(() => _capture(tester, '08-aspect'));

    _size(tester, 800, 480);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '08e-aspect-landscape'));
    _size(tester, 360, 800);
    await _settle(tester);

    navigator.pop();
    await _settle(tester);

    await push(
      AspectRatioScreen(
        photo: session.preview,
        caption: session.caption,
        template: paperTemplate,
        aspect: 0.8,
        paper: const FramePaper.blur(),
      ),
    );
    await tester.runAsync(() => _capture(tester, '08b-aspect-blur'));
    navigator.pop();
    await _settle(tester);

    await push(
      AspectRatioScreen(
        photo: session.preview,
        caption: session.caption,
        template: paperTemplate,
        aspect: 1.5,
        paper: const FramePaper.color(Color(0xFF2F4636)),
      ),
    );
    await tester.runAsync(() => _capture(tester, '08c-aspect-wide'));
    navigator.pop();
    await _settle(tester);

    await push(
      AspectRatioScreen(
        photo: session.preview,
        caption: session.caption,
        template: paperTemplate,
        aspect: 0.5625,
        paper: const FramePaper.blur(),
      ),
    );
    await tester.runAsync(() => _capture(tester, '08d-aspect-tall'));
    navigator.pop();
    await _settle(tester);

    await push(
      FrameColorScreen(
        photo: session.preview,
        caption: session.caption,
        template: paperTemplate,
        paper: const FramePaper.color(Color(0xFF2F4636)),
      ),
    );
    await tester.runAsync(() => _capture(tester, '09-colour'));

    _size(tester, 800, 480);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '09d-colour-landscape'));
    _size(tester, 360, 800);
    await _settle(tester);

    navigator.pop();
    await _settle(tester);

    await push(
      FrameColorScreen(
        photo: session.preview,
        caption: session.caption,
        template: paperTemplate,
        paper: const FramePaper.blur(),
      ),
    );
    await tester.runAsync(() => _capture(tester, '09b-colour-blur'));
    navigator.pop();
    await _settle(tester);

    await push(
      FrameColorScreen(
        photo: session.preview,
        caption: session.caption,
        template: galleryTemplate,
        paper: const FramePaper.blur(),
      ),
    );
    await tester.runAsync(() => _capture(tester, '09c-colour-blur-gallery'));
    navigator.pop();
    await _settle(tester);

    await push(MetadataEditScreen(exif: session.exif, original: session.exif));
    await tester.runAsync(() => _capture(tester, '10-details'));
    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });
}
