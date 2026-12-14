import 'dart:io';

import 'package:exifframe/services/temp_storage.dart';
import 'package:flutter_test/flutter_test.dart';

const _uuidA = '11111111-2222-3333-4444-555555555555';
const _uuidB = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';

void main() {
  late Directory cache;

  setUp(() async {
    cache = await Directory.systemTemp.createTemp('exifframe_storage_test_');
  });

  tearDown(() async {
    if (await cache.exists()) await cache.delete(recursive: true);
  });

  test('a cold start removes a recent picker copy and a share copy', () async {
    final picked = Directory('${cache.path}/$_uuidA')..createSync();
    File('${picked.path}/photo.jpg').writeAsBytesSync([1, 2, 3]);
    final shared = Directory('${cache.path}/exifolio_share_old')..createSync();
    File('${shared.path}/frame.jpg').writeAsBytesSync([4, 5, 6]);
    final other = Directory('${cache.path}/not-ours')..createSync();

    // The default age is zero, so a copy made now is not too new to delete.
    await TempStorage.cleanPickerCacheIn(cache);

    expect(picked.existsSync(), isFalse);
    expect(shared.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);

    await TempStorage.cleanShareCacheIn(cache);
    expect(shared.existsSync(), isFalse);
    expect(other.existsSync(), isTrue);
  });

  test('a current source folder is kept while other copies go', () async {
    final current = Directory('${cache.path}/$_uuidA')..createSync();
    final source = File('${current.path}/photo.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    final stale = Directory('${cache.path}/$_uuidB')..createSync();
    File('${stale.path}/photo.jpg').writeAsBytesSync([4, 5, 6]);

    await TempStorage.cleanPickerCacheIn(cache, keep: {source.path});

    expect(current.existsSync(), isTrue);
    expect(source.existsSync(), isTrue);
    expect(stale.existsSync(), isFalse);
  });

  test('release removes one picker folder, but not a normal file', () async {
    final folder = Directory('${cache.path}/$_uuidA')..createSync();
    final source = File('${folder.path}/photo.jpg')
      ..writeAsBytesSync([1, 2, 3]);
    final plain = File('${cache.path}/notes.txt')..writeAsBytesSync([7]);

    await TempStorage.releasePickedFileIn(cache, source.path);
    expect(folder.existsSync(), isFalse);

    await TempStorage.releasePickedFileIn(cache, plain.path);
    expect(plain.existsSync(), isTrue);
  });
}
