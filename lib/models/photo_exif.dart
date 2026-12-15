import 'package:flutter/foundation.dart';

/// One labelled value for the metadata list on the editor screen.
class ExifField {
  const ExifField(this.label, this.value);

  final String label;
  final String? value;
}

/// The EXIF values EXIFolio reads from a photo.
///
/// Every field is nullable: a photo may have no EXIF block, or only a part of
/// it. The UI shows a dash for a field that is not there.
@immutable
class PhotoExif {
  const PhotoExif({
    this.make,
    this.model,
    this.lens,
    this.focalLength,
    this.aperture,
    this.shutterSpeed,
    this.iso,
    this.dateTaken,
    this.latitude,
    this.longitude,
    this.placeName,
    this.tagCount = 0,
  });

  /// A photo with no metadata at all.
  static const empty = PhotoExif();

  final String? make;
  final String? model;
  final String? lens;

  /// Example: `35mm`.
  final String? focalLength;

  /// Example: `f/1.8`.
  final String? aperture;

  /// Example: `1/250`.
  final String? shutterSpeed;

  /// Example: `400`.
  final String? iso;

  /// The camera clock time, without a time zone conversion.
  final DateTime? dateTaken;

  final double? latitude;
  final double? longitude;

  /// Reverse-geocoded place, for example `Kamakura, Japan`. Optional.
  final String? placeName;

  /// How many EXIF tags the file contained.
  final int tagCount;

  bool get hasMetadata => tagCount > 0;

  /// True when at least one value the editor can show is present. A form
  /// cleared by hand has no values even when the file held tags.
  bool get hasDisplayedMetadata =>
      cameraName.isNotEmpty ||
      _has(lens) ||
      _has(focalLength) ||
      _has(aperture) ||
      _has(shutterSpeed) ||
      _has(iso) ||
      dateTaken != null ||
      _has(placeName) ||
      hasGps;

  bool get hasGps {
    final lat = latitude;
    final lon = longitude;
    return lat != null && lon != null && lat.isFinite && lon.isFinite;
  }

  /// `Sony A7 III`, `Apple iPhone 15 Pro`, or an empty string.
  String get cameraName => [make, model]
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .join(' ')
      .trim();

  /// `Sony A7 III · FE 35mm F1.8 · 35mm · f/1.8 · 1/250 · ISO 400`.
  String get detailsLine {
    final parts = <String>[
      if (cameraName.isNotEmpty) cameraName,
      if (_has(lens)) lens!,
      if (_has(focalLength)) focalLength!,
      if (_has(aperture)) aperture!,
      if (_has(shutterSpeed)) shutterSpeed!,
      if (_has(iso)) 'ISO $iso',
    ];
    return parts.join(' · ');
  }

  /// `12 December 2026 · 16:42`.
  String? get captionDate {
    final date = dateTaken;
    return date == null ? null : formatExifDate(date);
  }

  /// `December 12`. Used by the One Day template.
  String? get monthDay {
    final date = dateTaken;
    return date == null ? null : '${_months[date.month - 1]} ${date.day}';
  }

  /// `Saturday`. Used by the One Day template.
  String? get weekday {
    final date = dateTaken;
    return date == null ? null : _weekdays[date.weekday - 1];
  }

  /// `2026`. Used by the Phone and One Day templates.
  String? get year => dateTaken?.year.toString();

  /// Coordinates in a short form: `35.6812° N, 139.7671° E`.
  String? get coordinatesLabel {
    if (!hasGps) return null;
    final lat = latitude!;
    final lon = longitude!;
    final latText = '${lat.abs().toStringAsFixed(4)}° ${lat >= 0 ? 'N' : 'S'}';
    final lonText = '${lon.abs().toStringAsFixed(4)}° ${lon >= 0 ? 'E' : 'W'}';
    return '$latText, $lonText';
  }

  /// Label and value rows for the metadata panel.
  List<ExifField> get fields => [
    ExifField('Camera', _orNull(cameraName)),
    ExifField('Lens', _orNull(lens)),
    ExifField('Focal length', _orNull(focalLength)),
    ExifField('Aperture', _orNull(aperture)),
    ExifField('Shutter', _orNull(shutterSpeed)),
    ExifField('ISO', _orNull(iso)),
    ExifField('Taken', _orNull(captionDate)),
    ExifField('Place', _orNull(placeName)),
    ExifField('GPS', coordinatesLabel),
  ];

  PhotoExif withPlace(String? place) => PhotoExif(
    make: make,
    model: model,
    lens: lens,
    focalLength: focalLength,
    aperture: aperture,
    shutterSpeed: shutterSpeed,
    iso: iso,
    dateTaken: dateTaken,
    latitude: latitude,
    longitude: longitude,
    placeName: place,
    tagCount: tagCount,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PhotoExif &&
          other.make == make &&
          other.model == model &&
          other.lens == lens &&
          other.focalLength == focalLength &&
          other.aperture == aperture &&
          other.shutterSpeed == shutterSpeed &&
          other.iso == iso &&
          other.dateTaken == dateTaken &&
          other.latitude == latitude &&
          other.longitude == longitude &&
          other.placeName == placeName &&
          other.tagCount == tagCount;

  @override
  int get hashCode => Object.hash(
    make,
    model,
    lens,
    focalLength,
    aperture,
    shutterSpeed,
    iso,
    dateTaken,
    latitude,
    longitude,
    placeName,
    tagCount,
  );

  static bool _has(String? value) => value != null && value.trim().isNotEmpty;
  static String? _orNull(String? value) => _has(value) ? value : null;
}

/// `12 December 2026 · 16:42`, used by the caption and the details form.
String formatExifDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year} · '
    '${_two(date.hour)}:${_two(date.minute)}';

String _two(int value) => value.toString().padLeft(2, '0');

const _months = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
