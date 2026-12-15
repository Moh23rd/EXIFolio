import 'dart:async';

import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';

import '../models/photo_exif.dart';
import '../services/exif_service.dart';
import '../services/metadata_cleaner.dart';
import '../services/photo_importer.dart';
import '../services/place_lookup.dart';
import '../services/temp_storage.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/page_scroll.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';

/// Saves a copy of a photo with no hidden data.
///
/// The original file in the gallery is never touched. The picked copy in the
/// app cache is removed as soon as the screen closes or the save is done.
class StripScreen extends StatefulWidget {
  const StripScreen({
    super.key,
    this.importer = const PhotoImporter(),
    this.cleaner = const MetadataCleaner(),
    this.releaseFile,
    this.readExif,
    this.resolvePlace,
  });

  final PhotoImporter importer;
  final MetadataCleaner cleaner;

  /// Reads the tags of the picked file. A test can answer without a file.
  final Future<PhotoExif> Function(String path)? readExif;

  /// Turns the GPS coordinates into a place name. A test can answer without
  /// the phone geocoder.
  final Future<String?> Function(double latitude, double longitude)?
  resolvePlace;

  /// Deletes the picked cache copy. The app uses
  /// [TempStorage.releasePickedFile]; a test passes its own cache folder.
  final Future<void> Function(String path)? releaseFile;

  @override
  State<StripScreen> createState() => _StripScreenState();
}

class _StripScreenState extends State<StripScreen> {
  String? _path;
  PhotoExif? _exif;
  bool _picking = false;
  bool _saving = false;
  bool _saved = false;

  Future<void> _release(String path) =>
      (widget.releaseFile ?? TempStorage.releasePickedFile)(path);

  @override
  void dispose() {
    final path = _path;
    if (path != null) unawaited(_release(path));
    super.dispose();
  }

  Future<void> _choose() async {
    if (_picking || _saving) return;
    setState(() => _picking = true);
    try {
      final path = await widget.importer.pickFromGallery();
      if (path == null) return;
      final exif = await (widget.readExif ?? const ExifService().readFile)(
        path,
      );
      final place = exif.hasGps
          ? await (widget.resolvePlace ?? const PlaceLookup().resolve)(
              exif.latitude!,
              exif.longitude!,
            )
          : null;
      final enriched = exif.withPlace(place);
      if (!mounted) {
        unawaited(_release(path));
        return;
      }
      final old = _path;
      setState(() {
        _path = path;
        _exif = enriched;
        _saved = false;
      });
      if (old != null && old != path) {
        unawaited(_release(old));
      }
    } on PhotoImportException catch (error) {
      _message(error.message);
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    final path = _path;
    if (path == null || _saving || _picking) return;
    setState(() => _saving = true);
    try {
      final clean = await widget.cleaner.cleanFile(path);
      await Gal.putImageBytes(
        clean.bytes,
        name: 'EXIFolio_clean_${DateTime.now().millisecondsSinceEpoch}',
      );
      // The picked file is a cache copy; the gallery has the original.
      unawaited(_release(path));
      if (!mounted) return;
      setState(() {
        _path = null;
        _exif = null;
        _saved = true;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Clean copy saved · ${clean.format.label} · '
              '${clean.pixelLabel} · ${clean.sizeLabel}',
            ),
            action: SnackBarAction(label: 'OPEN', onPressed: () => Gal.open()),
          ),
        );
    } on GalException catch (error) {
      _message(
        error.type == GalExceptionType.permissionDenied
            ? 'EXIFolio needs permission to add photos. Allow it in Settings, '
                  'then try again.'
            : 'The copy could not be saved. ${error.type.name}',
      );
    } on Object catch (error) {
      _message('The photo could not be cleaned. $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final exif = _exif;
    final path = _path;
    return PopScope(
      // The picked file must stay while the cleaner reads it.
      canPop: !_saving,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              const ScreenBar(title: 'Remove data', eyebrow: 'Photo data'),
              Expanded(
                child: PageScroll(
                  maxWidth: 620,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                  children: [
                    Text(
                      'Save a copy of a photo with no camera, date, place or '
                      'other hidden data. Every block that is not a pixel is '
                      'gone. The original file stays in your gallery.',
                      style: AppText.body.copyWith(color: palette.inkSoft),
                    ),
                    const SizedBox(height: 22),
                    if (exif != null && path != null) ...[
                      DecoratedBox(
                        decoration: ShapeDecoration(
                          color: palette.soft,
                          shape: corners.shape(corners.tile),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _row(palette, 'File', _fileName(path)),
                              if (exif.cameraName.isNotEmpty)
                                _row(palette, 'Camera', exif.cameraName),
                              if (exif.dateTaken != null)
                                _row(palette, 'Date', _date(exif.dateTaken!)),
                              if (exif.placeName?.trim().isNotEmpty ?? false)
                                _row(palette, 'Place', exif.placeName!),
                              if (exif.hasGps)
                                _row(palette, 'GPS', exif.coordinatesLabel!),
                              _row(
                                palette,
                                'Tags',
                                exif.tagCount == 0
                                    ? 'None found'
                                    : '${exif.tagCount} found',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'PNG stays PNG; other formats become a JPEG. A photo '
                        'longer than ${MetadataCleaner.maxLongEdgePx} px is '
                        'scaled to fit.',
                        style: AppText.note.copyWith(color: palette.inkSoft),
                      ),
                      const SizedBox(height: 14),
                      PrimaryButton(
                        label: 'Save clean copy',
                        onPressed: _picking ? null : _save,
                        busy: _saving,
                        busyLabel: 'Cleaning',
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextAction(
                          label: 'Choose another photo',
                          busy: _picking,
                          onPressed: _saving ? null : _choose,
                        ),
                      ),
                    ] else ...[
                      if (_saved) ...[
                        Text(
                          'The clean copy is in your Photos.',
                          style: AppText.value.copyWith(color: palette.ink),
                        ),
                        const SizedBox(height: 14),
                      ],
                      PrimaryButton(
                        label: 'Choose a photo',
                        onPressed: _choose,
                        busy: _picking,
                        busyLabel: 'Opening',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _row(AppPalette palette, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62,
            child: Text(
              label.toUpperCase(),
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: AppText.value.copyWith(color: palette.ink),
            ),
          ),
        ],
      ),
    );
  }

  static String _fileName(String path) => path.split('/').last;

  static String _date(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year}, '
        '$hour:$minute';
  }
}
