import 'package:flutter/painting.dart';

/// Where the caption block sits in the frame.
enum CaptionPlacement { belowPhoto, overlayBottom }

/// Horizontal alignment of the caption lines.
enum CaptionAlignment { left, center, right }

/// A frame design. All sizes are fractions of the frame width, so one template
/// renders the same at preview size and at export size.
///
/// To add a design, make one more `const FrameTemplate` and add it to
/// `frameTemplates` in `templates.dart`. Nothing else changes: the composer
/// lays out any template from these values.
class FrameTemplate {
  const FrameTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.paper,
    required this.ink,
    required this.inkMuted,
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
    this.headlineItalic = true,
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

  final bool headlineItalic;
}
