import 'package:material_ui/material_ui.dart';

/// A scroll controller that keeps the scroll offset on whole device pixels.
///
/// Text glyphs and thin lines are drawn on whole pixels, while a scroll offset
/// can be any fraction of a pixel. On a slow drag the text then steps one
/// pixel at a time while cards and photos move smoothly, which reads as a
/// tiny shake. Rounding the offset to the device pixel grid makes every part
/// of the page move in the same step, as a native Android list does.
class PixelScrollController extends ScrollController {
  PixelScrollController({
    super.initialScrollOffset,
    super.keepScrollOffset,
    super.debugLabel,
    super.onAttach,
    super.onDetach,
  });

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) {
    return _PixelScrollPosition(
      physics: physics,
      context: context,
      initialPixels: initialScrollOffset,
      keepScrollOffset: keepScrollOffset,
      oldPosition: oldPosition,
      debugLabel: debugLabel,
    );
  }
}

class _PixelScrollPosition extends ScrollPositionWithSingleContext {
  _PixelScrollPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  double _snap(double value) {
    final double ratio = devicePixelRatio;
    if (ratio <= 0) return value;
    return (value * ratio).roundToDouble() / ratio;
  }

  @override
  double setPixels(double newPixels) {
    return super.setPixels(_snap(newPixels));
  }

  @override
  void correctBy(double correction) {
    super.correctBy(correction);
    correctPixels(_snap(pixels));
  }
}
