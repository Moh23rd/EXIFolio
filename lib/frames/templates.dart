import 'package:flutter/painting.dart';

import 'frame_paper.dart';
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

/// The phone camera look: a near full-frame print, a thin light edge, and a
/// dark band with the camera on the left and the settings and date on the
/// right.
const phoneTemplate = FrameTemplate(
  id: 'phone',
  name: 'Phone',
  description: 'Near full frame, dark band, camera and settings.',
  paper: Color(0xFF302C29),
  ink: Color(0xFFF6F1E8),
  inkMuted: Color(0xFFD8D0C4),
  accent: Color(0xFFEDE6DA),
  pageMargin: 0.008,
  captionGap: 0.018,
  captionTrailing: 1.15,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.03,
  detailSize: 0.02,
  dateSize: 0.018,
  detailTracking: 0.04,
  dateTracking: 0.06,
  lineGap: 0.012,
  photoRadius: 0,
  captionInset: 0.035,
  splitCaption: true,
  photoBorder: Color(0xFFF3EDE2),
  photoBorderWidth: 0.002,
  bleedPhoto: true,
);

/// The soft border: a blurred copy of the photo around a sharp print, a white
/// hairline, and the camera and settings in split lines.
const hazeTemplate = FrameTemplate(
  id: 'haze',
  name: 'Haze',
  description: 'Blurred border, hairline print edge, split caption.',
  paper: Color(0xFFD9D2C8),
  ink: Color(0xFF2A2620),
  inkMuted: Color(0xFF6F675C),
  accent: Color(0xFFFFFFFF),
  pageMargin: 0.062,
  captionGap: 0.026,
  captionTrailing: 0.75,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.03,
  detailSize: 0.02,
  dateSize: 0.018,
  detailTracking: 0.04,
  dateTracking: 0.06,
  lineGap: 0.012,
  photoRadius: 0,
  photoInner: 0.006,
  captionInset: 0.062,
  splitCaption: true,
  showDate: false,
  defaultPaper: FramePaper.blur(),
  blurInk: Color(0xFF2A2620),
  blurInkMuted: Color(0xFF6F675C),
  blurAccent: Color(0xFFFFFFFF),
  photoBorder: Color(0xFFFFFFFF),
  photoBorderWidth: 0.0024,
);

/// The contact sheet: four crops of the photo on warm paper, with the date and
/// the settings below.
const collageTemplate = FrameTemplate(
  id: 'collage',
  name: 'Collage',
  description: 'Four crops on warm paper, date and settings.',
  paper: Color(0xFFF3F0E4),
  ink: Color(0xFF1F1D1A),
  inkMuted: Color(0xFF5E5A52),
  accent: Color(0xFF1F1D1A),
  pageMargin: 0.125,
  captionGap: 0.032,
  captionTrailing: 0.7,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.026,
  detailSize: 0.018,
  dateSize: 0.0125,
  detailTracking: 0.02,
  dateTracking: 0.04,
  lineGap: 0.012,
  photoRadius: 0,
  layout: FrameLayout.collage,
);

/// The daily page: one sharp photo in a wide blurred margin, with a title and
/// the year at the top and the date and weekday at the foot.
const journalTemplate = FrameTemplate(
  id: 'journal',
  name: 'One Day',
  description: 'Wide blur margin, header and footer, one photo.',
  paper: Color(0xFF6A645B),
  ink: Color(0xFFF7F2E8),
  inkMuted: Color(0xFFD8D0C2),
  accent: Color(0xFFF7F2E8),
  pageMargin: 0.18,
  captionGap: 0.03,
  captionTrailing: 0.6,
  captionPlacement: CaptionPlacement.belowPhoto,
  captionAlignment: CaptionAlignment.left,
  headlineSize: 0.028,
  detailSize: 0.012,
  dateSize: 0.012,
  detailTracking: 0.04,
  dateTracking: 0.04,
  lineGap: 0.012,
  photoRadius: 0,
  layout: FrameLayout.journal,
  defaultPaper: FramePaper.blur(),
  blurInk: Color(0xFFF7F2E8),
  blurInkMuted: Color(0xFFD8D0C2),
  blurAccent: Color(0xCCF7F2E8),
  headerTitle: 'One Day, One Frame',
);

/// Every template the editor can show.
const frameTemplates = <FrameTemplate>[
  paperTemplate,
  galleryTemplate,
  polaroidTemplate,
  instaxTemplate,
  editorialTemplate,
  phoneTemplate,
  hazeTemplate,
  collageTemplate,
  journalTemplate,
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
