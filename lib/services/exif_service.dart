import 'dart:typed_data';

import 'package:exif_reader/exif_reader.dart';
import 'package:random_access_source/random_access_source.dart';

import '../models/photo_exif.dart';

/// Reads EXIF tags with `exif_reader` (a maintained fork of dartexif that also
/// reads HEIC, PNG, WebP and RAW files).
class ExifService {
  const ExifService();

  /// Reads the tags from a file. The file is read in small pieces at the
  /// offsets the EXIF block names, so a large photo does not fill the memory.
  Future<PhotoExif> readFile(String path) async {
    try {
      final source = await FileRASource.openPath(path);
      try {
        final data = await readExifFromSource(source);
        return const ExifMapper().map(data.tags);
      } finally {
        await source.close();
      }
    } on Object {
      // A broken or unusual file must never stop the import.
      return PhotoExif.empty;
    }
  }

  Future<PhotoExif> readBytes(Uint8List bytes) async {
    try {
      final data = await readExifFromBytes(bytes);
      return const ExifMapper().map(data.tags);
    } on Object {
      // A broken or unusual file must never stop the import.
      return PhotoExif.empty;
    }
  }
}

/// Turns the raw tag map from `exif_reader` into [PhotoExif].
///
/// The map keys look like `Image Make`, `EXIF FNumber` and `GPS GPSLatitude`.
class ExifMapper {
  const ExifMapper();

  PhotoExif map(Map<String, IfdTag> tags) {
    final make = _prettifyMake(_text(tags, const ['Image Make', 'EXIF Make']));
    var model = _model(tags);
    if (make != null &&
        model != null &&
        model.toLowerCase().startsWith(make.toLowerCase())) {
      model = model.substring(make.length).trim();
      if (model.isEmpty) model = null;
    }

    final gps = _gps(tags);
    final date = _date(tags);

    return PhotoExif(
      make: make,
      model: model,
      lens: _lens(tags),
      focalLength: _focalLength(tags),
      aperture: _aperture(tags),
      shutterSpeed: _shutter(tags),
      iso: _iso(tags),
      dateTaken: date,
      latitude: gps?.$1,
      longitude: gps?.$2,
      tagCount: tags.length,
    );
  }

  // ---------------------------------------------------------------- camera

  static const _makeNames = <String, String>{
    'NIKON CORPORATION': 'Nikon',
    'NIKON': 'Nikon',
    'SONY': 'Sony',
    'CANON': 'Canon',
    'FUJIFILM': 'Fujifilm',
    'OLYMPUS CORPORATION': 'Olympus',
    'OLYMPUS IMAGING CORP.': 'Olympus',
    'OM DIGITAL SOLUTIONS': 'OM System',
    'PANASONIC': 'Panasonic',
    'LEICA CAMERA AG': 'Leica',
    'RICOH IMAGING COMPANY, LTD.': 'Ricoh',
    'SAMSUNG': 'Samsung',
    'APPLE': 'Apple',
    'GOOGLE': 'Google',
    'HASSELBLAD': 'Hasselblad',
    'SIGMA': 'Sigma',
    'PENTAX': 'Pentax',
  };

  /// Common model codes that read badly in a caption.
  static const _modelAliases = <String, String>{
    'ILCE-7': 'A7',
    'ILCE-7M2': 'A7 II',
    'ILCE-7M3': 'A7 III',
    'ILCE-7M4': 'A7 IV',
    'ILCE-7RM2': 'A7R II',
    'ILCE-7RM3': 'A7R III',
    'ILCE-7RM4': 'A7R IV',
    'ILCE-7RM5': 'A7R V',
    'ILCE-7SM3': 'A7S III',
    'ILCE-7C': 'A7C',
    'ILCE-9M2': 'A9 II',
    'ILCE-1': 'A1',
    'ILCE-6700': 'A6700',
    'ILCE-6600': 'A6600',
    'ILCE-6500': 'A6500',
    'ILCE-6400': 'A6400',
    'ILCE-6100': 'A6100',
    'ILCE-6000': 'A6000',
    'X-T5': 'X-T5',
  };

  String? _model(Map<String, IfdTag> tags) {
    final raw = _text(tags, const ['Image Model', 'EXIF Model']);
    if (raw == null) return null;
    for (final entry in _modelAliases.entries) {
      if (raw.toUpperCase() == entry.key) return entry.value;
    }
    return raw;
  }

  String? _prettifyMake(String? raw) {
    if (raw == null) return null;
    final known = _makeNames[raw.toUpperCase()];
    if (known != null) return known;
    if (raw == raw.toUpperCase() && raw.length > 3) {
      return raw.toLowerCase().replaceAllMapped(
        RegExp(r'(^|\s)([a-z])'),
        (m) => '${m[1]}${m[2]!.toUpperCase()}',
      );
    }
    return raw;
  }

  // ----------------------------------------------------------------- optics

  String? _lens(Map<String, IfdTag> tags) {
    final lens = _text(tags, const ['EXIF LensModel', 'EXIF LensMake']);
    if (lens != null) return lens;
    final specification = _numbers(tags['EXIF LensSpecification']);
    if (specification != null && specification.length >= 4) {
      final wide = _formatMm(specification[0]);
      final tele = _formatMm(specification[1]);
      final aperture = specification[2];
      final range = wide == tele ? wide : '$wide-$tele';
      return '$range ${_formatAperture(aperture)}';
    }
    return null;
  }

  String? _focalLength(Map<String, IfdTag> tags) {
    final value = _number(tags['EXIF FocalLength']);
    if (value == null) return null;
    return '${_formatMm(value)}mm';
  }

  String? _aperture(Map<String, IfdTag> tags) {
    final value = _number(tags['EXIF FNumber']);
    if (value == null) return null;
    return _formatAperture(value);
  }

  String? _shutter(Map<String, IfdTag> tags) {
    final tag = tags['EXIF ExposureTime'];
    if (tag == null) return null;
    final ratios = tag.values;
    if (ratios is IfdRatios && ratios.ratios.isNotEmpty) {
      final ratio = ratios.ratios.first;
      if (ratio.denominator == 0) return null;
      if (ratio.denominator == 1) return '${ratio.numerator}s';
      if (ratio.numerator == 1) return '1/${ratio.denominator}';
      final seconds = ratio.toDouble();
      if (seconds > 0 && seconds < 1) return '1/${(1 / seconds).round()}';
      return '${seconds.toStringAsFixed(1)}s';
    }
    final printable = tag.printable.trim();
    return printable.isEmpty ? null : printable;
  }

  String? _iso(Map<String, IfdTag> tags) {
    final numbers =
        _numbers(tags['EXIF ISOSpeedRatings']) ??
        _numbers(tags['EXIF PhotographicSensitivity']);
    if (numbers == null || numbers.isEmpty) return null;
    return numbers.first.round().toString();
  }

  // -------------------------------------------------------------- date/time

  DateTime? _date(Map<String, IfdTag> tags) {
    final raw = _text(tags, const [
      'EXIF DateTimeOriginal',
      'EXIF DateTimeDigitized',
      'Image DateTime',
    ]);
    if (raw == null) return null;
    final match = RegExp(
      r'(\d{4})[:\-](\d{2})[:\-](\d{2})[ T](\d{2}):(\d{2}):(\d{2})',
    ).firstMatch(raw);
    if (match == null) return null;
    int part(int index) => int.tryParse(match.group(index) ?? '') ?? 0;
    final year = part(1);
    if (year < 1900) return null;
    return DateTime(year, part(2), part(3), part(4), part(5), part(6));
  }

  // -------------------------------------------------------------------- GPS

  (double, double)? _gps(Map<String, IfdTag> tags) {
    final lat = _coordinate(
      tags['GPS GPSLatitude'],
      tags['GPS GPSLatitudeRef'],
    );
    final lon = _coordinate(
      tags['GPS GPSLongitude'],
      tags['GPS GPSLongitudeRef'],
    );
    if (lat == null || lon == null) return null;
    if (lat == 0 && lon == 0) return null;
    return (lat, lon);
  }

  double? _coordinate(IfdTag? tag, IfdTag? refTag) {
    if (tag == null) return null;
    final numbers = _numbers(tag);
    if (numbers == null || numbers.isEmpty) return null;
    final degrees = numbers[0];
    if (!degrees.isFinite) return null;
    // Some cameras write 0/0 in a minute or second they do not know. Treat
    // that part as zero, so the rest of the coordinate is still read.
    final minutes = numbers.length > 1 && numbers[1].isFinite ? numbers[1] : 0;
    final seconds = numbers.length > 2 && numbers[2].isFinite ? numbers[2] : 0;
    final value = degrees + minutes / 60 + seconds / 3600;
    if (!value.isFinite || value == 0) return null;
    final ref = (refTag?.printable ?? '').trim().toUpperCase();
    return (ref == 'S' || ref == 'W') ? -value : value;
  }

  // ------------------------------------------------------------------ tags

  String? _text(Map<String, IfdTag> tags, List<String> keys) {
    for (final key in keys) {
      final value = tags[key]?.printable;
      if (value == null) continue;
      final clean = _clean(value);
      if (clean.isNotEmpty) return clean;
    }
    return null;
  }

  /// Reads a tag as a list of numbers, from either typed values or the
  /// printable form (`35`, `18/10`, `[24, 70, 2.8, 2.8]`).
  List<double>? _numbers(IfdTag? tag) {
    if (tag == null) return null;
    final values = tag.values;
    if (values is IfdRatios && values.ratios.isNotEmpty) {
      return values.ratios.map((ratio) => ratio.toDouble()).toList();
    }
    if (values is IfdInts && values.ints.isNotEmpty) {
      return values.ints.map((value) => value.toDouble()).toList();
    }
    final printable = _clean(tag.printable).replaceAll(RegExp(r'[\[\]]'), '');
    if (printable.isEmpty) return null;
    final parts = printable
        .split(RegExp(r'[,\s]+'))
        .where((part) => part.isNotEmpty);
    final result = <double>[];
    for (final part in parts) {
      final value = _toDouble(part);
      if (value != null) result.add(value);
    }
    return result.isEmpty ? null : result;
  }

  double? _number(IfdTag? tag) {
    final numbers = _numbers(tag);
    if (numbers == null || numbers.isEmpty) return null;
    return numbers.first;
  }

  static double? _toDouble(String raw) {
    final slash = raw.indexOf('/');
    if (slash > 0) {
      final numerator = double.tryParse(raw.substring(0, slash));
      final denominator = double.tryParse(raw.substring(slash + 1));
      if (numerator == null || denominator == null || denominator == 0) {
        return null;
      }
      return numerator / denominator;
    }
    return double.tryParse(raw);
  }

  static String _clean(String raw) =>
      raw.replaceAll('\u0000', '').replaceAll(RegExp(r'\s+'), ' ').trim();

  static String _formatMm(double value) {
    if ((value - value.roundToDouble()).abs() < 0.05) {
      return value.round().toString();
    }
    return value.toStringAsFixed(1);
  }

  static String _formatAperture(double value) {
    if ((value - value.roundToDouble()).abs() < 0.05) {
      return 'f/${value.round()}';
    }
    return 'f/${value.toStringAsFixed(1)}';
  }
}
