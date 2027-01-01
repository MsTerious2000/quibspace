import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';

/// "Score • Moves • Time" box shown on the win and game-over screens.
class SolitaireResultSummary extends StatelessWidget {
  const SolitaireResultSummary({
    super.key,
    required this.score,
    required this.moves,
    required this.time,
    required this.isDark,
  });

  final int score;
  final int moves;
  final String time;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final fgPrimary = isDark
        ? AppColors.foregroundPrimaryDark
        : AppColors.foregroundPrimaryLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: border),
      ),
      child: Text(
        'Score: $score  •  Moves: $moves  •  Time: $time',
        style: AppTypography.mono(fontSize: 15, color: fgPrimary),
        textAlign: TextAlign.center,
      ),
    );
  }
}
