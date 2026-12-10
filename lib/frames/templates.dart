import 'package:flutter/painting.dart';

import 'frame_template.dart';

/// A card of warm paper with a short rule over the caption. The quiet default.
const paperTemplate = FrameTemplate(
  id: 'paper',
  name: 'Paper',
  description: 'Warm paper card, short rule, serif place line.',
  paper: Color(0xFFF6F1E7),
  ink: Color(0xFF2A2620),
  inkMuted: Color(0xFF8B8375),
  accent: Color(0xFF9A8E7C),
  pageMargin: 0.072,
  captionGap: 0.05,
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
  ornament: FrameOrnament.ruleAboveCaption,
  headlineItalic: true,
);

/// A mounted print: white board, a narrow mat opening cut with a hairline, and
/// a centred museum label under it.
const galleryTemplate = FrameTemplate(
  id: 'gallery',
  name: 'Gallery',
  description: 'White mount board, cut mat line, centred label.',
  paper: Color(0xFFFFFFFF),
  ink: Color(0xFF211E1A),
  inkMuted: Color(0xFF8A8479),
  accent: Color(0xFFBDB7AB),
  pageMargin: 0.095,
  captionGap: 0.055,
  captionTrailing: 0.7,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.center,
  headlineSize: 0.042,
  detailSize: 0.013,
  dateSize: 0.0125,
  detailTracking: 0.14,
  dateTracking: 0.14,
  lineGap: 0.016,
  photoRadius: 0,
  photoInner: 0.03,
  ornament: FrameOrnament.matLine,
  headlineItalic: false,
);

/// The instant print: a small border and a deep lip of paper under the photo
/// for the handwriting.
const polaroidTemplate = FrameTemplate(
  id: 'polaroid',
  name: 'Polaroid',
  description: 'Instant print with a deep bottom lip.',
  paper: Color(0xFFF8F3E9),
  ink: Color(0xFF2C2720),
  inkMuted: Color(0xFF8C8375),
  accent: Color(0xFFB4A791),
  pageMargin: 0.055,
  captionGap: 0.075,
  captionTrailing: 2.15,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.058,
  detailSize: 0.014,
  dateSize: 0.013,
  detailTracking: 0.06,
  dateTracking: 0.06,
  lineGap: 0.02,
  photoRadius: 0,
  headlineItalic: true,
);

/// The small instant square: even narrow borders, rounded photo edge and one
/// small centred line at the foot of the print.
const instaxTemplate = FrameTemplate(
  id: 'instax',
  name: 'Instax',
  description: 'Small square print, even border, rounded photo edge.',
  paper: Color(0xFFFFFFFF),
  ink: Color(0xFF262220),
  inkMuted: Color(0xFF8B8375),
  accent: Color(0xFFC9C2B4),
  pageMargin: 0.042,
  captionGap: 0.03,
  captionTrailing: 0.55,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.center,
  headlineSize: 0.03,
  detailSize: 0.0105,
  dateSize: 0.0105,
  detailTracking: 0.17,
  dateTracking: 0.17,
  lineGap: 0.012,
  photoRadius: 0.012,
  photoInner: 0.014,
  headlineItalic: false,
);

/// The magazine page: the photo runs to the paper edge, and the caption sits in
/// the white space under it with a rule across the measure.
const editorialTemplate = FrameTemplate(
  id: 'editorial',
  name: 'Editorial',
  description: 'Edge-to-edge photo, rule and wide serif caption.',
  paper: Color(0xFFF3EDE1),
  ink: Color(0xFF211E1A),
  inkMuted: Color(0xFF847B6C),
  accent: Color(0xFF211E1A),
  pageMargin: 0.07,
  captionGap: 0.055,
  captionTrailing: 1.35,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.06,
  detailSize: 0.0135,
  dateSize: 0.0125,
  detailTracking: 0.16,
  dateTracking: 0.16,
  lineGap: 0.022,
  photoRadius: 0,
  captionInset: 0.075,
  ornament: FrameOrnament.ruleAboveCaption,
  bleedPhoto: true,
  headlineItalic: false,
);

/// The film rebate: black stock, amber sprocket holes above and below the
/// frame, and tiny tracked type in the margin.
const filmTemplate = FrameTemplate(
  id: 'film',
  name: 'Film',
  description: 'Black rebate, amber sprocket holes, tiny tracked type.',
  paper: Color(0xFF15130F),
  ink: Color(0xFFF2EADA),
  inkMuted: Color(0xFF9E9484),
  accent: Color(0xFFC8935A),
  pageMargin: 0.035,
  captionGap: 0.032,
  captionTrailing: 1.3,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.032,
  detailSize: 0.011,
  dateSize: 0.0105,
  detailTracking: 0.22,
  dateTracking: 0.22,
  lineGap: 0.012,
  photoRadius: 0.002,
  ornament: FrameOrnament.sprockets,
  headlineItalic: true,
);

/// Every template the editor can show.
const frameTemplates = <FrameTemplate>[
  paperTemplate,
  galleryTemplate,
  polaroidTemplate,
  instaxTemplate,
  editorialTemplate,
  filmTemplate,
];

/// A short line about a saved colour for the frame picker.
const frameColorPresets = <Color>[
  Color(0xFFF6F1E7),
  Color(0xFFFFFFFF),
  Color(0xFFF3EDE1),
  Color(0xFFEDE3CF),
  Color(0xFF1B1815),
  Color(0xFF243036),
  Color(0xFF6E2C2C),
  Color(0xFF2F4636),
  Color(0xFFD9C7A7),
  Color(0xFFE7D3C2),
];
