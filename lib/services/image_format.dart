import 'dart:io';
import 'dart:typed_data';

/// The image formats EXIFolio can write. A saved frame keeps the format of the
/// photo it came from, so the file on the phone behaves as expected.
enum ImageFormat {
  jpeg('JPEG', 'jpg', 'image/jpeg'),
  png('PNG', 'png', 'image/png'),
  webp('WebP', 'webp', 'image/webp'),
  gif('GIF', 'gif', 'image/gif'),
  heic('HEIC', 'heic', 'image/heic');

  const ImageFormat(this.label, this.extension, this.mimeType);

  /// Short name for the screen, for example `JPEG`.
  final String label;

  /// File extension without the dot, for example `jpg`.
  final String extension;

  final String mimeType;

  /// Brands in a HEIF container. A camera writes one of these after `ftyp`.
  static const _heifBrands = <String>[
    'heic',
    'heix',
    'heim',
    'heis',
    'hevc',
    'hevx',
    'mif1',
    'msf1',
  ];

  /// Reads the format from the first bytes of a file, without loading the
  /// whole photo into memory.
  static Future<ImageFormat> fromFile(String path) async {
    final file = await File(path).open();
    try {
      return fromBytes(await file.read(16));
    } finally {
      await file.close();
    }
  }

  /// Reads the format from the first bytes of a file.
  ///
  /// A HEIC keeps its format when the phone can encode HEIF. An unknown file
  /// still becomes JPEG: the frame stays usable.
  static ImageFormat fromBytes(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return jpeg;
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return png;
    }
    if (_hasAscii(bytes, 0, 'RIFF') && _hasAscii(bytes, 8, 'WEBP')) {
      return webp;
    }
    if (_hasAscii(bytes, 0, 'GIF8')) {
      return gif;
    }
    if (_hasAscii(bytes, 4, 'ftyp')) {
      final brand = String.fromCharCodes(
        bytes.length >= 12 ? bytes.sublist(8, 12) : const [],
      );
      if (_heifBrands.contains(brand)) return heic;
    }
    return jpeg;
  }

  static bool _hasAscii(Uint8List bytes, int offset, String text) {
    if (bytes.length < offset + text.length) return false;
    for (var index = 0; index < text.length; index++) {
      if (bytes[offset + index] != text.codeUnitAt(index)) return false;
    }
    return true;
  }
}
