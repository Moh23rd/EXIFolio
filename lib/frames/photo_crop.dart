import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// How the photo sits inside its window in the frame: the window shape, the
/// zoom, the pan, and how much paper the frame keeps around the photo.
///
/// The model is small and immutable, so the preview, the crop screen and the
/// exporter all use the same numbers.
@immutable
class PhotoCrop {
  const PhotoCrop({
    this.aspect,
    this.zoom = 1,
    this.offsetX = 0,
    this.offsetY = 0,
    this.inset = 0,
  });

  /// The untouched photo: its own shape, no zoom, no pan, template border.
  static const original = PhotoCrop();

  /// Width divided by height of the photo window. `null` keeps the photo shape.
  final double? aspect;

  /// 1 shows the whole window; higher values crop in.
  final double zoom;

  /// Pan, as a fraction of the free space, from -1 to 1 on each axis.
  final double offsetX;
  final double offsetY;

  /// Extra paper around the photo, as a fraction of the frame width.
  ///
  /// 0 keeps the template border. A negative value lets the photo grow towards
  /// the edge; 0.04 gives a wider paper border than the template.
  final double inset;

  static const minZoom = 1.0;
  static const maxZoom = 4.0;
  static const minInset = -0.25;
  static const maxInset = 0.18;

  bool get isDefault =>
      aspect == null && zoom == 1 && offsetX == 0 && offsetY == 0 && inset == 0;

  double aspectOf(ui.Size image) {
    if (aspect != null) return aspect!;
    if (image.height <= 0) return 1;
    return image.width / image.height;
  }

  PhotoCrop withAspect(double? value) => PhotoCrop(
    aspect: value,
    zoom: zoom,
    offsetX: offsetX,
    offsetY: offsetY,
    inset: inset,
  );

  PhotoCrop withZoom(double value) => PhotoCrop(
    aspect: aspect,
    zoom: value.clamp(minZoom, maxZoom),
    offsetX: offsetX,
    offsetY: offsetY,
    inset: inset,
  );

  PhotoCrop withOffset(double x, double y) => PhotoCrop(
    aspect: aspect,
    zoom: zoom,
    offsetX: x.clamp(-1.0, 1.0),
    offsetY: y.clamp(-1.0, 1.0),
    inset: inset,
  );

  PhotoCrop withInset(double value) => PhotoCrop(
    aspect: aspect,
    zoom: zoom,
    offsetX: offsetX,
    offsetY: offsetY,
    inset: value.clamp(minInset, maxInset),
  );

  /// The part of the image that lands in the frame, in source pixels.
  ui.Rect sourceRect(ui.Size image) {
    if (image.width <= 0 || image.height <= 0) {
      return ui.Rect.fromLTWH(0, 0, image.width, image.height);
    }

    final target = aspectOf(image).clamp(0.2, 5.0);
    final double baseWidth;
    final double baseHeight;
    if (image.width / image.height > target) {
      baseHeight = image.height;
      baseWidth = baseHeight * target;
    } else {
      baseWidth = image.width;
      baseHeight = baseWidth / target;
    }

    final z = zoom.clamp(minZoom, maxZoom);
    final width = baseWidth / z;
    final height = baseHeight / z;
    final slackX = (baseWidth - width) / 2;
    final slackY = (baseHeight - height) / 2;

    final centerX = image.width / 2 + offsetX.clamp(-1.0, 1.0) * slackX;
    final centerY = image.height / 2 + offsetY.clamp(-1.0, 1.0) * slackY;
    final left = (centerX - width / 2).clamp(0.0, image.width - width);
    final top = (centerY - height / 2).clamp(0.0, image.height - height);
    return ui.Rect.fromLTWH(left, top, width, height);
  }

  @override
  bool operator ==(Object other) =>
      other is PhotoCrop &&
      other.aspect == aspect &&
      other.zoom == zoom &&
      other.offsetX == offsetX &&
      other.offsetY == offsetY &&
      other.inset == inset;

  @override
  int get hashCode => Object.hash(aspect, zoom, offsetX, offsetY, inset);

  @override
  String toString() =>
      'PhotoCrop(aspect: $aspect, zoom: $zoom, x: $offsetX, y: $offsetY, '
      'inset: $inset)';
}
