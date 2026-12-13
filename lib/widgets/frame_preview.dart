import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_look.dart';
import '../frames/frame_palette.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import '../theme/app_palette.dart';

/// Shows a frame at screen size, painted by the same composer the exporter
/// uses.
class FramePreview extends StatefulWidget {
  const FramePreview({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    this.extraPhotos = const [],
    this.blurPhoto,
    this.alignment,
    this.paper,
    this.palette,
    this.aspect,
    this.shapeAnimation,
    this.look = FrameLook.none,
    this.shadow = true,
    this.cacheRaster = true,
    this.onSlotTap,
  });

  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four. A null is an
  /// empty box.
  final List<ui.Image?> extraPhotos;

  /// The shared, already blurred copy of [photo] for the blur paper.
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final FramePalette? palette;

  /// Shape of the frame. Null keeps the template shape.
  final double? aspect;

  /// The shape to show now, tick by tick, when it moves from one value to
  /// another. The frame is laid out once for [aspect]; every tick only sizes
  /// and paints it again, so an animation costs no text layout.
  final Animation<double>? shapeAnimation;

  /// The user's caption placement and mark.
  final FrameLook look;

  final bool shadow;

  /// Keeps a painted copy for a large, still frame. Small template cards turn
  /// this off, so their bitmaps do not fill the memory.
  final bool cacheRaster;

  /// Called with the cell index when the user taps a photo box of a four-photo
  /// frame. A null value leaves the preview still.
  final ValueChanged<int>? onSlotTap;

  @override
  State<FramePreview> createState() => _FramePreviewState();
}

class _FramePreviewState extends State<FramePreview> {
  late FrameComposition _composition;

  @override
  void initState() {
    super.initState();
    _composition = _build();
  }

  @override
  void didUpdateWidget(FramePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo ||
        !listEquals(oldWidget.extraPhotos, widget.extraPhotos) ||
        oldWidget.blurPhoto != widget.blurPhoto ||
        oldWidget.template != widget.template ||
        oldWidget.caption != widget.caption ||
        oldWidget.alignment != widget.alignment ||
        oldWidget.paper != widget.paper ||
        oldWidget.palette != widget.palette ||
        oldWidget.aspect != widget.aspect ||
        oldWidget.look != widget.look) {
      final previous = _composition;
      _composition = _build();
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  FrameComposition _build() => FrameComposition(
    template: widget.template,
    caption: widget.caption,
    photo: widget.photo,
    extraPhotos: widget.extraPhotos,
    blurPhoto: widget.blurPhoto,
    alignment: widget.alignment,
    paper: widget.paper,
    palette: widget.palette,
    aspect: widget.aspect,
    look: widget.look,
  );

  @override
  void dispose() {
    _composition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = _composition.size;
    final shapeAnimation = widget.shapeAnimation;
    final onSlotTap = widget.onSlotTap;
    final fallback = size.width / size.height;

    // The frame at [shape]. A tick rebuilds this small stack, and the painter
    // is the same object, so the frame is still laid out only once.
    Widget content(double? shape) {
      final ratio = shape == null || !shape.isFinite || shape <= 0
          ? fallback
          : shape;
      return AspectRatio(
        aspectRatio: ratio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _FramePainter(_composition, animation: shapeAnimation),
              isComplex: widget.cacheRaster,
            ),
            if (onSlotTap != null)
              _SlotTargets(
                cells: _composition.cellRectsForShape(shape),
                onTap: onSlotTap,
              ),
          ],
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: widget.shadow
            ? [
                BoxShadow(
                  color: palette.shadow.withValues(
                    alpha: palette.isDark ? 0.5 : 0.12,
                  ),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
                BoxShadow(
                  color: palette.shadow.withValues(
                    alpha: palette.isDark ? 0.3 : 0.04,
                  ),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ]
            : const [],
      ),
      child: shapeAnimation == null
          ? content(widget.aspect)
          : AnimatedBuilder(
              animation: shapeAnimation,
              builder: (context, _) => content(shapeAnimation.value),
            ),
    );
  }
}

/// One tap target over each photo of a four-photo frame. A tap opens the photo
/// picker for that box.
class _SlotTargets extends StatelessWidget {
  const _SlotTargets({required this.cells, required this.onTap});

  final List<ui.Rect> cells;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Stack(
          children: [
            for (var index = 0; index < cells.length; index++)
              Positioned(
                key: ValueKey('editor-slot-$index'),
                left: cells[index].left * constraints.maxWidth,
                top: cells[index].top * constraints.maxHeight,
                width: cells[index].width * constraints.maxWidth,
                height: cells[index].height * constraints.maxHeight,
                child: Semantics(
                  button: true,
                  label: 'Choose photo for box ${index + 1}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onTap(index),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.composition, {this.animation}) : super(repaint: animation);

  final FrameComposition composition;

  /// The shape on screen now. A new value repaints the frame, nothing more.
  final Animation<double>? animation;

  @override
  void paint(Canvas canvas, Size size) {
    final shape = animation;
    if (shape != null) {
      composition.paintAt(canvas, size, shape.value);
      return;
    }
    final scale = size.width / composition.size.width;
    canvas.save();
    canvas.scale(scale);
    composition.paint(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.composition != composition ||
      oldDelegate.animation != animation;
}
