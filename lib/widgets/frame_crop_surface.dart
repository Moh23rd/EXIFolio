import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../frames/frame_caption.dart';
import '../frames/frame_composition.dart';
import '../frames/frame_template.dart';
import '../frames/photo_crop.dart';
import '../theme/app_palette.dart';
import 'frame_preview.dart';

/// The frame as a surface the user can work on directly.
///
/// Tap the photo to show the handles. Drag to move the photo when it is
/// zoomed in; drag to grow or shrink the print when it is not. Pinch to zoom.
/// Pull a corner to change the border. There is no separate screen to open.
///
/// Put this widget in a column with a bounded height. Do not put it inside a
/// scroll view: the scroll gesture would take the drag away from the photo.
class FrameCropSurface extends StatefulWidget {
  const FrameCropSurface({
    super.key,
    required this.photo,
    required this.caption,
    required this.template,
    required this.crop,
    required this.onCropChanged,
    this.alignment,
    this.paper,
    this.shadow = true,
    this.enabled = true,
  });

  final ui.Image photo;
  final FrameCaption caption;
  final FrameTemplate template;
  final PhotoCrop crop;
  final ValueChanged<PhotoCrop> onCropChanged;
  final CaptionAlignment? alignment;
  final Color? paper;
  final bool shadow;
  final bool enabled;

  @override
  State<FrameCropSurface> createState() => _FrameCropSurfaceState();
}

class _FrameCropSurfaceState extends State<FrameCropSurface> {
  static const _hitRadius = 30.0;
  static const _referenceWidth = 1000.0;

  bool _selected = false;
  int _corner = 0;
  late PhotoCrop _start;
  Offset _pan = Offset.zero;
  Offset? _growDirection;
  double _grown = 0;

  /// Size of the frame as painted. The hit areas use this, so a corner sits
  /// under the handle on every screen.
  ui.Size _painted = ui.Size.zero;

  ui.Size get _imageSize => ui.Size(
    widget.photo.width.toDouble(),
    widget.photo.height.toDouble(),
  );

  double get _unit => _painted.width <= 0 ? 1 : _painted.width / _referenceWidth;

  double get _frameWidth => _painted.width <= 0 ? 1 : _painted.width;

  /// The photo cannot grow past the paper edge, so the drag never goes dead.
  double get _minInset =>
      widget.template.bleedPhoto ? 0.0 : -widget.template.pageMargin;

  double get _maxInset => PhotoCrop.maxInset;

  ui.Rect _window(PhotoCrop crop) {
    final rect = FrameComposition.photoWindow(
      widget.template,
      crop,
      _imageSize,
    );
    final unit = _unit;
    return ui.Rect.fromLTRB(
      rect.left * unit,
      rect.top * unit,
      rect.right * unit,
      rect.bottom * unit,
    );
  }

  int _cornerAt(Offset local) {
    if (_painted.width <= 0) return 0;
    final rect = _window(widget.crop);
    bool near(Offset point) => (local - point).distance <= _hitRadius;
    if (near(rect.topLeft)) return 1;
    if (near(rect.topRight)) return 2;
    if (near(rect.bottomRight)) return 3;
    if (near(rect.bottomLeft)) return 4;
    return 0;
  }

  void _onTapUp(TapUpDetails details) {
    if (!widget.enabled) return;
    final inside = _window(widget.crop).inflate(20).contains(details.localPosition);
    final selected = inside || _cornerAt(details.localPosition) != 0;
    if (selected != _selected) setState(() => _selected = selected);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _start = widget.crop;
    _pan = Offset.zero;
    _grown = 0;
    _growDirection = null;
    _corner = _cornerAt(details.localFocalPoint);
    if (!_selected) setState(() => _selected = true);
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (!widget.enabled || _painted.width <= 0) return;
    final delta = details.focalPointDelta;

    if (_corner != 0) {
      final outward = switch (_corner) {
        1 => -(delta.dx + delta.dy) / 2,
        2 => (delta.dx - delta.dy) / 2,
        3 => (delta.dx + delta.dy) / 2,
        _ => (-delta.dx + delta.dy) / 2,
      };
      _grown += outward;
      final next = (_start.inset - _grown / _frameWidth).clamp(
        _minInset,
        _maxInset,
      );
      widget.onCropChanged(_start.withInset(next));
      return;
    }

    final zoom = (_start.zoom * details.scale).clamp(
      PhotoCrop.minZoom,
      PhotoCrop.maxZoom,
    );

    // With two fingers, or a photo that is already zoomed in, a drag moves the
    // photo inside its window.
    if (details.pointerCount >= 2 || _start.zoom > 1.001) {
      _pan += delta;
      final aspect = _start.aspectOf(_imageSize);
      final contentWidth = _window(_start).width;
      final contentHeight = contentWidth / aspect;
      final slackX = contentWidth * (zoom - 1) / 2;
      final slackY = contentHeight * (zoom - 1) / 2;

      var offsetX = _start.offsetX;
      var offsetY = _start.offsetY;
      if (slackX > 0) offsetX += _pan.dx / slackX;
      if (slackY > 0) offsetY += _pan.dy / slackY;
      widget.onCropChanged(_start.withZoom(zoom).withOffset(offsetX, offsetY));
      return;
    }

    // No zoom yet, so the photo has no room to move. A drag gives the print
    // more room instead, or pulls it back into a wider border. The direction
    // locks on the first move, so the photo does not jump.
    if (_growDirection == null && delta.distance > 0.01) {
      _growDirection = delta / delta.distance;
    }
    final direction = _growDirection;
    if (direction == null) return;
    _grown += delta.dx * direction.dx + delta.dy * direction.dy;
    // A slow drag: two and a half screen widths for the full border change, so
    // a short swipe does not snap the print to the paper edge.
    const damping = 2.5;
    final next = (_start.inset - _grown / (_frameWidth * damping)).clamp(
      _minInset,
      _maxInset,
    );
    widget.onCropChanged(_start.withInset(next));
  }

  void _paintOverlay(
    ui.Canvas canvas,
    FrameComposition composition,
    double scale,
  ) {
    _painted = ui.Size(
      composition.size.width * scale,
      composition.size.height * scale,
    );
    final palette = context.palette;
    final ink = palette.ink;
    final rect = ui.Rect.fromLTRB(
      composition.photoRect.left * scale,
      composition.photoRect.top * scale,
      composition.photoRect.right * scale,
      composition.photoRect.bottom * scale,
    );
    canvas.drawRect(
      rect.deflate(0.6),
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = ink.withValues(alpha: _selected ? 0.6 : 0.26),
    );

    const arm = 16.0;
    final bracket = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = ui.StrokeCap.round
      ..color = ink.withValues(alpha: _selected ? 0.9 : 0.5);

    void drawBracket(Offset corner, double sx, double sy) {
      canvas.drawLine(corner, corner + Offset(arm * sx, 0), bracket);
      canvas.drawLine(corner, corner + Offset(0, arm * sy), bracket);
    }

    drawBracket(rect.topLeft, 1, 1);
    drawBracket(rect.topRight, -1, 1);
    drawBracket(rect.bottomRight, -1, -1);
    drawBracket(rect.bottomLeft, 1, -1);

    final handle = ui.Paint()..color = palette.paper;
    final handleEdge = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = ink.withValues(alpha: _selected ? 1 : 0.55);
    for (final corner in [
      rect.topLeft,
      rect.topRight,
      rect.bottomRight,
      rect.bottomLeft,
    ]) {
      canvas.drawCircle(corner, _selected ? 6 : 4, handle);
      canvas.drawCircle(corner, _selected ? 6 : 4, handleEdge);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Photo. Tap to show the handles, drag to move it, pinch to zoom, '
          'pull a corner for the border.',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: _onTapUp,
        onScaleStart: _onScaleStart,
        onScaleUpdate: _onScaleUpdate,
        child: FramePreview(
          photo: widget.photo,
          caption: widget.caption,
          template: widget.template,
          crop: widget.crop,
          alignment: widget.alignment,
          paper: widget.paper,
          shadow: widget.shadow,
          overlay: _paintOverlay,
        ),
      ),
    );
  }
}
