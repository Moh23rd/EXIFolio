import 'dart:io';
import 'dart:typed_data';

import 'package:exif_reader/exif_reader.dart';
import 'package:exifframe/services/image_format.dart';
import 'package:exifframe/services/metadata_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late img.Image picture;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('exifframe_clean_test_');
    picture = img.Image(width: 8, height: 4);
    for (var y = 0; y < picture.height; y++) {
      for (var x = 0; x < picture.width; x++) {
        picture.setPixelRgb(x, y, x * 30, y * 60, 120);
      }
    }
    picture.exif.imageIfd.make = 'Canon';
    picture.exif.imageIfd.model = 'EOS R5';
    // Orientation 6 fills the frame sideways: the copy must be upright with
    // no orientation tag left to say so.
    picture.exif.imageIfd.orientation = 6;
    picture.exif.gpsIfd.setGpsLocation(latitude: 51.5, longitude: -0.12);
    // A colour profile travels in its own JPEG segment and PNG chunk.
    picture.iccProfile = img.IccProfile(
      'test',
      img.IccProfileCompression.none,
      Uint8List.fromList(List.filled(64, 7)),
    );
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('a JPEG copy turns upright and loses every tag', () async {
    final bytes = img.encodeJpg(picture, quality: 90);
    final source = File('${dir.path}/photo.jpg');
    await source.writeAsBytes(bytes);

    final before = await readExifFromBytes(bytes);
    expect(before.tags['Image Make']?.printable, contains('Canon'));

    final clean = await const MetadataCleaner().cleanFile(source.path);

    expect(clean.format, ImageFormat.jpeg);
    expect(clean.width, 4);
    expect(clean.height, 8);
    // Sharper than the source copy, so the pixels are not a grey page.
    expect(clean.bytes.length, greaterThan(100));

    final after = await readExifFromBytes(clean.bytes);
    expect(after.tags, isEmpty);
    expect(_hasApp1(clean.bytes), isFalse);
    final text = String.fromCharCodes(clean.bytes);
    expect(text.contains('Exif'), isFalse);
    expect(text.contains('Canon'), isFalse);
    expect(text.contains('ICC_PROFILE'), isFalse);
  });

  test('a PNG copy stays PNG and drops text and EXIF', () async {
    // The PNG encoder writes no EXIF, so the frame keeps its own shape.
    picture.exif.imageIfd.orientation = 1;
    picture.textData = {'Comment': 'made at home'};
    final bytes = img.encodePng(picture);
    final source = File('${dir.path}/photo.png');
    await source.writeAsBytes(bytes);
    expect(String.fromCharCodes(bytes).contains('made at home'), isTrue);

    final clean = await const MetadataCleaner().cleanFile(source.path);

    expect(clean.format, ImageFormat.png);
    expect(clean.width, 8);
    expect(clean.height, 4);
    final text = String.fromCharCodes(clean.bytes);
    expect(text.contains('made at home'), isFalse);
    expect(text.contains('iCCP'), isFalse);
    final after = await readExifFromBytes(clean.bytes);
    expect(after.tags, isEmpty);
  });

  test('a photo over the limit keeps its shape at the limit', () async {
    final wide = img.Image(width: 7000, height: 8);
    for (var y = 0; y < wide.height; y++) {
      for (var x = 0; x < wide.width; x++) {
        wide.setPixelRgb(x, y, x % 255, y * 20, 90);
      }
    }
    final source = File('${dir.path}/wide.jpg');
    await source.writeAsBytes(img.encodeJpg(wide, quality: 80));

    final clean = await const MetadataCleaner().cleanFile(source.path);

    expect(clean.width, MetadataCleaner.maxLongEdgePx);
    // The engine rounds the short edge, so it can land one pixel off.
    expect(clean.height, inInclusiveRange(6, 7));
    expect(await readExifFromBytes(clean.bytes).then((e) => e.tags), isEmpty);
  });
}

/// True when the JPEG holds an APP1 segment before the pixel data. EXIF and
/// XMP both live there.
bool _hasApp1(Uint8List bytes) {
  var index = 2;
  while (index + 4 <= bytes.length) {
    if (bytes[index] != 0xFF) return false;
    final marker = bytes[index + 1];
    if (marker == 0xDA || marker == 0xD9) return false;
    if (marker == 0xE1) return true;
    final length = (bytes[index + 2] << 8) | bytes[index + 3];
    if (length < 2) return false;
    index += 2 + length;
  }
  return false;
}
