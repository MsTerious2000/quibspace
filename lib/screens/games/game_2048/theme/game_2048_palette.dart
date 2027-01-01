import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

class Game2048Palette {
  const Game2048Palette({
    required this.background,
    required this.foreground,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color border;

  static Game2048Palette forValue(int value, bool isDark) {
    if (value == 0) {
      return Game2048Palette(
        background: isDark
            ? AppColors.backgroundDark.withValues(alpha: 0.65)
            : AppColors.backgroundLight,
        foreground: Colors.transparent,
        border: isDark
            ? AppColors.borderDark.withValues(alpha: 0.45)
            : AppColors.borderLight.withValues(alpha: 0.55),
      );
    }
    return isDark ? _dark(value) : _light(value);
  }

  static Game2048Palette _dark(int value) {
    return switch (value) {
      2 => const Game2048Palette(
        background: Color(0xFF152E35),
        foreground: AppColors.foregroundPrimaryDark,
        border: AppColors.borderDark,
      ),
      4 => const Game2048Palette(
        background: Color(0xFF1A3E47),
        foreground: AppColors.foregroundPrimaryDark,
        border: AppColors.borderDark,
      ),
      8 => const Game2048Palette(
        background: Color(0xFF175560),
        foreground: AppColors.secondaryDark,
        border: AppColors.secondaryDark,
      ),
      16 => const Game2048Palette(
        background: Color(0xFF156D7B),
        foreground: AppColors.white,
        border: AppColors.primaryDark,
      ),
      32 => const Game2048Palette(
        background: Color(0xFF12899B),
        foreground: AppColors.white,
        border: AppColors.primaryDark,
      ),
      64 => const Game2048Palette(
        background: Color(0xFF0EA7BD),
        foreground: AppColors.onPrimaryDark,
        border: AppColors.primaryDark,
      ),
      128 => const Game2048Palette(
        background: Color(0xFF18D8F0),
        foreground: AppColors.onPrimaryDark,
        border: AppColors.white,
      ),
      256 => const Game2048Palette(
        background: Color(0xFF42E6D7),
        foreground: AppColors.onPrimaryDark,
        border: AppColors.white,
      ),
      512 => const Game2048Palette(
        background: Color(0xFF70F5C2),
        foreground: AppColors.onPrimaryDark,
        border: AppColors.white,
      ),
      1024 => const Game2048Palette(
        background: Color(0xFFFFC857),
        foreground: Color(0xFF1E1603),
        border: AppColors.white,
      ),
      _ => const Game2048Palette(
        background: Color(0xFFFF7A7A),
        foreground: Color(0xFF2C0909),
        border: AppColors.white,
      ),
    };
  }

  static Game2048Palette _light(int value) {
    return switch (value) {
      2 => const Game2048Palette(
        background: Color(0xFFE7F6F8),
        foreground: AppColors.foregroundPrimaryLight,
        border: AppColors.borderLight,
      ),
      4 => const Game2048Palette(
        background: Color(0xFFC8F3F7),
        foreground: AppColors.foregroundPrimaryLight,
        border: AppColors.borderLight,
      ),
      8 => const Game2048Palette(
        background: Color(0xFF9BE6EE),
        foreground: AppColors.foregroundPrimaryLight,
        border: AppColors.primaryLight,
      ),
      16 => const Game2048Palette(
        background: Color(0xFF63D1DE),
        foreground: AppColors.onTertiaryLight,
        border: AppColors.primaryLight,
      ),
      32 => const Game2048Palette(
        background: Color(0xFF2BB5C7),
        foreground: AppColors.white,
        border: AppColors.primaryLight,
      ),
      64 => const Game2048Palette(
        background: Color(0xFF087F8C),
        foreground: AppColors.white,
        border: AppColors.onTertiaryLight,
      ),
      128 => const Game2048Palette(
        background: Color(0xFF0096A8),
        foreground: AppColors.white,
        border: AppColors.onTertiaryLight,
      ),
      256 => const Game2048Palette(
        background: Color(0xFF148A72),
        foreground: AppColors.white,
        border: AppColors.onTertiaryLight,
      ),
      512 => const Game2048Palette(
        background: Color(0xFF267A46),
        foreground: AppColors.white,
        border: AppColors.onTertiaryLight,
      ),
      1024 => const Game2048Palette(
        background: Color(0xFFB37800),
        foreground: AppColors.white,
        border: AppColors.onTertiaryLight,
      ),
      _ => const Game2048Palette(
        background: Color(0xFFB33A3A),
        foreground: AppColors.white,
        border: AppColors.onTertiaryLight,
      ),
    };
  }

  /// Shrinks the label as the number gets more digits.
  static double fontSizeFor(int value, double tileWidth) {
    final digits = value.toString().length;
    final scale = switch (digits) {
      1 || 2 => 0.44,
      3 => 0.36,
      4 => 0.29,
      _ => 0.24,
    };
    return tileWidth * scale;
  }
}
