// Joins the rendered templates and screen captures into contact sheets, for
// design review:
//
//   dart run tool/make_sheets.dart
//
// Writes the four review sheets in preview/. This is a tool, not part of the
// app.

import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

const _paper = (0xE7, 0xDC, 0xC5);
const _ink = (0x22, 0x1F, 0x1B);

img.Image _load(String path, int height) {
  final source = img.decodePng(File(path).readAsBytesSync())!;
  return img.copyResize(
    source,
    height: height,
    interpolation: img.Interpolation.average,
  );
}

void _sheet({
  required String out,
  required List<String> titles,
  required List<String> files,
  required int cellHeight,
  required int columns,
}) {
  final cells = [for (final file in files) _load(file, cellHeight)];
  const gap = 30;
  const pad = 40;
  const label = 46;
  final colWidth = cells.map((cell) => cell.width).reduce(math.max);
  final rows = (cells.length / columns).ceil();
  final width = pad * 2 + columns * colWidth + (columns - 1) * gap;
  final height = pad * 2 + rows * (cellHeight + label) + (rows - 1) * gap;
  final sheet = img.Image(width: width, height: height)
    ..clear(img.ColorRgb8(_paper.$1, _paper.$2, _paper.$3));

  for (var index = 0; index < cells.length; index++) {
    final row = index ~/ columns;
    final col = index % columns;
    final x = pad + col * (colWidth + gap) + (colWidth - cells[index].width) ~/ 2;
    final y = pad + row * (cellHeight + label + gap);
    img.drawString(
      sheet,
      titles[index].toUpperCase(),
      font: img.arial24,
      x: x,
      y: y + 8,
      color: img.ColorRgb8(_ink.$1, _ink.$2, _ink.$3),
    );
    img.compositeImage(sheet, cells[index], dstX: x, dstY: y + label);
  }

  Directory('preview').createSync(recursive: true);
  File(out).writeAsBytesSync(img.encodePng(sheet));
}

void main() {
  _sheet(
    out: 'preview/sheet-templates.png',
    titles: const [
      'Paper',
      'Gallery',
      'Polaroid',
      'Instax',
      'Editorial',
      'Film',
    ],
    files: const [
      'preview/templates/paper.png',
      'preview/templates/gallery.png',
      'preview/templates/polaroid.png',
      'preview/templates/instax.png',
      'preview/templates/editorial.png',
      'preview/templates/film.png',
    ],
    cellHeight: 520,
    columns: 3,
  );
  _sheet(
    out: 'preview/sheet-editor.png',
    titles: const ['Editor', 'Aspect ratio', 'Colour'],
    files: const [
      'preview/screens/04-editor-phone.png',
      'preview/screens/08-crop.png',
      'preview/screens/09-colour.png',
    ],
    cellHeight: 720,
    columns: 3,
  );
  _sheet(
    out: 'preview/sheet-strip.png',
    titles: const ['Start', 'After two steps'],
    files: const [
      'preview/screens/11-strip-start.png',
      'preview/screens/12-strip-stepped.png',
    ],
    cellHeight: 720,
    columns: 2,
  );
  _sheet(
    out: 'preview/sheet-crop.png',
    titles: const ['Before the drag', 'After the drag'],
    files: const [
      'preview/screens/13-crop-before.png',
      'preview/screens/14-crop-after.png',
    ],
    cellHeight: 720,
    columns: 2,
  );
  stdout.writeln('wrote the four review sheets in preview/');
}
