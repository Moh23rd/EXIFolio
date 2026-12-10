import 'package:flutter/painting.dart';

import 'frame_template.dart';

/// The starting template: warm paper, a serif place line and a quiet,
/// letter-spaced sans caption under the photo.
const paperTemplate = FrameTemplate(
  id: 'paper',
  name: 'Paper',
  description: 'Warm paper border, serif place, quiet sans caption.',
  paper: Color(0xFFF6F1E7),
  ink: Color(0xFF2A2620),
  inkMuted: Color(0xFF8B8375),
  pageMargin: 0.072,
  captionGap: 0.045,
  captionTrailing: 1.05,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.046,
  detailSize: 0.0155,
  dateSize: 0.0145,
  detailTracking: 0.09,
  dateTracking: 0.09,
  lineGap: 0.018,
  photoRadius: 0,
  headlineItalic: true,
);

/// Every template the editor can show.
const frameTemplates = <FrameTemplate>[paperTemplate];
