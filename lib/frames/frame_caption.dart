import 'package:flutter/foundation.dart';

import '../models/photo_exif.dart';

/// The text the user typed over the frame text.
///
/// A null field keeps what the file says. An empty string clears the line, so
/// a user can take a line out without losing the EXIF data behind it.
@immutable
class FrameText {
  const FrameText({this.headline, this.details, this.date});

  final String? headline;
  final String? details;
  final String? date;

  bool get isEmpty => headline == null && details == null && date == null;

  FrameText copyWith({
    String? headline,
    String? details,
    String? date,
    bool clearHeadline = false,
    bool clearDetails = false,
    bool clearDate = false,
  }) {
    return FrameText(
      headline: clearHeadline ? null : (headline ?? this.headline),
      details: clearDetails ? null : (details ?? this.details),
      date: clearDate ? null : (date ?? this.date),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FrameText &&
      other.headline == headline &&
      other.details == details &&
      other.date == date;

  @override
  int get hashCode => Object.hash(headline, details, date);
}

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
    this.signature,
    this.textBox,
  });

  /// Serif line, normally the place: `Kamakura, Japan`.
  final String? headline;

  /// The line a frame shows when the photo has no camera data at all.
  static const noExif = 'No EXIF camera data';

  /// Settings line: `SONY A7 III · FE 35MM F1.8 · 35MM · F/1.8 · 1/250 · ISO 400`.
  final String details;

  /// Date line: `12 DECEMBER 2026 · 16:42`.
  final String? dateLine;

  /// Month and day: `December 12`. Used by One Day.
  final String? monthDay;

  /// Weekday: `Saturday`. Used by One Day.
  final String? weekday;

  /// Year: `2026`. Used by Phone and One Day.
  final String? year;

  /// A handwritten line under the caption, set in the serif italic.
  final String? signature;

  /// A free text block at the foot of the caption.
  final String? textBox;

  factory FrameCaption.fromExif(PhotoExif exif) {
    final details = exif.detailsLine;
    return FrameCaption(
      headline: exif.placeName,
      details: details.isEmpty ? noExif : details,
      dateLine: exif.captionDate,
      monthDay: exif.monthDay,
      weekday: exif.weekday,
      year: exif.year,
    );
  }

  /// This caption with the user's text on top. A null field keeps the file
  /// text; an empty string takes the line out. The headline and the signature
  /// keep the empty string, so a template with its own words can tell a
  /// cleared line from an untouched one.
  FrameCaption withText(FrameText text) {
    String? line(String? typed, String? current) =>
        typed == null ? current : (typed.trim().isEmpty ? null : typed);

    return FrameCaption(
      headline: text.headline == null
          ? headline
          : (text.headline!.trim().isEmpty ? '' : text.headline),
      details: line(text.details, details) ?? '',
      dateLine: line(text.date, dateLine),
      monthDay: monthDay,
      weekday: weekday,
      year: year,
      signature: signature,
      textBox: _clean(textBox),
    );
  }

  /// This caption with a signature and a text box. A null signature is an
  /// untouched line; an empty one clears it. The text box drops a blank.
  FrameCaption withNotes({String? signature, String? textBox}) {
    return FrameCaption(
      headline: headline,
      details: details,
      dateLine: dateLine,
      monthDay: monthDay,
      weekday: weekday,
      year: year,
      signature: signature == null
          ? null
          : (signature.trim().isEmpty ? '' : signature),
      textBox: _clean(textBox),
    );
  }

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }

  bool get isEmpty =>
      (headline == null || headline!.trim().isEmpty) &&
      details.trim().isEmpty &&
      (dateLine == null || dateLine!.trim().isEmpty) &&
      signature == null &&
      textBox == null;

  @override
  bool operator ==(Object other) =>
      other is FrameCaption &&
      other.headline == headline &&
      other.details == details &&
      other.dateLine == dateLine &&
      other.monthDay == monthDay &&
      other.weekday == weekday &&
      other.year == year &&
      other.signature == signature &&
      other.textBox == textBox;

  @override
  int get hashCode => Object.hash(
    headline,
    details,
    dateLine,
    monthDay,
    weekday,
    year,
    signature,
    textBox,
  );
}
