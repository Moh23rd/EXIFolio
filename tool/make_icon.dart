// Draws the Frames launcher icon and writes every Android mipmap and preview.
//
//   /tmp/dl/sdk/flutter/bin/dart run tool/make_icon.dart
//
// The icon is a warm cream tile with a cream instant-print card: a sunset over
// hills in the photo window, and two rows of soft grey dashes under it. The
// whole mark is drawn here, so the icon has no image assets of its own and the
// same code makes the adaptive layers, the legacy icon and the proofs.
//
// Geometry is in fractions of the icon square, so one painter serves every
// size. Colours are the warm paper of the templates.

import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Master edge, in pixels. The proofs and the 1024 square come from this.
const _master = 1024;

/// Colours. The tile is a warm cream that turns to peach at the corners.
const _tileTop = _Rgb(0xFB, 0xEF, 0xDA);
const _tileBottom = _Rgb(0xF6, 0xCF, 0x9C);
const _tileGlow = _Rgb(0xFF, 0xF0, 0xD2);

const _cardTop = _Rgb(0xFF, 0xFC, 0xF4);
const _cardBottom = _Rgb(0xF6, 0xE9, 0xD4);

const _skyHigh = _Rgb(0xF1, 0xA6, 0x6C);
const _skyLow = _Rgb(0xFB, 0xC8, 0x7C);
const _sun = _Rgb(0xFF, 0xF8, 0xE0);
const _cloud = _Rgb(0xFF, 0xDD, 0xAE);

const _hillFar = _Rgb(0xE0, 0xA4, 0x76);
const _hillMid = _Rgb(0xC2, 0x7E, 0x55);
const _hillDeep = _Rgb(0x9C, 0x5C, 0x3C);
const _hillNear = _Rgb(0x6B, 0x3A, 0x2C);

const _dash = _Rgb(0xCF, 0xBA, 0xA3);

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
      // An opaque page: mix the colour only, so a later layer still shows.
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

  void fill(_Rgb color, double alpha) {
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        blend(x, y, color, alpha);
      }
    }
  }
}

double _clamp(double v, double lo, double hi) => v < lo ? lo : (v > hi ? hi : v);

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

/// The card geometry for one layout, in pixels of a canvas of [size].
class _Card {
  const _Card({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.radius,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final double radius;

  double get right => left + width;
  double get bottom => top + height;
  double get cx => left + width / 2;
  double get cy => top + height / 2;
}

/// The full icon: the card is large, like the reference picture.
_Card _fullCard(double s) => _Card(
  left: s * 0.13,
  top: s * 0.115,
  width: s * 0.74,
  height: s * 0.77,
  radius: s * 0.105,
);

/// The adaptive foreground: the card keeps the shape of the full icon and is
/// as large as the safe circle allows. A launcher shows the middle 72 of the
/// 108 units, so this card reads at about 70% of the masked icon, close to the
/// reference, and no corner is cut by a circular mask.
_Card _adaptiveCard(double s) => _Card(
  left: s * 0.2675,
  top: s * 0.259,
  width: s * 0.465,
  height: s * 0.481,
  radius: s * 0.062,
);

void _paintTile(_Buf buf) {
  final size = buf.size;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final u = x / size;
      final v = y / size;
      // Diagonal cream-to-peach wash, then a warm pool behind the card.
      final diagonal = _clamp((u * 0.45 + v * 0.75), 0, 1);
      var color = _mix(_tileTop, _tileBottom, _smooth(0.0, 1.02, diagonal));
      final dx = u - 0.5;
      final dy = v - 0.42;
      final glow = math.exp(-(dx * dx + dy * dy) / (2 * 0.30 * 0.30));
      color = _mix(color, _tileGlow, glow * 0.55);
      // A soft darker rim keeps the tile from looking flat at small sizes.
      final edge =
          math.max(
            math.max(0.0, 0.06 - u),
            math.max(math.max(0.0, u - 0.94), math.max(0.0, 0.06 - v)),
          ) +
          math.max(0.0, v - 0.94);
      color = _mix(color, _tileBottom, _clamp(edge * 6, 0, 0.5));
      buf.write(x, y, color.r / 255, color.g / 255, color.b / 255, 1);
    }
  }
}

void _paintCard(_Buf buf, _Card card) {
  final size = buf.size;
  final pad = card.width * 0.085;
  final photo = _Card(
    left: card.left + pad,
    top: card.top + pad,
    width: card.width - pad * 2,
    height: card.height * 0.55,
    radius: card.width * 0.035,
  );

  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final px = x + 0.5;
      final py = y + 0.5;

      // Shadow: a soft, slightly lowered copy of the card.
      final shadowD = _roundBox(
        px,
        py,
        card.cx,
        card.cy + card.height * 0.035,
        card.width / 2,
        card.height / 2,
        card.radius,
      );
      final shadow = math.exp(-math.max(0.0, shadowD) / (card.width * 0.07));
      buf.blend(x, y, const _Rgb(0x8A, 0x5A, 0x33), shadow * 0.34);

      // The card itself: a light top and a warm foot.
      final cardD = _roundBox(
        px,
        py,
        card.cx,
        card.cy,
        card.width / 2,
        card.height / 2,
        card.radius,
      );
      final cardCov = _clamp(0.5 - cardD, 0, 1);
      if (cardCov > 0) {
        final v = _clamp((py - card.top) / card.height, 0, 1);
        final body = _mix(_cardTop, _cardBottom, _smooth(0.35, 1.0, v));
        buf.blend(x, y, body, cardCov);
        // A hairline highlight along the top edge.
        final rim = _clamp(1 - (cardD + card.width * 0.0016).abs() * 30, 0, 1);
        if (rim > 0) buf.blend(x, y, const _Rgb(0xFF, 0xFF, 0xFA), rim * 0.5);
      }

      // The photo window.
      final photoD = _roundBox(
        px,
        py,
        photo.cx,
        photo.cy,
        photo.width / 2,
        photo.height / 2,
        photo.radius,
      );
      final photoCov = _clamp(0.5 - photoD, 0, 1);
      if (photoCov > 0) {
        final u = _clamp((px - photo.left) / photo.width, 0, 1);
        final v = _clamp((py - photo.top) / photo.height, 0, 1);
        buf.blend(x, y, _sunset(u, v), photoCov);
      }

      // The two rows of dashes under the photo.
      final dashTop = card.top + card.height * 0.735;
      final rowH = card.height * 0.026;
      for (var row = 0; row < 2; row++) {
        final segments = row == 0
            ? const [
                0.150,
                0.070,
                0.062,
                0.070,
                0.125,
                0.074,
                0.022,
                0.062,
              ]
            : const [0.108, 0.070, 0.062, 0.150, 0.108, 0.070];
        final gaps = row == 0
            ? const [0.020, 0.018, 0.017, 0.020, 0.016, 0.014, 0.014, 0.0]
            : const [0.018, 0.016, 0.018, 0.016, 0.018, 0.0];
        final lead = row == 0 ? 0.0 : 0.018;
        var cursor = photo.left + card.width * lead;
        final top = dashTop + row * card.height * 0.058;
        for (var i = 0; i < segments.length; i++) {
          final w = card.width * segments[i];
          final d = _roundBox(
            px,
            py,
            cursor + w / 2,
            top + rowH / 2,
            w / 2,
            rowH / 2,
            rowH / 2,
          );
          final cov = _clamp(0.5 - d, 0, 1);
          if (cov > 0) buf.blend(x, y, _dash, cov * 0.95);
          cursor += w + card.width * gaps[i];
        }
      }
    }
  }
}

/// A smooth curve through evenly spaced values, with soft ends. Used for the
/// hill lines, so every slope rolls instead of cutting a straight edge.
double _curve(List<double> ys, double u) {
  final n = ys.length - 1;
  final x = _clamp(u, 0, 1) * n;
  final i = x.floor().clamp(0, n - 1);
  final t = x - i;
  final y0 = ys[(i - 1).clamp(0, n)];
  final y1 = ys[i];
  final y2 = ys[i + 1];
  final y3 = ys[(i + 2).clamp(0, n)];
  return 0.5 *
      (2 * y1 +
          (-y0 + y2) * t +
          (2 * y0 - 5 * y1 + 4 * y2 - y3) * t * t +
          (-y0 + 3 * y1 - 3 * y2 + y3) * t * t * t);
}

/// The photo: an orange sky, a low sun, soft clouds and three hills.
_Rgb _sunset(double u, double v) {
  // Sky, warmer as it comes down to the horizon.
  var color = _mix(_skyHigh, _skyLow, _smooth(0.0, 0.58, v));
  color = _mix(color, const _Rgb(0xFB, 0xD9, 0xA4), _smooth(0.22, 0.55, v) * 0.6);

  // Clouds: two flat bands, soft on both edges, only over part of the sky.
  final cloud1 =
      _smooth(0.10, 0.15, v) *
      (1 - _smooth(0.18, 0.23, v)) *
      _smooth(0.06, 0.18, u) *
      (1 - _smooth(0.58, 0.72, u));
  final cloud2 =
      _smooth(0.21, 0.25, v) *
      (1 - _smooth(0.27, 0.31, v)) *
      _smooth(0.50, 0.62, u) *
      (1 - _smooth(0.97, 1.05, u));
  final cloud3 =
      _smooth(0.06, 0.10, v) *
      (1 - _smooth(0.12, 0.16, v)) *
      _smooth(0.62, 0.74, u) *
      (1 - _smooth(0.95, 1.05, u));
  color = _mix(
    color,
    _cloud,
    (cloud1 * 0.50 + cloud2 * 0.36 + cloud3 * 0.30).clamp(0.0, 1.0),
  );

  // The sun sits on the horizon, with a wide warm halo.
  final sx = 0.56;
  final sy = 0.468;
  final d = math.sqrt(math.pow(u - sx, 2) + math.pow((v - sy) * 0.95, 2));
  color = _mix(color, _sun, math.exp(-math.pow(d / 0.135, 2)) * 0.34);
  color = _mix(color, _sun, math.exp(-math.pow(d / 0.055, 2)) * 0.9);
  if (d < 0.045) color = _sun;

  // A warm pool of light lies along the horizon under the sun.
  final pool =
      math.exp(-math.pow((v - 0.55) / 0.09, 2)) *
      math.exp(-math.pow((u - sx) / 0.40, 2));
  color = _mix(color, const _Rgb(0xFF, 0xE6, 0xBA), pool * 0.5);

  // Four soft ridges, far to near. A thin haze sits above each one, so the
  // layers stay separate at 48 px.
  final ridges = <List<double>>[
    const [0.598, 0.572, 0.585, 0.612, 0.626, 0.606],
    const [0.704, 0.664, 0.642, 0.668, 0.702, 0.686],
    const [0.822, 0.778, 0.760, 0.794, 0.830, 0.846],
    const [0.930, 0.884, 0.858, 0.892, 0.934, 0.966],
  ];
  final ridgeMist = <double>[0.42, 0.30, 0.20, 0.10];
  final ridgeColors = [_hillFar, _hillMid, _hillDeep, _hillNear];
  for (var i = 0; i < ridges.length; i++) {
    final ridgeY = _curve(ridges[i], u);
    final above = ridgeY - v;
    if (above > 0) {
      final haze = _clamp(1 - above / 0.035, 0, 1) * ridgeMist[i];
      color = _mix(color, const _Rgb(0xF9, 0xD2, 0xA2), haze);
    }
    final below = v - ridgeY;
    if (below > 0) {
      final cov = _clamp(below * 700, 0, 1);
      final depth = _clamp(below / (1 - ridges[i][0]), 0, 1);
      final shade = _mix(
        ridgeColors[i],
        _Rgb(
          (ridgeColors[i].r * 0.70).round(),
          (ridgeColors[i].g * 0.70).round(),
          (ridgeColors[i].b * 0.70).round(),
        ),
        depth * 0.6,
      );
      color = _mix(color, shade, cov);
    }
  }

  // A quiet vignette inside the print.
  final vx = (u - 0.5).abs() * 2;
  final vy = (v - 0.5).abs() * 2;
  final vig = _smooth(0.55, 1.05, math.max(vx, vy));
  color = _mix(color, const _Rgb(0x6B, 0x3A, 0x2A), vig * 0.16);

  return color;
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
      out.write(
        x,
        y,
        src.data[i],
        src.data[i + 1],
        src.data[i + 2],
        a * cov,
      );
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

/// Box downscale. Keeps small sizes crisp and never aliases the dashes.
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
  final page = img.Image(width: icon.width, height: icon.height, numChannels: 4);
  img.fill(page, color: img.ColorRgba8(0xEC, 0xEC, 0xEC, 255));
  img.compositeImage(page, icon, dstX: 0, dstY: 0);
  return page;
}

void main() {
  final t0 = DateTime.now();
  stdout.writeln('Drawing the Frames icon at $_master px');

  // Full-colour icon, exactly like the reference: cream squircle tile.
  final full = _Buf(_master);
  _paintTile(full);
  _paintCard(full, _fullCard(_master.toDouble()));

  // Adaptive layers: the tile edge to edge, the card on its own.
  final adaptiveBackground = _Buf(_master);
  _paintTile(adaptiveBackground);
  final adaptiveForeground = _Buf(_master);
  _paintCard(adaptiveForeground, _adaptiveCard(_master.toDouble()));

  // The full icon keeps its own squircle edge, so a launcher that does not
  // mask an icon still shows the cream tile and not a hard square.
  final s = _master.toDouble();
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
  _Buf adaptiveComposite() {
    final out = _Buf(_master);
    for (var i = 0; i < out.data.length; i++) {
      out.data[i] = adaptiveBackground.data[i];
    }
    for (var y = 0; y < _master; y++) {
      for (var x = 0; x < _master; x++) {
        final i = (y * _master + x) * 4;
        final a = adaptiveForeground.data[i + 3];
        if (a <= 0) continue;
        // Real source-over: the card shadow is soft, so its weak pixels must
        // tint the tile, not replace it.
        out.data[i] = adaptiveForeground.data[i] * a + out.data[i] * (1 - a);
        out.data[i + 1] =
            adaptiveForeground.data[i + 1] * a + out.data[i + 1] * (1 - a);
        out.data[i + 2] =
            adaptiveForeground.data[i + 2] * a + out.data[i + 2] * (1 - a);
        out.data[i + 3] = 1;
      }
    }
    return out;
  }

  final composite = adaptiveComposite();

  // Shape proofs: the masks a launcher may apply, drawn over the middle 72 of
  // the 108 units, which is all a launcher shows of the adaptive layers.
  final visible = s * 72 / 108;
  final shapes = <String, bool Function(double x, double y)>{
    'circle': (x, y) =>
        (x - s / 2) * (x - s / 2) + (y - s / 2) * (y - s / 2) <
        (visible * 0.5) * (visible * 0.5),
    'squircle': (x, y) => _superellipse(x, y, s, visible * 0.5, 4.0) <= 0,
    'rounded': (x, y) =>
        _roundBox(x, y, s / 2, s / 2, visible / 2, visible / 2, visible * 0.22) <=
        0,
    'teardrop': (x, y) =>
        (x - s / 2) * (x - s / 2) + (y - s / 2) * (y - s / 2) <
            (visible * 0.5) * (visible * 0.5) ||
        (x >= s / 2 && y >= s / 2),
  };
  for (final entry in shapes.entries) {
    _write(
      'preview/icon/shape-${entry.key}.png',
      _proofOnGrey(_toImage(_masked(composite, entry.value))),
    );
  }

  // Safe-zone proof: the 66% circle, with the card inside it.
  final zone = _Buf(_master);
  for (var i = 0; i < zone.data.length; i++) {
    zone.data[i] = composite.data[i];
  }
  // (composite is already source-over; copy it straight across.)
  for (var y = 0; y < _master; y++) {
    for (var x = 0; x < _master; x++) {
      final dx = x + 0.5 - s / 2;
      final dy = y + 0.5 - s / 2;
      final d = math.sqrt(dx * dx + dy * dy);
      final ring = (d - s * 0.33).abs();
      if (ring < s * 0.0022) zone.blend(x, y, const _Rgb(0x00, 0x66, 0xCC), 0.9);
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

  final ms = DateTime.now().difference(t0).inMilliseconds;
  stdout.writeln('done in ${ms}ms');
}
