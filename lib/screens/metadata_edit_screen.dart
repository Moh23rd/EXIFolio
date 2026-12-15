import 'package:material_ui/material_ui.dart';

import '../models/photo_exif.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import '../widgets/page_scroll.dart';
import '../widgets/primary_button.dart';
import '../widgets/screen_bar.dart';

/// Lets the user change every value that goes into the frame. The result is a
/// new [PhotoExif]; the file on the phone is never touched.
class MetadataEditScreen extends StatefulWidget {
  const MetadataEditScreen({
    super.key,
    required this.exif,
    required this.original,
  });

  final PhotoExif exif;
  final PhotoExif original;

  @override
  State<MetadataEditScreen> createState() => _MetadataEditScreenState();
}

class _MetadataEditScreenState extends State<MetadataEditScreen> {
  late final TextEditingController _camera;
  late final TextEditingController _lens;
  late final TextEditingController _focal;
  late final TextEditingController _aperture;
  late final TextEditingController _shutter;
  late final TextEditingController _iso;
  late final TextEditingController _place;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;

  DateTime? _date;
  String? _gpsError;

  @override
  void initState() {
    super.initState();
    _camera = TextEditingController();
    _lens = TextEditingController();
    _focal = TextEditingController();
    _aperture = TextEditingController();
    _shutter = TextEditingController();
    _iso = TextEditingController();
    _place = TextEditingController();
    _latitude = TextEditingController();
    _longitude = TextEditingController();
    _fill(widget.exif);
  }

  /// A coordinate for the form. A missing or broken value leaves the field
  /// blank; it never shows NaN.
  static String _coordinateText(double? value) =>
      value == null || !value.isFinite ? '' : value.toStringAsFixed(4);

  void _fill(PhotoExif exif) {
    _camera.text = exif.cameraName;
    _lens.text = exif.lens ?? '';
    _focal.text = exif.focalLength ?? '';
    _aperture.text = exif.aperture ?? '';
    _shutter.text = exif.shutterSpeed ?? '';
    _iso.text = exif.iso ?? '';
    _place.text = exif.placeName ?? '';
    _latitude.text = _coordinateText(exif.latitude);
    _longitude.text = _coordinateText(exif.longitude);
    _date = exif.dateTaken;
    _gpsError = null;
  }

  @override
  void dispose() {
    _camera.dispose();
    _lens.dispose();
    _focal.dispose();
    _aperture.dispose();
    _shutter.dispose();
    _iso.dispose();
    _place.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  String? _text(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _pickDate() async {
    final first = DateTime(1900);
    final last = DateTime(2100);
    final current = _date ?? DateTime.now();
    final initial = current.isBefore(first)
        ? first
        : (current.isAfter(last) ? last : current);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (!mounted) return;
    setState(() {
      _date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        time?.hour ?? current.hour,
        time?.minute ?? current.minute,
      );
    });
  }

  void _save() {
    final latitudeText = _latitude.text.trim();
    final longitudeText = _longitude.text.trim();
    double? latitude;
    double? longitude;

    if (latitudeText.isNotEmpty || longitudeText.isNotEmpty) {
      latitude = double.tryParse(latitudeText.replaceAll(',', '.'));
      longitude = double.tryParse(longitudeText.replaceAll(',', '.'));
      if (latitude == null ||
          longitude == null ||
          !latitude.isFinite ||
          !longitude.isFinite ||
          latitude.abs() > 90 ||
          longitude.abs() > 180) {
        setState(() {
          _gpsError =
              'Enter both coordinates as decimal degrees: '
              'latitude -90 to 90, longitude -180 to 180.';
        });
        return;
      }
    }

    Navigator.of(context).pop(
      PhotoExif(
        model: _text(_camera),
        lens: _text(_lens),
        focalLength: _text(_focal),
        aperture: _text(_aperture),
        shutterSpeed: _text(_shutter),
        iso: _text(_iso),
        dateTaken: _date,
        latitude: latitude,
        longitude: longitude,
        placeName: _text(_place),
        tagCount: widget.exif.tagCount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenBar(
              eyebrow: 'Metadata',
              title: 'Details',
              trailing: PrimaryButton(
                label: 'Save',
                onPressed: _save,
                compact: true,
              ),
            ),
            Expanded(
              child: PageScroll(
                maxWidth: 620,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                children: [
                  Text(
                    'These words go in the frame. The file keeps its own data.',
                    style: AppText.note.copyWith(color: palette.inkSoft),
                  ),
                  const SizedBox(height: 20),
                  _Field(
                    label: 'Camera',
                    controller: _camera,
                    hint: 'Nikon COOLPIX P6000',
                  ),
                  _Field(
                    label: 'Lens',
                    controller: _lens,
                    hint: 'AF-S 35mm f/1.8',
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Field(
                          label: 'Focal length',
                          controller: _focal,
                          hint: '35mm',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Field(
                          label: 'Aperture',
                          controller: _aperture,
                          hint: 'f/1.8',
                        ),
                      ),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Field(
                          label: 'Shutter',
                          controller: _shutter,
                          hint: '1/250',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Field(
                          label: 'ISO',
                          controller: _iso,
                          hint: '400',
                        ),
                      ),
                    ],
                  ),
                  _DateField(
                    date: _date,
                    onPick: _pickDate,
                    onClear: () => setState(() => _date = null),
                  ),
                  _Field(
                    label: 'Place',
                    controller: _place,
                    hint: 'Kamakura, Japan',
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _Field(
                          key: const Key('details-latitude'),
                          label: 'Latitude',
                          controller: _latitude,
                          hint: '35.6812',
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Field(
                          key: const Key('details-longitude'),
                          label: 'Longitude',
                          controller: _longitude,
                          hint: '139.7671',
                          keyboardType: const TextInputType.numberWithOptions(
                            signed: true,
                            decimal: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_gpsError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _gpsError!,
                      style: AppText.note.copyWith(
                        color: const Color(0xFFB4482F),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextAction(
                      label: 'Reset to the file',
                      onPressed: () => setState(() => _fill(widget.original)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final radius = BorderRadius.circular(context.corners.continuous ? 14 : 2);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              label.toUpperCase(),
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: TextField(
              controller: controller,
              keyboardType: keyboardType,
              cursorColor: palette.ink,
              textAlignVertical: TextAlignVertical.center,
              style: AppText.value.copyWith(color: palette.ink, height: 1.3),
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: palette.soft,
                hintText: hint,
                hintStyle: AppText.value.copyWith(
                  color: palette.inkSoft.withValues(alpha: 0.7),
                ),
                contentPadding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                enabledBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide(color: palette.ink, width: 1.4),
                ),
                border: OutlineInputBorder(
                  borderRadius: radius,
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.date,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? date;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(
              'TAKEN',
              style: AppText.micro.copyWith(color: palette.inkSoft),
            ),
          ),
          Container(
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.only(left: 14, right: 6),
            decoration: ShapeDecoration(
              color: palette.soft,
              shape: corners.shape(corners.tile),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPick,
                    child: SizedBox(
                      height: 50,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          date == null ? 'Not set' : formatExifDate(date!),
                          style: AppText.value.copyWith(
                            color: date == null ? palette.inkSoft : palette.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: date == null ? null : onClear,
                  icon: const Icon(Icons.close_rounded, size: 15),
                  color: palette.inkSoft,
                  tooltip: 'Clear the date',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
