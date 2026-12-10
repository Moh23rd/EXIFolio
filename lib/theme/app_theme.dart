import 'package:material_ui/material_ui.dart';

import 'app_palette.dart';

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

ThemeData buildAppTheme(Brightness brightness) {
  final palette = brightness == Brightness.dark
      ? AppPalette.dark
      : AppPalette.light;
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
    extensions: [palette],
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
      actionTextColor: const Color(0xFFE8D9B8),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
