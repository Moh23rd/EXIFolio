import 'dart:ui';

import 'package:flutter/foundation.dart';

/// What fills the frame around the photo.
///
/// The template colour is the default. The user can pick any colour, or ask for
/// a soft, blurred copy of the photo itself.
@immutable
class FramePaper {
  const FramePaper.template() : color = null, blur = false;

  const FramePaper.color(this.color) : blur = false;

  const FramePaper.blur() : color = null, blur = true;

  /// The chosen colour. A null value keeps the template colour.
  final Color? color;

  /// True when the paper is a blurred copy of the photo.
  final bool blur;

  @override
  bool operator ==(Object other) =>
      other is FramePaper && other.color == color && other.blur == blur;

  @override
  int get hashCode => Object.hash(color, blur);
}
