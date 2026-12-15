import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Gives a fade layer a box larger than the text it shows.
///
/// An opacity layer clips to the box it paints. On Android a text run can
/// report bounds a pixel too small for its glyphs, so the top or the bottom of
/// the letters gets shaved while the layer shows. A ground in the paper colour,
/// [outset] points past the child and one part in 255, makes the layer box
/// larger than the glyph ink; it cannot be seen on the paper.
///
/// Only a layer with no filled box of its own needs this. A page background or
/// a filled pill already sets a box larger than the text.
class PaperGround extends StatelessWidget {
  const PaperGround({super.key, required this.child, this.outset = 3});

  final Widget child;
  final double outset;

  @override
  Widget build(BuildContext context) {
    final ground = context.palette.paper.withValues(alpha: 1 / 255);
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: -outset,
          right: -outset,
          top: -outset,
          bottom: -outset,
          child: ColoredBox(color: ground),
        ),
        child,
      ],
    );
  }
}

/// An [Opacity] whose layer cannot cut the text it fades.
class PaddedFade extends StatelessWidget {
  const PaddedFade({super.key, required this.opacity, required this.child});

  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(opacity: opacity, child: PaperGround(child: child));
  }
}

/// A [FadeTransition] whose layer cannot cut the text it fades.
///
/// The ground sits inside the layer and moves with the child, so a slide on
/// the same animation must wrap this widget, not the other way around.
class PaddedFadeTransition extends StatelessWidget {
  const PaddedFadeTransition({
    super.key,
    required this.opacity,
    required this.child,
  });

  final Animation<double> opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: opacity,
      child: PaperGround(child: child),
      builder: (context, child) =>
          Opacity(opacity: opacity.value, child: child),
    );
  }
}
