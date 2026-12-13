import 'dart:ui' as ui;

/// The colours a photo gives to a frame: one quiet page colour and a short
/// ramp of five swatches, light to dark.
///
/// The adaptive paper uses [paper]; the Adaptive template prints the swatches
/// across its foot. Both come from the photo itself, so the frame and the
/// picture share one palette.
class FramePalette {
  const FramePalette({required this.paper, required this.swatches});

  final ui.Color paper;

  /// Five colours, light to dark. Always five, so a painter can index it.
  final List<ui.Color> swatches;

  /// A warm neutral, for a photo with no readable pixels.
  static const fallback = FramePalette(
    paper: ui.Color(0xFFF1ECE3),
    swatches: [
      ui.Color(0xFFF1ECE3),
      ui.Color(0xFFD9D0C2),
      ui.Color(0xFFB5A894),
      ui.Color(0xFF7D7263),
      ui.Color(0xFF3D372F),
    ],
  );

  /// Reads a small copy of [image] and turns it into the palette.
  ///
  /// The image is drawn into a 32 by 32 buffer, so the cost is the same for a
  /// 12 MP photo and a 48 MP one. The pixels are sorted by luminance and
  /// averaged in five bands, which gives a smooth ramp. The page colour is the
  /// light end, mixed a little toward paper, so text on it stays quiet.
  static Future<FramePalette> fromImage(ui.Image image) async {
    const side = 32;
    if (image.width <= 0 || image.height <= 0) return fallback;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      image,
      ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      const ui.Rect.fromLTWH(0, 0, 32, 32),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final sample = await picture.toImage(side, side);
    picture.dispose();

    try {
      final data = await sample.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (data == null) return fallback;
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      final pixels = <ui.Color>[];
      for (var index = 0; index + 3 < bytes.length; index += 4) {
        if (bytes[index + 3] < 200) continue;
        pixels.add(
          ui.Color.fromARGB(
            255,
            bytes[index],
            bytes[index + 1],
            bytes[index + 2],
          ),
        );
      }
      if (pixels.length < 32) return fallback;

      pixels.sort(
        (a, b) => a.computeLuminance().compareTo(b.computeLuminance()),
      );
      final ramp = <ui.Color>[];
      for (var band = 0; band < 5; band++) {
        // Band 0 is the light end.
        final from = ((1 - (band + 1) / 5) * pixels.length).floor();
        final to = ((1 - band / 5) * pixels.length).ceil();
        ramp.add(
          _mean(
            pixels.sublist(
              from.clamp(0, pixels.length - 1),
              to.clamp(1, pixels.length),
            ),
          ),
        );
      }
      // A page colour that is never pure white or pure black, so the frame
      // keeps a paper feel on any photo.
      final paper = ui.Color.lerp(
        ramp.first,
        const ui.Color(0xFFF6F1E7),
        0.18,
      )!;
      return FramePalette(paper: paper, swatches: List.unmodifiable(ramp));
    } finally {
      sample.dispose();
    }
  }

  static ui.Color _mean(List<ui.Color> colours) {
    if (colours.isEmpty) return fallback.paper;
    var red = 0.0;
    var green = 0.0;
    var blue = 0.0;
    for (final colour in colours) {
      red += colour.r;
      green += colour.g;
      blue += colour.b;
    }
    final count = colours.length;
    return ui.Color.from(
      alpha: 1,
      red: red / count,
      green: green / count,
      blue: blue / count,
      colorSpace: ui.ColorSpace.sRGB,
    );
  }
}
