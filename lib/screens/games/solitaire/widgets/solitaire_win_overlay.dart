import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_result_summary.dart';

/// Full-board "YOU WIN!" overlay. Must be placed directly inside a [Stack].
class SolitaireWinOverlay extends StatelessWidget {
  const SolitaireWinOverlay({
    super.key,
    required this.hasWon,
    required this.isDark,
    required this.score,
    required this.moves,
    required this.time,
    required this.onPlayAgain,
  });

  final bool hasWon;
  final bool isDark;
  final int score;
  final int moves;
  final String time;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !hasWon,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          opacity: hasWon ? 1.0 : 0.0,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutBack,
            scale: hasWon ? 1.0 : 0.94,
            child: Container(
              color:
                  (isDark
                          ? AppColors.backgroundDark
                          : AppColors.backgroundLight)
                      .withValues(alpha: 0.96),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'YOU WIN!',
                    style: theme.textTheme.displayLarge?.copyWith(
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SolitaireResultSummary(
                    score: score,
                    moves: moves,
                    time: time,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: onPlayAgain,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play Again'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
