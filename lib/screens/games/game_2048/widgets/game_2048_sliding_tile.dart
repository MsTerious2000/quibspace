import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_animated_tile.dart';
import 'package:quibspace/screens/games/game_2048/theme/game_2048_palette.dart';

const Duration kTileSlideDuration = Duration(milliseconds: 140);

/// Must be placed directly inside a [Stack].
class Game2048SlidingTile extends StatefulWidget {
  const Game2048SlidingTile({
    super.key,
    required this.tile,
    required this.tileSize,
    required this.spacing,
    required this.duration,
    required this.palette,
    required this.fontSize,
  });

  final Game2048AnimatedTile tile;
  final double tileSize;
  final double spacing;
  final Duration duration;
  final Game2048Palette palette;
  final double fontSize;

  @override
  State<Game2048SlidingTile> createState() => _Game2048SlidingTileState();
}

class _Game2048SlidingTileState extends State<Game2048SlidingTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _leftAnim;
  late Animation<double> _topAnim;
  late Animation<double> _scaleAnim;

  double _offsetFor(int index) => index * (widget.tileSize + widget.spacing);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _setupTweens();
    _controller.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant Game2048SlidingTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tileSize != widget.tileSize ||
        oldWidget.spacing != widget.spacing ||
        oldWidget.tile != widget.tile) {
      _setupTweens();
      _controller.forward(from: 0);
    }
  }

  void _setupTweens() {
    final startLeft = _offsetFor(widget.tile.fromCol);
    final endLeft = _offsetFor(widget.tile.toCol);
    final startTop = _offsetFor(widget.tile.fromRow);
    final endTop = _offsetFor(widget.tile.toRow);

    final slideAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _leftAnim = Tween<double>(
      begin: startLeft,
      end: endLeft,
    ).animate(slideAnimation);
    _topAnim = Tween<double>(
      begin: startTop,
      end: endTop,
    ).animate(slideAnimation);

    if (widget.tile.isSpawned) {
      _scaleAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
      );
    } else if (widget.tile.isMerged) {
      _scaleAnim = TweenSequence<double>([
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 0.92,
            end: 1.15,
          ).chain(CurveTween(curve: Curves.easeOut)),
          weight: 55,
        ),
        TweenSequenceItem(
          tween: Tween<double>(
            begin: 1.15,
            end: 1.0,
          ).chain(CurveTween(curve: Curves.easeIn)),
          weight: 45,
        ),
      ]).animate(_controller);
    } else {
      _scaleAnim = const AlwaysStoppedAnimation<double>(1.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Positioned(
          left: _leftAnim.value,
          top: _topAnim.value,
          width: widget.tileSize,
          height: widget.tileSize,
          child: Transform.scale(scale: _scaleAnim.value, child: child),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: widget.palette.background,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: widget.palette.border,
            width: widget.tile.value >= 128 ? 1.5 : 1.0,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '${widget.tile.value}',
          style: AppTypography.mono(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w800,
            color: widget.palette.foreground,
          ),
        ),
      ),
    );
  }
}
