import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../services/device_name.dart';
import 'frame_caption.dart';
import 'frame_look.dart';
import 'frame_palette.dart';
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
    this.palette,
    this.aspect,
    this.look = FrameLook.none,
    this.referenceWidth = 1000,
  }) {
    _layout();
  }

  final FrameTemplate template;
  final FrameCaption caption;
  final ui.Image photo;

  /// The other photos of a multi-slot template such as Four. The first slot is
  /// always [photo]; a quad uses the next three in reading order. A null is an
  /// empty box, so a photo keeps the box the user chose.
  final List<ui.Image?> extraPhotos;

  /// A small, already blurred copy of [photo] for the blur paper. The editor
  /// makes one per photo and shares it, so the border costs one draw, not a
  /// filter on every paint. A null value uses a soft filter as a fallback.
  final ui.Image? blurPhoto;

  final CaptionAlignment? alignment;

  /// The frame paper: the template colour, a chosen colour, a blurred copy of
  /// the photo, or a colour taken from the photo.
  final FramePaper? paper;

  /// The colours of the photo, used by the adaptive paper and the Adaptive
  /// template. A null falls back to the template colour.
  final FramePalette? palette;

  /// Shape of the frame (width / height). Null keeps the template shape. The
  /// whole photo stays visible; the extra space uses the paper.
  final double? aspect;

  /// The user's caption placement and mark, on top of the template.
  final FrameLook look;

  final double referenceWidth;

  /// Counts frame layouts in a debug build, so a test can prove that an
  /// animation does not lay the whole frame out on every tick.
  static int debugLayouts = 0;

  /// The width / height of the frame these values paint, without keeping the
  /// composition. The editor uses it to give the preview exactly the space the
  /// art needs, so no blank band sits under the frame.
  static double aspectFor({
    required FrameTemplate template,
    required FrameCaption caption,
    required ui.Image photo,
    List<ui.Image?> extraPhotos = const [],
    CaptionAlignment? alignment,
    FramePaper? paper,
    FramePalette? palette,
    double? aspect,
    FrameLook look = FrameLook.none,
  }) {
    final probe = FrameComposition(
      template: template,
      caption: caption,
      photo: photo,
      extraPhotos: extraPhotos,
      alignment: alignment,
      paper: paper,
      palette: palette,
      aspect: aspect,
      look: look,
    );
    final value = probe.size.width / probe.size.height;
    probe.dispose();
    return value;
  }

  late final ui.Size size;

  /// The size of the laid out frame, before the chosen shape adds paper or
  /// shrinks the print. Every shape paints this same layout.
  late final ui.Size naturalSize;
  late final ui.Rect photoRect;

  /// The cell of each photo in a quad frame, in reading order.
  late final List<ui.Rect> cellRects;

  /// The cells of a quad frame in unit coordinates of the frame at [shape],
  /// so a preview can place a tap target over each photo while the shape
  /// moves. Empty for other layouts.
  List<ui.Rect> cellRectsForShape(double? shape) {
    if (template.layout != FrameLayout.quad) return const [];
    final fitted = fit(shape);
    if (fitted.size.width <= 0 || fitted.size.height <= 0) return const [];
    return [
      for (final cell in cellRects)
        ui.Rect.fromLTWH(
          (fitted.offset.dx + cell.left * fitted.scale) / fitted.size.width,
          (fitted.offset.dy + cell.top * fitted.scale) / fitted.size.height,
          cell.width * fitted.scale / fitted.size.width,
          cell.height * fitted.scale / fitted.size.height,
        ),
    ];
  }

  /// The full opening of the frame, before the photo shrinks into the mat.
  late final ui.Rect matRect;

  /// Scale and offset of the template inside the frame shape.
  late final double _contentScale;
  late final ui.Offset _contentOffset;

  ui.Rect? captionPanel;
  ui.Rect? captionRule;
  ui.Rect? headerRule;

  /// The dot of the caption mark, when the user asks for one.
  ui.Rect? captionDot;

  /// The five colour cells of the Adaptive template, in the foot strip.
  List<ui.Rect> paletteCells = const [];

  TextPainter? _headline;
  TextPainter? _detail;
  TextPainter? _date;
  TextPainter? _signature;
  TextPainter? _textBox;
  ui.Offset _headlineOffset = ui.Offset.zero;
  ui.Offset _detailOffset = ui.Offset.zero;
  ui.Offset _dateOffset = ui.Offset.zero;
  ui.Offset _signatureOffset = ui.Offset.zero;
  ui.Offset _textBoxOffset = ui.Offset.zero;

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

  /// True when the page colour comes from the photo.
  bool get useAdaptive => _paper?.adaptive ?? false;

  Color get paperColor => useAdaptive
      ? (palette?.paper ?? template.paper)
      : (_paper?.color ?? template.paper);

  /// True when the paper is the template's own colour, including a reset that
  /// stores that colour explicitly.
  bool get _isTemplateColour {
    if (useBlur || useAdaptive) return false;
    final chosen = _paper?.color;
    return chosen == null || chosen.toARGB32() == template.paper.toARGB32();
  }

  /// Dark paper gets light ink, so a custom frame colour stays readable. A
  /// blurred template can set its own ink; the default over a blur is light.
  Color get inkColor {
    if (useBlur) return template.blurInk ?? const Color(0xFFF7F2E8);
    if (useAdaptive) return _readableInk(paperColor);
    if (_isTemplateColour) return template.ink;
    return _readableInk(_paper!.color!);
  }

  Color get inkMutedColor {
    if (useBlur) return template.blurInkMuted ?? const Color(0xFFD8D0C2);
    if (useAdaptive) return _readableMuted(paperColor);
    if (_isTemplateColour) return template.inkMuted;
    return _readableMuted(_paper!.color!);
  }

  Color get accentColor {
    if (useBlur) return template.blurAccent ?? const Color(0xCCF7F2E8);
    if (useAdaptive) return inkMutedColor;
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

  /// The shape of the photo opening: always the shape of the photo, so the
  /// frame never removes part of it.
  double get _photoAspect =>
      photo.height <= 0 ? 1.0 : photo.width / photo.height;

  /// True when the caption sits on the photo rather than under it.
  bool get isOverlay =>
      (look.placement ?? template.captionPlacement) ==
      CaptionPlacement.overlayBottom;

  void _layout() {
    assert(() {
      debugLayouts += 1;
      return true;
    }());
    if (template.captionStyle != CaptionStyle.classic) {
      _layoutMuseum();
      return;
    }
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
    final marginFraction = (look.border ?? template.pageMargin).clamp(0.0, 0.4);
    final margin = width * marginFraction;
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
    _buildMuseumNotes(width, gridWidth);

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
    captionRule = ui.Rect.fromLTWH(margin, ruleY, gridWidth, width * 0.0016);

    var pageBottom = ruleY + width * 0.052;
    if (_signature != null || _textBox != null) {
      pageBottom =
          _museumNotes(width, margin, gridWidth, ruleY + width * 0.052) +
          width * 0.026;
    }
    _fitToFrame(ui.Size(width, pageBottom));
  }

  void _layoutStandard() {
    final width = referenceWidth;
    final bleed = template.bleedPhoto;
    final isOverlay = this.isOverlay;

    // The user's border sets the total paper around the photo. The template's
    // page margin and inner mat keep their share of that border, so every
    // design can be made wider or narrower without losing its look.
    final border = look.border;
    final baseBorder = defaultBorderFraction(template);
    final borderFactor = border == null
        ? 1.0
        : (baseBorder > 0 ? math.max(0.0, border / baseBorder) : 0.0);
    final marginFraction = (template.pageMargin * borderFactor).clamp(0.0, 0.4);
    final margin = width * marginFraction;
    final content = width - margin * 2;
    final inner = width * template.photoInner * borderFactor;
    final photoWidth = math.max(1.0, content - inner * 2);
    final photoHeight = photoWidth / _photoAspect;

    final textInsetFraction = bleed
        ? math.max(template.captionInset, marginFraction)
        : marginFraction;
    final textLeft = width * textInsetFraction;
    final textWidth = math.max(width * 0.3, width - textLeft * 2);
    final innerPad = isOverlay ? width * 0.052 : 0.0;

    matRect = ui.Rect.fromLTWH(
      margin,
      margin,
      content,
      photoHeight + inner * 2,
    );
    photoRect = ui.Rect.fromLTWH(
      margin + inner,
      margin + inner,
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
    final signatureHeight = _signature?.height ?? 0;
    final signatureGap = signatureHeight > 0
        ? width * template.lineGap * 1.6
        : 0.0;
    final textBoxHeight = _textBox == null
        ? 0.0
        : _textBox!.height + width * 0.028;
    final textBoxGap = textBoxHeight > 0 ? width * 0.022 : 0.0;
    final blockHeight =
        headlineHeight +
        headlineGap +
        detailHeight +
        dateGap +
        dateHeight +
        signatureGap +
        signatureHeight +
        textBoxGap +
        textBoxHeight;

    final blockTop = printBottom + width * template.captionGap;

    late final ui.Size naturalSize;
    if (isOverlay) {
      naturalSize = ui.Size(width, printBottom + margin);
      final overlayTop = math.max(
        innerPad,
        printBottom - innerPad - blockHeight,
      );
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
      _placeNotes(
        width,
        margin + innerPad,
        textWidth - innerPad * 2,
        overlayTop,
        blockHeight,
        dateGap,
      );
      _layoutMark(
        width,
        margin + innerPad,
        textWidth - innerPad * 2,
        overlayTop - width * 0.028,
      );
    } else {
      final trailingBase = bleed
          ? math.max(template.captionInset, marginFraction)
          : marginFraction;
      final bottomPad = width * trailingBase * template.captionTrailing;
      naturalSize = ui.Size(width, blockTop + blockHeight + bottomPad);
      _placeText(textLeft, blockTop, textWidth, headlineGap, dateGap);
      _placeNotes(width, textLeft, textWidth, blockTop, blockHeight, dateGap);
      _layoutMark(width, textLeft, textWidth, blockTop - width * 0.032);
    }

    _fitToFrame(naturalSize);
  }

  /// The museum presets: a wide mat and a small, exact label.
  ///
  /// The photo sits at the top of the page, inside the four margins, and the
  /// label is set in the bottom mat. The label is small on purpose: it names
  /// the photo, it does not compete with it.
  void _layoutMuseum() {
    final width = referenceWidth;
    var left = width * (template.marginLeft ?? template.pageMargin);
    var right = width * (template.marginRight ?? template.pageMargin);
    var top = width * (template.marginTop ?? template.pageMargin);
    final bottom = width * (template.marginBottom ?? template.pageMargin);
    var extraBand = 0.0;

    // A chosen border scales the three sides around the photo and keeps the
    // bottom margin of the label. The full-bleed Adaptive design starts at
    // zero, so its border is added on every side of the photo.
    final chosen = look.border;
    if (chosen != null) {
      final base = defaultBorderFraction(template);
      if (base > 0) {
        final factor = math.max(0.0, chosen / base);
        left *= factor;
        right *= factor;
        top *= factor;
      } else {
        final border = width * chosen.clamp(0.0, maxBorderFraction);
        left = border;
        right = border;
        top = border;
        extraBand = border;
      }
    }

    final photoWidth = math.max(1.0, width - left - right);
    final photoHeight = photoWidth / _photoAspect;

    matRect = ui.Rect.fromLTWH(left, top, photoWidth, photoHeight);
    photoRect = matRect;

    final matTop = photoRect.bottom;
    final textWidth = photoWidth;
    final parts = _museumParts();
    _museumBottom = 0;
    _buildMuseumNotes(width, textWidth);

    switch (template.captionStyle) {
      case CaptionStyle.mat:
        _museumMat(width, left, textWidth, matTop, bottom, parts);
      case CaptionStyle.placard:
        _museumPlacard(width, left, textWidth, matTop, parts);
      case CaptionStyle.tag:
        _museumTag(width, matTop, parts);
      case CaptionStyle.monograph:
        _museumMonograph(width, left, textWidth, matTop, parts);
      case CaptionStyle.loupe:
        _museumLoupe(width, left, textWidth, matTop, bottom, parts);
      case CaptionStyle.strip:
        _museumStrip(width, left, textWidth, matTop, parts);
      case CaptionStyle.glass:
        _museumGlass(width, left, textWidth, matTop, parts);
      case CaptionStyle.adaptive:
        _layoutAdaptive(
          width,
          left,
          textWidth,
          matTop + extraBand,
          bottom,
          parts,
        );
      case CaptionStyle.handwritten:
        _handwritten(width, left, textWidth, top, matTop);
      case CaptionStyle.classic:
        break;
    }

    // A signature or text box can need more room than the template's own
    // margin, so the page grows under the label instead of clipping it.
    final natural = math.max(
      matTop + extraBand + bottom,
      _museumBottom + width * 0.03,
    );
    _fitToFrame(ui.Size(width, natural));
  }

  /// The bottom of the museum label and its notes, in frame units. Zero when
  /// the notes fit in the template margin.
  double _museumBottom = 0;

  ui.TextAlign get _museumAlign => switch (captionAlignment) {
    CaptionAlignment.center => ui.TextAlign.center,
    CaptionAlignment.right => ui.TextAlign.right,
    CaptionAlignment.left => ui.TextAlign.left,
  };

  /// The signature and the text box of the museum presets. The signature keeps
  /// the app's italic serif; the text box uses the template's detail font.
  /// A handwritten template draws its own script signature, so only the text
  /// box is built here, and it writes in the hand of the caption.
  void _buildMuseumNotes(double width, double textWidth) {
    final handwritten = template.captionStyle == CaptionStyle.handwritten;
    final signature = caption.signature?.trim() ?? '';
    if (signature.isNotEmpty && !handwritten) {
      _signature = _painter(
        signature,
        TextStyle(
          fontFamily: 'InstrumentSerif',
          fontStyle: ui.FontStyle.italic,
          fontSize: width * 0.021,
          height: 1.15,
          color: inkMutedColor,
        ),
        textWidth,
        maxLines: 1,
        textAlign: _museumAlign,
      );
    }

    final note = caption.textBox?.trim() ?? '';
    if (note.isNotEmpty) {
      _textBox = _painter(
        note,
        _museumStyle(
          width,
          inkColor,
          family: handwritten ? template.headlineFont : template.detailFont,
          size: 0.0134,
          weight: 450,
          tracking: 0.01,
        ),
        textWidth - width * 0.024,
        maxLines: 4,
        textAlign: handwritten ? ui.TextAlign.left : _museumAlign,
      );
    }
  }

  /// The handwritten note: a pen caption in the top margin, just above the
  /// photo, and a script signature in the bottom margin, just below it. A
  /// null line shows the template's own words; a typed empty line clears it.
  void _handwritten(
    double width,
    double left,
    double textWidth,
    double top,
    double matTop,
  ) {
    final captionText = (caption.headline ?? template.defaultHeadline ?? '')
        .trim();
    if (captionText.isNotEmpty) {
      _headline = _painter(
        captionText,
        TextStyle(
          fontFamily: template.headlineFont,
          fontSize: width * template.headlineSize,
          height: 1.15,
          color: inkColor,
        ),
        textWidth,
        maxLines: 2,
        textAlign: ui.TextAlign.left,
      );
      final gap = width * 0.007;
      final y = math.max(width * 0.02, top - gap - _headline!.height);
      _headlineOffset = ui.Offset(left, y);
    }

    final signatureText = (caption.signature ?? template.defaultSignature ?? '')
        .trim();
    var signatureBottom = matTop;
    if (signatureText.isNotEmpty) {
      _signature = _painter(
        signatureText,
        TextStyle(
          fontFamily: template.detailFont,
          fontSize: width * template.detailSize,
          height: 1.0,
          color: inkColor,
        ),
        textWidth,
        maxLines: 1,
        textAlign: ui.TextAlign.left,
      );
      // The script sweeps a little past its box, so it is pulled back the
      // same width to sit right under the photo's right edge.
      final gap = width * 0.007;
      _signatureOffset = ui.Offset(
        left + math.max(0, textWidth - _signature!.width - width * 0.002),
        matTop + gap,
      );
      signatureBottom = _signatureOffset.dy + _signature!.height;
    }

    if (_textBox != null) {
      _museumBottom = _museumNotes(
        width,
        left,
        textWidth,
        signatureBottom + width * 0.01,
        placeSignature: false,
      );
    }
  }

  /// The height the signature and the text box need, including their gaps.
  double _museumNotesSpace(double width) {
    var space = 0.0;
    if (_signature != null) space += width * 0.016 + _signature!.height;
    if (_textBox != null) {
      space += width * 0.014 + _textBox!.height + width * 0.016;
    }
    return space;
  }

  /// Places the signature and the text box under the caption and returns the
  /// new bottom edge. The handwritten template places its own signature, so
  /// it passes [placeSignature] false and only sets the text box here.
  double _museumNotes(
    double width,
    double left,
    double textWidth,
    double y, {
    bool placeSignature = true,
  }) {
    final signature = _signature;
    if (signature != null && placeSignature) {
      y += width * 0.016;
      _signatureOffset = ui.Offset(
        _alignedX(left, textWidth, signature.width),
        y,
      );
      y += signature.height;
    }

    final box = _textBox;
    if (box != null) {
      y += width * 0.014;
      _textBoxOffset = ui.Offset(_alignedX(left, textWidth, box.width), y);
      y += box.height + width * 0.016;
    }
    return y;
  }

  /// The caption items of the museum presets: the camera and focal length, the
  /// exposure, and a date or a place.
  ({
    String camera,
    String exposure,
    String date,
    String all,
    List<String> items,
  })
  _museumParts() {
    final details = caption.details.trim();
    final items = details.isEmpty
        ? const <String>[]
        : details
              .split(' · ')
              .map((part) => part.trim())
              .where((part) => part.isNotEmpty)
              .toList();
    final camera = items.isEmpty ? '' : items.first;
    final focal = items.length > 1 ? items[1] : '';
    final exposure = items.length > 2 ? items.sublist(2).join(' · ') : '';
    final cameraLine = [
      camera,
      focal,
    ].where((part) => part.isNotEmpty).join(' · ');
    final date = (caption.dateLine ?? '').trim().isNotEmpty
        ? caption.dateLine!.trim()
        : [caption.year, caption.monthDay]
              .whereType<String>()
              .where((part) => part.trim().isNotEmpty)
              .join(' ');
    final place = (caption.headline ?? '').trim();
    return (
      camera: cameraLine,
      exposure: exposure,
      date: date.isNotEmpty ? date : place,
      all: details,
      items: items,
    );
  }

  /// A caption style of the museum presets. Every style uses tabular figures,
  /// so the numbers line up down the frame.
  TextStyle _museumStyle(
    double width,
    Color color, {
    required String family,
    required double size,
    required double weight,
    double tracking = 0,
  }) {
    final fontSize = width * size;
    return TextStyle(
      fontFamily: family,
      fontSize: fontSize,
      letterSpacing: fontSize * tracking,
      height: 1.4,
      color: color,
      fontWeight: _fontWeight(weight),
      fontVariations: [ui.FontVariation('wght', weight)],
      fontFeatures: const [ui.FontFeature.tabularFigures()],
    );
  }

  static FontWeight _fontWeight(double weight) =>
      FontWeight.values[((weight / 100).round() - 1).clamp(0, 8)];

  /// One line of mixed styles, for the presets that set the camera and the
  /// exposure in two fonts.
  TextPainter _museumRich(
    List<TextSpan> spans,
    double maxWidth, {
    ui.TextAlign align = ui.TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(children: spans),
      textAlign: align,
      textDirection: ui.TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    );
    painter.layout(maxWidth: maxWidth);
    return painter;
  }

  static double _baselineOf(TextPainter painter) =>
      painter.computeDistanceToActualBaseline(ui.TextBaseline.alphabetic);

  /// A centred title over one centred settings line, in the bottom mat.
  void _museumMat(
    double width,
    double left,
    double textWidth,
    double matTop,
    double bottom,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    final title = (caption.headline ?? '').trim();
    if (title.isNotEmpty) {
      _headline = _painter(
        title,
        _museumStyle(
          width,
          inkColor,
          family: template.headlineFont,
          size: template.headlineSize,
          weight: template.headlineWeight,
          tracking: template.headlineTracking,
        ),
        textWidth,
        maxLines: 2,
        textAlign: _museumAlign,
      );
    }
    if (parts.all.isNotEmpty) {
      _detail = _painter(
        parts.all,
        _museumStyle(
          width,
          inkMutedColor,
          family: template.detailFont,
          size: template.detailSize,
          weight: template.detailWeight,
          tracking: template.headlineTracking,
        ),
        textWidth,
        maxLines: 1,
        textAlign: _museumAlign,
      );
    }

    final headlineHeight = _headline?.height ?? 0;
    final detailHeight = _detail?.height ?? 0;
    final gap = headlineHeight > 0 && detailHeight > 0 ? width * 0.012 : 0.0;
    final block =
        headlineHeight + gap + detailHeight + _museumNotesSpace(width);
    var y = matTop + math.max(width * 0.02, (bottom - block) / 2);
    if (_headline != null) {
      _headlineOffset = ui.Offset(
        _alignedX(left, textWidth, _headline!.width),
        y,
      );
      y += headlineHeight + gap;
    }
    if (_detail != null) {
      _detailOffset = ui.Offset(_alignedX(left, textWidth, _detail!.width), y);
      y += detailHeight;
    }
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(width, left, textWidth, y);
    }
  }

  /// Three left-aligned lines, flush with the left edge of the photo.
  void _museumPlacard(
    double width,
    double left,
    double textWidth,
    double matTop,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    final primary = _museumStyle(
      width,
      inkColor,
      family: template.headlineFont,
      size: template.headlineSize,
      weight: template.headlineWeight,
      tracking: template.headlineTracking,
    );
    final secondary = _museumStyle(
      width,
      inkMutedColor,
      family: template.detailFont,
      size: template.detailSize,
      weight: template.detailWeight,
      tracking: 0.01,
    );

    var y = matTop + width * 0.032;
    final gap = width * 0.013;
    if (parts.camera.isNotEmpty) {
      _headline = _painter(
        parts.camera,
        primary,
        textWidth,
        maxLines: 1,
        textAlign: _museumAlign,
      );
      _headlineOffset = ui.Offset(
        _alignedX(left, textWidth, _headline!.width),
        y,
      );
      y += _headline!.height + gap;
    }
    if (parts.exposure.isNotEmpty) {
      _detail = _painter(
        parts.exposure,
        secondary,
        textWidth,
        maxLines: 1,
        textAlign: _museumAlign,
      );
      _detailOffset = ui.Offset(_alignedX(left, textWidth, _detail!.width), y);
      y += _detail!.height + gap;
    }
    if (parts.date.isNotEmpty) {
      _date = _painter(
        parts.date,
        secondary,
        textWidth,
        maxLines: 1,
        textAlign: _museumAlign,
      );
      _dateOffset = ui.Offset(_alignedX(left, textWidth, _date!.width), y);
      y += _date!.height;
    }
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(width, left, textWidth, y);
    }
  }

  /// Two left-aligned lines in the bottom margin: the camera name in sans,
  /// then every setting in mono. No rule, date or other mark.
  void _museumTag(
    double width,
    double matTop,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    if (parts.items.isEmpty) return;
    final inset = width * template.captionInset;
    final textWidth = math.max(width * 0.3, width - inset * 2);
    final title = parts.items.first;
    final settings = parts.items.skip(1).join(' · ');

    final primary = _museumStyle(
      width,
      inkColor,
      family: template.headlineFont,
      size: template.headlineSize,
      weight: template.headlineWeight,
      tracking: template.headlineTracking,
    ).copyWith(height: 1.25);
    final secondary = _museumStyle(
      width,
      inkMutedColor,
      family: template.detailFont,
      size: template.detailSize,
      weight: template.detailWeight,
      tracking: template.detailTracking,
    ).copyWith(height: 1.25);

    var y = matTop + width * template.captionGap;
    _headline = _painter(
      title,
      primary,
      textWidth,
      maxLines: 1,
      textAlign: _museumAlign,
    );
    _headlineOffset = ui.Offset(
      _alignedX(inset, textWidth, _headline!.width),
      y,
    );
    y += _headline!.height;
    if (settings.isNotEmpty) {
      y += width * template.lineGap;
      _detail = _painter(
        settings,
        secondary,
        textWidth,
        maxLines: 2,
        textAlign: _museumAlign,
      );
      _detailOffset = ui.Offset(_alignedX(inset, textWidth, _detail!.width), y);
      y += _detail!.height;
    }
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(width, inset, textWidth, y);
    }
  }

  /// A split row: the camera and lens on the left, the exposure on the right.
  /// A centre or right alignment puts the row in one line at that edge.
  void _museumMonograph(
    double width,
    double left,
    double textWidth,
    double matTop,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    final y = matTop + width * 0.045;
    final primary = _museumStyle(
      width,
      inkColor,
      family: template.headlineFont,
      size: template.headlineSize,
      weight: template.headlineWeight,
      tracking: template.headlineTracking,
    );
    final secondary = _museumStyle(
      width,
      inkMutedColor,
      family: template.detailFont,
      size: template.detailSize,
      weight: template.detailWeight,
      tracking: 0.02,
    );

    if (captionAlignment == CaptionAlignment.left) {
      if (parts.camera.isNotEmpty) {
        _headline = _painter(
          parts.camera.toUpperCase(),
          primary,
          textWidth * 0.62,
          maxLines: 1,
          textAlign: ui.TextAlign.left,
        );
        _headlineOffset = ui.Offset(left, y);
      }
      if (parts.exposure.isNotEmpty) {
        _detail = _painter(
          parts.exposure,
          secondary,
          textWidth * 0.36,
          maxLines: 1,
          textAlign: ui.TextAlign.right,
        );
        final baseline = _headline == null
            ? y + _baselineOf(_detail!)
            : y + _baselineOf(_headline!);
        _detailOffset = ui.Offset(
          left + textWidth - _detail!.width,
          baseline - _baselineOf(_detail!),
        );
      }
      final block = math.max(_headline?.height ?? 0, _detail?.height ?? 0);
      if (_signature != null || _textBox != null) {
        _museumBottom = _museumNotes(width, left, textWidth, y + block);
      }
      return;
    }

    final spans = <TextSpan>[];
    if (parts.camera.isNotEmpty) {
      spans.add(TextSpan(text: parts.camera.toUpperCase(), style: primary));
    }
    if (parts.exposure.isNotEmpty) {
      if (spans.isNotEmpty) {
        spans.add(TextSpan(text: '  ·  ', style: secondary));
      }
      spans.add(TextSpan(text: parts.exposure, style: secondary));
    }
    if (spans.isEmpty) {
      if (_signature != null || _textBox != null) {
        _museumBottom = _museumNotes(width, left, textWidth, y);
      }
      return;
    }
    _headline = _museumRich(spans, textWidth, align: _museumAlign);
    _headlineOffset = ui.Offset(
      _alignedX(left, textWidth, _headline!.width),
      y,
    );
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(
        width,
        left,
        textWidth,
        y + _headline!.height,
      );
    }
  }

  /// One centred line: the camera in bold, the exposure in regular.
  void _museumLoupe(
    double width,
    double left,
    double textWidth,
    double matTop,
    double bottom,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    final bold = _museumStyle(
      width,
      inkColor,
      family: template.headlineFont,
      size: template.headlineSize,
      weight: template.headlineWeight,
      tracking: template.headlineTracking,
    );
    final regular = _museumStyle(
      width,
      inkMutedColor,
      family: template.detailFont,
      size: template.detailSize,
      weight: template.detailWeight,
      tracking: template.headlineTracking,
    );
    final spans = <TextSpan>[];
    if (parts.camera.isNotEmpty) {
      spans.add(TextSpan(text: parts.camera.toUpperCase(), style: bold));
    }
    if (parts.exposure.isNotEmpty) {
      if (spans.isNotEmpty) {
        spans.add(TextSpan(text: '  ·  ', style: regular));
      }
      spans.add(TextSpan(text: parts.exposure.toUpperCase(), style: regular));
    }
    if (spans.isEmpty) return;

    _headline = _museumRich(spans, textWidth, align: _museumAlign);
    final block = _headline!.height + _museumNotesSpace(width);
    var y = matTop + math.max(width * 0.02, (bottom - block) / 2);
    _headlineOffset = ui.Offset(
      _alignedX(left, textWidth, _headline!.width),
      y,
    );
    y += _headline!.height;
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(width, left, textWidth, y);
    }
  }

  /// One tabular row with pipes between the items, under a hairline rule.
  void _museumStrip(
    double width,
    double left,
    double textWidth,
    double matTop,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    if (parts.items.isEmpty) return;

    final head = _museumStyle(
      width,
      inkColor,
      family: template.headlineFont,
      size: template.headlineSize,
      weight: template.headlineWeight,
      tracking: template.headlineTracking,
    );
    final rest = _museumStyle(
      width,
      inkMutedColor,
      family: template.detailFont,
      size: template.detailSize,
      weight: template.detailWeight,
      tracking: 0.02,
    );
    final spans = <TextSpan>[
      TextSpan(text: parts.items.first.toUpperCase(), style: head),
    ];
    if (parts.items.length > 1) {
      spans.add(TextSpan(text: '   |   ', style: rest));
      spans.add(TextSpan(text: parts.items.skip(1).join(' | '), style: rest));
    }

    final ruleY = matTop + width * 0.012;
    captionRule = ui.Rect.fromLTWH(
      left,
      ruleY,
      textWidth,
      width * template.stripRuleWidth,
    );
    _headline = _museumRich(spans, textWidth, align: _museumAlign);
    final y = ruleY + width * 0.016;
    _headlineOffset = ui.Offset(
      _alignedX(left, textWidth, _headline!.width),
      y,
    );
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(
        width,
        left,
        textWidth,
        y + _headline!.height,
      );
    }
  }

  /// A split row over the blurred photo: camera left, exposure right.
  void _museumGlass(
    double width,
    double left,
    double textWidth,
    double matTop,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    final y = matTop + width * 0.045;
    final primary = _museumStyle(
      width,
      inkColor,
      family: template.headlineFont,
      size: template.headlineSize,
      weight: template.headlineWeight,
      tracking: template.headlineTracking,
    );
    final secondary = _museumStyle(
      width,
      inkMutedColor,
      family: template.detailFont,
      size: template.detailSize,
      weight: template.detailWeight,
      tracking: 0.02,
    );

    if (captionAlignment == CaptionAlignment.left) {
      if (parts.camera.isNotEmpty) {
        _headline = _painter(
          parts.camera,
          primary,
          textWidth * 0.55,
          maxLines: 1,
          textAlign: ui.TextAlign.left,
        );
        _headlineOffset = ui.Offset(left, y);
      }
      if (parts.exposure.isNotEmpty) {
        _detail = _painter(
          parts.exposure,
          secondary,
          textWidth * 0.42,
          maxLines: 1,
          textAlign: ui.TextAlign.right,
        );
        final baseline = _headline == null
            ? y + _baselineOf(_detail!)
            : y + _baselineOf(_headline!);
        _detailOffset = ui.Offset(
          left + textWidth - _detail!.width,
          baseline - _baselineOf(_detail!),
        );
      }
      final block = math.max(_headline?.height ?? 0, _detail?.height ?? 0);
      if (_signature != null || _textBox != null) {
        _museumBottom = _museumNotes(width, left, textWidth, y + block);
      }
      return;
    }

    final spans = <TextSpan>[];
    if (parts.camera.isNotEmpty) {
      spans.add(TextSpan(text: parts.camera, style: primary));
    }
    if (parts.exposure.isNotEmpty) {
      if (spans.isNotEmpty) {
        spans.add(TextSpan(text: '  ·  ', style: secondary));
      }
      spans.add(TextSpan(text: parts.exposure, style: secondary));
    }
    if (spans.isEmpty) {
      if (_signature != null || _textBox != null) {
        _museumBottom = _museumNotes(width, left, textWidth, y);
      }
      return;
    }
    _headline = _museumRich(spans, textWidth, align: _museumAlign);
    _headlineOffset = ui.Offset(
      _alignedX(left, textWidth, _headline!.width),
      y,
    );
    if (_signature != null || _textBox != null) {
      _museumBottom = _museumNotes(
        width,
        left,
        textWidth,
        y + _headline!.height,
      );
    }
  }

  /// A full-bleed photo with one line and five photo colours at the foot.
  void _layoutAdaptive(
    double width,
    double left,
    double textWidth,
    double photoBottom,
    double band,
    ({
      String camera,
      String exposure,
      String date,
      String all,
      List<String> items,
    })
    parts,
  ) {
    final pad = width * 0.035;
    final cell = width * 0.026;
    final gap = width * 0.004;
    final swatches = cell * 5 + gap * 4;
    final maxText = math.max(width * 0.2, width - pad * 2 - swatches - gap);
    final line = parts.all.trim();
    if (line.isNotEmpty) {
      _headline = _painter(
        line.replaceAll(' · ', '   '),
        _museumStyle(
          width,
          inkColor,
          family: template.headlineFont,
          size: template.headlineSize,
          weight: template.headlineWeight,
          tracking: template.headlineTracking,
        ),
        maxText,
        maxLines: 1,
        textAlign: _museumAlign,
      );
      _headlineOffset = ui.Offset(
        _alignedX(pad, maxText, _headline!.width),
        photoBottom + (band - _headline!.height) / 2,
      );
    }

    final x = width - pad - swatches;
    final y = photoBottom + (band - cell) / 2;
    paletteCells = [
      for (var index = 0; index < 5; index++)
        ui.Rect.fromLTWH(x + index * (cell + gap), y, cell, cell),
    ];

    if (_signature != null || _textBox != null) {
      final after = _museumNotes(
        width,
        pad,
        width - pad * 2,
        photoBottom + band,
      );
      _museumBottom = math.max(photoBottom + band, after);
    }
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

  /// One sharp photo in a wide margin, with the phone name and the year above
  /// it and the date and weekday below it.
  void _layoutJournal() {
    final width = referenceWidth;
    final marginFraction = (look.border ?? template.pageMargin).clamp(0.0, 0.4);
    final side = width * marginFraction;
    final photoWidth = width - side * 2;
    final photoHeight = photoWidth / _photoAspect;
    final pageHeight = photoHeight / math.max(0.1, 1 - marginFraction * 2);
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

    final title = DeviceName.name;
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

    _buildMuseumNotes(width, photoWidth);
    var frameHeight = page.height;
    if (_signature != null || _textBox != null) {
      final after = _museumNotes(
        width,
        side,
        photoWidth,
        footerY + (_footerLeft?.height ?? 0) + width * 0.02,
      );
      frameHeight = math.max(frameHeight, after + side);
    }
    _fitToFrame(ui.Size(width, frameHeight));
  }

  /// Fits the template into the chosen frame shape. The whole photo stays
  /// visible: a taller frame gets paper above and below, and a shorter frame
  /// gets a smaller print with paper at the sides.
  void _fitToFrame(ui.Size natural) {
    naturalSize = natural;
    final fitted = fit(aspect);
    size = fitted.size;
    _contentScale = fitted.scale;
    _contentOffset = fitted.offset;
  }

  /// The frame size and the content transform of one shape.
  ///
  /// The layout inside the frame does not change with the shape, so a preview
  /// can tween the shape and only size, scale and move the painted frame. No
  /// text is laid out again.
  ({ui.Size size, double scale, ui.Offset offset}) fit(double? shape) {
    final target = shape;
    if (target == null || !target.isFinite || target <= 0) {
      return (size: naturalSize, scale: 1.0, offset: ui.Offset.zero);
    }

    final targetHeight = referenceWidth / target;
    if (targetHeight >= naturalSize.height) {
      return (
        size: ui.Size(referenceWidth, targetHeight),
        scale: 1.0,
        offset: ui.Offset(0, (targetHeight - naturalSize.height) / 2),
      );
    }

    final scale = targetHeight / naturalSize.height;
    return (
      size: ui.Size(referenceWidth, targetHeight),
      scale: scale,
      offset: ui.Offset((referenceWidth - referenceWidth * scale) / 2, 0),
    );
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

    // The two custom blocks: a signature line and a free text box. Both sit
    // under the caption, in the same measure, so the frame keeps one column.
    final signature = caption.signature?.trim() ?? '';
    if (signature.isNotEmpty) {
      _signature = _painter(
        signature,
        TextStyle(
          fontFamily: 'InstrumentSerif',
          fontStyle: ui.FontStyle.italic,
          fontSize: width * (template.headlineSize * 0.86),
          height: 1.15,
          color: inkMutedColor,
        ),
        maxWidth,
        maxLines: 1,
        textAlign: ui.TextAlign.left,
      );
    }

    final note = caption.textBox?.trim() ?? '';
    if (note.isNotEmpty) {
      _textBox = _painter(
        note,
        TextStyle(
          fontFamily: 'InstrumentSans',
          fontSize: width * (template.detailSize * 0.82).clamp(0.011, 0.015),
          height: 1.45,
          color: inkColor,
          fontVariations: const [ui.FontVariation('wght', 450)],
        ),
        maxWidth,
        maxLines: 4,
        textAlign: switch (captionAlignment) {
          CaptionAlignment.center => ui.TextAlign.center,
          CaptionAlignment.right => ui.TextAlign.right,
          CaptionAlignment.left => ui.TextAlign.left,
        },
      );
    }
  }

  /// Places the signature and the text box under the caption lines.
  void _placeNotes(
    double width,
    double left,
    double textWidth,
    double blockTop,
    double blockHeight,
    double dateGap,
  ) {
    final headline = _headline;
    final detail = _detail;
    final date = _date;
    var y = blockTop;
    if (headline != null) y += headline.height;
    if (headline != null && detail != null) y += width * template.lineGap;
    if (detail != null) y += detail.height + dateGap;
    if (date != null) y += date.height;

    final signature = _signature;
    if (signature != null) {
      y += width * template.lineGap * 1.6;
      _signatureOffset = ui.Offset(
        _alignedX(left, textWidth, signature.width),
        y,
      );
      y += signature.height;
    }

    final box = _textBox;
    if (box != null) {
      y += width * 0.022;
      _textBoxOffset = ui.Offset(_alignedX(left, textWidth, box.width), y);
    }
  }

  double _alignedX(double left, double textWidth, double painterWidth) {
    return switch (captionAlignment) {
      CaptionAlignment.center =>
        left + math.max(0, (textWidth - painterWidth) / 2),
      CaptionAlignment.right => left + math.max(0, textWidth - painterWidth),
      CaptionAlignment.left => left,
    };
  }

  /// Draws the mark above the caption: a dot and a short rule. `none` falls
  /// back to the mark the template draws, so a design keeps its own look.
  void _layoutMark(double width, double left, double textWidth, double y) {
    final mark = look.mark;
    if (mark == FrameMark.none) {
      if (template.ornament != FrameOrnament.ruleAboveCaption) return;
      captionRule = ui.Rect.fromLTWH(
        left,
        y,
        math.min(textWidth, width * 0.2),
        width * 0.0024,
      );
      return;
    }

    final ruleWidth = math.min(textWidth * 0.34, width * 0.2);
    final thickness = width * 0.0024;
    final dot = width * 0.009;
    switch (mark) {
      case FrameMark.none:
        return;
      case FrameMark.left:
        captionDot = ui.Rect.fromLTWH(left, y - dot * 0.3, dot, dot);
        captionRule = ui.Rect.fromLTWH(
          left + dot * 2,
          y + dot * 0.2,
          ruleWidth,
          thickness,
        );
      case FrameMark.right:
        captionRule = ui.Rect.fromLTWH(
          left + textWidth - ruleWidth - dot * 2,
          y + dot * 0.2,
          ruleWidth,
          thickness,
        );
        captionDot = ui.Rect.fromLTWH(
          left + textWidth - dot,
          y - dot * 0.3,
          dot,
          dot,
        );
      case FrameMark.centre:
        captionDot = ui.Rect.fromLTWH(
          left + textWidth / 2 - dot / 2,
          y - dot * 1.6,
          dot,
          dot,
        );
        captionRule = ui.Rect.fromLTWH(
          left + (textWidth - ruleWidth) / 2,
          y,
          ruleWidth,
          thickness,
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

  void paint(ui.Canvas canvas) => _paintFrame(
    canvas,
    pageSize: size,
    scale: _contentScale,
    offset: _contentOffset,
  );

  /// Paints the frame at [target] for one shape, from the layout the
  /// composition already has.
  ///
  /// The Shape animation calls this on every tick, so the photo and the text
  /// are only scaled and moved. Nothing is laid out again.
  void paintAt(ui.Canvas canvas, ui.Size target, double shape) {
    final fitted = fit(shape);
    canvas.save();
    canvas.scale(target.width / referenceWidth);
    _paintFrame(
      canvas,
      pageSize: fitted.size,
      scale: fitted.scale,
      offset: fitted.offset,
    );
    canvas.restore();
  }

  void _paintFrame(
    ui.Canvas canvas, {
    required ui.Size pageSize,
    required double scale,
    required ui.Offset offset,
  }) {
    final page = ui.Offset.zero & pageSize;
    canvas.drawRect(page, ui.Paint()..color = paperColor);

    if (useBlur) {
      _paintBlurredPhoto(canvas, page);
      // A tint over the blur keeps light ink readable on a bright photo.
      final tint = template.tint;
      if (tint != null && template.tintOpacity > 0) {
        canvas.drawRect(
          page,
          ui.Paint()..color = tint.withValues(alpha: template.tintOpacity),
        );
      }
    }

    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(scale);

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

    final dot = captionDot;
    if (dot != null) {
      canvas.drawOval(dot, ui.Paint()..color = accentColor);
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
    _signature?.paint(canvas, _signatureOffset);
    _textBox?.paint(canvas, _textBoxOffset);

    if (paletteCells.isNotEmpty) {
      final colours = palette?.swatches ?? FramePalette.fallback.swatches;
      for (var index = 0; index < paletteCells.length; index++) {
        final cell = paletteCells[index];
        final rounded = ui.RRect.fromRectAndRadius(
          cell,
          ui.Radius.circular(referenceWidth * 0.0072),
        );
        canvas.drawRRect(
          rounded,
          ui.Paint()..color = colours[index % colours.length],
        );
        canvas.drawRRect(
          rounded.deflate(referenceWidth * 0.0008),
          ui.Paint()
            ..style = ui.PaintingStyle.stroke
            ..strokeWidth = referenceWidth * 0.0009
            ..color = inkColor.withValues(alpha: 0.10),
        );
      }
    }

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
      final image = index < photos.length ? photos[index] : null;
      if (image == null) {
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
      final aspect = image.height <= 0 ? 1.0 : image.width / image.height;
      final target = _coverRect(cell, aspect);
      // Each box reads its own image in full. The first photo's source rect
      // would crop or squash the other three.
      final source = ui.Rect.fromLTWH(
        0,
        0,
        image.width.toDouble(),
        image.height.toDouble(),
      );
      canvas.save();
      canvas.clipRRect(rounded);
      canvas.drawImageRect(
        image,
        source,
        target,
        ui.Paint()
          ..filterQuality = ui.FilterQuality.high
          ..isAntiAlias = true,
      );
      canvas.restore();
    }
  }

  /// The photos the template shows, in reading order. A null keeps an empty
  /// box in its place.
  List<ui.Image?> get _slotPhotos {
    final wanted = template.slotCount;
    if (wanted <= 1) return [photo];
    final photos = <ui.Image?>[photo];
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
      final offset = referenceWidth * template.photoBorderOffset;
      final rect = template.photoBorderInside
          ? photoRect.deflate(stroke / 2)
          : photoRect.inflate(offset + stroke / 2);
      canvas.drawRect(
        rect,
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = stroke
          ..isAntiAlias = true
          ..color = border,
      );
    }

    // A hairline floated just outside the photo, as on a cut mat.
    final bevel = template.bevel;
    if (bevel != null) {
      final stroke = referenceWidth * template.bevelWidth;
      canvas.drawRect(
        photoRect.inflate(referenceWidth * template.bevelOffset),
        ui.Paint()
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = stroke
          ..isAntiAlias = true
          ..color = bevel,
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

  /// The part of the photo the opening shows: the whole photo, so the frame
  /// never removes part of it.
  ui.Rect get _sourceRect => _fullSourceRect;

  /// The whole photo, for the blur paper.
  ui.Rect get _fullSourceRect =>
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
    final strength = useBlur ? (_paper?.strength ?? 0.55) : 0.55;
    final radius = referenceWidth * 0.1 * strength.clamp(0.0, 1.0);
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
      _fullSourceRect,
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
    _signature?.dispose();
    _textBox?.dispose();
    _headerLeft?.dispose();
    _headerRight?.dispose();
    _footerLeft?.dispose();
    _footerRight?.dispose();
  }
}
