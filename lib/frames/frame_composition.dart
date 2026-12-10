import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'frame_caption.dart';
import 'frame_template.dart';
import 'photo_crop.dart';

/// Lays out and paints one frame in a fixed coordinate space.
///
/// The composition is built once at [referenceWidth] logical units. The preview
/// scales that space down and the exporter scales it up, so both show exactly
/// the same frame. Template values can be changed per frame with [paper],
/// [alignment] and [crop]; a null leaves the template value in place.
class FrameComposition {
  FrameComposition({
    required this.template,
    required this.caption,
    required this.photo,
    this.crop = PhotoCrop.original,
    this.alignment,
    this.paper,
    this.referenceWidth = 1000,
  }) {
    _layout();
  }

  final FrameTemplate template;
  final FrameCaption caption;
  final ui.Image photo;
  final PhotoCrop crop;
  final CaptionAlignment? alignment;
  final Color? paper;
  final double referenceWidth;

  late final ui.Size size;
  late final ui.Rect photoRect;

  /// The full opening of the frame, before the photo shrinks into the mat.
  late final ui.Rect matRect;

  /// Height of one film rebate band; 0 for other templates.
  late final double rebateBand;

  ui.Rect? captionPanel;
  ui.Rect? captionRule;

  TextPainter? _headline;
  TextPainter? _detail;
  TextPainter? _date;
  ui.Offset _headlineOffset = ui.Offset.zero;
  ui.Offset _detailOffset = ui.Offset.zero;
  ui.Offset _dateOffset = ui.Offset.zero;

  Color get paperColor => paper ?? template.paper;

  /// Dark paper gets light ink, so a custom frame colour stays readable.
  Color get inkColor =>
      paper == null ? template.ink : _readableInk(paperColor);

  Color get inkMutedColor =>
      paper == null ? template.inkMuted : _readableMuted(paperColor);

  Color get accentColor =>
      paper == null ? template.accent : inkMutedColor;

  CaptionAlignment get captionAlignment => alignment ?? template.captionAlignment;

  /// Photo width inside the composition, in reference units.
  double get contentWidth => photoRect.width;

  /// The photo window for a template and crop, in reference units. The gestures
  /// and the shape screen use the same numbers as the painter.
  static ui.Rect photoWindow(
    FrameTemplate template,
    PhotoCrop crop,
    ui.Size imageSize, {
    double referenceWidth = 1000,
  }) {
    final bleed = template.bleedPhoto;
    final marginFraction = bleed
        ? math.max(0.0, crop.inset)
        : math.max(0.0, template.pageMargin + crop.inset);
    final margin = referenceWidth * marginFraction;
    final inner = referenceWidth * template.photoInner;
    final width = math.max(1.0, referenceWidth - margin * 2 - inner * 2);
    final band = template.ornament == FrameOrnament.sprockets
        ? referenceWidth * 0.026
        : 0.0;
    return ui.Rect.fromLTWH(
      margin + inner,
      margin + band,
      width,
      width / crop.aspectOf(imageSize),
    );
  }

  static Color _readableInk(Color paper) => paper.computeLuminance() < 0.45
      ? const Color(0xFFF3ECE0)
      : const Color(0xFF2A2620);

  static Color _readableMuted(Color paper) => paper.computeLuminance() < 0.45
      ? const Color(0xFFB6AB99)
      : const Color(0xFF8B8375);

  void _layout() {
    final width = referenceWidth;
    final bleed = template.bleedPhoto;
    final isOverlay = template.captionPlacement == CaptionPlacement.overlayBottom;

    // The user can grow or shrink the paper border around the photo. A bleed
    // template starts with none; a negative inset adds paper to it.
    final marginFraction = bleed
        ? math.max(0.0, crop.inset)
        : math.max(0.0, template.pageMargin + crop.inset);
    final margin = width * marginFraction;
    final content = width - margin * 2;
    final inner = width * template.photoInner;
    final photoWidth = math.max(1.0, content - inner * 2);

    final imageSize = ui.Size(photo.width.toDouble(), photo.height.toDouble());
    final photoHeight = photoWidth / crop.aspectOf(imageSize);

    rebateBand = template.ornament == FrameOrnament.sprockets
        ? width * 0.026
        : 0.0;

    final textInsetFraction = bleed
        ? template.captionInset + math.max(0.0, crop.inset)
        : marginFraction;
    final textLeft = width * textInsetFraction;
    final textWidth = math.max(width * 0.3, width - textLeft * 2);
    final innerPad = isOverlay ? width * 0.052 : 0.0;

    _buildText(textWidth - innerPad * 2, width);

    final headlineHeight = _headline?.height ?? 0;
    final detailHeight = _detail?.height ?? 0;
    final dateHeight = _date?.height ?? 0;
    final headlineGap = headlineHeight > 0 ? width * template.lineGap : 0.0;
    final dateGap = detailHeight > 0 ? width * template.lineGap * 0.55 : 0.0;
    final blockHeight =
        headlineHeight + headlineGap + detailHeight + dateGap + dateHeight;

    matRect = ui.Rect.fromLTWH(
      margin,
      margin,
      content,
      photoHeight + rebateBand * 2,
    );
    photoRect = ui.Rect.fromLTWH(
      margin + inner,
      margin + rebateBand,
      photoWidth,
      photoHeight,
    );
    assert(photoRect.width > 0);

    final printBottom = photoRect.bottom + rebateBand;
    final blockTop = printBottom + width * template.captionGap;

    if (isOverlay) {
      size = ui.Size(width, printBottom + margin);
      final overlayTop = printBottom - innerPad - blockHeight;
      captionPanel = ui.Rect.fromLTRB(
        margin,
        overlayTop - innerPad * 0.7,
        margin + content,
        printBottom,
      );
      _placeText(
        margin + innerPad,
        overlayTop,
        textWidth - innerPad * 2,
        headlineGap,
        dateGap,
      );
    } else {
      final trailingBase = bleed ? template.captionInset : marginFraction;
      final bottomPad = width * trailingBase * template.captionTrailing;
      size = ui.Size(width, blockTop + blockHeight + bottomPad);
      _placeText(textLeft, blockTop, textWidth, headlineGap, dateGap);

      if (template.ornament == FrameOrnament.ruleAboveCaption) {
        final ruleWidth = math.min(textWidth, width * 0.2);
        final y = blockTop - width * 0.03;
        captionRule = ui.Rect.fromLTWH(textLeft, y, ruleWidth, width * 0.0024);
      }
    }
  }

  void _buildText(double maxWidth, double width) {
    final headline = caption.headline?.trim() ?? '';
    if (headline.isNotEmpty) {
      _headline = _painter(
        headline,
        TextStyle(
          fontFamily: 'InstrumentSerif',
          fontStyle: template.headlineItalic
              ? ui.FontStyle.italic
              : ui.FontStyle.normal,
          fontSize: width * template.headlineSize,
          height: 1.1,
          color: inkColor,
        ),
        maxWidth,
        maxLines: 2,
      );
    }

    final detail = caption.details.trim();
    if (detail.isNotEmpty) {
      _detail = _painter(
        detail.toUpperCase(),
        TextStyle(
          fontFamily: 'InstrumentSans',
          fontSize: width * template.detailSize,
          letterSpacing: width * template.detailSize * template.detailTracking,
          height: 1.5,
          color: inkColor,
          fontVariations: const [ui.FontVariation('wght', 500)],
        ),
        maxWidth,
        maxLines: 3,
      );
    }

    final date = caption.dateLine?.trim() ?? '';
    if (date.isNotEmpty) {
      _date = _painter(
        date.toUpperCase(),
        TextStyle(
          fontFamily: 'InstrumentSans',
          fontSize: width * template.dateSize,
          letterSpacing: width * template.dateSize * template.dateTracking,
          height: 1.5,
          color: inkMutedColor,
          fontVariations: const [ui.FontVariation('wght', 450)],
        ),
        maxWidth,
        maxLines: 2,
      );
    }
  }

  TextPainter _painter(
    String text,
    TextStyle style,
    double maxWidth, {
    int maxLines = 3,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: switch (captionAlignment) {
        CaptionAlignment.center => ui.TextAlign.center,
        CaptionAlignment.right => ui.TextAlign.right,
        CaptionAlignment.left => ui.TextAlign.left,
      },
      textDirection: ui.TextDirection.ltr,
      maxLines: maxLines,
      ellipsis: '…',
    );
    painter.layout(maxWidth: maxWidth);
    return painter;
  }

  void _placeText(
    double left,
    double top,
    double textWidth,
    double headlineGap,
    double dateGap,
  ) {
    var y = top;

    double alignedX(double painterWidth) => switch (captionAlignment) {
      CaptionAlignment.center => left + math.max(0, (textWidth - painterWidth) / 2),
      CaptionAlignment.right => left + math.max(0, textWidth - painterWidth),
      CaptionAlignment.left => left,
    };

    final headline = _headline;
    if (headline != null) {
      _headlineOffset = ui.Offset(alignedX(headline.width), y);
      y += headline.height + headlineGap;
    }

    final detail = _detail;
    if (detail != null) {
      _detailOffset = ui.Offset(alignedX(detail.width), y);
      y += detail.height + dateGap;
    }

    final date = _date;
    if (date != null) {
      _dateOffset = ui.Offset(alignedX(date.width), y);
    }
  }

  void paint(ui.Canvas canvas) {
    canvas.drawRect(ui.Offset.zero & size, ui.Paint()..color = paperColor);

    if (rebateBand > 0) _paintSprockets(canvas);

    final radius = referenceWidth * template.photoRadius;
    final source = crop.sourceRect(
      ui.Size(photo.width.toDouble(), photo.height.toDouble()),
    );
    canvas.save();
    canvas.clipRRect(
      ui.RRect.fromRectAndRadius(photoRect, ui.Radius.circular(radius)),
    );
    canvas.drawImageRect(
      photo,
      source,
      photoRect,
      ui.Paint()
        ..filterQuality = ui.FilterQuality.high
        ..isAntiAlias = true,
    );
    canvas.restore();

    final mat = matRect;
    if (template.ornament == FrameOrnament.matLine) {
      _paintMatLine(canvas, mat);
    }

    final rule = captionRule;
    if (rule != null) {
      canvas.drawRect(rule, ui.Paint()..color = accentColor);
    }

    final panel = captionPanel;
    if (panel != null) {
      canvas.drawRect(
        panel,
        ui.Paint()..color = paperColor.withValues(alpha: 0.9),
      );
    }

    _headline?.paint(canvas, _headlineOffset);
    _detail?.paint(canvas, _detailOffset);
    _date?.paint(canvas, _dateOffset);
  }

  /// A cut mat line around the print, inside the wide mount border.
  void _paintMatLine(ui.Canvas canvas, ui.Rect mat) {
    final gap = math.max(referenceWidth * 0.008, mat.width * 0.012);
    final line = mat.deflate(gap);
    canvas.drawRect(
      line,
      ui.Paint()
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = referenceWidth * 0.0016
        ..isAntiAlias = true
        ..color = accentColor,
    );
  }

  /// Amber sprocket holes on the film rebate above and below the frame.
  void _paintSprockets(ui.Canvas canvas) {
    final paint = ui.Paint()..color = accentColor.withValues(alpha: 0.8);
    final count = 8;
    final holeWidth = matRect.width * 0.055;
    final holeHeight = rebateBand * 0.5;
    final gap = (matRect.width - count * holeWidth) / (count + 1);
    final top = matRect.top + (rebateBand - holeHeight) / 2;
    final bottom = matRect.bottom - rebateBand + (rebateBand - holeHeight) / 2;
    for (var index = 0; index < count; index++) {
      final left = matRect.left + gap + index * (holeWidth + gap);
      final rrect = ui.RRect.fromRectAndRadius(
        ui.Rect.fromLTWH(left, top, holeWidth, holeHeight),
        ui.Radius.circular(holeHeight * 0.28),
      );
      canvas.drawRRect(rrect, paint);
      canvas.drawRRect(rrect.shift(ui.Offset(0, bottom - top)), paint);
    }
  }

  void dispose() {
    _headline?.dispose();
    _detail?.dispose();
    _date?.dispose();
  }
}
