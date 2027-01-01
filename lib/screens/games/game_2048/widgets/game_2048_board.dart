import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/widgets/game_over_overlay.dart';
import 'package:quibspace/screens/games/game_2048/logic/game_2048_board_logic.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_animated_tile.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_move_direction.dart';
import 'package:quibspace/screens/games/game_2048/theme/game_2048_palette.dart';
import 'package:quibspace/screens/games/game_2048/widgets/game_2048_sliding_tile.dart';

/// The square board: background slots, animated tiles, swipe detection and
/// the game-over overlay.
class Game2048Board extends StatefulWidget {
  const Game2048Board({
    super.key,
    required this.tiles,
    required this.moveEpoch,
    required this.isDark,
    required this.isGameOver,
    required this.score,
    required this.hasUsedRewardedAd,
    required this.onMove,
    required this.onRewarded,
    required this.onAdAttempted,
    required this.onPlayAgain,
    this.isNewBest = false,
    this.onUndo,
  });

  final List<Game2048AnimatedTile> tiles;
  final int moveEpoch;
  final bool isDark;
  final bool isGameOver;
  final int score;
  final bool hasUsedRewardedAd;
  final ValueChanged<Game2048MoveDirection> onMove;
  final VoidCallback onRewarded;
  final VoidCallback onAdAttempted;
  final VoidCallback onPlayAgain;
  final bool isNewBest;
  final VoidCallback? onUndo;

  @override
  State<Game2048Board> createState() => _Game2048BoardState();
}

class _Game2048BoardState extends State<Game2048Board> {
  static const double _spacing = 8.0;
  static const double _swipeThreshold = 24.0;

  Offset? _dragStart;
  bool _swipeHandled = false;

  void _onPanStart(DragStartDetails details) {
    _dragStart = details.localPosition;
    _swipeHandled = false;
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_swipeHandled || _dragStart == null) return;
    final delta = details.localPosition - _dragStart!;
    if (delta.distance < _swipeThreshold) return;

    _swipeHandled = true;
    if (delta.dx.abs() > delta.dy.abs()) {
      widget.onMove(
        delta.dx > 0 ? Game2048MoveDirection.right : Game2048MoveDirection.left,
      );
    } else {
      widget.onMove(
        delta.dy > 0 ? Game2048MoveDirection.down : Game2048MoveDirection.up,
      );
    }
  }

  void _onPanEnd(DragEndDetails _) {
    _dragStart = null;
    _swipeHandled = false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final emptyPalette = Game2048Palette.forValue(0, isDark);

    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: GestureDetector(
          onPanStart: _onPanStart,
          onPanUpdate: _onPanUpdate,
          onPanEnd: _onPanEnd,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: border, width: isDark ? 1.4 : 1.2),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final tileSize =
                    (constraints.maxWidth - _spacing * (kGridSize - 1)) /
                    kGridSize;

                return Stack(
                  children: [
                    // Static background slots
                    for (int r = 0; r < kGridSize; r++)
                      for (int c = 0; c < kGridSize; c++)
                        Positioned(
                          left: c * (tileSize + _spacing),
                          top: r * (tileSize + _spacing),
                          width: tileSize,
                          height: tileSize,
                          child: Container(
                            decoration: BoxDecoration(
                              color: emptyPalette.background,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: emptyPalette.border,
                                width: 1.0,
                              ),
                            ),
                          ),
                        ),

                    // Sliding / spawning / merging tiles
                    for (final tile in widget.tiles)
                      Game2048SlidingTile(
                        key: ValueKey('tile_${tile.id}'),
                        tile: tile,
                        tileSize: tileSize,
                        spacing: _spacing,
                        duration: kTileSlideDuration,
                        palette: Game2048Palette.forValue(tile.value, isDark),
                        fontSize: Game2048Palette.fontSizeFor(
                          tile.value,
                          tileSize,
                        ),
                      ),
                    GameOverOverlay(
                      visible: widget.isGameOver,
                      isDark: isDark,
                      title: 'GAME OVER',
                      statsText: 'Final Score: ${widget.score}',
                      isNewBest: widget.isNewBest,
                      newBestLabel: 'NEW BEST!',
                      onUndo: widget.onUndo,
                      undoLabel: 'Undo',
                      restartLabel: 'Play Again',
                      rewardLabel: 'Watch ad to clear a tile',
                      onRewarded: widget.onRewarded,
                      onAdAttempted: widget.onAdAttempted,
                      hasUsedRewardedAd: widget.hasUsedRewardedAd,
                      onRestart: widget.onPlayAgain,
                      duration: const Duration(milliseconds: 220),
                      backgroundAlpha: 0.96,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
