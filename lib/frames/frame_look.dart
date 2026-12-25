import 'package:flutter/foundation.dart';

import 'frame_template.dart';

/// The small mark a template draws above the caption: a dot and a short rule.
///
/// The mark is a user choice, so one template can be set four ways without a
/// new design. `none` keeps the mark the template already draws.
enum FrameMark {
  none('None'),
  left('Left Mark'),
  right('Right Mark'),
  centre('Centre Mark');

  const FrameMark(this.label);

  final String label;

  /// Reads a stored name. Unknown text falls back to [none].
  static FrameMark fromName(String? name) {
    for (final mark in values) {
      if (mark.name == name) return mark;
    }
    return none;
  }
}

/// The widest border the user can set, as a fraction of the frame width.
const double maxBorderFraction = 0.28;

/// The border a template draws around the photo when the user has not set
/// one, as a fraction of the frame width.
///
/// The standard layouts take their page margin and inner mat. The museum and
/// handwritten designs use their own margins, so their widest side sets the
/// value.
double defaultBorderFraction(FrameTemplate template) {
  if (template.captionStyle == CaptionStyle.classic) {
    return template.pageMargin + template.photoInner;
  }
  final left = template.marginLeft ?? template.pageMargin;
  final right = template.marginRight ?? template.pageMargin;
  final top = template.marginTop ?? template.pageMargin;
  var widest = left;
  if (right > widest) widest = right;
  if (top > widest) widest = top;
  return widest;
}

/// The user's layout choices on top of a template.
///
/// [placement] moves the caption outside the photo or onto it. [mark] sets the
/// small dot and rule above the caption. [border] sets the width of the paper
/// border around the photo; a null value keeps the template's own border. A
/// null [placement] keeps the template's own choice.
@immutable
class FrameLook {
  const FrameLook({this.placement, this.mark = FrameMark.none, this.border});

  /// The template as it is.
  static const none = FrameLook();

  final CaptionPlacement? placement;
  final FrameMark mark;

  /// Border width around the photo, as a fraction of the frame width, from 0
  /// to [maxBorderFraction]. A null value keeps the template's own border.
  final double? border;

  bool get isEmpty =>
      placement == null && mark == FrameMark.none && border == null;

  FrameLook copyWith({
    CaptionPlacement? placement,
    FrameMark? mark,
    double? border,
    bool clearPlacement = false,
  }) {
    return FrameLook(
      placement: clearPlacement ? null : (placement ?? this.placement),
      mark: mark ?? this.mark,
      border: border ?? this.border,
    );
  }

  /// A stable record for saved sessions and user templates.
  Map<String, Object?> toJson() => {
    'placement': placement?.name,
    'mark': mark.name,
    if (border != null) 'border': border,
  };

  /// Reads a stored look. Unknown values keep their safe defaults.
  static FrameLook fromJson(Object? value) {
    if (value == null) return none;
    if (value is! Map) throw const FormatException('Bad look.');
    final placement = value['placement'];
    final border = value['border'];
    double? width;
    if (border is num && border.isFinite && border >= 0) {
      width = border.toDouble().clamp(0.0, maxBorderFraction);
    }
    return FrameLook(
      placement: placement is String
          ? CaptionPlacement.values.asNameMap()[placement]
          : null,
      mark: FrameMark.fromName(value['mark'] is String ? value['mark'] : null),
      border: width,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FrameLook &&
      other.placement == placement &&
      other.mark == mark &&
      other.border == border;

  @override
  int get hashCode => Object.hash(placement, mark, border);
}
