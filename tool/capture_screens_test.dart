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
import 'package:exifframe/frames/frame_palette.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/screens/aspect_ratio_screen.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/screens/metadata_edit_screen.dart';
import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/services/blur_backdrop.dart';
import 'package:exifframe/services/exif_service.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/settings/settings_controller.dart';
import 'package:exifframe/widgets/primary_button.dart';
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

  await load('PlusJakartaSans', [
    'assets/fonts/PlusJakartaSans.ttf',
    'assets/fonts/PlusJakartaSans-Italic.ttf',
  ]);
  await load('InstrumentSerif', [
    'assets/fonts/InstrumentSerif-Regular.ttf',
    'assets/fonts/InstrumentSerif-Italic.ttf',
  ]);
  await load('InstrumentSans', ['assets/fonts/InstrumentSans.ttf']);
  await load('Newsreader', ['assets/fonts/Newsreader-400.ttf']);
  await load('DMSans', ['assets/fonts/DMSans-400.ttf']);
  await load('Inter', ['assets/fonts/Inter-500.ttf']);
  await load('GeistMono', ['assets/fonts/GeistMono-400.ttf']);
  await load('CormorantGaramond', ['assets/fonts/CormorantGaramond-500.ttf']);
  await load('IBMPlexMono', ['assets/fonts/IBMPlexMono-300.ttf']);
  await load('SpaceMono', [
    'assets/fonts/SpaceMono-400.ttf',
    'assets/fonts/SpaceMono-700.ttf',
  ]);
  await load('Oswald', ['assets/fonts/Oswald-300.ttf']);
  await load('Archivo', ['assets/fonts/Archivo-400.ttf']);
  await load('JetBrainsMono', ['assets/fonts/JetBrainsMono-400.ttf']);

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
    palette: await FramePalette.fromImage(preview),
  );
}

/// Pumps a few fixed frames. `pumpAndSettle` can wait forever on a screen that
/// animates, and a route only needs about 400 ms. The wait also clears the
/// one second cold-start page, so a shot is never of the splash.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
  // The cold start can wait for the 2.5 s fallback clock and then run its one
  // second animation, so the home page is not up before that.
  await tester.pump(const Duration(milliseconds: 2600));
  await tester.pump(const Duration(milliseconds: 1100));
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
    if (find.text('Skip').evaluate().isNotEmpty) {
      await tester.runAsync(() => _capture(tester, '01e-home-guide'));
      await tester.tap(find.text('Skip'));
      await _settle(tester);
    }
    await tester.runAsync(() => _capture(tester, '01-home-light'));

    final homeSettings = SettingsScope.of(
      tester.element(find.byType(Scaffold).first),
    );
    unawaited(homeSettings.setThemeMode(ThemeMode.dark));
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '01d-home-dark'));
    unawaited(homeSettings.setThemeMode(ThemeMode.light));
    await _settle(tester);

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
    await tester.tap(find.text('About'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '02c-settings-about'));
    await tester.tap(find.text('About'));
    await _settle(tester);

    final settings = SettingsScope.of(
      tester.element(find.byType(SettingsScreen)),
    );
    unawaited(settings.setThemeMode(ThemeMode.dark));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '03-settings-dark'));

    unawaited(settings.setThemeMode(ThemeMode.light));
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '02b-settings-mono'));
    unawaited(settings.setThemeMode(ThemeMode.dark));
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '03b-settings-mono-dark'));

    unawaited(settings.setThemeMode(ThemeMode.light));
    await _settle(tester);
    navigator.pop();
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '01c-home-mono'));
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

    await tester.tap(find.text('Layout'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '04d-editor-layout'));
    await tester.tap(find.text('Content'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '04e-editor-content'));
    await tester.tap(find.text('Colour'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '09-editor-colour'));
    await tester.tap(find.text('Blur'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '09b-editor-blur'));
    await tester.tap(find.text('Templates'));
    await _settle(tester);

    // The Adaptive design: full bleed, palette strip, signature and note.
    final grid = find.byKey(const Key('editor-templates'));
    await tester.drag(grid, const Offset(0, -900));
    await _settle(tester);
    await tester.tap(find.text('Adaptive').last);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '10-adaptive'));

    await tester.tap(find.text('Content'));
    await _settle(tester);
    await tester.tap(find.text('Add a signature'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'Mira Holm');
    await tester.tap(find.text('SAVE'));
    await _settle(tester);
    await tester.tap(find.text('Add a text box'));
    await _settle(tester);
    await tester.enterText(
      find.byType(TextField),
      'Light on the floor, morning.',
    );
    await tester.tap(find.text('SAVE'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '10b-adaptive-content'));

    await tester.tap(find.byKey(const Key('editor-full-preview')));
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
    await tester.tap(find.text('Layout'));
    await _settle(tester);
    await tester.runAsync(
      () => _capture(tester, '06e-editor-landscape-layout'),
    );
    await tester.tap(find.text('Content'));
    await _settle(tester);
    await tester.runAsync(
      () => _capture(tester, '06c-editor-landscape-content'),
    );
    await tester.tap(find.text('Colour'));
    await _settle(tester);
    await tester.runAsync(
      () => _capture(tester, '06d-editor-landscape-colour'),
    );
    _size(tester, 360, 640);
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '04f-editor-small-colour'));
    await tester.tap(find.text('Layout'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '04g-editor-small-layout'));

    final settings = SettingsScope.of(
      tester.element(find.byType(EditorScreen)),
    );
    unawaited(settings.setThemeMode(ThemeMode.dark));
    _size(tester, 360, 1620);
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '07-editor-dark'));
    unawaited(settings.setThemeMode(ThemeMode.light));
    _size(tester, 360, 1620);
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(() => _capture(tester, '07b-editor-mono'));

    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('splash frame', (tester) async {
    debugDisableShadows = false;
    _size(tester, 360, 800);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const ExifFrameApp());
    await tester.pump();
    // Hold the splash at 0.72 of its clock: the mark and the word are full.
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pump(const Duration(milliseconds: 720));
    await tester.runAsync(() => _capture(tester, '15-splash'));
    debugDisableShadows = true;
  });

  testWidgets('motion frames', (tester) async {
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

    await tester.tap(find.text('Content'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    await tester.runAsync(() => _capture(tester, '16-title-half'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Colour'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(() => _capture(tester, '17-colour-half'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.text('Templates'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Polaroid'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    await tester.runAsync(() => _capture(tester, '18b-title-swap'));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.runAsync(() => _capture(tester, '18-template-half'));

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

    final grid = find.byKey(const Key('editor-templates'));
    final scrollable = find
        .descendant(of: grid, matching: find.byType(Scrollable))
        .first;
    final page = tester.state<ScrollableState>(scrollable).position;
    await tester.dragFrom(tester.getCenter(grid), const Offset(0, -200));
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
    await tester.runAsync(() => _capture(tester, '11-template-start'));

    await tester.tap(find.text('Gallery'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '12-template-picked'));

    await tester.tap(find.byKey(const Key('editor-undo')));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '13-template-undone'));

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

    await push(MetadataEditScreen(exif: session.exif, original: session.exif));
    await tester.runAsync(() => _capture(tester, '10-details'));
    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('custom text and signature', (tester) async {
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

    await tester.tap(find.text('Content'));
    await _settle(tester);

    final controls = find.byKey(const Key('editor-content'));
    final panelScroll = find
        .descendant(of: controls, matching: find.byType(Scrollable))
        .first;
    Future<void> reveal(Finder target) async {
      await tester.scrollUntilVisible(target, 90, scrollable: panelScroll);
      await _settle(tester);
    }

    // A signature, typed over the frame.
    await reveal(find.text('Signature'));
    await tester.tap(find.text('Signature'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'Kamakura, 2008');
    await tester.tap(find.widgetWithText(PrimaryButton, 'SAVE'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '14-editor-signature'));

    // A free text box under the caption.
    await reveal(find.text('Text box'));
    await tester.tap(find.text('Text box'));
    await _settle(tester);
    await tester.enterText(find.byType(TextField), 'The day the rain stopped.');
    await tester.tap(find.widgetWithText(PrimaryButton, 'SAVE'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '15-editor-textbox'));

    // The mark combinations, on the same frame. They sit above the text
    // tiles, so put the panel back at the top.
    await tester.tap(find.text('Layout'));
    await _settle(tester);
    await tester.tap(find.text('Centre'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '16-editor-mark'));

    navigator.pop();
    await _settle(tester);
    debugDisableShadows = true;
  });

  testWidgets('four-photo template', (tester) async {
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

    // The grid scrolls to the last design, the four-photo one.
    final grid = find.byKey(const Key('editor-templates'));
    await tester.scrollUntilVisible(
      find.text('Four'),
      120,
      scrollable: find
          .descendant(of: grid, matching: find.byType(Scrollable))
          .first,
    );
    await _settle(tester);
    await tester.tap(find.text('Four'));
    await _settle(tester);
    await tester.runAsync(() => _capture(tester, '05-editor-four'));
    debugDisableShadows = true;
  });
}
