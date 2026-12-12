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
    this.extraPhotos = const [],
    this.blurPhoto,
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

  /// The other photos of a multi-slot template such as Four. The first slot is
  /// always [photo]; a quad uses the next three in reading order.
  final List<ui.Image> extraPhotos;

  /// A small, already blurred copy of [photo] for the blur paper. The editor
  /// makes one per photo and shares it, so the border costs one draw, not a
  /// filter on every paint. A null value uses a soft filter as a fallback.
  final ui.Image? blurPhoto;

  final CaptionAlignment? alignment;

  /// The frame paper: the template colour, a chosen colour, or a blurred copy
  /// of the photo.
  final FramePaper? paper;

  /// Shape of the frame (width / height). Null keeps the template shape. The
  /// whole photo stays visible; the extra space uses the paper.
  final double? aspect;

  final double referenceWidth;

  /// The width / height of the frame these values paint, without keeping the
  /// composition. The editor uses it to give the preview exactly the space the
  /// art needs, so no blank band sits under the frame.
  static double aspectFor({
    required FrameTemplate template,
    required FrameCaption caption,
    required ui.Image photo,
    List<ui.Image> extraPhotos = const [],
    CaptionAlignment? alignment,
    FramePaper? paper,
    double? aspect,
  }) {
    final probe = FrameComposition(
      template: template,
      caption: caption,
      photo: photo,
      extraPhotos: extraPhotos,
      alignment: alignment,
      paper: paper,
      aspect: aspect,
    );
    final value = probe.size.width / probe.size.height;
    probe.dispose();
    return value;
  }

  late final ui.Size size;
  late final ui.Rect photoRect;

  /// The cell of each photo in a quad frame, in reading order.
  late final List<ui.Rect> cellRects;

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
      case FrameLayout.quad:
        _layoutQuad();
        return;
      case FrameLayout.journal:
        _layoutJournal();
        return;
      case FrameLayout.standard:
        _layoutStandard();
        return;
    }
  }

  /// Four photos in a two by two grid, with the camera and the lens under it
  /// and a hairline rule at the foot.
  void _layoutQuad() {
    final width = referenceWidth;
    final margin = width * template.pageMargin;
    final gap = width * template.gridGap;
    final gridWidth = width - margin * 2;
    final cellWidth = (gridWidth - gap) / 2;
    final cellHeight = cellWidth / template.cellAspect;
    final gridTop = margin;

    cellRects = [
      for (var row = 0; row < 2; row++)
        for (var column = 0; column < 2; column++)
          ui.Rect.fromLTWH(
            margin + column * (cellWidth + gap),
            gridTop + row * (cellHeight + gap),
            cellWidth,
            cellHeight,
          ),
    ];

    // The first photo owns the space a single-photo template would use, so a
    // quad can share one preview image with the rest of the app.
    photoRect = cellRects.first;
    matRect = cellRects.first;

    final camera = caption.details.split(' · ').first.trim();
    final lens = caption.details.split(' · ').skip(1).join(' · ').trim();
    if (camera.isNotEmpty) {
      _headline = _painter(
        camera,
        _sansStyle(width, inkColor, weight: 600),
        gridWidth,
        maxLines: 1,
        textAlign: ui.TextAlign.left,
      );
    }
    if (lens.isNotEmpty) {
      _detail = _painter(
        lens,
        _sansStyle(width, inkColor, weight: 400),
        gridWidth,
        maxLines: 2,
        textAlign: ui.TextAlign.left,
      );
    }

    final headlineHeight = _headline?.height ?? 0;
    final lensHeight = _detail?.height ?? 0;
    final blockTop =
        gridTop + cellHeight * 2 + gap + width * template.captionGap;
    _headlineOffset = ui.Offset(margin, blockTop);
    _detailOffset = ui.Offset(
      margin,
      blockTop + headlineHeight + width * template.lineGap,
    );

    final blockBottom =
        blockTop +
        headlineHeight +
        (lensHeight > 0 ? width * template.lineGap + lensHeight : 0);
    final ruleY = blockBottom + width * 0.026;
    captionRule = ui.Rect.fromLTWH(
      margin,
      ruleY,
      gridWidth,
      width * 0.0016,
    );

    _fitToFrame(ui.Size(width, ruleY + width * 0.052));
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

    if (template.layout == FrameLayout.quad) {
      _paintQuad(canvas);
    } else {
      _paintPhoto(canvas);

      if (template.layout == FrameLayout.journal) {
        _paintJournal(canvas);
      }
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

  /// The photos of a quad frame. Each one fills its cell and is cropped at the
  /// centre. A cell with no photo keeps a quiet tile, so the grid still reads
  /// while the user adds the next photo.
  void _paintQuad(ui.Canvas canvas) {
    final photos = _slotPhotos;
    final radius = referenceWidth * template.photoRadius;
    for (var index = 0; index < cellRects.length; index++) {
      final cell = cellRects[index];
      final rounded = ui.RRect.fromRectAndRadius(
        cell,
        ui.Radius.circular(radius),
      );
      if (index >= photos.length) {
        // An empty slot: a quiet veil, a thin edge and a plus. It reads as a
        // place for a photo, not as a blurred photo.
        canvas.drawRRect(
          rounded,
          ui.Paint()..color = inkColor.withValues(alpha: 0.09),
        );
        canvas.drawRRect(
          rounded.deflate(referenceWidth * 0.0012),
          ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = referenceWidth * 0.0016
            ..color = inkColor.withValues(alpha: 0.26),
        );
        final arm = cell.width * 0.042;
        final centre = cell.center;
        final stroke = ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = referenceWidth * 0.0022
          ..strokeCap = ui.StrokeCap.round
          ..color = inkColor.withValues(alpha: 0.38);
        canvas.drawLine(
          centre.translate(-arm, 0),
          centre.translate(arm, 0),
          stroke,
        );
        canvas.drawLine(
          centre.translate(0, -arm),
          centre.translate(0, arm),
          stroke,
        );
        continue;
      }
      final image = photos[index];
      final aspect = image.height <= 0 ? 1.0 : image.width / image.height;
      canvas.save();
      canvas.clipRRect(rounded);
      canvas.drawImageRect(
        image,
        ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        _coverRect(cell, aspect),
        ui.Paint()
          ..filterQuality = ui.FilterQuality.high
          ..isAntiAlias = true,
      );
      canvas.restore();
    }
  }

  /// The photos the template shows, in reading order.
  List<ui.Image> get _slotPhotos {
    final wanted = template.slotCount;
    if (wanted <= 1) return [photo];
    final photos = <ui.Image>[photo];
    for (final image in extraPhotos) {
      if (photos.length >= wanted) break;
      photos.add(image);
    }
    return photos;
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

  /// The soft photo paper, cropped to cover the page.
  ///
  /// The normal path draws one small image that was blurred once when the
  /// photo was opened. It is smooth at any size and costs one draw. If a
  /// caller has no backdrop, a real Gaussian filter is used on the photo, so
  /// the paper stays soft rather than showing hard copies of the photo.
  void _paintBlurredPhoto(ui.Canvas canvas, ui.Rect page) {
    final blurred = blurPhoto;
    canvas.save();
    canvas.clipRect(page);
    if (blurred != null && blurred.width > 0 && blurred.height > 0) {
      canvas.drawImageRect(
        blurred,
        ui.Rect.fromLTWH(
          0,
          0,
          blurred.width.toDouble(),
          blurred.height.toDouble(),
        ),
        _coverRect(page, blurred.width / blurred.height),
        ui.Paint()
          ..filterQuality = ui.FilterQuality.medium
          ..isAntiAlias = true,
      );
      canvas.restore();
      return;
    }

    // Fallback: one real blur layer. The photo is drawn past the page edge, so
    // the border has no soft, transparent edge of its own.
    final radius = referenceWidth * 0.055;
    final bleed = radius * 2.5;
    final bounds = page.inflate(bleed);
    final photoAspect = photo.height <= 0 ? 1.0 : photo.width / photo.height;
    canvas.saveLayer(
      bounds,
      ui.Paint()
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: radius,
          sigmaY: radius,
          tileMode: ui.TileMode.clamp,
        ),
    );
    canvas.drawImageRect(
      photo,
      _sourceRect,
      _coverRect(bounds, photoAspect),
      ui.Paint()
        ..filterQuality = ui.FilterQuality.high
        ..isAntiAlias = true,
    );
    canvas.restore();
    canvas.restore();
  }

  /// A rectangle with [aspect] that covers [box] completely. One side runs
  /// past the box edge; that side is clipped away. The corners of the page
  /// always hold the photo, never paper.
  ui.Rect _coverRect(ui.Rect box, double aspect) {
    if (!aspect.isFinite || aspect <= 0) return box;
    if (box.width / box.height > aspect) {
      // The box is wider than the image: match the width.
      return ui.Rect.fromCenter(
        center: box.center,
        width: box.width,
        height: box.width / aspect,
      );
    }
    // The box is taller than the image: match the height.
    return ui.Rect.fromCenter(
      center: box.center,
      width: box.height * aspect,
      height: box.height,
    );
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
