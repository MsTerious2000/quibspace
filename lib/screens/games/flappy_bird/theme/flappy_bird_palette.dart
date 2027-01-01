import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

class FlappyBirdPalette {
  FlappyBirdPalette(bool isDark)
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
      background = isDark
          ? AppColors.backgroundDark
          : AppColors.backgroundLight,
      sky = isDark ? const Color(0xFF0B1A1F) : AppColors.primaryContainerLight,
      ground = isDark ? AppColors.surfaceElevatedDark : const Color(0xFFBFE3E8),
      pipe = isDark ? const Color(0xFF12899B) : const Color(0xFF2BB5C7),
      pipeEdge = isDark ? const Color(0xFF0A4F5A) : const Color(0xFF087F8C),
      bird = isDark ? const Color(0xFFFFC857) : const Color(0xFFFFB300),
      birdEdge = isDark ? const Color(0xFFB8860B) : const Color(0xFFB36B00),
      beak = isDark ? AppColors.errorDark : AppColors.errorLight;

  final bool isDark;
  final Color primary;
  final Color surface;
  final Color border;
  final Color error;
  final Color fgPrimary;
  final Color fgSecondary;
  final Color background;
  final Color sky;
  final Color ground;
  final Color pipe;
  final Color pipeEdge;
  final Color bird;
  final Color birdEdge;
  final Color beak;
}
