import 'dart:ui' as ui;

import 'package:exifframe/frames/photo_crop.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const image = ui.Size(4000, 3000);

  test('the untouched crop keeps the whole photo', () {
    final rect = const PhotoCrop().sourceRect(image);
    expect(rect, const ui.Rect.fromLTWH(0, 0, 4000, 3000));
  });

  test('a square window takes the full height and the middle of the width', () {
    final rect = const PhotoCrop(aspect: 1).sourceRect(image);
    expect(rect.width, 3000);
    expect(rect.height, 3000);
    expect(rect.left, 500);
    expect(rect.top, 0);
  });

  test('zoom crops in and keeps the window ratio', () {
    final rect = const PhotoCrop(aspect: 1, zoom: 2).sourceRect(image);
    expect(rect.width, 1500);
    expect(rect.height, 1500);
    expect(rect.center.dx, closeTo(2000, 0.01));
    expect(rect.center.dy, closeTo(1500, 0.01));
  });

  test('a full pan stops at the edge of the crop', () {
    // The square window can move from x 500 to x 3500, so the left edge of the
    // window stops at 500 when the pan is at its end of travel.
    final left = const PhotoCrop(
      aspect: 1,
      zoom: 2,
      offsetX: -1,
    ).sourceRect(image);
    expect(left.left, 500);

    final right = const PhotoCrop(
      aspect: 1,
      zoom: 2,
      offsetX: 1,
    ).sourceRect(image);
    expect(right.right, 3500);
  });

  test('a pan past the end never leaves the photo', () {
    final rect = const PhotoCrop(zoom: 2, offsetX: 5).sourceRect(image);
    expect(rect.right, 4000);
    expect(rect.left, greaterThanOrEqualTo(0));
  });
}
