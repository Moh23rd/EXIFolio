// Draws the launcher mark for a visual check:
//
//   flutter test tool/render_icon_test.dart
//
// The files land in preview/icon/. The launcher itself uses the vector files in
// android/app/src/main/res, with the same shapes.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _ink = ui.Color(0xFF1D1F1B);
const _paper = ui.Color(0xFFF7F2E7);
const _sand = ui.Color(0xFFE7DCC5);
const _sage = ui.Color(0xFF5E6D57);
const _sageLight = ui.Color(0xFF7F8E72);
const _sageDark = ui.Color(0xFF3F4E3F);
const _clay = ui.Color(0xFFD08A57);
const _muted = ui.Color(0xFF8B8375);

Future<void> _save(ui.Image image, String path) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  await file.create(recursive: true);
  await file.writeAsBytes(data!.buffer.asUint8List());
}

void _paintMark(ui.Canvas canvas, {required bool background}) {
  if (background) {
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, 108, 108),
      ui.Paint()..color = _sand,
    );
  }
  canvas.drawCircle(const ui.Offset(54, 54), 31, ui.Paint()..color = _ink);
  canvas.drawCircle(const ui.Offset(54, 54), 27, ui.Paint()..color = _paper);
  canvas.drawRect(
    const ui.Rect.fromLTWH(36, 36, 36, 24),
    ui.Paint()..color = _sage,
  );
  canvas.drawCircle(const ui.Offset(61, 45), 5, ui.Paint()..color = _clay);

  final backHill = ui.Path()
    ..moveTo(36, 60)
    ..lineTo(36, 52)
    ..cubicTo(42, 47, 48, 49, 53, 45)
    ..cubicTo(58, 42, 64, 47, 72, 44)
    ..lineTo(72, 60)
    ..close();
  canvas.drawPath(backHill, ui.Paint()..color = _sageLight);

  final frontHill = ui.Path()
    ..moveTo(36, 60)
    ..lineTo(36, 56)
    ..cubicTo(42, 53, 47, 57, 53, 54)
    ..cubicTo(59, 51, 65, 56, 72, 53)
    ..lineTo(72, 60)
    ..close();
  canvas.drawPath(frontHill, ui.Paint()..color = _sageDark);

  canvas.drawRect(
    const ui.Rect.fromLTWH(36, 66, 20, 2),
    ui.Paint()..color = _ink,
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(36, 71, 12, 1.6),
    ui.Paint()..color = _muted,
  );
  canvas.drawCircle(const ui.Offset(65, 71.5), 2, ui.Paint()..color = _clay);
}

void main() {
  testWidgets('render the app mark', (tester) async {
    await tester.runAsync(() async {
      for (final entry in <String, bool>{
        'icon-adaptive': false,
        'icon-legacy': true,
      }.entries) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        canvas.scale(4);
        _paintMark(canvas, background: entry.value);
        final picture = recorder.endRecording();
        final image = await picture.toImage(432, 432);
        picture.dispose();
        await _save(image, 'preview/icon/${entry.key}.png');
        image.dispose();
      }

      // A small copy, as it looks on a home screen.
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.scale(72 / 108);
      _paintMark(canvas, background: true);
      final picture = recorder.endRecording();
      final image = await picture.toImage(72, 72);
      picture.dispose();
      await _save(image, 'preview/icon/icon-72.png');
      image.dispose();
    });
  });
}
