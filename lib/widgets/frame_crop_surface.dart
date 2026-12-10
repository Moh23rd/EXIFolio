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
/// Drag the photo to move it under the frame, pinch to zoom, and pull a corner
/// to grow the print into the paper or give it a wider border. There is no
/// separate screen to open: the photo is the control.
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
    this.onGestureChanged,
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

  /// Tells the editor to stop the page from scrolling while the photo moves.
  final ValueChanged<bool>? onGestureChanged;

  @override
  State<FrameCropSurface> createState() => _FrameCropSurfaceState();
}

class _FrameCropSurfaceState extends State<FrameCropSurface> {
  static const _hitRadius = 28.0;

  bool _selected = false;
  int _corner = 0;
  late PhotoCrop _start;
  Offset _pan = Offset.zero;
  Size _box = Size.zero;

  ui.Size get _imageSize => ui.Size(
    widget.photo.width.toDouble(),
    widget.photo.height.toDouble(),
  );

  double get _unit => _box.width <= 0 ? 1 : _box.width / 1000;

  ui.Rect _window(PhotoCrop crop) {
    final rect = FrameComposition.photoWindow(
      widget.template,
      crop,
      _imageSize,
    );
    return ui.Rect.fromLTRB(
      rect.left * _unit,
      rect.top * _unit,
      rect.right * _unit,
      rect.bottom * _unit,
    );
  }

  int _cornerAt(Offset local) {
    if (_box.width <= 0) return 0;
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
    final inside = _window(widget.crop).inflate(16).contains(details.localPosition);
    setState(() => _selected = inside || _cornerAt(details.localPosition) != 0);
  }

  void _onScaleStart(ScaleStartDetails details) {
    _start = widget.crop;
    _pan = Offset.zero;
    _corner = _cornerAt(details.localFocalPoint);
    if (_corner != 0 && !_selected) setState(() => _selected = true);
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    if (!widget.enabled || _box.width <= 0) return;
    final delta = details.focalPointDelta;

    if (_corner != 0) {
      final outward = switch (_corner) {
        1 => -(delta.dx + delta.dy) / 2,
        2 => (delta.dx - delta.dy) / 2,
        3 => (delta.dx + delta.dy) / 2,
        _ => (-delta.dx + delta.dy) / 2,
      };
      final next = (_start.inset - outward / _box.width).clamp(
        PhotoCrop.minInset,
        PhotoCrop.maxInset,
      );
      widget.onCropChanged(_start.withInset(next));
      return;
    }

    _pan += delta;
    final aspect = _start.aspectOf(_imageSize);
    final contentWidth = _window(_start).width;
    final contentHeight = contentWidth / aspect;
    final zoom = (_start.zoom * details.scale).clamp(
      PhotoCrop.minZoom,
      PhotoCrop.maxZoom,
    );
    final slackX = contentWidth * (zoom - 1) / 2;
    final slackY = contentHeight * (zoom - 1) / 2;

    var offsetX = _start.offsetX;
    var offsetY = _start.offsetY;
    if (slackX > 0) offsetX += _pan.dx / slackX;
    if (slackY > 0) offsetY += _pan.dy / slackY;
    widget.onCropChanged(_start.withZoom(zoom).withOffset(offsetX, offsetY));
  }

  void _paintOverlay(ui.Canvas canvas, FrameComposition composition, double scale) {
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
        ..color = ink.withValues(alpha: _selected ? 0.6 : 0.22),
    );

    const arm = 15.0;
    final bracket = ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = ui.StrokeCap.round
      ..color = ink.withValues(alpha: _selected ? 0.9 : 0.35);

    void drawBracket(Offset corner, double sx, double sy) {
      canvas.drawLine(corner, corner + Offset(arm * sx, 0), bracket);
      canvas.drawLine(corner, corner + Offset(0, arm * sy), bracket);
    }

    drawBracket(rect.topLeft, 1, 1);
    drawBracket(rect.topRight, -1, 1);
    drawBracket(rect.bottomRight, -1, -1);
    drawBracket(rect.bottomLeft, 1, -1);

    if (_selected) {
      final handle = ui.Paint()..color = palette.paper;
      final handleEdge = ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = ink;
      for (final corner in [
        rect.topLeft,
        rect.topRight,
        rect.bottomRight,
        rect.bottomLeft,
      ]) {
        canvas.drawCircle(corner, 6, handle);
        canvas.drawCircle(corner, 6, handleEdge);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _box = Size(constraints.maxWidth, constraints.maxHeight);
        // A finger on the photo holds the page still, so a drag moves the
        // photo and not the list.
        return Listener(
          onPointerDown: (_) => widget.onGestureChanged?.call(true),
          onPointerUp: (_) => widget.onGestureChanged?.call(false),
          onPointerCancel: (_) => widget.onGestureChanged?.call(false),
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
      },
    );
  }
}
