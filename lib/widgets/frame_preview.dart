import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_look.dart';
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
    this.aspect,
    this.look = FrameLook.none,
    this.shadow = true,
    this.cacheRaster = true,
  });

  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four.
  final List<ui.Image> extraPhotos;

  /// The shared, already blurred copy of [photo] for the blur paper.
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;

  /// Shape of the frame. Null keeps the template shape.
  final double? aspect;

  /// The user's caption placement and mark.
  final FrameLook look;

  final bool shadow;

  /// Keeps a painted copy for a large, still frame. Small template cards turn
  /// this off, so their bitmaps do not fill the memory.
  final bool cacheRaster;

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
      child: AspectRatio(
        aspectRatio: size.width / size.height,
        child: CustomPaint(
          painter: _FramePainter(_composition),
          isComplex: widget.cacheRaster,
        ),
      ),
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.composition);

  final FrameComposition composition;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / composition.size.width;
    canvas.save();
    canvas.scale(scale);
    composition.paint(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.composition != composition;
}
