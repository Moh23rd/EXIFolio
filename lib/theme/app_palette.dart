import 'package:material_ui/material_ui.dart';

/// The colours of the app shell, for the light and the dark theme.
///
/// The frame templates carry their own paper colours; this palette styles the
/// screens around the frame. [soft] is a quiet fill for a control that must
/// look tappable without a border.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.paper,
    required this.surface,
    required this.soft,
    required this.ink,
    required this.inkSoft,
    required this.hairline,
    required this.shadow,
  });

  static const light = AppPalette(
    paper: Color(0xFFF2ECE1),
    surface: Color(0xFFFBF7EF),
    soft: Color(0xFFF0E7D7),
    ink: Color(0xFF26221C),
    inkSoft: Color(0xFF6B6458),
    hairline: Color(0xFFDCD3C2),
    shadow: Color(0xFF2A2620),
  );

  static const dark = AppPalette(
    paper: Color(0xFF15130F),
    surface: Color(0xFF1C1813),
    soft: Color(0xFF231E18),
    ink: Color(0xFFF2EADC),
    inkSoft: Color(0xFFA79C8A),
    hairline: Color(0xFF3A342A),
    shadow: Color(0xFF000000),
  );

  /// Pure black and white, no warm tint.
  static const monoLight = AppPalette(
    paper: Color(0xFFFFFFFF),
    surface: Color(0xFFF7F7F7),
    soft: Color(0xFFEFEFEF),
    ink: Color(0xFF000000),
    inkSoft: Color(0xFF666666),
    hairline: Color(0xFFE3E3E3),
    shadow: Color(0xFF000000),
  );

  static const monoDark = AppPalette(
    paper: Color(0xFF000000),
    surface: Color(0xFF0B0B0B),
    soft: Color(0xFF1C1C1C),
    ink: Color(0xFFFFFFFF),
    inkSoft: Color(0xFF9A9A9A),
    hairline: Color(0xFF262626),
    shadow: Color(0xFF000000),
  );

  final Color paper;
  final Color surface;

  /// A quiet fill for unselected chips and buttons: no outline, but clearly
  /// a surface that can be pressed.
  final Color soft;

  final Color ink;
  final Color inkSoft;
  final Color hairline;
  final Color shadow;

  bool get isDark => paper.computeLuminance() < 0.2;

  @override
  AppPalette copyWith({
    Color? paper,
    Color? surface,
    Color? soft,
    Color? ink,
    Color? inkSoft,
    Color? hairline,
    Color? shadow,
  }) {
    return AppPalette(
      paper: paper ?? this.paper,
      surface: surface ?? this.surface,
      soft: soft ?? this.soft,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      hairline: hairline ?? this.hairline,
      shadow: shadow ?? this.shadow,
    );
  }

  @override
  AppPalette lerp(covariant AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      paper: Color.lerp(paper, other.paper, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  /// The shell palette for the current theme.
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}
