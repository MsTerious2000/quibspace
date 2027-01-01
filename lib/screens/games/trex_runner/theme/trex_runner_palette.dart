import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

class TRexRunnerPalette {
  TRexRunnerPalette(bool isDark)
    : isDark = isDark,
      primary = isDark ? AppColors.primaryDark : AppColors.primaryLight,
      surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      border = isDark ? AppColors.borderDark : AppColors.borderLight,
      error = isDark ? AppColors.errorDark : AppColors.errorLight,
      fgPrimary = isDark
          ? AppColors.foregroundPrimaryDark
          : AppColors.foregroundPrimaryLight,
      fgSecondary = isDark
          ? AppColors.foregroundSecondaryDark
          : AppColors.foregroundSecondaryLight,
      sky = isDark ? const Color(0xFF0B1A1F) : AppColors.primaryContainerLight,
      cactus = isDark ? AppColors.successDark : AppColors.successLight,
      bird = isDark ? AppColors.warningDark : AppColors.warningLight;

  final bool isDark;
  final Color primary;
  final Color surface;
  final Color border;
  final Color error;
  final Color fgPrimary;
  final Color fgSecondary;
  final Color sky;
  final Color cactus;
  final Color bird;
}
