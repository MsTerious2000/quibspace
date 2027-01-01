import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/rewarded_continue_button.dart';
import 'package:quibspace/screens/games/flappy_bird/theme/flappy_bird_palette.dart';
import 'package:quibspace/screens/games/flappy_bird/widgets/flappy_bird_result_stat.dart';

class FlappyBirdResultCard extends StatelessWidget {
  const FlappyBirdResultCard({
    super.key,
    required this.score,
    required this.best,
    required this.newBest,
    required this.hasUsedRewardedAd,
    required this.palette,
    required this.onPlayAgain,
    required this.onRewarded,
    required this.onAdAttempted,
  });

  final int score;
  final int best;
  final bool newBest;
  final bool hasUsedRewardedAd;
  final FlappyBirdPalette palette;
  final VoidCallback onPlayAgain;
  final VoidCallback onRewarded;
  final VoidCallback onAdAttempted;

  Color? _medalColor() {
    if (score >= 40) return const Color(0xFFFFC857); // gold
    if (score >= 25) return const Color(0xFFB0BEC5); // silver
    if (score >= 10) return const Color(0xFFCD7F32); // bronze
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = palette;
    final medal = _medalColor();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: p.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'GAME OVER',
            style: theme.textTheme.headlineMedium?.copyWith(color: p.error),
          ),
          if (medal != null) ...[
            const SizedBox(height: 8),
            Icon(Icons.emoji_events_rounded, size: 44, color: medal),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FlappyBirdResultStat(label: 'SCORE', value: '$score', palette: p),
              const SizedBox(width: 28),
              FlappyBirdResultStat(label: 'BEST', value: '$best', palette: p),
            ],
          ),
          if (newBest) ...[
            const SizedBox(height: 10),
            Text(
              'NEW BEST!',
              style: theme.textTheme.titleMedium?.copyWith(
                color: p.primary,
                letterSpacing: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onPlayAgain,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('PLAY AGAIN'),
          ),
          const SizedBox(height: 8),
          RewardedContinueButton(
            label: 'Watch ad to revive',
            onRewarded: onRewarded,
            hasUsedAd: hasUsedRewardedAd,
            onAdAttempted: onAdAttempted,
          ),
        ],
      ),
    );
  }
}
