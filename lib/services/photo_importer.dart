import 'package:image_picker/image_picker.dart';

class PhotoImportException implements Exception {
  PhotoImportException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Opens the Android photo picker and returns the path of the picked file.
class PhotoImporter {
  const PhotoImporter();

  static final ImagePicker _picker = ImagePicker();

  /// Returns `null` when the user closes the picker without a photo.
  Future<String?> pickFromGallery() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: true,
      );
      return file?.path;
    } on Object catch (error) {
      throw PhotoImportException(
        'The photo picker did not open. Try again.\n$error',
      );
    }
  }
}
