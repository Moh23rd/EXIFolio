import 'package:material_ui/material_ui.dart';

import 'app_corners.dart';
import 'app_palette.dart';

abstract final class AppFonts {
  /// The app chrome uses Plus Jakarta Sans: a geometric face with round joints
  /// and a wide set of weights. The frame templates keep their own fonts.
  static const ui = 'PlusJakartaSans';
}

/// Type styles. They carry no colour: every screen sets the colour from the
/// current [AppPalette], so the same styles work in light and dark mode.
///
/// The scale has three separated steps and little in between: a display line
/// near 44, body text at 15, and labels at 10. The gap between the steps is
/// what makes the page read as a poster first and a tool second.
///
/// The font is a variable font, so each style states its weight twice: as a
/// [FontWeight] and as the `wght` axis. Use [weight] to change a weight.
abstract final class AppText {
  static const wordmark = TextStyle(
    fontFamily: AppFonts.ui,
    fontStyle: FontStyle.italic,
    fontSize: 22,
    height: 1.1,
    letterSpacing: -0.4,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  static const display = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 44,
    height: 0.98,
    letterSpacing: -1.5,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('wght', 500)],
  );

  static const title = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 26,
    height: 1.08,
    letterSpacing: -0.7,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  static const body = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 15,
    height: 1.55,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// A section name or a bar eyebrow. One size for every uppercase label in
  /// the app, so nothing drifts by half a point from screen to screen.
  static const label = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 10,
    height: 1.2,
    letterSpacing: 1.6,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// A field label: smaller than [label], for a name under a value.
  static const micro = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 9,
    height: 1.2,
    letterSpacing: 1.4,
    fontWeight: FontWeight.w600,
    fontVariations: [FontVariation('wght', 600)],
  );

  /// A quiet explanation under a control.
  static const note = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 13.5,
    height: 1.5,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  static const button = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 11,
    height: 1.2,
    letterSpacing: 1.4,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 700)],
  );

  static const value = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 13.5,
    height: 1.4,
    fontWeight: FontWeight.w400,
    fontVariations: [FontVariation('wght', 400)],
  );

  /// The same size as [value], for a number or a name that must stand out.
  static const valueStrong = TextStyle(
    fontFamily: AppFonts.ui,
    fontSize: 13.5,
    height: 1.4,
    fontWeight: FontWeight.w500,
    fontVariations: [FontVariation('wght', 500)],
  );

  /// Changes the weight of a style on the variable font.
  static TextStyle weight(TextStyle style, double wght) {
    return style.copyWith(
      fontWeight: FontWeight.values[(wght ~/ 100 - 1).clamp(0, 8)],
      fontVariations: [FontVariation('wght', wght)],
    );
  }
}

/// Builds the shell theme: black and white, continuous corners.
///
/// [screenRadius] is the corner radius of the phone display, in logical
/// pixels; the shell turns its curves at the same rate.
ThemeData buildAppTheme(Brightness brightness, {double screenRadius = 24}) {
  final dark = brightness == Brightness.dark;
  final palette = dark ? AppPalette.monoDark : AppPalette.monoLight;
  final corners = AppCorners(radius: screenRadius.clamp(20, 30));
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: AppFonts.ui,
    scaffoldBackgroundColor: palette.paper,
    // The shell has one ink and one paper, in both themes. The seed alone
    // gives a tinted primary (a black seed carries a red hue), which showed on
    // text buttons; the primary is set here to the ink itself.
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.ink,
      brightness: brightness,
      primary: palette.ink,
      onPrimary: palette.paper,
      secondary: palette.inkSoft,
      surface: palette.paper,
    ),
    extensions: [palette, corners],
    splashFactory: NoSplash.splashFactory,
    highlightColor: palette.ink.withValues(alpha: 0.06),
    dividerTheme: DividerThemeData(color: palette.hairline, thickness: 1),
    // The one spot of colour in the shell marks every wait: the update
    // download, the update check and a busy action.
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppPalette.marker,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: palette.ink,
      selectionColor: palette.ink.withValues(alpha: 0.18),
      selectionHandleColor: palette.ink,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.ink,
      contentTextStyle: TextStyle(
        fontFamily: AppFonts.ui,
        fontSize: 13.5,
        color: palette.paper,
      ),
      actionTextColor: palette.paper,
      behavior: SnackBarBehavior.floating,
    ),
  );
}
