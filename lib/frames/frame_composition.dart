import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'frame_caption.dart';
import 'frame_paper.dart';
import 'frame_template.dart';

/// One cropped photo piece in the collage layout.
class _CollagePiece {
  const _CollagePiece(this.dest, this.source);

  final ui.Rect dest;
  final ui.Rect source;
}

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
  ui.Rect? headerRule;

  TextPainter? _headline;
  TextPainter? _detail;
  TextPainter? _date;
  ui.Offset _headlineOffset = ui.Offset.zero;
  ui.Offset _detailOffset = ui.Offset.zero;
  ui.Offset _dateOffset = ui.Offset.zero;

  TextPainter? _headerLeft;
  TextPainter? _headerRight;
  TextPainter? _footerLeft;
  TextPainter? _footerRight;
  ui.Offset _headerLeftOffset = ui.Offset.zero;
  ui.Offset _headerRightOffset = ui.Offset.zero;
  ui.Offset _footerLeftOffset = ui.Offset.zero;
  ui.Offset _footerRightOffset = ui.Offset.zero;

  final List<_CollagePiece> _collage = [];

  /// The paper chosen by the user, or the template default.
  FramePaper? get _paper => paper ?? template.defaultPaper;

  bool get useBlur => _paper?.blur ?? false;

  Color get paperColor => _paper?.color ?? template.paper;

  /// True when the paper is the template's own colour, including a reset that
  /// stores that colour explicitly.
  bool get _isTemplateColour {
    if (useBlur) return false;
    final chosen = _paper?.color;
    return chosen == null || chosen.toARGB32() == template.paper.toARGB32();
  }

  /// Dark paper gets light ink, so a custom frame colour stays readable. A
  /// blurred template can set its own ink; the default over a blur is light.
  Color get inkColor {
    if (useBlur) return template.blurInk ?? const Color(0xFFF7F2E8);
    if (_isTemplateColour) return template.ink;
    return _readableInk(_paper!.color!);
  }

  Color get inkMutedColor {
    if (useBlur) return template.blurInkMuted ?? const Color(0xFFD8D0C2);
    if (_isTemplateColour) return template.inkMuted;
    return _readableMuted(_paper!.color!);
  }

  Color get accentColor {
    if (useBlur) return template.blurAccent ?? const Color(0xCCF7F2E8);
    if (_isTemplateColour) return template.accent;
    return inkMutedColor;
  }

  CaptionAlignment get captionAlignment =>
      alignment ?? template.captionAlignment;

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
    switch (template.layout) {
      case FrameLayout.collage:
        _layoutCollage();
        return;
      case FrameLayout.journal:
        _layoutJournal();
        return;
      case FrameLayout.standard:
        _layoutStandard();
        return;
    }
  }

  void _layoutStandard() {
    final width = referenceWidth;
    final bleed = template.bleedPhoto;
    final isOverlay =
        template.captionPlacement == CaptionPlacement.overlayBottom;

    final marginFraction = template.pageMargin;
    final margin = width * marginFraction;
    final content = width - margin * 2;
    final inner = width * template.photoInner;
    final photoWidth = math.max(1.0, content - inner * 2);
    final photoHeight = photoWidth / _photoAspect;

    final textInsetFraction = bleed ? template.captionInset : marginFraction;
    final textLeft = width * textInsetFraction;
    final textWidth = math.max(width * 0.3, width - textLeft * 2);
    final innerPad = isOverlay ? width * 0.052 : 0.0;

    matRect = ui.Rect.fromLTWH(margin, margin, content, photoHeight);
    photoRect = ui.Rect.fromLTWH(
      margin + inner,
      margin,
      photoWidth,
      photoHeight,
    );
    assert(photoRect.width > 0);

    final printBottom = photoRect.bottom;

    if (template.splitCaption) {
      _layoutSplit(width, textLeft, textWidth, printBottom, bleed);
      return;
    }

    _buildText(textWidth - innerPad * 2, width);

    final headlineHeight = _headline?.height ?? 0;
    final detailHeight = _detail?.height ?? 0;
    final dateHeight = _date?.height ?? 0;
    final headlineGap = headlineHeight > 0 ? width * template.lineGap : 0.0;
    final dateGap = detailHeight > 0 ? width * template.lineGap * 0.55 : 0.0;
    final blockHeight =
        headlineHeight + headlineGap + detailHeight + dateGap + dateHeight;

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

  /// The split line: the camera on the left, the settings on the right and the
  /// date under the settings.
  void _layoutSplit(
    double width,
    double textLeft,
    double textWidth,
    double printBottom,
    bool bleed,
  ) {
    final detail = caption.details.trim();
    final parts = detail.split(' · ');
    final cameraText = parts.isEmpty ? '' : parts.first;
    final settingsText = parts.length > 1 ? parts.sublist(1).join(' · ') : '';
    final leftWidth = textWidth * 0.35;
    final rightWidth = textWidth * 0.62;

    if (cameraText.isNotEmpty) {
      _headline = _painter(
        cameraText,
        _sansStyle(width, inkColor, weight: 500),
        leftWidth,
        maxLines: 2,
        textAlign: ui.TextAlign.left,
      );
    }
    if (settingsText.isNotEmpty) {
      _detail = _painter(
        settingsText,
        _sansStyle(width, inkColor, weight: 500),
        rightWidth,
        maxLines: 2,
        textAlign: ui.TextAlign.right,
      );
    }

    final dateText = !template.showDate
        ? ''
        : (caption.year != null && caption.monthDay != null
              ? '${caption.year} ${caption.monthDay}'
              : (caption.dateLine ?? ''));
    if (dateText.isNotEmpty) {
      _date = _painter(
        dateText,
        _sansStyle(
          width,
          inkMutedColor,
          size: template.dateSize,
          weight: 450,
          tracking: template.dateTracking,
        ),
        rightWidth,
        maxLines: 2,
        textAlign: ui.TextAlign.right,
      );
    }

    final leftHeight = _headline?.height ?? 0;
    final rightHeight = _detail?.height ?? 0;
    final dateHeight = _date?.height ?? 0;
    final gap = width * template.lineGap * 0.55;
    final blockHeight = math.max(
      leftHeight,
      rightHeight + (dateHeight > 0 ? gap + dateHeight : 0),
    );
    final blockTop = printBottom + width * template.captionGap;

    _headlineOffset = ui.Offset(textLeft, blockTop);
    _detailOffset = ui.Offset(
      textLeft + textWidth - (_detail?.width ?? 0),
      blockTop,
    );
    _dateOffset = ui.Offset(
      textLeft + textWidth - (_date?.width ?? 0),
      blockTop + rightHeight + gap,
    );

    final trailingBase = bleed ? template.captionInset : template.pageMargin;
    final bottomPad = width * trailingBase * template.captionTrailing;
    _fitToFrame(ui.Size(width, blockTop + blockHeight + bottomPad));
  }

  /// Four crops of the photo on warm paper, with the date and settings below.
  void _layoutCollage() {
    final width = referenceWidth;
    final pageHeight = width * 0.75;
    final page = ui.Size(width, pageHeight);
    final left = width * 0.125;
    final right = width * 0.875;
    final top = pageHeight * 0.14;
    final bottom = pageHeight * 0.92;

    photoRect = ui.Rect.fromLTRB(left, top, right, bottom);
    matRect = photoRect;

    final pieces = <(ui.Rect, double, double)>[
      (
        ui.Rect.fromLTRB(
          width * 0.125,
          pageHeight * 0.14,
          width * 0.50,
          pageHeight * 0.52,
        ),
        0.30,
        0.30,
      ),
      (
        ui.Rect.fromLTRB(
          width * 0.50,
          pageHeight * 0.17,
          width * 0.81,
          pageHeight * 0.33,
        ),
        0.70,
        0.25,
      ),
      (
        ui.Rect.fromLTRB(
          width * 0.16,
          pageHeight * 0.52,
          width * 0.50,
          pageHeight * 0.84,
        ),
        0.32,
        0.72,
      ),
      (
        ui.Rect.fromLTRB(
          width * 0.50,
          pageHeight * 0.66,
          width * 0.875,
          pageHeight * 0.92,
        ),
        0.70,
        0.72,
      ),
    ];

    _collage
      ..clear()
      ..addAll([
        for (final (dest, cx, cy) in pieces)
          _CollagePiece(
            dest,
            _cropAround(cx, cy, dest.width / dest.height, zoom: 0.58),
          ),
      ]);

    final captionLeft = width * 0.156;
    final captionTop = pageHeight * 0.875;
    final firstText = caption.monthDay ?? caption.dateLine ?? '';
    if (firstText.isNotEmpty) {
      _headline = _painter(
        firstText,
        TextStyle(
          fontFamily: 'InstrumentSans',
          fontSize: width * template.headlineSize,
          height: 1.15,
          color: inkColor,
          fontVariations: const [ui.FontVariation('wght', 500)],
        ),
        width * 0.5,
        maxLines: 1,
        textAlign: ui.TextAlign.left,
      );
    }

    final details = caption.details.trim();
    if (details.isNotEmpty) {
      _detail = _painter(
        details,
        TextStyle(
          fontFamily: 'InstrumentSans',
          fontSize: width * template.detailSize,
          letterSpacing: width * template.detailSize * template.detailTracking,
          height: 1.4,
          color: inkColor,
          fontVariations: const [ui.FontVariation('wght', 450)],
        ),
        width * 0.46,
        maxLines: 2,
        textAlign: ui.TextAlign.left,
      );
    }

    final headlineHeight = _headline?.height ?? 0;
    final detailGap = headlineHeight > 0 ? width * template.lineGap : 0.0;
    _headlineOffset = ui.Offset(captionLeft, captionTop);
    _detailOffset = ui.Offset(
      captionLeft,
      captionTop + headlineHeight + detailGap,
    );

    _fitToFrame(page);
  }

  /// One sharp photo in a wide margin, with a title and year above it and the
  /// date and weekday below it.
  void _layoutJournal() {
    final width = referenceWidth;
    final side = width * template.pageMargin;
    final photoWidth = width - side * 2;
    final photoHeight = photoWidth / _photoAspect;
    final pageHeight = photoHeight / (1 - template.pageMargin * 2);
    final top = (pageHeight - photoHeight) / 2;
    final page = ui.Size(width, pageHeight);

    photoRect = ui.Rect.fromLTWH(side, top, photoWidth, photoHeight);
    matRect = photoRect;

    final style = TextStyle(
      fontFamily: 'InstrumentSans',
      fontSize: width * template.headlineSize,
      letterSpacing: width * template.headlineSize * 0.02,
      height: 1.2,
      color: inkColor,
      fontVariations: const [ui.FontVariation('wght', 500)],
    );

    final title = template.headerTitle ?? '';
    final year = caption.year ?? '';
    final monthDay = caption.monthDay ?? caption.dateLine ?? '';
    final weekday = caption.weekday ?? '';

    _headerLeft = _painter(
      title,
      style,
      width * 0.6,
      maxLines: 1,
      textAlign: ui.TextAlign.left,
    );
    _headerRight = _painter(
      year,
      style,
      width * 0.2,
      maxLines: 1,
      textAlign: ui.TextAlign.right,
    );
    _footerLeft = _painter(
      monthDay,
      style,
      width * 0.5,
      maxLines: 1,
      textAlign: ui.TextAlign.left,
    );
    _footerRight = _painter(
      weekday,
      style,
      width * 0.3,
      maxLines: 1,
      textAlign: ui.TextAlign.right,
    );

    final headerHeight = _headerLeft?.height ?? width * template.headlineSize;
    final headerY = math.max(side * 0.5, top - headerHeight - width * 0.012);
    _headerLeftOffset = ui.Offset(side, headerY);
    _headerRightOffset = ui.Offset(
      width - side - (_headerRight?.width ?? 0),
      headerY,
    );

    final ruleLeft = side + (_headerLeft?.width ?? 0) + width * 0.025;
    final ruleRight = width - side - (_headerRight?.width ?? 0) - width * 0.025;
    if (ruleRight > ruleLeft) {
      headerRule = ui.Rect.fromLTWH(
        ruleLeft,
        headerY + headerHeight * 0.55,
        ruleRight - ruleLeft,
        width * 0.0016,
      );
    }

    final footerY = photoRect.bottom + width * 0.03;
    _footerLeftOffset = ui.Offset(side, footerY);
    _footerRightOffset = ui.Offset(
      width - side - (_footerRight?.width ?? 0),
      footerY,
    );

    _fitToFrame(page);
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
    if (template.showDate && date.isNotEmpty) {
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

  TextStyle _sansStyle(
    double width,
    Color color, {
    double? size,
    double weight = 500,
    double? tracking,
  }) {
    final fontSize = width * (size ?? template.detailSize);
    return TextStyle(
      fontFamily: 'InstrumentSans',
      fontSize: fontSize,
      letterSpacing: fontSize * (tracking ?? template.detailTracking),
      height: 1.5,
      color: color,
      fontVariations: [ui.FontVariation('wght', weight)],
    );
  }

  TextPainter _painter(
    String text,
    TextStyle style,
    double maxWidth, {
    int maxLines = 3,
    ui.TextAlign? textAlign,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign:
          textAlign ??
          switch (captionAlignment) {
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
      CaptionAlignment.center =>
        left + math.max(0, (textWidth - painterWidth) / 2),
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

    if (template.layout == FrameLayout.collage) {
      _paintCollage(canvas);
    } else {
      _paintPhoto(canvas);
    }

    if (template.layout == FrameLayout.journal) {
      _paintJournal(canvas);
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

  void _paintPhoto(ui.Canvas canvas) {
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

    final border = template.photoBorder;
    if (border != null) {
      final stroke = referenceWidth * template.photoBorderWidth;
      canvas.drawRect(
        photoRect.inflate(stroke / 2),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = stroke
          ..isAntiAlias = true
          ..color = border,
      );
    }

    if (template.ornament == FrameOrnament.matLine) {
      _paintMatLine(canvas, matRect);
    }
  }

  void _paintCollage(ui.Canvas canvas) {
    for (final piece in _collage) {
      canvas.drawImageRect(
        photo,
        piece.source,
        piece.dest,
        ui.Paint()
          ..filterQuality = ui.FilterQuality.high
          ..isAntiAlias = true,
      );
    }
  }

  void _paintJournal(ui.Canvas canvas) {
    _headerLeft?.paint(canvas, _headerLeftOffset);
    _headerRight?.paint(canvas, _headerRightOffset);
    final rule = headerRule;
    if (rule != null) {
      canvas.drawRect(rule, ui.Paint()..color = accentColor);
    }
    _footerLeft?.paint(canvas, _footerLeftOffset);
    _footerRight?.paint(canvas, _footerRightOffset);
  }

  /// The whole photo. The frame shape never crops it.
  ui.Rect get _sourceRect =>
      ui.Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble());

  /// A soft copy of the photo, cropped to cover the page.
  ///
  /// The blur comes from 25 normal image draws with a Gaussian weight. A GPU
  /// image filter leaves a white page on some phone renderers, so the border
  /// uses no image filter. Each draw covers the page, so the border has no
  /// soft, transparent edge.
  void _paintBlurredPhoto(ui.Canvas canvas, ui.Rect page) {
    const weights = [1, 4, 6, 4, 1];
    const totalWeight = 256; // 16 × 16
    final step = referenceWidth * 0.06;
    final spread = step * 2;
    final cover = page.inflate(spread + 1);
    final source = ui.Size(photo.width.toDouble(), photo.height.toDouble());
    final sourceRect = _cropTo(cover.width / cover.height, source);
    final paint = ui.Paint()
      ..filterQuality = ui.FilterQuality.high
      ..isAntiAlias = true
      ..blendMode = ui.BlendMode.plus;
    canvas.save();
    canvas.clipRect(page);
    // A plain layer, with no filter: every phone renderer can draw it.
    canvas.saveLayer(page, ui.Paint());
    for (var row = 0; row < weights.length; row++) {
      for (var col = 0; col < weights.length; col++) {
        final weight = weights[col] * weights[row];
        final dx = (col - 2) * step;
        final dy = (row - 2) * step;
        canvas.drawImageRect(
          photo,
          sourceRect,
          cover.shift(ui.Offset(dx, dy)),
          paint
            ..color = ui.Color.fromARGB(
              (weight * 255 / totalWeight).round(),
              255,
              255,
              255,
            ),
        );
      }
    }
    canvas.restore();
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

  /// A crop around [cx], [cy] with the shape [target], for the collage. Each
  /// piece takes about [zoom] of the photo, so the four pieces show different
  /// parts of the scene and not four copies of the whole photo.
  ui.Rect _cropAround(double cx, double cy, double target, {double zoom = 1}) {
    final source = ui.Size(photo.width.toDouble(), photo.height.toDouble());
    if (source.width <= 0 || source.height <= 0) {
      return ui.Offset.zero & source;
    }
    late final double width;
    late final double height;
    if (source.width / source.height > target) {
      height = source.height * zoom;
      width = height * target;
    } else {
      width = source.width * zoom;
      height = width / target;
    }
    final left = (cx * source.width - width / 2).clamp(
      0.0,
      source.width - width,
    );
    final top = (cy * source.height - height / 2).clamp(
      0.0,
      source.height - height,
    );
    return ui.Rect.fromLTWH(left, top, width, height);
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
    _headerLeft?.dispose();
    _headerRight?.dispose();
    _footerLeft?.dispose();
    _footerRight?.dispose();
  }
}
