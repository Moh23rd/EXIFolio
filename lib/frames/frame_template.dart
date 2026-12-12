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
    this.headerTitle,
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

  /// Side margin of the caption when [bleedPhoto] is true.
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

  /// Fixed title in the journal header, for example `One Day, One Frame`.
  final String? headerTitle;

  /// How many photos the template shows: four for a quad, one otherwise.
  int get slotCount => layout == FrameLayout.quad ? 4 : 1;

  /// True when the caption position buttons change this template. The split,
  /// journal and quad layouts set their own caption positions.
  bool get usesCaptionAlignment =>
      layout == FrameLayout.standard && !splitCaption;
}
