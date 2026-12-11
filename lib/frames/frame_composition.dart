import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'frame_caption.dart';
import 'frame_paper.dart';
import 'frame_template.dart';

/// Lays out and paints one frame in a fixed coordinate space.
///
/// The composition is built once at [referenceWidth] logical units. The preview
/// scales that space down and the exporter scales it up, so both show exactly
/// the same frame. Template values can be changed per frame with [paper],
/// [aspect] and [alignment]; a null leaves the template value in place.
class FrameComposition {
  FrameComposition({
    required this.template,
    required this.caption,
    required this.photo,
    this.alignment,
    this.paper,
    this.aspect,
    this.referenceWidth = 1000,
  }) {
    _layout();
  }

  final FrameTemplate template;
  final FrameCaption caption;
  final ui.Image photo;
  final CaptionAlignment? alignment;

  /// The frame paper: the template colour, a chosen colour, or a blurred copy
  /// of the photo.
  final FramePaper? paper;

  /// Shape of the frame (width / height). Null keeps the template shape. The
  /// whole photo stays visible; the extra space uses the paper.
  final double? aspect;

  final double referenceWidth;

  late final ui.Size size;
  late final ui.Rect photoRect;

  /// The full opening of the frame, before the photo shrinks into the mat.
  late final ui.Rect matRect;

  /// Scale and offset of the template inside the frame shape.
  late final double _contentScale;
  late final ui.Offset _contentOffset;

  ui.Rect? captionPanel;
  ui.Rect? captionRule;

  TextPainter? _headline;
  TextPainter? _detail;
  TextPainter? _date;
  ui.Offset _headlineOffset = ui.Offset.zero;
  ui.Offset _detailOffset = ui.Offset.zero;
  ui.Offset _dateOffset = ui.Offset.zero;

  bool get useBlur => paper?.blur ?? false;

  Color get paperColor => paper?.color ?? template.paper;

  /// Dark paper gets light ink, so a custom frame colour stays readable. A
  /// blurred photo always gets light ink, because the photo can be any tone.
  Color get inkColor {
    if (useBlur) return const Color(0xFFF7F2E8);
    if (paper?.color == null) return template.ink;
    return _readableInk(paperColor);
  }

  Color get inkMutedColor {
    if (useBlur) return const Color(0xFFD8D0C2);
    if (paper?.color == null) return template.inkMuted;
    return _readableMuted(paperColor);
  }

  Color get accentColor {
    if (useBlur) return const Color(0xCCF7F2E8);
    if (paper?.color == null) return template.accent;
    return inkMutedColor;
  }

  CaptionAlignment get captionAlignment => alignment ?? template.captionAlignment;

  /// Photo width inside the composition, in reference units.
  double get contentWidth => photoRect.width;

  static Color _readableInk(Color paper) => paper.computeLuminance() < 0.45
      ? const Color(0xFFF3ECE0)
      : const Color(0xFF2A2620);

  static Color _readableMuted(Color paper) => paper.computeLuminance() < 0.45
      ? const Color(0xFFB6AB99)
      : const Color(0xFF8B8375);

  double get _photoAspect =>
      photo.height <= 0 ? 1.0 : photo.width / photo.height;

  void _layout() {
    final width = referenceWidth;
    final bleed = template.bleedPhoto;
    final isOverlay = template.captionPlacement == CaptionPlacement.overlayBottom;

    final marginFraction = template.pageMargin;
    final margin = width * marginFraction;
    final content = width - margin * 2;
    final inner = width * template.photoInner;
    final photoWidth = math.max(1.0, content - inner * 2);

    final photoHeight = photoWidth / _photoAspect;

    final textInsetFraction = bleed
        ? template.captionInset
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

    matRect = ui.Rect.fromLTWH(margin, margin, content, photoHeight);
    photoRect = ui.Rect.fromLTWH(
      margin + inner,
      margin,
      photoWidth,
      photoHeight,
    );
    assert(photoRect.width > 0);

    final printBottom = photoRect.bottom;
    final blockTop = printBottom + width * template.captionGap;

    late final ui.Size naturalSize;
    if (isOverlay) {
      naturalSize = ui.Size(width, printBottom + margin);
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
      naturalSize = ui.Size(width, blockTop + blockHeight + bottomPad);
      _placeText(textLeft, blockTop, textWidth, headlineGap, dateGap);

      if (template.ornament == FrameOrnament.ruleAboveCaption) {
        final ruleWidth = math.min(textWidth, width * 0.2);
        final y = blockTop - width * 0.03;
        captionRule = ui.Rect.fromLTWH(textLeft, y, ruleWidth, width * 0.0024);
      }
    }

    _fitToFrame(naturalSize);
  }

  /// Fits the template into the chosen frame shape. The whole photo stays
  /// visible: a taller frame gets paper above and below, and a shorter frame
  /// gets a smaller print with paper at the sides.
  void _fitToFrame(ui.Size natural) {
    final target = aspect;
    if (target == null || !target.isFinite || target <= 0) {
      size = natural;
      _contentScale = 1;
      _contentOffset = ui.Offset.zero;
      return;
    }

    final targetHeight = referenceWidth / target;
    if (targetHeight >= natural.height) {
      size = ui.Size(referenceWidth, targetHeight);
      _contentScale = 1;
      _contentOffset = ui.Offset(0, (targetHeight - natural.height) / 2);
    } else {
      final scale = targetHeight / natural.height;
      size = ui.Size(referenceWidth, targetHeight);
      _contentScale = scale;
      _contentOffset = ui.Offset(
        (referenceWidth - referenceWidth * scale) / 2,
        0,
      );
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
    final page = ui.Offset.zero & size;
    canvas.drawRect(page, ui.Paint()..color = paperColor);

    if (useBlur) _paintBlurredPhoto(canvas, page);

    canvas.save();
    canvas.translate(_contentOffset.dx, _contentOffset.dy);
    canvas.scale(_contentScale);

    final radius = referenceWidth * template.photoRadius;
    canvas.save();
    canvas.clipRRect(
      ui.RRect.fromRectAndRadius(photoRect, ui.Radius.circular(radius)),
    );
    canvas.drawImageRect(
      photo,
      _sourceRect,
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
        ui.Paint()
          ..color = useBlur
              ? const Color(0x66000000)
              : paperColor.withValues(alpha: 0.9),
      );
    }

    _headline?.paint(canvas, _headlineOffset);
    _detail?.paint(canvas, _detailOffset);
    _date?.paint(canvas, _dateOffset);

    canvas.restore();
  }

  /// The whole photo. The frame shape never crops it.
  ui.Rect get _sourceRect => ui.Rect.fromLTWH(
    0,
    0,
    photo.width.toDouble(),
    photo.height.toDouble(),
  );

  /// A soft copy of the photo, cropped to cover the page. The page is clipped
  /// first, so the blur has no soft, transparent edge.
  void _paintBlurredPhoto(ui.Canvas canvas, ui.Rect page) {
    final sigma = referenceWidth * 0.045;
    final source = ui.Size(photo.width.toDouble(), photo.height.toDouble());
    canvas.save();
    canvas.clipRect(page);
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.medium
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: ui.TileMode.clamp,
      );
    canvas.drawImageRect(
      photo,
      _cropTo(page.width / page.height, source),
      page,
      paint,
    );
    // A light scrim keeps the caption readable on a bright photo.
    canvas.drawRect(page, ui.Paint()..color = const Color(0x26000000));
    canvas.restore();
  }

  /// The centre part of [source] with the shape [target].
  ui.Rect _cropTo(double target, ui.Size source) {
    if (source.width <= 0 || source.height <= 0) {
      return ui.Offset.zero & source;
    }
    final shape = source.width / source.height;
    if (shape > target) {
      final width = source.height * target;
      return ui.Rect.fromLTWH(
        (source.width - width) / 2,
        0,
        width,
        source.height,
      );
    }
    if (shape < target) {
      final height = source.width / target;
      return ui.Rect.fromLTWH(
        0,
        (source.height - height) / 2,
        source.width,
        height,
      );
    }
    return ui.Offset.zero & source;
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

  void dispose() {
    _headline?.dispose();
    _detail?.dispose();
    _date?.dispose();
  }
}
