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

/// A bright white museum mat, caption centred like a gallery label.
const galleryTemplate = FrameTemplate(
  id: 'gallery',
  name: 'Gallery',
  description: 'White mat, centred label, no rounding.',
  paper: Color(0xFFFFFFFF),
  ink: Color(0xFF211E1A),
  inkMuted: Color(0xFF8A8479),
  pageMargin: 0.085,
  captionGap: 0.05,
  captionTrailing: 0.8,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.center,
  headlineSize: 0.05,
  detailSize: 0.0145,
  dateSize: 0.0135,
  detailTracking: 0.12,
  dateTracking: 0.12,
  lineGap: 0.02,
  photoRadius: 0,
  headlineItalic: false,
);

/// The instant print: cream paper and a deep bottom lip for the caption.
const polaroidTemplate = FrameTemplate(
  id: 'polaroid',
  name: 'Polaroid',
  description: 'Cream instant paper with a deep bottom lip.',
  paper: Color(0xFFF8F3E9),
  ink: Color(0xFF2C2720),
  inkMuted: Color(0xFF8C8375),
  pageMargin: 0.06,
  captionGap: 0.075,
  captionTrailing: 0.9,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.052,
  detailSize: 0.014,
  dateSize: 0.013,
  detailTracking: 0.08,
  dateTracking: 0.08,
  lineGap: 0.02,
  photoRadius: 0,
  headlineItalic: true,
);

/// The small instant square: a narrow border and a small centred line.
const instaxTemplate = FrameTemplate(
  id: 'instax',
  name: 'Instax',
  description: 'Bright white square, narrow border, small centred line.',
  paper: Color(0xFFFFFFFF),
  ink: Color(0xFF262220),
  inkMuted: Color(0xFF8B8375),
  pageMargin: 0.05,
  captionGap: 0.035,
  captionTrailing: 1.2,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.center,
  headlineSize: 0.036,
  detailSize: 0.0115,
  dateSize: 0.011,
  detailTracking: 0.1,
  dateTracking: 0.1,
  lineGap: 0.014,
  photoRadius: 0,
  headlineItalic: true,
);

/// The magazine card: big serif place line, wide tracked meta, generous mat.
const editorialTemplate = FrameTemplate(
  id: 'editorial',
  name: 'Editorial',
  description: 'Ivory card, large serif place, wide tracked meta.',
  paper: Color(0xFFF3EDE1),
  ink: Color(0xFF211E1A),
  inkMuted: Color(0xFF847B6C),
  pageMargin: 0.078,
  captionGap: 0.06,
  captionTrailing: 1.5,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.062,
  detailSize: 0.0135,
  dateSize: 0.0125,
  detailTracking: 0.16,
  dateTracking: 0.16,
  lineGap: 0.024,
  photoRadius: 0,
  headlineItalic: false,
);

/// The film rebate: near-black paper, thin edge, tiny wide-tracked type.
const filmTemplate = FrameTemplate(
  id: 'film',
  name: 'Film',
  description: 'Black film border with fine tracked type.',
  paper: Color(0xFF15130F),
  ink: Color(0xFFF2EADA),
  inkMuted: Color(0xFF9E9484),
  pageMargin: 0.032,
  captionGap: 0.026,
  captionTrailing: 0.9,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.034,
  detailSize: 0.0115,
  dateSize: 0.0105,
  detailTracking: 0.2,
  dateTracking: 0.2,
  lineGap: 0.012,
  photoRadius: 0.004,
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
