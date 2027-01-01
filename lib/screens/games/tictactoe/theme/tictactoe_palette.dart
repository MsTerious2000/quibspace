import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

class TicTacToePalette {
  TicTacToePalette(bool isDark)
    : primary = isDark ? AppColors.primaryDark : AppColors.primaryLight,
      error = isDark ? AppColors.errorDark : AppColors.errorLight,
      surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      cell = isDark ? AppColors.surfaceElevatedDark : AppColors.white,
      border = isDark ? AppColors.borderDark : AppColors.borderLight,
      fgPrimary = isDark
          ? AppColors.foregroundPrimaryDark
          : AppColors.foregroundPrimaryLight,
      fgSecondary = isDark
          ? AppColors.foregroundSecondaryDark
          : AppColors.foregroundSecondaryLight,
      background = isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight;

  final Color primary;
  final Color error;
  final Color surface;
  final Color cell;
  final Color border;
  final Color fgPrimary;
  final Color fgSecondary;
  final Color background;
}
