import 'package:material_ui/material_ui.dart';

/// Colours of the app shell. The frame templates carry their own palette.
abstract final class AppColors {
  static const paper = Color(0xFFF2ECE1);
  static const surface = Color(0xFFFBF7EF);
  static const ink = Color(0xFF26221C);
  static const inkSoft = Color(0xFF837B6D);
  static const hairline = Color(0xFFDCD3C2);
}

abstract final class AppFonts {
  static const serif = 'InstrumentSerif';
  static const sans = 'InstrumentSans';
}

abstract final class AppText {
  static const wordmark = TextStyle(
    fontFamily: AppFonts.serif,
    fontStyle: FontStyle.italic,
    fontSize: 22,
    color: AppColors.ink,
  );

  static const display = TextStyle(
    fontFamily: AppFonts.serif,
    fontSize: 40,
    height: 1.1,
    letterSpacing: -0.2,
    color: AppColors.ink,
  );

  static const title = TextStyle(
    fontFamily: AppFonts.serif,
    fontSize: 24,
    height: 1.15,
    color: AppColors.ink,
  );

  static const body = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 15,
    height: 1.55,
    color: AppColors.inkSoft,
  );

  static const label = TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: 10.5,
    letterSpacing: 1.6,
    fontWeight: FontWeight.w500,
    color: AppColors.inkSoft,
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
    color: AppColors.ink,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    fontFamily: AppFonts.sans,
    scaffoldBackgroundColor: AppColors.paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.ink,
      brightness: Brightness.light,
      surface: AppColors.paper,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: const Color(0x0F26221C),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: TextStyle(
        fontFamily: AppFonts.sans,
        fontSize: 13.5,
        color: AppColors.surface,
      ),
      actionTextColor: Color(0xFFE8D9B8),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
