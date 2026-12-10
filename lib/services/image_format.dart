import 'dart:typed_data';

/// The image formats ExifFrame can write. A saved frame keeps the format of the
/// photo it came from, so the file on the phone behaves as expected.
enum ImageFormat {
  jpeg('JPEG', 'jpg', 'image/jpeg'),
  png('PNG', 'png', 'image/png'),
  webp('WebP', 'webp', 'image/webp'),
  gif('GIF', 'gif', 'image/gif');

  const ImageFormat(this.label, this.extension, this.mimeType);

  /// Short name for the screen, for example `JPEG`.
  final String label;

  /// File extension without the dot, for example `jpg`.
  final String extension;

  final String mimeType;

  /// Reads the format from the first bytes of a file.
  ///
  /// A camera HEIC or an unknown file becomes JPEG: this app can decode those
  /// photos but it has no encoder for them, and JPEG keeps the frame usable.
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
