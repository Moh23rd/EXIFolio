import 'dart:ui';

import 'package:flutter/foundation.dart';

/// What fills the frame around the photo.
///
/// The template colour is the default. The user can pick any colour, ask for
/// a soft, blurred copy of the photo itself, or let the photo choose the
/// colour of the page.
@immutable
class FramePaper {
  const FramePaper.template()
    : color = null,
      blur = false,
      adaptive = false,
      strength = defaultBlurStrength;

  const FramePaper.color(this.color)
    : blur = false,
      adaptive = false,
      strength = defaultBlurStrength;

  const FramePaper.blur({this.strength = defaultBlurStrength})
    : color = null,
      blur = true,
      adaptive = false;

  /// The page takes its colour from the photo. The composition reads the
  /// palette the editor or the exporter made for the photo.
  const FramePaper.adaptive()
    : color = null,
      blur = false,
      adaptive = true,
      strength = defaultBlurStrength;

  /// The blur of the blur paper when the user has not moved the slider.
  static const defaultBlurStrength = 0.55;

  /// The chosen colour. A null value keeps the template colour.
  final Color? color;

  /// True when the paper is a blurred copy of the photo.
  final bool blur;

  /// True when the page colour comes from the photo.
  final bool adaptive;

  /// How soft the blurred paper is, from 0 (no blur) to 1 (the softest). The
  /// value is ignored unless [blur] is true.
  final double strength;

  /// The same paper at another blur strength. A colour paper is unchanged.
  FramePaper withStrength(double value) {
    if (!blur) return this;
    final next = value.isFinite ? value.clamp(0.0, 1.0) : strength;
    return FramePaper.blur(strength: next);
  }

  /// A stable record for saved sessions and user templates.
  Map<String, Object?> toJson() {
    if (color != null) return {'kind': 'color', 'color': color!.toARGB32()};
    if (blur) return {'kind': 'blur', 'strength': strength};
    if (adaptive) return {'kind': 'adaptive'};
    return {'kind': 'template'};
  }

  /// Reads a stored paper. A bad record throws a [FormatException].
  static FramePaper? fromJson(Object? value) {
    if (value == null) return null;
    if (value is! Map) throw const FormatException('Bad paper.');
    switch (value['kind']) {
      case 'color':
        final argb = value['color'];
        if (argb is! int) throw const FormatException('Bad paper colour.');
        return FramePaper.color(Color(argb));
      case 'blur':
        final strength = value['strength'];
        return FramePaper.blur(
          strength: strength is num && strength.isFinite
              ? strength.toDouble().clamp(0.0, 1.0)
              : defaultBlurStrength,
        );
      case 'adaptive':
        return const FramePaper.adaptive();
      case 'template':
        return const FramePaper.template();
      default:
        throw const FormatException('Bad paper kind.');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is FramePaper &&
      other.color == color &&
      other.blur == blur &&
      other.adaptive == adaptive &&
      other.strength == strength;

  @override
  int get hashCode => Object.hash(color, blur, adaptive, strength);
}
