// Draws the EXIFolio launcher icon and writes every Android mipmap and preview.
//
//   /tmp/dl/sdk/flutter/bin/dart run tool/make_icon.dart
//
// The mark is a black squircle tile with a white print card: a black photo
// window and one short caption dash under it. It is the mark of the app in
// black and white, drawn from `lib/brand/mark_geometry.dart`, so the launcher,
// the themed icon and the splash screen share one shape.
//
// Geometry is in fractions of the tile, so one painter serves every size.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:exifframe/brand/mark_geometry.dart';
import 'package:image/image.dart' as img;

/// Master edge, in pixels. The proofs and the 1024 square come from this.
const _master = 1024;

/// Ink and paper. Neutral greys only: the icon is black and white like the
/// app shell.
const _tile = _Rgb(0x00, 0x00, 0x00);
const _tileLift = _Rgb(0x16, 0x16, 0x16);
const _cardTop = _Rgb(0xFF, 0xFF, 0xFF);
const _cardBottom = _Rgb(0xF1, 0xF1, 0xF1);
const _cardEdge = _Rgb(0xDD, 0xDD, 0xDD);
const _windowTop = _Rgb(0x1D, 0x1D, 0x1D);
const _windowBottom = _Rgb(0x00, 0x00, 0x00);
const _dashInk = _Rgb(0x00, 0x00, 0x00);

class _Rgb {
  const _Rgb(this.r, this.g, this.b);

  final int r;
  final int g;
  final int b;
}

/// A float RGBA buffer. Drawn back to front, so a pixel is written once per
/// layer and the last opaque layer wins.
class _Buf {
  _Buf(this.size)
    : data = Float32List(size * size * 4),
      scale = size.toDouble();

  final int size;
  final Float32List data;
  final double scale;

  void blend(int x, int y, _Rgb color, double alpha) {
    if (alpha <= 0) return;
    if (alpha > 1) alpha = 1;
    final i = (y * size + x) * 4;
    final da = data[i + 3];
    if (da >= 0.999) {
      data[i] += (color.r / 255.0 - data[i]) * alpha;
      data[i + 1] += (color.g / 255.0 - data[i + 1]) * alpha;
      data[i + 2] += (color.b / 255.0 - data[i + 2]) * alpha;
      return;
    }
    final out = alpha + da * (1 - alpha);
    if (out <= 0) return;
    data[i] = (color.r * alpha + data[i] * da * (1 - alpha)) / out / 255.0;
    data[i + 1] =
        (color.g * alpha + data[i + 1] * da * (1 - alpha)) / out / 255.0;
    data[i + 2] =
        (color.b * alpha + data[i + 2] * da * (1 - alpha)) / out / 255.0;
    data[i + 3] = out;
  }

  void write(int x, int y, double r, double g, double b, double a) {
    final i = (y * size + x) * 4;
    data[i] = r;
    data[i + 1] = g;
    data[i + 2] = b;
    data[i + 3] = a;
  }
}

double _clamp(double v, double lo, double hi) =>
    v < lo ? lo : (v > hi ? hi : v);

double _smooth(double edge0, double edge1, double x) {
  final t = _clamp((x - edge0) / (edge1 - edge0), 0, 1);
  return t * t * (3 - 2 * t);
}

_Rgb _mix(_Rgb a, _Rgb b, double t) {
  final k = _clamp(t, 0, 1);
  return _Rgb(
    (a.r + (b.r - a.r) * k).round(),
    (a.g + (b.g - a.g) * k).round(),
    (a.b + (b.b - a.b) * k).round(),
  );
}

/// Signed distance to a rounded box, in the same units as the inputs.
double _roundBox(
  double px,
  double py,
  double cx,
  double cy,
  double halfW,
  double halfH,
  double radius,
) {
  final qx = (px - cx).abs() - (halfW - radius);
  final qy = (py - cy).abs() - (halfH - radius);
  final ox = math.max(qx, 0.0);
  final oy = math.max(qy, 0.0);
  return math.sqrt(ox * ox + oy * oy) +
      math.min(math.max(qx, qy), 0.0) -
      radius;
}

/// Superellipse distance for the squircle mask. n=4 is a continuous corner.
double _superellipse(
  double px,
  double py,
  double size,
  double radius,
  double n,
) {
  final x = (px - size / 2) / radius;
  final y = (py - size / 2) / radius;
  return (math.pow(x.abs(), n) + math.pow(y.abs(), n)) - 1;
}

/// The tile: black, with a quiet lift behind the card so it is not flat.
void _paintTile(_Buf buf) {
  final size = buf.size;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final u = (x + 0.5) / size;
      final v = (y + 0.5) / size;
      final dx = u - 0.5;
      final dy = v - 0.44;
      final lift = math.exp(-(dx * dx + dy * dy) / (2 * 0.34 * 0.34));
      final color = _mix(_tile, _tileLift, lift * 0.55);
      buf.write(x, y, color.r / 255, color.g / 255, color.b / 255, 1);
    }
  }
}

/// The card, its window and its dash. [cardWidth] is in pixels.
void _paintMark(_Buf buf, double cardWidth, {double centerY = 0.5}) {
  final size = buf.size;
  final cardHeight =
      cardWidth *
      (MarkGeometry.cardBottom - MarkGeometry.cardTop) /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final left = (size - cardWidth) / 2;
  final top = size * centerY - cardHeight / 2;
  final radius =
      cardWidth *
      MarkGeometry.cardRadius /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);

  // Window and dash, measured from the card.
  final inset =
      (MarkGeometry.windowLeft - MarkGeometry.cardLeft) /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final winTop =
      (MarkGeometry.windowTop - MarkGeometry.cardTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final winHeight =
      (MarkGeometry.windowBottom - MarkGeometry.windowTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final winRadius =
      cardWidth *
      MarkGeometry.windowRadius /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final window = (
    left: left + inset * cardWidth,
    top: top + winTop * cardHeight,
    width: cardWidth * (1 - inset * 2),
    height: winHeight * cardHeight,
  );

  final dashTop =
      (MarkGeometry.dashTop - MarkGeometry.cardTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final dashHeight =
      (MarkGeometry.dashBottom - MarkGeometry.dashTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final dashWidth =
      cardWidth *
      (MarkGeometry.dashRight - MarkGeometry.dashLeft) /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final dashSlotTop = top + dashTop * cardHeight;
  final dashThickness = dashHeight * cardHeight;
  final dashLeft = (size - dashWidth) / 2;

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final px = x + 0.5;
      final py = y + 0.5;

      final cardD = _roundBox(
        px,
        py,
        size / 2,
        top + cardHeight / 2,
        cardWidth / 2,
        cardHeight / 2,
        radius,
      );
      final cardCov = _clamp(0.5 - cardD, 0, 1);
      if (cardCov <= 0) continue;

      // Card: light top, a quiet grey foot.
      final v = _clamp((py - top) / cardHeight, 0, 1);
      var color = _mix(_cardTop, _cardBottom, _smooth(0.35, 1.0, v));
      buf.blend(x, y, color, cardCov);

      // A hairline at the card edge, so the white does not bleed into black.
      final rim = _clamp(1 - (cardD + 1.2).abs() * 0.9, 0, 1);
      if (rim > 0) {
        buf.blend(x, y, _cardEdge, rim * 0.55 * cardCov);
      }

      // Photo window.
      final windowD = _roundBox(
        px,
        py,
        window.left + window.width / 2,
        window.top + window.height / 2,
        window.width / 2,
        window.height / 2,
        winRadius,
      );
      final windowCov = _clamp(0.5 - windowD, 0, 1);
      if (windowCov > 0) {
        final u = _clamp((px - window.left) / window.width, 0, 1);
        final w = _clamp((py - window.top) / window.height, 0, 1);
        color = _mix(_windowTop, _windowBottom, _smooth(0, 1, (u + w) / 2));
        buf.blend(x, y, color, windowCov);
      }

      // The caption dash, a stadium centred under the window.
      final dashD = _roundBox(
        px,
        py,
        dashLeft + dashWidth / 2,
        dashSlotTop + dashThickness / 2,
        dashWidth / 2,
        dashThickness / 2,
        dashThickness / 2,
      );
      final dashCov = _clamp(0.5 - dashD, 0, 1);
      if (dashCov > 0) buf.blend(x, y, _dashInk, dashCov);
    }
  }
}

/// Copies [src] over [dst] through [mask], both the same size.
_Buf _masked(_Buf src, bool Function(double x, double y) inside) {
  final out = _Buf(src.size);
  final size = src.size;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final i = (y * size + x) * 4;
      final a = src.data[i + 3];
      if (a <= 0) continue;
      // 1 px of feather so the mask edge is smooth at every size.
      var cov = 0.0;
      for (var sy = -1; sy <= 1; sy++) {
        for (var sx = -1; sx <= 1; sx++) {
          if (inside(x + sx + 0.5, y + sy + 0.5)) cov += 1 / 9;
        }
      }
      if (cov <= 0) continue;
      out.write(x, y, src.data[i], src.data[i + 1], src.data[i + 2], a * cov);
    }
  }
  return out;
}

Uint8List _rgba(_Buf buf) {
  final size = buf.size;
  final out = Uint8List(size * size * 4);
  for (var i = 0; i < size * size; i++) {
    final a = _clamp(buf.data[i * 4 + 3], 0, 1);
    out[i * 4] = (buf.data[i * 4] * 255).round().clamp(0, 255);
    out[i * 4 + 1] = (buf.data[i * 4 + 1] * 255).round().clamp(0, 255);
    out[i * 4 + 2] = (buf.data[i * 4 + 2] * 255).round().clamp(0, 255);
    out[i * 4 + 3] = (a * 255).round().clamp(0, 255);
  }
  return out;
}

img.Image _toImage(_Buf buf) => img.Image.fromBytes(
  width: buf.size,
  height: buf.size,
  bytes: _rgba(buf).buffer,
  numChannels: 4,
  order: img.ChannelOrder.rgba,
);

/// Box downscale. Keeps small sizes crisp and never aliases the dash.
img.Image _resize(img.Image src, int edge) {
  final out = img.Image(width: edge, height: edge, numChannels: 4);
  final step = src.width / edge;
  for (var y = 0; y < edge; y++) {
    for (var x = 0; x < edge; x++) {
      var r = 0.0;
      var g = 0.0;
      var b = 0.0;
      var a = 0.0;
      var n = 0;
      final y0 = (y * step).floor();
      final y1 = ((y + 1) * step).ceil();
      final x0 = (x * step).floor();
      final x1 = ((x + 1) * step).ceil();
      for (var sy = y0; sy < y1 && sy < src.height; sy++) {
        for (var sx = x0; sx < x1 && sx < src.width; sx++) {
          final p = src.getPixel(sx, sy);
          final pa = p.a / 255;
          r += p.r * pa;
          g += p.g * pa;
          b += p.b * pa;
          a += pa;
          n++;
        }
      }
      if (a <= 0 || n == 0) {
        out.setPixelRgba(x, y, 0, 0, 0, 0);
      } else {
        out.setPixelRgba(
          x,
          y,
          (r / a).round().clamp(0, 255),
          (g / a).round().clamp(0, 255),
          (b / a).round().clamp(0, 255),
          ((a / n) * 255).round().clamp(0, 255),
        );
      }
    }
  }
  return out;
}

void _write(String path, img.Image image) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(img.encodePng(image, level: 9));
  stdout.writeln('  $path  ${image.width}x${image.height}');
}

/// Puts a masked icon on a light grey page, so the edges are easy to judge.
img.Image _proofOnGrey(img.Image icon) {
  final page = img.Image(
    width: icon.width,
    height: icon.height,
    numChannels: 4,
  );
  img.fill(page, color: img.ColorRgba8(0xEC, 0xEC, 0xEC, 255));
  img.compositeImage(page, icon, dstX: 0, dstY: 0);
  return page;
}

String _num(double value) => value.toStringAsFixed(2);

/// A rounded rect path, clockwise, for the monochrome vector.
String _rectPath(double x, double y, double w, double h, double r) {
  final rr = math.min(r, math.min(w, h) / 2);
  return 'M${_num(x + rr)},${_num(y)} '
      'H${_num(x + w - rr)} '
      'A${_num(rr)},${_num(rr)} 0 0 1 ${_num(x + w)},${_num(y + rr)} '
      'V${_num(y + h - rr)} '
      'A${_num(rr)},${_num(rr)} 0 0 1 ${_num(x + w - rr)},${_num(y + h)} '
      'H${_num(x + rr)} '
      'A${_num(rr)},${_num(rr)} 0 0 1 ${_num(x)},${_num(y + h - rr)} '
      'V${_num(y + rr)} '
      'A${_num(rr)},${_num(rr)} 0 0 1 ${_num(x + rr)},${_num(y)} Z';
}

/// The themed icon layer for Android 13: a white card with the window cut out,
/// and the dash. It uses the same fractions as the raster icon.
void _writeMonochrome() {
  const canvas = 108.0;
  final cardWidth = MarkGeometry.adaptiveCardWidth;
  final cardHeight =
      cardWidth *
      (MarkGeometry.cardBottom - MarkGeometry.cardTop) /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final left = (canvas - cardWidth) / 2;
  final top = (canvas - cardHeight) / 2;
  final radius =
      cardWidth *
      MarkGeometry.cardRadius /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);

  final inset =
      (MarkGeometry.windowLeft - MarkGeometry.cardLeft) /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final winTop =
      (MarkGeometry.windowTop - MarkGeometry.cardTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final winHeight =
      (MarkGeometry.windowBottom - MarkGeometry.windowTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final winRadius =
      cardWidth *
      MarkGeometry.windowRadius /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final windowLeft = left + inset * cardWidth;
  final windowTop = top + winTop * cardHeight;
  final windowWidth = cardWidth * (1 - inset * 2);
  final windowHeight = winHeight * cardHeight;

  final dashTop =
      (MarkGeometry.dashTop - MarkGeometry.cardTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final dashHeight =
      (MarkGeometry.dashBottom - MarkGeometry.dashTop) /
      (MarkGeometry.cardBottom - MarkGeometry.cardTop);
  final dashWidth =
      cardWidth *
      (MarkGeometry.dashRight - MarkGeometry.dashLeft) /
      (MarkGeometry.cardRight - MarkGeometry.cardLeft);
  final dashThickness = dashHeight * cardHeight;
  final dashSlotTop = top + dashTop * cardHeight;

  final card = _rectPath(left, top, cardWidth, cardHeight, radius);
  final window = _rectPath(
    windowLeft,
    windowTop,
    windowWidth,
    windowHeight,
    winRadius,
  );
  final dash = _rectPath(
    (canvas - dashWidth) / 2,
    dashSlotTop,
    dashWidth,
    dashThickness,
    dashThickness / 2,
  );

  final xml =
      '''<?xml version="1.0" encoding="utf-8"?>
<!-- The themed icon layer: the white print card with the photo window cut out,
     and the caption dash. Drawn by tool/make_icon.dart. -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#FFFFFF"
        android:fillType="evenOdd"
        android:pathData="$card $window" />
    <path
        android:fillColor="#FFFFFF"
        android:pathData="$dash" />
</vector>
''';
  File('android/app/src/main/res/drawable/ic_launcher_monochrome.xml')
      .writeAsStringSync(xml);
  stdout.writeln(
    '  android/app/src/main/res/drawable/ic_launcher_monochrome.xml',
  );
}

void main() {
  final t0 = DateTime.now();
  stdout.writeln('Drawing the EXIFolio icon at $_master px');

  final s = _master.toDouble();

  // The full icon: a black squircle tile with the mark.
  final full = _Buf(_master);
  _paintTile(full);
  _paintMark(full, s * (MarkGeometry.cardRight - MarkGeometry.cardLeft));

  // Adaptive layers: the tile edge to edge, the mark on its own, small enough
  // for the safe circle of every launcher mask.
  final adaptiveBackground = _Buf(_master);
  _paintTile(adaptiveBackground);
  final adaptiveForeground = _Buf(_master);
  _paintMark(adaptiveForeground, s * MarkGeometry.adaptiveCardWidth / 108);

  // The full icon keeps its own squircle edge, so a launcher that does not
  // mask an icon still shows the tile and not a hard square.
  final tileFull = _masked(
    full,
    (x, y) => _superellipse(x, y, s, s * 0.5, 4.0) <= 0,
  );

  final fullImage = _toImage(tileFull);
  final bgImage = _toImage(adaptiveBackground);
  final fgImage = _toImage(adaptiveForeground);

  _write('preview/icon/icon-master-1024.png', fullImage);
  _write('preview/icon/adaptive-background-1024.png', bgImage);
  _write('preview/icon/adaptive-foreground-1024.png', fgImage);

  // Small sizes, for the launcher check.
  for (final edge in [48, 72, 96, 144, 192]) {
    _write('preview/icon/icon-$edge.png', _resize(fullImage, edge));
  }

  // What a launcher really draws: the adaptive layers under each mask.
  final composite = _Buf(_master);
  for (var i = 0; i < composite.data.length; i++) {
    composite.data[i] = adaptiveBackground.data[i];
  }
  for (var y = 0; y < _master; y++) {
    for (var x = 0; x < _master; x++) {
      final i = (y * _master + x) * 4;
      final a = adaptiveForeground.data[i + 3];
      if (a <= 0) continue;
      composite.data[i] =
          adaptiveForeground.data[i] * a + composite.data[i] * (1 - a);
      composite.data[i + 1] =
          adaptiveForeground.data[i + 1] * a + composite.data[i + 1] * (1 - a);
      composite.data[i + 2] =
          adaptiveForeground.data[i + 2] * a + composite.data[i + 2] * (1 - a);
      composite.data[i + 3] = 1;
    }
  }

  // Shape proofs: the masks a launcher may apply, over the middle 72 of the
  // 108 units, which is all a launcher shows of the adaptive layers.
  final visible = s * 72 / 108;
  final shapes = <String, bool Function(double x, double y)>{
    'circle': (x, y) =>
        (x - s / 2) * (x - s / 2) + (y - s / 2) * (y - s / 2) <
        (visible * 0.5) * (visible * 0.5),
    'squircle': (x, y) => _superellipse(x, y, s, visible * 0.5, 4.0) <= 0,
    'rounded': (x, y) =>
        _roundBox(
          x,
          y,
          s / 2,
          s / 2,
          visible / 2,
          visible / 2,
          visible * 0.22,
        ) <=
        0,
  };
  for (final entry in shapes.entries) {
    _write(
      'preview/icon/shape-${entry.key}.png',
      _proofOnGrey(_toImage(_masked(composite, entry.value))),
    );
  }

  // Safe-zone proof: the 66% circle, with the mark inside it.
  final zone = _Buf(_master);
  for (var i = 0; i < zone.data.length; i++) {
    zone.data[i] = composite.data[i];
  }
  for (var y = 0; y < _master; y++) {
    for (var x = 0; x < _master; x++) {
      final dx = x + 0.5 - s / 2;
      final dy = y + 0.5 - s / 2;
      final d = math.sqrt(dx * dx + dy * dy);
      final ring = (d - s * 0.33).abs();
      if (ring < s * 0.0022) {
        zone.blend(x, y, const _Rgb(0x00, 0x66, 0xCC), 0.9);
      }
    }
  }
  _write('preview/icon/adaptive-safe-zone.png', _toImage(zone));

  // Android resources.
  const densities = <String, int>{
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  const adaptiveEdges = <String, int>{
    'mdpi': 108,
    'hdpi': 162,
    'xhdpi': 216,
    'xxhdpi': 324,
    'xxxhdpi': 432,
  };
  for (final entry in densities.entries) {
    final dir = 'android/app/src/main/res/mipmap-${entry.key}';
    _write('$dir/ic_launcher.png', _resize(fullImage, entry.value));
    _write('$dir/ic_launcher_round.png', _resize(fullImage, entry.value));
    final edge = adaptiveEdges[entry.key]!;
    _write('$dir/ic_launcher_background.png', _resize(bgImage, edge));
    _write('$dir/ic_launcher_foreground.png', _resize(fgImage, edge));
  }
  _writeMonochrome();

  final ms = DateTime.now().difference(t0).inMilliseconds;
  stdout.writeln('done in ${ms}ms');
}
