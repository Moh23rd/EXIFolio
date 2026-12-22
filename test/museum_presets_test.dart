import 'dart:ui' as ui;

import 'package:exifframe/frames/frame_caption.dart';
import 'package:exifframe/frames/frame_composition.dart';
import 'package:exifframe/frames/frame_palette.dart';
import 'package:exifframe/frames/frame_template.dart';
import 'package:exifframe/frames/templates.dart';
import 'package:flutter_test/flutter_test.dart';

const _caption = FrameCaption(
  headline: 'Kamakura, Japan',
  details: 'Nikon COOLPIX P6000 · 24mm · f/5.9 · 1/75 · ISO 64',
  dateLine: '22 October 2008 · 16:28',
  year: '2008',
  monthDay: 'October 22',
  weekday: 'Wednesday',
);

/// A small solid photo, enough to lay out and paint a frame.
Future<ui.Image> _photo() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 400, 300),
    ui.Paint()..color = const ui.Color(0xFF6B8E5A),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(400, 300);
  picture.dispose();
  return image;
}

void main() {
  test('the museum presets are appended in order', () {
    final ids = frameTemplates.map((template) => template.id).toList();
    // The handwritten note sits after the museum presets.
    expect(ids.last, 'handwritten');
    expect(ids.sublist(ids.length - 8, ids.length - 1), [
      'optical-mat',
      'wall-placard',
      'monograph',
      'obsidian-loupe',
      'proof-sheet',
      'ambient-glass',
      'adaptive',
    ]);
    // The nine designs that came before are untouched.
    expect(ids.take(9), [
      'paper',
      'gallery',
      'polaroid',
      'instax',
      'editorial',
      'phone',
      'haze',
      'journal',
      'four',
    ]);
    expect(ids.toSet().length, ids.length);
  });

  test('each museum preset lays out and paints', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    for (final template in frameTemplates.skip(9).take(7)) {
      expect(template.captionStyle, isNot(CaptionStyle.classic));
      final composition = FrameComposition(
        template: template,
        caption: _caption,
        photo: photo,
        paper: template.defaultPaper,
      );
      addTearDown(composition.dispose);

      expect(composition.size.width, 1000);
      expect(composition.size.height, greaterThan(800));
      expect(composition.photoRect.width, greaterThan(700));

      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      composition.paint(canvas);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        composition.size.width.round(),
        composition.size.height.round(),
      );
      expect(image.width, composition.size.width.round());
      image.dispose();
      picture.dispose();
    }
  });

  test(
    'the Editorial tag is a white print with a deep bottom margin',
    () async {
      final photo = await _photo();
      addTearDown(photo.dispose);
      expect(editorialTemplate.captionStyle, CaptionStyle.tag);
      expect(editorialTemplate.paper, const ui.Color(0xFFFFFFFF));
      expect(editorialTemplate.headlineFont, 'Inter');
      expect(editorialTemplate.detailFont, 'GeistMono');
      final composition = FrameComposition(
        template: editorialTemplate,
        caption: _caption,
        photo: photo,
        paper: editorialTemplate.defaultPaper,
      );
      addTearDown(composition.dispose);

      expect(composition.photoRect.left, closeTo(28, 0.01));
      expect(composition.photoRect.top, closeTo(28, 0.01));
      expect(composition.size.width, 1000);
      expect(composition.size.height, closeTo(906, 0.01));

      final recorder = ui.PictureRecorder();
      composition.paint(ui.Canvas(recorder));
      final picture = recorder.endRecording();
      final image = await picture.toImage(1000, 906);
      expect(image.width, 1000);
      image.dispose();
      picture.dispose();
    },
  );

  test('the museum label is small and the numbers are tabular', () async {
    final photo = await _photo();
    addTearDown(photo.dispose);

    final labelled = frameTemplates
        .skip(9)
        .take(7)
        .where((template) => template.captionStyle != CaptionStyle.adaptive);
    for (final template in labelled) {
      // Primary text is about 1.5% of the width, secondary 80–85% of it.
      expect(template.headlineSize, inInclusiveRange(0.015, 0.02));
      final ratio = template.detailSize / template.headlineSize;
      expect(ratio, inInclusiveRange(0.79, 0.86));
      expect(template.headlineFont, isNot('InstrumentSerif'));
      expect(template.detailFont, isNot('InstrumentSans'));
    }

    // The Ambient Glass page is the photo itself, blurred and tinted.
    expect(ambientGlassTemplate.defaultPaper?.blur, isTrue);
    expect(ambientGlassTemplate.defaultPaper?.strength, 1);
    expect(ambientGlassTemplate.tint, const ui.Color(0xFF18181A));
    expect(ambientGlassTemplate.tintOpacity, greaterThan(0.2));
    expect(ambientGlassTemplate.photoBorder, const ui.Color(0x33FFFFFF));

    // The Obsidian keyline sits inside the photo, at 15% white.
    expect(obsidianLoupeTemplate.photoBorder, const ui.Color(0x26FFFFFF));
    expect(obsidianLoupeTemplate.photoBorderInside, isTrue);

    // The Optical Mat floats a hairline off the photo.
    expect(opticalMatTemplate.bevel, const ui.Color(0xFFE2DDD3));
    expect(opticalMatTemplate.bevelOffset, greaterThan(0));

    // The Proof Sheet draws a rule over the strip.
    expect(proofSheetTemplate.stripRule, const ui.Color(0xFFD6D2C8));
  });

  test(
    'the adaptive preset is full bleed and uses the photo palette',
    () async {
      final photo = await _photo();
      addTearDown(photo.dispose);
      const palette = FramePalette(
        paper: ui.Color(0xFFE2D8C8),
        swatches: [
          ui.Color(0xFFF3EDE2),
          ui.Color(0xFFD8CBB8),
          ui.Color(0xFFB09F88),
          ui.Color(0xFF7A6A58),
          ui.Color(0xFF40372E),
        ],
      );
      final composition = FrameComposition(
        template: adaptiveTemplate,
        caption: _caption,
        photo: photo,
        paper: adaptiveTemplate.defaultPaper,
        palette: palette,
      );
      addTearDown(composition.dispose);

      expect(composition.paperColor, palette.paper);
      expect(composition.paletteCells, hasLength(5));
      expect(composition.photoRect.left, 0);
      expect(composition.photoRect.top, 0);
      expect(composition.photoRect.width, 1000);
      expect(composition.size.height, closeTo(835, 0.01));
    },
  );
}
