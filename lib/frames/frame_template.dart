import 'package:flutter/painting.dart';

import 'frame_paper.dart';

/// Where the caption block sits in the frame.
enum CaptionPlacement { belowPhoto, overlayBottom }

/// Horizontal alignment of the caption lines.
enum CaptionAlignment { left, center, right }

/// The structural mark a template draws around the photo.
///
/// These are shapes, not settings: a mat line or a short rule above the
/// caption. They are what makes one template look unlike another, even with the
/// same photo and text.
enum FrameOrnament {
  /// No mark. The photo edge is the only frame.
  none,

  /// A thin line around the mat opening, as on a mounted print.
  matLine,

  /// A short rule above the caption block.
  ruleAboveCaption,
}

/// How the caption block is set.
///
/// The museum presets use their own settings: a small, exact label in the
/// bottom mat, with the fonts and the line order of the design.
enum CaptionStyle {
  /// The headline, the settings and the date, in the template's own order.
  classic,

  /// A centred title over one centred settings line.
  mat,

  /// Three left-aligned lines: camera and focal, exposure, date or place.
  placard,

  /// Two left-aligned lines: the camera name in sans, then the settings in
  /// mono.
  tag,

  /// A split row: camera and lens left, exposure right.
  monograph,

  /// One centred line: the camera in bold, the exposure in regular.
  loupe,

  /// One tabular row with pipes between the items.
  strip,

  /// A split row over a blurred photo: camera left, exposure right.
  glass,

  /// A full-bleed photo and one row in a colour strip at the foot.
  adaptive,

  /// A handwritten caption in the top margin above the photo and a script
  /// signature in the bottom margin below it.
  handwritten,
}

/// The layout family of a template.
enum FrameLayout {
  /// One photo and an optional caption.
  standard,

  /// One photo with a header and a footer in a wide margin.
  journal,

  /// Four photos in a two by two grid, with the caption under it.
  quad,
}

/// A frame design. All sizes are fractions of the frame width, so one template
/// renders the same at preview size and at export size.
///
/// To add a design, make one more `const FrameTemplate` and add it to
/// `frameTemplates` in `templates.dart`. Most designs need only these values.
class FrameTemplate {
  const FrameTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.paper,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.pageMargin,
    required this.captionGap,
    required this.captionTrailing,
    required this.captionPlacement,
    required this.captionAlignment,
    required this.headlineSize,
    required this.detailSize,
    required this.dateSize,
    required this.detailTracking,
    required this.dateTracking,
    required this.lineGap,
    required this.photoRadius,
    this.gridGap = 0.022,
    this.cellAspect = 0.75,
    this.photoInner = 0,
    this.captionInset = 0,
    this.ornament = FrameOrnament.none,
    this.bleedPhoto = false,
    this.headlineItalic = true,
    this.layout = FrameLayout.standard,
    this.splitCaption = false,
    this.showDate = true,
    this.defaultPaper,
    this.blurInk,
    this.blurInkMuted,
    this.blurAccent,
    this.photoBorder,
    this.photoBorderWidth = 0.0024,
    this.photoBorderOffset = 0,
    this.photoBorderInside = false,
    this.captionStyle = CaptionStyle.classic,
    this.marginTop,
    this.marginLeft,
    this.marginRight,
    this.marginBottom,
    this.headlineFont = 'InstrumentSerif',
    this.detailFont = 'InstrumentSans',
    this.headlineWeight = 400,
    this.detailWeight = 500,
    this.headlineTracking = 0,
    this.headlineUppercase = false,
    this.detailUppercase = false,
    this.bevel,
    this.bevelOffset = 0.0028,
    this.bevelWidth = 0.0009,
    this.stripRule,
    this.stripRuleWidth = 0.00046,
    this.tint,
    this.tintOpacity = 0,
    this.defaultHeadline,
    this.defaultSignature,
  });

  final String id;
  final String name;
  final String description;

  /// Page colour: the paper the photo sits on.
  final Color paper;

  /// Colour of the headline and the settings line.
  final Color ink;

  /// Colour of the date line.
  final Color inkMuted;

  /// Small marks: the mat line and the caption rule.
  final Color accent;

  /// Page margin on every side, as a fraction of the frame width.
  final double pageMargin;

  /// Space between the photo and the caption block.
  final double captionGap;

  /// Extra paper below the caption, as a multiple of [pageMargin].
  final double captionTrailing;

  final CaptionPlacement captionPlacement;
  final CaptionAlignment captionAlignment;

  /// Serif headline size.
  final double headlineSize;

  /// Sans settings line size.
  final double detailSize;

  /// Sans date line size.
  final double dateSize;

  /// Letter spacing of the settings line, in ems.
  final double detailTracking;

  /// Letter spacing of the date line, in ems.
  final double dateTracking;

  /// Space between the headline and the settings line.
  final double lineGap;

  /// Corner radius of the photo, as a fraction of the frame width.
  final double photoRadius;

  /// Space between the four photos of a quad frame, as a fraction of the
  /// frame width.
  final double gridGap;

  /// Shape of one cell of a quad frame (width / height).
  final double cellAspect;

  /// Extra paper between the page margin and the photo, as a fraction of the
  /// frame width. A gallery mat uses this to show a border around the print.
  final double photoInner;

  /// Side margin of the caption when [bleedPhoto] is true, and the side inset
  /// of the [CaptionStyle.tag] label.
  final double captionInset;

  final FrameOrnament ornament;

  /// The photo runs to the page edge, with no paper border at the top or sides.
  final bool bleedPhoto;

  final bool headlineItalic;

  /// The layout family. The standard layout has one photo and a caption. The
  /// journal adds a header and a footer in a wide margin.
  final FrameLayout layout;

  /// Draws the camera part of the settings on the left and the rest on the
  /// right, with the date under the right part. Used by Phone and Haze.
  final bool splitCaption;

  /// Shows the date in a split caption. Haze hides it.
  final bool showDate;

  /// The paper a template starts with. A blur here shows the design with a
  /// blurred photo border before the user picks a paper.
  final FramePaper? defaultPaper;

  /// Ink over a blurred photo. The default is light.
  final Color? blurInk;

  final Color? blurInkMuted;

  final Color? blurAccent;

  /// A thin line just outside the photo. Phone and Haze use a light line.
  final Color? photoBorder;

  /// Width of [photoBorder], as a fraction of the frame width.
  final double photoBorderWidth;

  /// Space between the photo edge and [photoBorder], as a fraction of the
  /// frame width. A mounted print uses this to float the hairline off the
  /// photo.
  final double photoBorderOffset;

  /// Draws [photoBorder] just inside the photo edge instead of outside it.
  final bool photoBorderInside;

  /// How the caption block is set. The museum presets use their own styles.
  final CaptionStyle captionStyle;

  /// Page margins of the museum presets, as fractions of the frame width. A
  /// null falls back to [pageMargin].
  final double? marginTop;
  final double? marginLeft;
  final double? marginRight;
  final double? marginBottom;

  /// Font of the primary caption line.
  final String headlineFont;

  /// Font of the secondary caption lines.
  final String detailFont;

  /// Weight of the primary caption line, from 100 to 900.
  final double headlineWeight;

  /// Weight of the secondary caption lines, from 100 to 900.
  final double detailWeight;

  /// Letter spacing of the primary line, in ems.
  final double headlineTracking;

  /// Sets the primary line in capitals.
  final bool headlineUppercase;

  /// Sets the secondary lines in capitals.
  final bool detailUppercase;

  /// A hairline just outside the photo, as on a cut mat.
  final Color? bevel;

  /// Space between the photo edge and [bevel], as a fraction of the width.
  final double bevelOffset;

  /// Width of [bevel], as a fraction of the frame width.
  final double bevelWidth;

  /// A rule between the photo and the bottom strip.
  final Color? stripRule;

  /// Width of [stripRule], as a fraction of the frame width.
  final double stripRuleWidth;

  /// A colour laid over the blurred paper, so light ink stays readable.
  final Color? tint;

  /// Opacity of [tint], from 0 to 1.
  final double tintOpacity;

  /// The caption a handwritten template writes when the photo has no headline
  /// and the user has not typed one. A null shows nothing.
  final String? defaultHeadline;

  /// The signature a handwritten template writes when the user has not typed
  /// one. A null shows nothing.
  final String? defaultSignature;

  /// How many photos the template shows: four for a quad, one otherwise.
  int get slotCount => layout == FrameLayout.quad ? 4 : 1;

  /// True when the caption position buttons change this template. The split,
  /// journal and quad layouts set their own caption positions.
  bool get usesCaptionAlignment =>
      layout == FrameLayout.standard &&
      !splitCaption &&
      captionStyle == CaptionStyle.classic;
}
