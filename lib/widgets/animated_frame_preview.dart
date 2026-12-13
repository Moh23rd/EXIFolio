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
  late final Animation<double> _shape;
  late double _from;
  late double _to;

  /// The shape on screen now, between the old shape and the new one.
  double _currentShape() =>
      _from + (_to - _from) * widget.curve.transform(_controller.value);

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
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _shape = _ShapeAnimation(_controller, _currentShape);
    _from = _target;
    _to = _from;
    _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant AnimatedFramePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.duration = widget.duration;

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
    final current = _currentShape();
    if ((target - current).abs() < 0.0001) {
      _from = target;
      _to = target;
      _controller.value = 1;
      return;
    }

    // Start from the ratio on screen now, so a quick second tap stays smooth.
    _from = current;
    _to = target;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // A new design fades in over the old one. The key is the design, so a
    // caption or paper change still updates the same frame in place, with no
    // flicker. The shape tween is painted, not laid out: the frame below is
    // built once for the new shape and each tick only sizes and paints it.
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: FramePreview(
        key: ValueKey(widget.template.id),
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
        cacheRaster: !_controller.isAnimating,
        onSlotTap: widget.onSlotTap,
      ),
    );
  }
}

/// The shape of the frame during the tween, as one [Animation].
///
/// It forwards the controller, so a painter that repaints on it is asked for a
/// new frame on every tick and the widgets above it are not rebuilt.
class _ShapeAnimation extends Animation<double> {
  _ShapeAnimation(this._parent, this._read);

  final Animation<double> _parent;
  final double Function() _read;

  @override
  double get value => _read();

  @override
  AnimationStatus get status => _parent.status;

  @override
  void addListener(VoidCallback listener) => _parent.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _parent.removeListener(listener);

  @override
  void addStatusListener(AnimationStatusListener listener) =>
      _parent.addStatusListener(listener);

  @override
  void removeStatusListener(AnimationStatusListener listener) =>
      _parent.removeStatusListener(listener);
}
