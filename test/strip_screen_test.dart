import 'dart:async';
import 'dart:io';

import 'package:exifframe/models/photo_exif.dart';
import 'package:exifframe/screens/strip_screen.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/metadata_cleaner.dart';
import 'package:exifframe/services/photo_importer.dart';
import 'package:exifframe/services/temp_storage.dart';
import 'package:exifframe/theme/app_theme.dart';
import 'package:exifframe/widgets/primary_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

class _FakeImporter extends PhotoImporter {
  _FakeImporter(this.path);

  final String? path;

  @override
  Future<String?> pickFromGallery() async => path;
}

class _FakeCleaner extends MetadataCleaner {
  const _FakeCleaner();

  @override
  Future<CleanPhoto> cleanFile(String path) async => CleanPhoto(
    bytes: Uint8List.fromList([1, 2, 3]),
    width: 8,
    height: 4,
    format: ImageFormat.jpeg,
  );
}

class _CountingCleaner extends MetadataCleaner {
  int calls = 0;

  @override
  Future<CleanPhoto> cleanFile(String path) async {
    calls++;
    return CleanPhoto(
      bytes: Uint8List.fromList([1, 2, 3]),
      width: 8,
      height: 4,
      format: ImageFormat.jpeg,
    );
  }
}

class _QueuedImporter extends PhotoImporter {
  _QueuedImporter(this.first, this.next);

  final String? first;
  final Future<String?> next;
  int calls = 0;

  @override
  Future<String?> pickFromGallery() {
    calls++;
    return calls == 1 ? Future.value(first) : next;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory cache;
  late Directory pickedFolder;
  late File photo;
  String? releasedPath;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('exifframe_strip_test_');
    // The picker names its folder with a UUID.
    pickedFolder = Directory(
      '${cache.path}/a1b2c3d4-1111-2222-3333-444455556666',
    )..createSync();
    photo = File('${pickedFolder.path}/photo.jpg');
    await photo.writeAsBytes(
      img.encodeJpg(img.Image(width: 8, height: 4), quality: 90),
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('gal'), (call) async {
          if (call.method == 'requestPermission' ||
              call.method == 'hasPermission') {
            return true;
          }
          return null;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('gal'), null);
    if (await cache.exists()) await cache.delete(recursive: true);
  });

  testWidgets('the picked cache copy is deleted after a save', (tester) async {
    // A tall window keeps the note and the button in the list view.
    tester.view.physicalSize = const Size(800, 1200) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: StripScreen(
          importer: _FakeImporter(photo.path),
          cleaner: const _FakeCleaner(),
          releaseFile: (path) {
            releasedPath = path;
            return TempStorage.releasePickedFileIn(cache, path);
          },
          readExif: (_) async => PhotoExif.empty,
        ),
      ),
    );

    final picked = await tester.runAsync(() => pickedFolder.exists());
    expect(picked, isTrue);

    await tester.tap(find.text('CHOOSE A PHOTO'));
    await tester.pumpAndSettle();
    expect(find.text('SAVE CLEAN COPY'), findsOneWidget);

    await tester.tap(find.text('SAVE CLEAN COPY'));
    await tester.pumpAndSettle();

    // The save starts the delete without a wait. Pump so its file steps run,
    // and check the real folder between pumps.
    var gone = false;
    for (var i = 0; i < 100 && !gone; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      gone = (await tester.runAsync(() => pickedFolder.exists())) == false;
    }
    expect(gone, isTrue);
    expect(releasedPath, photo.path);
    expect(find.textContaining('Clean copy saved'), findsOneWidget);

    // Let the snackbar timer expire before the test ends.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a photo with GPS shows its place and coordinates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: StripScreen(
          importer: _FakeImporter(photo.path),
          cleaner: const _FakeCleaner(),
          releaseFile: (_) async {},
          readExif: (_) async => PhotoExif(
            make: 'Google',
            model: 'Pixel 10',
            dateTaken: DateTime(2026, 12, 13, 17, 56),
            latitude: 35.681236,
            longitude: 139.767125,
            tagCount: 31,
          ),
          resolvePlace: (latitude, longitude) async => 'Tokyo, Japan',
        ),
      ),
    );

    await tester.tap(find.text('CHOOSE A PHOTO'));
    await tester.pumpAndSettle();

    expect(find.text('PLACE'), findsOneWidget);
    expect(find.text('Tokyo, Japan'), findsOneWidget);
    expect(find.text('GPS'), findsOneWidget);
    expect(find.textContaining('35.6812'), findsOneWidget);
  });

  testWidgets('save is locked while another photo is opening', (tester) async {
    tester.view.physicalSize = const Size(800, 1200) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final next = Completer<String?>();
    final importer = _QueuedImporter(photo.path, next.future);
    final cleaner = _CountingCleaner();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: StripScreen(
          importer: importer,
          cleaner: cleaner,
          releaseFile: (_) async {},
          readExif: (_) async => PhotoExif.empty,
        ),
      ),
    );

    await tester.tap(find.text('CHOOSE A PHOTO'));
    await tester.pumpAndSettle();
    expect(find.text('SAVE CLEAN COPY'), findsOneWidget);

    await tester.tap(find.text('CHOOSE ANOTHER PHOTO'));
    await tester.pump();
    final save = tester.widget<PrimaryButton>(
      find.widgetWithText(PrimaryButton, 'SAVE CLEAN COPY'),
    );
    expect(save.onPressed, isNull);
    await tester.tap(find.text('SAVE CLEAN COPY'), warnIfMissed: false);
    await tester.pump();
    expect(cleaner.calls, 0);

    next.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('CHOOSE ANOTHER PHOTO'), findsOneWidget);
  });
}
