// Writes a 12 MP JPEG for the low-RAM emulator test:
//
//   dart run tool/make_test_photo.dart build/photo12mp.jpg
//
// The file is 4000 x 3000. It holds six colour bands and a horizon, so the
// blur is easy to see. This is a tool, not part of the app.

import 'dart:io';

import 'package:image/image.dart' as img;

void main(List<String> args) {
  final path = args.isEmpty ? 'build/photo12mp.jpg' : args.first;
  const width = 4000;
  const height = 3000;

  final image = img.Image(width: width, height: height);
  final bands = <img.Color>[
    img.ColorRgb8(214, 138, 58),
    img.ColorRgb8(176, 52, 44),
    img.ColorRgb8(60, 124, 64),
    img.ColorRgb8(28, 82, 132),
    img.ColorRgb8(226, 196, 120),
    img.ColorRgb8(92, 66, 96),
  ];

  final bandWidth = width ~/ bands.length;
  for (var i = 0; i < bands.length; i++) {
    final left = i * bandWidth;
    final right = i == bands.length - 1 ? width - 1 : left + bandWidth - 1;
    img.fillRect(
      image,
      x1: left,
      y1: 0,
      x2: right,
      y2: height ~/ 2,
      color: bands[i],
    );
    img.fillRect(
      image,
      x1: left,
      y1: height ~/ 2 + 1,
      x2: right,
      y2: height - 1,
      color: img.ColorRgb8(
        bands[i].r ~/ 2 + 30,
        bands[i].g ~/ 2 + 30,
        bands[i].b ~/ 2 + 30,
      ),
    );
  }
  img.fillRect(
    image,
    x1: 0,
    y1: height ~/ 2,
    x2: width - 1,
    y2: height ~/ 2 + 6,
    color: img.ColorRgb8(245, 241, 230),
  );

  final bytes = img.encodeJpg(image, quality: 92);
  final file = File(path)..parent.createSync(recursive: true);
  file.writeAsBytesSync(bytes);
  stdout.writeln('$path ${width}x$height ${bytes.length} bytes');
}
