import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_card_back.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_card_face.dart';

/// Describes a single card (or stacked run of cards) currently flying between piles.
class SolitaireFlyingCard {
  const SolitaireFlyingCard({
    required this.flightId,
    required this.cards,
    required this.fromRect,
    required this.toRect,
    required this.cardWidth,
    required this.cardHeight,
    this.stackStep = 20.0,
    this.flipFromBack = false,
    this.duration = const Duration(milliseconds: 240),
    this.delay = Duration.zero,
    this.arcLift = 14.0,
    this.onComplete,
  });

  final int flightId;
  final List<SolitairePlayingCard> cards;
  final Rect fromRect;
  final Rect toRect;
  final double cardWidth;
  final double cardHeight;
  final double stackStep;
  final bool flipFromBack;
  final Duration duration;
  final Duration delay;
  final double arcLift;
  final VoidCallback? onComplete;
}

/// Overlay layer rendering animated card transfers above the game board.
class SolitaireFlyingCardsLayer extends StatelessWidget {
  const SolitaireFlyingCardsLayer({
    super.key,
    required this.flights,
    required this.isDark,
  });

  final List<SolitaireFlyingCard> flights;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    if (flights.isEmpty) return const SizedBox.shrink();

    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final flight in flights)
              _FlyingCardAnimator(
                key: ValueKey('flight_${flight.flightId}'),
                flight: flight,
                isDark: isDark,
              ),
          ],
        ),
      ),
    );
  }
}

class _FlyingCardAnimator extends StatefulWidget {
  const _FlyingCardAnimator({
    super.key,
    required this.flight,
    required this.isDark,
  });

  final SolitaireFlyingCard flight;
  final bool isDark;

  @override
  State<_FlyingCardAnimator> createState() => _FlyingCardAnimatorState();
}

class _FlyingCardAnimatorState extends State<_FlyingCardAnimator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curved;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.flight.duration,
    );
    _curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_disposed) {
        widget.flight.onComplete?.call();
      }
    });

    if (widget.flight.delay > Duration.zero) {
      Future<void>.delayed(widget.flight.delay, () {
        if (!_disposed && mounted) {
          _controller.forward();
        }
      });
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final flight = widget.flight;
    final from = flight.fromRect.topLeft;
    final to = flight.toRect.topLeft;
    final stackHeight =
        flight.cardHeight + (flight.cards.length - 1) * flight.stackStep;

    return AnimatedBuilder(
      animation: _curved,
      builder: (context, _) {
        final t = _curved.value;
        // Subtle vertical arc and scale lift peak mid-flight.
        final arc = sin(t * pi);
        final x = from.dx + (to.dx - from.dx) * t;
        final y = from.dy + (to.dy - from.dy) * t - flight.arcLift * arc;
        final scale = 1.0 + 0.06 * arc;

        Widget content;
        if (flight.flipFromBack && flight.cards.length == 1) {
          final showFace = t >= 0.45;
          final angle = t < 0.45
              ? (t / 0.45) * (pi / 2)
              : ((1.0 - t) / 0.55) * (pi / 2);
          content = Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0022)
              ..rotateY(angle),
            child: showFace
                ? SolitaireCardFace(
                    card: flight.cards.first,
                    width: flight.cardWidth,
                    height: flight.cardHeight,
                    isDark: widget.isDark,
                  )
                : SolitaireCardBack(
                    width: flight.cardWidth,
                    height: flight.cardHeight,
                    isDark: widget.isDark,
                  ),
          );
        } else {
          content = SizedBox(
            width: flight.cardWidth,
            height: stackHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (int i = 0; i < flight.cards.length; i++)
                  Positioned(
                    top: i * flight.stackStep,
                    left: 0,
                    child: SolitaireCardFace(
                      card: flight.cards[i],
                      width: flight.cardWidth,
                      height: flight.cardHeight,
                      isDark: widget.isDark,
                    ),
                  ),
              ],
            ),
          );
        }

        return Positioned(
          left: x,
          top: y,
          width: flight.cardWidth,
          height: stackHeight,
          child: Transform.scale(
            scale: scale,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16 + 0.16 * arc),
                    blurRadius: 6 + 10 * arc,
                    offset: Offset(0, 2 + 6 * arc),
                  ),
                ],
              ),
              child: content,
            ),
          ),
        );
      },
    );
  }
}
