import 'dart:io';
import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_template.dart';
import 'package:exifframe/frames/photo_crop.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/crop_screen.dart';
import 'package:exifframe/screens/editor_screen.dart';
import 'package:exifframe/screens/frame_color_screen.dart';
import 'package:exifframe/screens/home_screen.dart';
import 'package:exifframe/screens/metadata_edit_screen.dart';
import 'package:exifframe/screens/settings_screen.dart';
import 'package:exifframe/services/exif_service.dart';
import 'package:exifframe/services/image_decoding.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/photo_session.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

const _photo = String.fromEnvironment('PHOTO', defaultValue: '');
const _out = String.fromEnvironment('OUT', defaultValue: 'preview/screens');

Future<PhotoSession> _session() async {
  final bytes = await File(_photo).readAsBytes();
  final exif = await const ExifService().readBytes(bytes);
  final preview = await decodeImageBytes(bytes, maxLongEdge: 1600);
  final enriched = exif.withPlace('Kamakura, Kanagawa, Japan');
  return PhotoSession(
    path: _photo,
    preview: preview,
    exif: enriched,
    caption: FrameCaption.fromExif(enriched),
    format: ImageFormat.fromBytes(bytes),
  );
}

class _FixedLoader extends PhotoSessionLoader {
  _FixedLoader(this._prepared);

  final PhotoSession _prepared;

  @override
  Future<PhotoSession> load(String path) async => _prepared;
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  await tester.binding.setSurfaceSize(const Size(412, 892));
  tester.view.devicePixelRatio = 1;
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      home: screen,
    ),
  );
  await tester.pump();
  await Future<void>.delayed(const Duration(milliseconds: 400));
}

Future<void> _capture(WidgetTester tester, String name) async {
  final boundary = tester.firstRenderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  final image = await boundary.toImage(pixelRatio: 1);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('$_out/$name.png');
  await file.create(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
  image.dispose();
}

void main() {
  testWidgets('capture screens', (tester) async {
    await tester.runAsync(() async {
      final session = await _session();
      final loader = _FixedLoader(session);

      await _pump(tester, const HomeScreen());
      await _capture(tester, 'home');

      await _pump(tester, EditorScreen(photoPath: _photo, loader: loader));
      await _capture(tester, 'editor');

      await _pump(
        tester,
        MetadataEditScreen(exif: session.exif, original: session.exif),
      );
      await _capture(tester, 'details');

      await _pump(
        tester,
        CropScreen(
          photo: session.preview,
          caption: FrameCaption.fromExif(session.exif),
          template: paperTemplate,
          crop: PhotoCrop.original,
        ),
      );
      await _capture(tester, 'crop');

      await _pump(
        tester,
        FrameColorScreen(
          photo: session.preview,
          caption: FrameCaption.fromExif(session.exif),
          template: paperTemplate,
          crop: PhotoCrop.original,
        ),
      );
      await _capture(tester, 'colour');

      await _pump(tester, const SettingsScreen());
      await _capture(tester, 'settings');
    });
  });
}
