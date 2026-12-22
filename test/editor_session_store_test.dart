import 'dart:io';

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_look.dart';
import 'package:exifframe/frames/frame_paper.dart';
import 'package:exifframe/frames/frame_template.dart';
import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/services/editor_session_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _exif = PhotoExif(
  make: 'Nikon',
  model: 'Z 6',
  lens: 'NIKKOR Z 40mm f/2',
  focalLength: '40mm',
  aperture: 'f/2',
  shutterSpeed: '1/125',
  iso: '400',
  placeName: 'Kamakura, Japan',
  tagCount: 12,
);

EditorSession _session(String photoPath) => EditorSession(
  templateId: 'gallery',
  text: const FrameText(headline: 'Kamakura', details: ''),
  signature: 'Moh',
  textBox: 'Waiting for a caption',
  look: const FrameLook(
    placement: CaptionPlacement.overlayBottom,
    mark: FrameMark.left,
  ),
  paper: const FramePaper.blur(strength: 0.8),
  aspect: 1.5,
  alignment: CaptionAlignment.right,
  slots: [EditorSessionSlot(path: photoPath, exif: _exif)],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory root;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('exifframe_session_test_');
  });

  tearDown(() async {
    if (await root.exists()) await root.delete(recursive: true);
  });

  test('a saved session copies the photo and loads back whole', () async {
    final source = File('${root.path}/picked.jpg')..writeAsBytesSync([1, 2, 3]);
    final store = EditorSessionStore(rootPath: root.path);
    await store.save(_session(source.path));

    final loaded = await store.load();
    expect(loaded, isNotNull);
    expect(loaded!.templateId, 'gallery');
    expect(loaded.text, const FrameText(headline: 'Kamakura', details: ''));
    expect(loaded.signature, 'Moh');
    expect(loaded.textBox, 'Waiting for a caption');
    expect(loaded.look.placement, CaptionPlacement.overlayBottom);
    expect(loaded.look.mark, FrameMark.left);
    expect(loaded.paper?.blur, isTrue);
    expect(loaded.paper?.strength, closeTo(0.8, 1e-9));
    expect(loaded.aspect, 1.5);
    expect(loaded.alignment, CaptionAlignment.right);
    final slot = loaded.slots.single!;
    expect(slot.path, isNot(source.path));
    expect(slot.path, endsWith('slot0.jpg'));
    expect(File(slot.path).readAsBytesSync(), [1, 2, 3]);
    expect(slot.exif, _exif);

    await store.clear();
    expect(await store.load(), isNull);
    expect(Directory('${root.path}/exiffolio_session').existsSync(), isFalse);
  });

  test('a session with a missing saved photo is dropped', () async {
    final source = File('${root.path}/picked.png')..writeAsBytesSync([1]);
    final store = EditorSessionStore(rootPath: root.path);
    await store.save(_session(source.path));
    final loaded = await store.load();
    File(loaded!.slots.single!.path).deleteSync();

    expect(await store.load(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('editor_session'), isNull);
  });

  test('a broken session record is removed', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('editor_session', 'not json');
    final store = EditorSessionStore(rootPath: root.path);

    expect(await store.load(), isNull);
    expect(prefs.getString('editor_session'), isNull);
  });

  test('a restored copy can be saved again in place', () async {
    final source = File('${root.path}/picked.jpg')..writeAsBytesSync([4, 5]);
    final store = EditorSessionStore(rootPath: root.path);
    await store.save(_session(source.path));
    final loaded = (await store.load())!;

    await store.save(loaded);
    final again = await store.load();
    expect(again!.slots.single!.path, loaded.slots.single!.path);
    expect(File(again.slots.single!.path).readAsBytesSync(), [4, 5]);
  });
}
