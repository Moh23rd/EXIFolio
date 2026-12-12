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

/// The user's layout choices on top of a template.
///
/// [placement] moves the caption outside the photo or onto it. [mark] sets the
/// small dot and rule above the caption. A null [placement] keeps the
/// template's own choice.
@immutable
class FrameLook {
  const FrameLook({this.placement, this.mark = FrameMark.none});

  /// The template as it is.
  static const none = FrameLook();

  final CaptionPlacement? placement;
  final FrameMark mark;

  bool get isEmpty => placement == null && mark == FrameMark.none;

  FrameLook copyWith({
    CaptionPlacement? placement,
    FrameMark? mark,
    bool clearPlacement = false,
  }) {
    return FrameLook(
      placement: clearPlacement ? null : (placement ?? this.placement),
      mark: mark ?? this.mark,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FrameLook &&
      other.placement == placement &&
      other.mark == mark;

  @override
  int get hashCode => Object.hash(placement, mark);
}
