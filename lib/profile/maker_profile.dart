/// One project on the maker page: a name, a short line and the link.
class MakerProject {
  const MakerProject({
    required this.name,
    required this.note,
    required this.kind,
    required this.url,
    this.now = false,
  });

  final String name;
  final String note;

  /// The tools or the platform, set as a small label under the note.
  final String kind;

  final String url;

  /// True for the project that is in progress now.
  final bool now;
}

/// The facts behind the maker page. The page reads this file, so the words and
/// the links live in one place and not in the middle of the layout.
abstract final class MakerProfile {
  static const name = 'Moh23rd';
  static const tagline = 'I build pretty much anything fun.';

  /// The photos on the card. One fades into the next on its own, so the page
  /// is never the same twice. The card falls back to a monogram if a file does
  /// not load, so the layout never breaks on a bad build.
  static const portraits = [
    // A low horizon, so the card keeps the tree and the glow.
    MakerPortrait(asset: 'assets/profile/shot-1.jpg', focusY: 0.55),
    MakerPortrait(asset: 'assets/profile/shot-2.jpg'),
    // The cars sit low in frame; a small lift keeps them in the card.
    MakerPortrait(asset: 'assets/profile/shot-3.jpg', focusY: 0.2),
    MakerPortrait(asset: 'assets/profile/shot-4.jpg'),
    MakerPortrait(asset: 'assets/profile/shot-5.jpg'),
    MakerPortrait(asset: 'assets/profile/shot-6.jpg'),
  ];

  static const email = 'mohrd9685@gmail.com';
  static const github = 'https://github.com/Moh23rd';
  static const x = 'https://x.com/Moh23rd';
  static const pexels = 'https://www.pexels.com/@MOH23rd-2154063191';
  static const allProjects = 'https://github.com/Moh23rd?tab=repositories';

  static const about = [
    'I build pretty much anything fun.',
    'Right now I am building EXIFolio, the app you are in: a paper frame for '
        'the story behind a photo.',
    'Away from the keyboard I take photos, play soccer and read.',
  ];

  static const facts = [
    ('NOW', 'EXIFolio, a paper frame for photos'),
    ('OFF THE CLOCK', 'Photography, soccer and reading'),
  ];

  static const projects = [
    MakerProject(
      name: 'Sixfold',
      note: 'A pocket arcade of six offline puzzles.',
      kind: 'JAVASCRIPT · PWA',
      url: 'https://github.com/Moh23rd/Sixfold',
    ),
    MakerProject(
      name: 'Melo',
      note: 'A local music player that keeps the library on your device.',
      kind: 'HTML · PWA',
      url: 'https://github.com/Moh23rd/Melo',
    ),
    MakerProject(
      name: 'EXIFolio',
      note:
          'The paper frame you are in now. It reads the camera data and '
          'sets the story in print.',
      kind: 'FLUTTER · ANDROID',
      url: 'https://github.com/Moh23rd/EXIFolio',
      now: true,
    ),
  ];

  static const links = [
    MakerLink(label: 'GitHub', value: '@Moh23rd', glyph: 'GH', url: github),
    MakerLink(label: 'X', value: '@Moh23rd', glyph: 'X', url: x),
    MakerLink(
      label: 'Pexels',
      value: '@MOH23rd-2154063191',
      glyph: 'PX',
      url: pexels,
    ),
  ];
}

/// One photo on the maker card: the file and the part to keep in frame.
class MakerPortrait {
  const MakerPortrait({required this.asset, this.focusY = 0});

  final String asset;

  /// Where the card sits on the photo, from -1 (top) to 1 (bottom). A tall
  /// photo loses a little at the edge, so this keeps the subject in view.
  final double focusY;
}

/// A social link or the email address.
class MakerLink {
  const MakerLink({
    required this.label,
    required this.value,
    required this.glyph,
    required this.url,
  });

  final String label;
  final String value;

  /// The two or one letters in the small tile: GH, X, @.
  final String glyph;

  final String url;
}
