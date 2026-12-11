import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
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
    this.alignment,
    this.paper,
    this.aspect,
    this.shadow = true,
  });

  final ui.Image photo;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;

  /// Shape of the frame. Null keeps the template shape.
  final double? aspect;
  final bool shadow;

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
        oldWidget.template != widget.template ||
        oldWidget.caption != widget.caption ||
        oldWidget.alignment != widget.alignment ||
        oldWidget.paper != widget.paper ||
        oldWidget.aspect != widget.aspect) {
      final previous = _composition;
      _composition = _build();
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
  }

  FrameComposition _build() => FrameComposition(
    template: widget.template,
    caption: widget.caption,
    photo: widget.photo,
    alignment: widget.alignment,
    paper: widget.paper,
    aspect: widget.aspect,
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
                    alpha: palette.isDark ? 0.55 : 0.14,
                  ),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
                BoxShadow(
                  color: palette.shadow.withValues(
                    alpha: palette.isDark ? 0.35 : 0.05,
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
          isComplex: true,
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
