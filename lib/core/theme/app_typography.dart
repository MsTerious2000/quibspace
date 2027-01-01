import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static TextStyle mono({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double letterSpacing = 0.5,
    double? height,
  }) {
    return GoogleFonts.blinker(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextTheme buildTextTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final Color primary = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final Color foreground = isDark
        ? AppColors.foregroundPrimaryDark
        : AppColors.foregroundPrimaryLight;
    final Color secondary = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;

    return TextTheme(
      displayLarge: GoogleFonts.blinker(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        color: primary,
        letterSpacing: 0.8,
      ),
      displayMedium: GoogleFonts.blinker(
        fontSize: 30,
        fontWeight: FontWeight.w800,
        color: primary,
        letterSpacing: 0.8,
      ),
      displaySmall: GoogleFonts.blinker(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        color: primary,
        letterSpacing: 0.8,
      ),
      headlineLarge: GoogleFonts.blinker(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: 0.6,
      ),
      headlineMedium: GoogleFonts.blinker(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: 0.6,
      ),
      headlineSmall: GoogleFonts.blinker(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: 0.6,
      ),
      titleLarge: GoogleFonts.blinker(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: primary,
        letterSpacing: 0.4,
      ),
      titleMedium: GoogleFonts.blinker(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: primary,
        letterSpacing: 0.3,
      ),
      bodyLarge: GoogleFonts.blinker(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: foreground,
      ),
      bodyMedium: GoogleFonts.blinker(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: secondary,
      ),
      bodySmall: GoogleFonts.blinker(
        fontSize: 10,
        fontWeight: FontWeight.w400,
        color: secondary,
      ),
      titleSmall: GoogleFonts.blinker(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: foreground,
        letterSpacing: 0.2,
      ),
      labelLarge: GoogleFonts.blinker(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: foreground,
        letterSpacing: 0.2,
      ),
      labelMedium: GoogleFonts.blinker(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: secondary,
        letterSpacing: 0.2,
      ),
      labelSmall: GoogleFonts.blinker(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: secondary,
        letterSpacing: 0.2,
      ),
    );
  }
}
