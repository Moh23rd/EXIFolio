import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_look.dart';
import '../frames/frame_palette.dart';
import '../frames/frame_paper.dart';
import '../frames/frame_template.dart';
import 'frame_preview.dart';

/// A [FramePreview] that turns an aspect-ratio change into a short, smooth
/// resize.
///
/// The frame shape is tweened from the old ratio to the new ratio, so the
/// photo and caption stay in one frame. A crossfade of two frames would show
/// two captions and a hard size step, which this avoids. The frame is laid out
/// once for the new shape: each tick of the tween only sizes and paints it, so
/// no text is laid out again while the shape moves.
class AnimatedFramePreview extends StatefulWidget {
  const AnimatedFramePreview({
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
    this.look = FrameLook.none,
    this.shadow = true,
    this.duration = const Duration(milliseconds: 460),
    this.curve = Curves.easeInOutCubic,
    this.onSlotTap,
  });

  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four. A null is an
  /// empty box.
  final List<ui.Image?> extraPhotos;
  final ui.Image? blurPhoto;
  final FrameCaption caption;
  final FrameTemplate template;
  final CaptionAlignment? alignment;
  final FramePaper? paper;
  final FramePalette? palette;

  /// Shape of the frame. Null keeps the template shape.
  final double? aspect;

  /// The user's caption placement and mark.
  final FrameLook look;

  final bool shadow;
  final Duration duration;
  final Curve curve;

  /// Called with the cell index when the user taps a box of a four-photo
  /// frame.
  final ValueChanged<int>? onSlotTap;

  @override
  State<AnimatedFramePreview> createState() => _AnimatedFramePreviewState();
}

class _AnimatedFramePreviewState extends State<AnimatedFramePreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;

  /// The shape on screen now. A painter that repaints on it gets a new frame
  /// on every tick, so no widget above it is rebuilt.
  late final Animation<double> _shape;

  /// The start and the end of the shape tween. The values change in place, so
  /// a new shape starts from the one on screen.
  final Tween<double> _shapeTween = Tween<double>(begin: 1, end: 1);

  /// The frame ratio the preview is heading to. A null [widget.aspect] means
  /// the template's own ratio, which the composer already knows.
  double get _target {
    final aspect = widget.aspect;
    if (aspect != null) return aspect;
    return FrameComposition.aspectFor(
      template: widget.template,
      caption: widget.caption,
      photo: widget.photo,
      extraPhotos: widget.extraPhotos,
      alignment: widget.alignment,
      paper: widget.paper,
      palette: widget.palette,
      look: widget.look,
    );
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1,
    );
    _curve = CurvedAnimation(parent: _controller, curve: widget.curve);
    _shape = _shapeTween.animate(_curve);
    final shape = _target;
    _shapeTween
      ..begin = shape
      ..end = shape;
  }

  @override
  void didUpdateWidget(covariant AnimatedFramePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;
    _curve.curve = widget.curve;

    final aspectChanged = oldWidget.aspect != widget.aspect;
    final layoutChanged =
        oldWidget.template != widget.template ||
        oldWidget.photo != widget.photo ||
        !listEquals(oldWidget.extraPhotos, widget.extraPhotos) ||
        oldWidget.caption != widget.caption ||
        oldWidget.paper != widget.paper ||
        oldWidget.palette != widget.palette ||
        oldWidget.look != widget.look;
    if (!aspectChanged && !layoutChanged) return;

    final target = _target;
    final current = _shape.value;
    if ((target - current).abs() < 0.0001) {
      _shapeTween
        ..begin = target
        ..end = target;
      _controller.value = 1;
      return;
    }

    // Start from the ratio on screen now, so a quick second tap stays smooth.
    _shapeTween
      ..begin = current
      ..end = target;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // One frame updates in place when the design changes. A crossfade of two
    // frames can show the page through both layers, which reads as a flash.
    // The shape tween is painted, not laid out: the frame is built once for
    // the new shape and each tick only sizes and paints it.
    // Center gives the frame loose constraints, so it keeps its own shape
    // inside the tight box the caller provides. The old crossfade did this
    // through its Stack; the frame needs it here too.
    return Center(
      child: FramePreview(
        photo: widget.photo,
        extraPhotos: widget.extraPhotos,
        blurPhoto: widget.blurPhoto,
        caption: widget.caption,
        template: widget.template,
        alignment: widget.alignment,
        paper: widget.paper,
        palette: widget.palette,
        aspect: widget.aspect,
        shapeAnimation: _shape,
        look: widget.look,
        shadow: widget.shadow,
        onSlotTap: widget.onSlotTap,
      ),
    );
  }
}
