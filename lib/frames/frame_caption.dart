import 'package:flutter/foundation.dart';

import '../models/photo_exif.dart';

/// The text that goes under (or over) the photo in a frame.
@immutable
class FrameCaption {
  const FrameCaption({
    this.headline,
    required this.details,
    this.dateLine,
    this.monthDay,
    this.weekday,
    this.year,
  });

  /// Serif line, normally the place: `Kamakura, Japan`.
  final String? headline;

  /// Settings line: `SONY A7 III · FE 35MM F1.8 · 35MM · F/1.8 · 1/250 · ISO 400`.
  final String details;

  /// Date line: `12 DECEMBER 2026 · 16:42`.
  final String? dateLine;

  /// Month and day: `December 12`. Used by Collage and One Day.
  final String? monthDay;

  /// Weekday: `Saturday`. Used by One Day.
  final String? weekday;

  /// Year: `2026`. Used by Phone and One Day.
  final String? year;

  factory FrameCaption.fromExif(PhotoExif exif) {
    final details = exif.detailsLine;
    return FrameCaption(
      headline: exif.placeName,
      details: details.isEmpty ? 'No EXIF camera data' : details,
      dateLine: exif.captionDate,
      monthDay: exif.monthDay,
      weekday: exif.weekday,
      year: exif.year,
    );
  }

  bool get isEmpty =>
      (headline == null || headline!.trim().isEmpty) &&
      details.trim().isEmpty &&
      (dateLine == null || dateLine!.trim().isEmpty);
}
