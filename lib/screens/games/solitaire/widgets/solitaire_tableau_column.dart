import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_card_back.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_draggable_card.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_empty_slot.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_hint_glow.dart';

/// Order in which tableau cards are dealt (row by row, like a real deal).
int _dealOrder(int col, int row) =>
    row * 7 - (row * (row - 1)) ~/ 2 + (col - row);

/// Vertical step between stacked cards in a tableau column.
double solitaireTableauStep(int pileLength, double maxHeight, double cardHeight) {
  if (pileLength <= 1) return 0.0;
  final availableStackHeight = max(0.0, maxHeight - cardHeight);
  return max(14.0, min(24.0, availableStackHeight / (pileLength - 1)));
}

class SolitaireTableauColumn extends StatelessWidget {
  const SolitaireTableauColumn({
    super.key,
    required this.colIndex,
    required this.pile,
    required this.colWidth,
    required this.cardHeight,
    required this.maxHeight,
    required this.isDark,
    required this.selected,
    required this.hintFromIndex,
    required this.hintTarget,
    required this.hintAnimation,
    required this.dealAnimation,
    required this.canAccept,
    required this.onAcceptDrag,
    required this.onCardTap,
    required this.onEmptyTap,
    required this.onDragStarted,
    this.hiddenCardIds = const {},
  });

  final int colIndex;
  final List<SolitairePlayingCard> pile;
  final double colWidth;
  final double cardHeight;
  final double maxHeight;
  final bool isDark;
  final SolitaireSelection? selected;
  final int? hintFromIndex;
  final bool hintTarget;
  final Animation<double> hintAnimation;
  final Animation<double> dealAnimation;
  final bool Function(List<SolitairePlayingCard> cards) canAccept;
  final VoidCallback onAcceptDrag;
  final void Function(int cardIdx) onCardTap;
  final VoidCallback onEmptyTap;
  final void Function(int cardIdx) onDragStarted;
  final Set<String> hiddenCardIds;

  @override
  Widget build(BuildContext context) {
    return DragTarget<List<SolitairePlayingCard>>(
      onWillAcceptWithDetails: (details) => canAccept(details.data),
      onAcceptWithDetails: (_) => onAcceptDrag(),
      builder: (context, candidate, _) {
        final highlighted = candidate.isNotEmpty;

        if (pile.isEmpty) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onEmptyTap,
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: colWidth,
                height: cardHeight,
                child: SolitaireHintGlow(
                  active: hintTarget,
                  animation: hintAnimation,
                  child: SolitaireEmptySlot(
                    isDark: isDark,
                    label: 'K',
                    highlighted: highlighted,
                  ),
                ),
              ),
            ),
          );
        }

        final step = solitaireTableauStep(pile.length, maxHeight, cardHeight);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            for (int i = 0; i < pile.length; i++)
              AnimatedPositioned(
                key: ValueKey('t_${colIndex}_${pile[i].id}'),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                top: i * step,
                left: 0,
                width: colWidth,
                height: cardHeight,
                child: Opacity(
                  opacity: hiddenCardIds.contains(pile[i].id) ? 0.0 : 1.0,
                  child: AnimatedBuilder(
                    animation: dealAnimation,
                    child: _buildCardItem(i),
                    builder: (context, child) {
                      // Cards fly in from the stock, one after another.
                      final order = _dealOrder(colIndex, i);
                      final start = order * 0.022;
                      final t = Interval(
                        start,
                        min(1.0, start + 0.32),
                        curve: Curves.easeOutCubic,
                      ).transform(dealAnimation.value);
                      return Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(
                            -colIndex * (colWidth + 6) * (1 - t),
                            -(cardHeight + 12 + i * step) * (1 - t),
                          ),
                          child: child,
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildCardItem(int idx) {
    final card = pile[idx];
    final isSelected =
        selected?.zone == SolitairePileZone.tableau &&
        selected?.pileIndex == colIndex &&
        idx >= selected!.cardIndex;
    final hinted =
        (hintFromIndex != null && idx >= hintFromIndex!) ||
        (hintTarget && idx == pile.length - 1);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 340),
      // 3D flip: the old side turns edge-on, then the new side turns in.
      transitionBuilder: (child, anim) => AnimatedBuilder(
        animation: anim,
        child: child,
        builder: (context, child) {
          final angle = min((1 - anim.value) * pi, pi / 2);
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0022)
              ..rotateY(angle),
            child: child,
          );
        },
      ),
      child: !card.faceUp
          ? GestureDetector(
              key: const ValueKey('face_down'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onCardTap(idx),
              child: SolitaireCardBack(
                width: colWidth,
                height: cardHeight,
                isDark: isDark,
              ),
            )
          : SolitaireHintGlow(
              key: ValueKey('face_up_${card.id}'),
              active: hinted,
              animation: hintAnimation,
              child: SolitaireDraggableCard(
                card: card,
                width: colWidth,
                height: cardHeight,
                isDark: isDark,
                isSelected: isSelected,
                dragCards: pile.sublist(idx),
                onDragStarted: () => onDragStarted(idx),
                onTap: () => onCardTap(idx),
              ),
            ),
    );
  }
}
