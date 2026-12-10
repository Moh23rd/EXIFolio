import 'dart:io';
import 'dart:ui' as ui;

import '../frames/frame_caption.dart';
import '../models/photo_exif.dart';
import 'exif_service.dart';
import 'image_decoding.dart';
import 'image_format.dart';
import 'place_lookup.dart';

/// One imported photo, ready for the editor: a preview image, the metadata and
/// the caption built from it.
class PhotoSession {
  const PhotoSession({
    required this.path,
    required this.preview,
    required this.exif,
    required this.caption,
    required this.format,
  });

  final String path;
  final ui.Image preview;
  final PhotoExif exif;
  final FrameCaption caption;

  /// The format of the file. The saved frame uses the same one.
  final ImageFormat format;

  void dispose() => preview.dispose();
}

class PhotoSessionLoader {
  const PhotoSessionLoader();

  Future<PhotoSession> load(String path) async {
    final bytes = await File(path).readAsBytes();
    final exif = await const ExifService().readBytes(bytes);
    final preview = await decodeImageBytes(bytes, maxLongEdge: 1600);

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
      exif: enriched,
      caption: FrameCaption.fromExif(enriched),
      format: ImageFormat.fromBytes(bytes),
    );
  }
}
