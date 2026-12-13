import 'package:material_ui/material_ui.dart';

import '../brand/mark_geometry.dart';
import '../theme/app_corners.dart';
import '../theme/app_palette.dart';

/// The EXIFolio mark: a black tile with a white print card, a photo window and
/// one caption dash.
///
/// The mark is the app icon, drawn from the same fractions as
/// `tool/make_icon.dart`, so the launcher and the splash screen agree. Sizes
/// are fractions of the tile, and the widget works at any size.
class AppMark extends StatelessWidget {
  const AppMark({super.key, this.size = 96, this.dash = 1});

  final double size;

  /// The width of the caption dash, from 0 to 1. The splash screen grows it.
  final double dash;

  /// The ink of the mark. Black and white, like the shell.
  static const ink = Color(0xFF000000);
  static const paper = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final corners = context.corners;
    final card = Rect.fromLTRB(
      MarkGeometry.cardLeft * size,
      MarkGeometry.cardTop * size,
      MarkGeometry.cardRight * size,
      MarkGeometry.cardBottom * size,
    );
    final window = Rect.fromLTRB(
      MarkGeometry.windowLeft * size,
      MarkGeometry.windowTop * size,
      MarkGeometry.windowRight * size,
      MarkGeometry.windowBottom * size,
    );
    final dashSlot = Rect.fromLTRB(
      MarkGeometry.dashLeft * size,
      MarkGeometry.dashTop * size,
      MarkGeometry.dashRight * size,
      MarkGeometry.dashBottom * size,
    );
    final growth = dash.clamp(0.0, 1.0);
    final dashWidth = dashSlot.width * growth;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          // The tile. On a dark page a hairline keeps its edge readable.
          Positioned.fill(
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: ink,
                shape: corners.shape(
                  size * 0.26,
                  BorderSide(
                    color: palette.isDark
                        ? palette.paper.withValues(alpha: 0.16)
                        : Colors.transparent,
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
          // The print card, with a light top edge.
          Positioned.fromRect(
            rect: card,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [paper, Color(0xFFF0F0F0)],
                  stops: [0.0, 1.0],
                ),
                shape: corners.shape(size * MarkGeometry.cardRadius),
              ),
            ),
          ),
          // The photo window: black, with a hint of a sheen at the top.
          Positioned.fromRect(
            rect: window,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1C1C1C), ink],
                ),
                shape: corners.shape(size * MarkGeometry.windowRadius),
              ),
            ),
          ),
          // The caption dash, centred and able to grow.
          Positioned(
            left: dashSlot.left + (dashSlot.width - dashWidth) / 2,
            top: dashSlot.top,
            width: dashWidth,
            height: dashSlot.height,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: ink,
                shape: corners.shape(dashSlot.height / 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
