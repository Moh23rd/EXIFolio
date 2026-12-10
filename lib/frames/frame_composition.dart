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
  ui.Rect? captionPanel;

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

  CaptionAlignment get captionAlignment => alignment ?? template.captionAlignment;

  /// Photo width inside the composition, in reference units.
  double get contentWidth => photoRect.width;

  static Color _readableInk(Color paper) => paper.computeLuminance() < 0.45
      ? const Color(0xFFF3ECE0)
      : const Color(0xFF2A2620);

  static Color _readableMuted(Color paper) => paper.computeLuminance() < 0.45
      ? const Color(0xFFB6AB99)
      : const Color(0xFF8B8375);

  void _layout() {
    final width = referenceWidth;
    final margin = width * template.pageMargin;
    final content = width - margin * 2;
    final imageSize = ui.Size(photo.width.toDouble(), photo.height.toDouble());
    final contentHeight = content / crop.aspectOf(imageSize);
    final isOverlay = template.captionPlacement == CaptionPlacement.overlayBottom;
    final innerPad = isOverlay ? width * 0.052 : 0.0;
    final textWidth = isOverlay ? content - innerPad * 2 : content;

    _buildText(textWidth, width);

    final headlineHeight = _headline?.height ?? 0;
    final detailHeight = _detail?.height ?? 0;
    final dateHeight = _date?.height ?? 0;
    final headlineGap = headlineHeight > 0 ? width * template.lineGap : 0.0;
    final dateGap = detailHeight > 0 ? width * template.lineGap * 0.55 : 0.0;
    final blockHeight =
        headlineHeight + headlineGap + detailHeight + dateGap + dateHeight;

    photoRect = ui.Rect.fromLTWH(margin, margin, content, contentHeight);

    if (isOverlay) {
      size = ui.Size(width, contentHeight + margin * 2);
      final blockTop = margin + contentHeight - innerPad - blockHeight;
      captionPanel = ui.Rect.fromLTRB(
        margin,
        blockTop - innerPad * 0.7,
        margin + content,
        margin + contentHeight,
      );
      _placeText(margin + innerPad, blockTop, textWidth, headlineGap, dateGap);
    } else {
      final blockTop = margin + contentHeight + width * template.captionGap;
      size = ui.Size(
        width,
        blockTop + blockHeight + margin * template.captionTrailing,
      );
      _placeText(margin, blockTop, textWidth, headlineGap, dateGap);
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

  void dispose() {
    _headline?.dispose();
    _detail?.dispose();
    _date?.dispose();
  }
}
