import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/widgets/game_over_overlay.dart';
import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_phase.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_world.dart';
import 'package:quibspace/screens/games/flappy_bird/painters/flappy_bird_painter.dart';
import 'package:quibspace/screens/games/flappy_bird/theme/flappy_bird_palette.dart';
import 'package:quibspace/screens/games/flappy_bird/widgets/flappy_bird_result_stat.dart';

/// The scaled game canvas plus its overlays (live score, start hint, result).
class FlappyBirdPlayfield extends StatelessWidget {
  const FlappyBirdPlayfield({
    super.key,
    required this.world,
    required this.palette,
    required this.frame,
    required this.phase,
    required this.score,
    required this.best,
    required this.newBest,
    required this.showResult,
    required this.hasUsedRewardedAd,
    required this.onFlap,
    required this.onPlayAgain,
    required this.onRewarded,
    required this.onAdAttempted,
  });

  final FlappyBirdWorld world;
  final FlappyBirdPalette palette;
  final Listenable frame;
  final FlappyBirdPhase phase;
  final int score;
  final int best;
  final bool newBest;
  final bool showResult;
  final bool hasUsedRewardedAd;
  final VoidCallback onFlap;
  final VoidCallback onPlayAgain;
  final VoidCallback onRewarded;
  final VoidCallback onAdAttempted;

  Widget? _buildMedalBadge(int currentScore) {
    final Color? medalColor = switch (currentScore) {
      >= 40 => const Color(0xFFFFC857), // gold
      >= 25 => const Color(0xFFB0BEC5), // silver
      >= 10 => const Color(0xFFCD7F32), // bronze
      _ => null,
    };
    if (medalColor == null) return null;
    return Icon(Icons.emoji_events_rounded, size: 44, color: medalColor);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = palette;

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = constraints.maxHeight / kWorldH;
        world.worldW = constraints.maxWidth / scale;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: p.border, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(3.5),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => onFlap(),
                  child: CustomPaint(
                    painter: FlappyBirdPainter(
                      world: world,
                      palette: p,
                      repaint: frame,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ),

              // Live score
              if (phase != FlappyBirdPhase.ready)
                Positioned(
                  top: 20,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Text(
                        '$score',
                        style: AppTypography.mono(
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          color: p.fgPrimary,
                        ),
                      ),
                    ),
                  ),
                ),

              // Start hint
              if (phase == FlappyBirdPhase.ready)
                Align(
                  alignment: const Alignment(0, 0.45),
                  child: IgnorePointer(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 34,
                          color: p.fgSecondary,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'TAP TO FLAP',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: p.fgPrimary,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Game over
              Center(
                child: GameOverOverlay(
                  visible: showResult,
                  fillStack: false,
                  title: 'GAME OVER',
                  titleColor: p.error,
                  backgroundColor: p.background,
                  surfaceColor: p.surface,
                  borderColor: p.border,
                  primaryColor: p.primary,
                  foregroundColor: p.fgPrimary,
                  secondaryTextColor: p.fgSecondary,
                  badgeWidget: _buildMedalBadge(score),
                  statsWidget: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FlappyBirdResultStat(
                        label: 'SCORE',
                        value: '$score',
                        palette: p,
                      ),
                      const SizedBox(width: 28),
                      FlappyBirdResultStat(
                        label: 'BEST',
                        value: '$best',
                        palette: p,
                      ),
                    ],
                  ),
                  isNewBest: newBest,
                  newBestLabel: 'NEW BEST!',
                  restartLabel: 'PLAY AGAIN',
                  restartIcon: Icons.refresh_rounded,
                  rewardLabel: 'Watch ad to revive',
                  onRewarded: onRewarded,
                  onAdAttempted: onAdAttempted,
                  hasUsedRewardedAd: hasUsedRewardedAd,
                  onRestart: onPlayAgain,
                  duration: const Duration(milliseconds: 250),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
