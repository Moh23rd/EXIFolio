import 'dart:ui';

import 'package:flutter/foundation.dart';

/// What fills the frame around the photo.
///
/// The template colour is the default. The user can pick any colour, or ask for
/// a soft, blurred copy of the photo itself.
@immutable
class FramePaper {
  const FramePaper.template()
    : color = null,
      blur = false,
      strength = defaultBlurStrength;

  const FramePaper.color(this.color)
    : blur = false,
      strength = defaultBlurStrength;

  const FramePaper.blur({this.strength = defaultBlurStrength})
    : color = null,
      blur = true;

  /// The blur of the blur paper when the user has not moved the slider.
  static const defaultBlurStrength = 0.55;

  /// The chosen colour. A null value keeps the template colour.
  final Color? color;

  /// True when the paper is a blurred copy of the photo.
  final bool blur;

  /// How soft the blurred paper is, from 0 (no blur) to 1 (the softest). The
  /// value is ignored unless [blur] is true.
  final double strength;

  /// The same paper at another blur strength. A colour paper is unchanged.
  FramePaper withStrength(double value) {
    if (!blur) return this;
    final next = value.isFinite ? value.clamp(0.0, 1.0) : strength;
    return FramePaper.blur(strength: next);
  }

  @override
  bool operator ==(Object other) =>
      other is FramePaper &&
      other.color == color &&
      other.blur == blur &&
      other.strength == strength;

  @override
  int get hashCode => Object.hash(color, blur, strength);
}
