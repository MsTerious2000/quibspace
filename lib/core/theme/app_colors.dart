import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const Color white = Color(0xFFFFFFFF);

  // Light theme: teal-cyan accents with neutral, readable surfaces.
  static const Color primaryLight = Color(0xFF087F8C);
  static const Color onPrimaryLight = Color(0xFFFFFFFF);
  static const Color primaryContainerLight = Color(0xFFC8F3F7);
  static const Color secondaryLight = Color(0xFF4F767C);
  static const Color tertiaryLight = Color(0xFF00A9C2);
  static const Color onTertiaryLight = Color(0xFF15343A);
  static const Color backgroundLight = Color(0xFFF4FAFB);
  static const Color foregroundPrimaryLight = Color(0xFF15343A);
  static const Color foregroundSecondaryLight = Color(0xFF557078);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceElevatedLight = Color(0xFFF8FCFC);
  static const Color borderLight = Color(0xFFA7CDD3);

  // Dark theme: a near-black blue-green base with an electric cyan accent.
  static const Color primaryDark = Color(0xFF18D8F0);
  static const Color onPrimaryDark = Color(0xFF06252B);
  static const Color primaryContainerDark = Color(0xFF174F58);
  static const Color secondaryDark = Color(0xFF63E3F2);
  static const Color tertiaryDark = Color(0xFF70F5C2);
  static const Color backgroundDark = Color(0xFF071013);
  static const Color foregroundPrimaryDark = Color(0xFFEAF8FA);
  static const Color foregroundSecondaryDark = Color(0xFFA9C3C7);
  static const Color surfaceDark = Color(0xFF102126);
  static const Color surfaceElevatedDark = Color(0xFF183238);
  static const Color borderDark = Color(0xFF2A6D78);

  static const Color successLight = Color(0xFF267A46);
  static const Color warningLight = Color(0xFF946200);
  static const Color errorLight = Color(0xFFB33A3A);
  static const Color onErrorLight = Color(0xFFFFFFFF);
  static const Color infoLight = Color(0xFF087F8C);

  static const Color successDark = Color(0xFF63D58B);
  static const Color warningDark = Color(0xFFFFC857);
  static const Color errorDark = Color(0xFFFF7A7A);
  static const Color onErrorDark = Color(0xFF2C0909);
  static const Color infoDark = Color(0xFF18D8F0);

  static Color tint(Color color, bool isDark) {
    return color.withValues(alpha: isDark ? 0.20 : 0.14);
  }
}
