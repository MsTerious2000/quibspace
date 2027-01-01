import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static final ThemeData lightTheme = _buildTheme(Brightness.light);
  static final ThemeData darkTheme = _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    final Color primary = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;

    final RoundedRectangleBorder buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(5),
    );
    final TextStyle buttonText = GoogleFonts.blinker(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.6,
    );

    final ColorScheme scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
        ).copyWith(
          primary: primary,
          onPrimary: isDark
              ? AppColors.onPrimaryDark
              : AppColors.onPrimaryLight,
          primaryContainer: isDark
              ? AppColors.primaryContainerDark
              : AppColors.primaryContainerLight,
          onPrimaryContainer: isDark
              ? AppColors.foregroundPrimaryDark
              : AppColors.foregroundPrimaryLight,
          secondary: isDark
              ? AppColors.secondaryDark
              : AppColors.secondaryLight,
          onSecondary: isDark
              ? AppColors.onPrimaryDark
              : AppColors.onPrimaryLight,
          tertiary: isDark ? AppColors.tertiaryDark : AppColors.tertiaryLight,
          onTertiary: isDark
              ? AppColors.onPrimaryDark
              : AppColors.onTertiaryLight,
          surface: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          onSurface: isDark
              ? AppColors.foregroundPrimaryDark
              : AppColors.foregroundPrimaryLight,
          onSurfaceVariant: isDark
              ? AppColors.foregroundSecondaryDark
              : AppColors.foregroundSecondaryLight,
          surfaceContainerHighest: isDark
              ? AppColors.surfaceElevatedDark
              : AppColors.surfaceElevatedLight,
          outline: isDark ? AppColors.borderDark : AppColors.borderLight,
          outlineVariant: isDark ? AppColors.borderDark : AppColors.borderLight,
          error: isDark ? AppColors.errorDark : AppColors.errorLight,
          onError: isDark ? AppColors.onErrorDark : AppColors.onErrorLight,
        );

    final TextTheme textTheme = AppTypography.buildTextTheme(brightness);

    return ThemeData(
      fontFamily: GoogleFonts.blinker().fontFamily,
      appBarTheme: AppBarThemeData(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        foregroundColor: isDark
            ? AppColors.foregroundPrimaryDark
            : AppColors.foregroundPrimaryLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleTextStyle: GoogleFonts.blinker(
          fontSize: 25,
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
          color: isDark
              ? AppColors.foregroundPrimaryDark
              : AppColors.foregroundPrimaryLight,
        ),
      ),
      brightness: brightness,
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        selectedItemColor: isDark
            ? AppColors.primaryDark
            : AppColors.primaryLight,
        unselectedItemColor: isDark
            ? AppColors.foregroundSecondaryDark
            : AppColors.foregroundSecondaryLight,
        selectedLabelStyle: GoogleFonts.blinker(
          color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        unselectedLabelStyle: GoogleFonts.blinker(
          color: isDark
              ? AppColors.foregroundSecondaryDark
              : AppColors.foregroundSecondaryLight,
          fontWeight: FontWeight.w500,
          fontSize: 12,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: isDark ? 1.2 : 1,
          ),
        ),
      ),
      colorScheme: scheme,
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: isDark
              ? AppColors.onPrimaryDark
              : AppColors.onPrimaryLight,
          shape: buttonShape,
          textStyle: buttonText,
          minimumSize: const Size(64, 44),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: isDark
              ? AppColors.onPrimaryDark
              : AppColors.onPrimaryLight,
          shape: buttonShape,
          textStyle: buttonText,
          minimumSize: const Size(64, 44),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: isDark
            ? AppColors.onPrimaryDark
            : AppColors.onPrimaryLight,
        // shape: buttonShape,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      ),
      listTileTheme: ListTileThemeData(
        dense: true,
        tileColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leadingAndTrailingTextStyle: TextStyle(
          color: isDark
              ? AppColors.foregroundPrimaryDark
              : AppColors.foregroundPrimaryLight,
        ),
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodyMedium,
        shape: buttonShape,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary, width: 1.5),
          shape: buttonShape,
          textStyle: buttonText,
          minimumSize: const Size(64, 44),
        ),
      ),
      scaffoldBackgroundColor: isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      snackBarTheme: SnackBarThemeData(
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        actionTextColor: scheme.inversePrimary,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: primary,
        unselectedLabelColor: isDark
            ? AppColors.foregroundSecondaryDark
            : AppColors.foregroundSecondaryLight,
        indicatorColor: primary,
        labelStyle: GoogleFonts.blinker(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
        unselectedLabelStyle: GoogleFonts.blinker(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          letterSpacing: 0.3,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      textTheme: textTheme,
      useMaterial3: true,
    );
  }
}
