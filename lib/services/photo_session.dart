import 'dart:ui' as ui;

import '../frames/frame_caption.dart';
import '../frames/frame_palette.dart';
import '../models/photo_exif.dart';
import 'blur_backdrop.dart';
import 'exif_service.dart';
import 'image_decoding.dart';
import 'image_format.dart';
import 'place_lookup.dart';

/// One imported photo, ready for the editor: a preview image, the soft paper
/// for the blur option, the metadata and the caption built from it.
class PhotoSession {
  PhotoSession({
    required this.path,
    required this.preview,
    required this.exif,
    required this.caption,
    required this.format,
    this.blurPhoto,
    this.palette = FramePalette.fallback,
  });

  final String path;

  /// The photo at preview size. The sharp photo in the frame uses this image.
  final ui.Image preview;

  /// A small, softly blurred copy of the photo for the blur paper. Every frame
  /// on the editor and every template card shares this one image.
  final ui.Image? blurPhoto;

  /// The colours of the photo, for the adaptive paper and template.
  final FramePalette palette;

  final PhotoExif exif;
  final FrameCaption caption;

  /// The format of the file. The saved frame uses the same one.
  final ImageFormat format;

  bool _disposed = false;

  /// The same photo can sit in more than one box, so a second dispose does
  /// nothing. This prevents a used image from being freed twice.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    preview.dispose();
    blurPhoto?.dispose();
  }
}

class PhotoSessionLoader {
  const PhotoSessionLoader();

  /// The long edge of the preview. A 1600 px preview is sharp on a phone
  /// screen, even in the full-screen view, and takes about 8 MB.
  static const previewLongEdge = 1600;

  Future<PhotoSession> load(String path) async {
    // The file is read in pieces for the EXIF block and decoded straight from
    // disk. The whole source file is never held in the Dart heap.
    final format = await ImageFormat.fromFile(path);
    final exif = await const ExifService().readFile(path);
    final preview = await decodeImageFile(path, maxLongEdge: previewLongEdge);

    // The photo's colours are read once here, from a 32 by 32 copy. A failure
    // keeps the neutral fallback, so the editor always opens.
    FramePalette palette;
    try {
      palette = await FramePalette.fromImage(preview);
    } on Object {
      palette = FramePalette.fallback;
    }

    // The blur paper is built once here, not once per screen. If it fails the
    // editor still opens, and the frame falls back to a soft filter.
    ui.Image? blurPhoto;
    try {
      blurPhoto = await makeBlurBackdrop(preview);
    } on Object {
      blurPhoto = null;
    }

    String? place;
    final latitude = exif.latitude;
    final longitude = exif.longitude;
    if (latitude != null && longitude != null) {
      place = await const PlaceLookup().resolve(latitude, longitude);
    }

    final enriched = exif.withPlace(place);
    return PhotoSession(
      path: path,
      preview: preview,
      blurPhoto: blurPhoto,
      exif: enriched,
      caption: FrameCaption.fromExif(enriched),
      format: format,
      palette: palette,
    );
  }
}
