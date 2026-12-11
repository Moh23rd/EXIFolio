import 'package:material_ui/material_ui.dart';

import 'app_corners.dart';
import 'app_palette.dart';
import 'theme_style.dart';

abstract final class AppFonts {
  static const serif = 'InstrumentSerif';
  static const sans = 'InstrumentSans';
}

/// Type styles. They carry no colour: every screen sets the colour from the
/// current [AppPalette], so the same styles work in light and dark mode.
abstract final class AppText {
  static const wordmark = TextStyle(
    fontFamily: AppFonts.serif,
    fontStyle: FontStyle.italic,
    fontSize: 22,
  );

  static const display = TextStyle(
    fontFamily: AppFonts.serif,
    fontSize: 40,
    height: 1.1,
    letterSpacing: -0.2,
  );

  static const title = TextStyle(
    fontFamily: AppFonts.serif,
    fontSize: 24,
    height: 1.15,
  );

  static const body = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 15,
    height: 1.55,
  );

  static const label = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 10.5,
    letterSpacing: 1.6,
    fontWeight: FontWeight.w500,
  );

  static const button = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 12.5,
    letterSpacing: 1.5,
    fontWeight: FontWeight.w500,
  );

  static const value = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 13.5,
    height: 1.4,
  );
}

/// Builds the shell theme.
///
/// [style] picks the warm paper look or the pure black and white look.
/// [screenRadius] is the corner radius of the phone display, in logical
/// pixels; the mono style turns its curves at the same rate.
ThemeData buildAppTheme(
  Brightness brightness, {
  ThemeStyle style = ThemeStyle.paper,
  double screenRadius = 24,
}) {
  final dark = brightness == Brightness.dark;
  final palette = switch (style) {
    ThemeStyle.paper => dark ? AppPalette.dark : AppPalette.light,
    ThemeStyle.mono => dark ? AppPalette.monoDark : AppPalette.monoLight,
  };
  final corners = style == ThemeStyle.paper
      ? AppCorners.paper
      : AppCorners(
          radius: screenRadius.clamp(20, 30),
          continuous: true,
        );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppFonts.sans,
    scaffoldBackgroundColor: palette.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.ink,
      brightness: brightness,
      surface: palette.paper,
    ),
    extensions: [palette, corners],
    splashFactory: NoSplash.splashFactory,
    highlightColor: palette.ink.withValues(alpha: 0.06),
    dividerTheme: DividerThemeData(color: palette.hairline, thickness: 1),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.ink,
      selectionColor: palette.ink.withValues(alpha: 0.18),
      selectionHandleColor: palette.ink,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.ink,
      contentTextStyle: TextStyle(
        fontFamily: AppFonts.sans,
        fontSize: 13.5,
        color: palette.paper,
      ),
      actionTextColor: palette.paper,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
