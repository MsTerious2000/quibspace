import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_hint.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_card_face.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_draggable_card.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_empty_slot.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_hint_glow.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_stock_slot.dart';

/// Stock, waste (fanned up to 3 cards in Draw 3 mode), and the four foundations.
class SolitaireTopRow extends StatelessWidget {
  const SolitaireTopRow({
    super.key,
    required this.stock,
    required this.waste,
    required this.foundations,
    required this.selected,
    required this.hint,
    required this.hintAnimation,
    required this.isDark,
    required this.drawThree,
    required this.canPlaceOnFoundation,
    required this.onStockTap,
    required this.onWasteTap,
    required this.onWasteDragStarted,
    required this.onFoundationTap,
    required this.onFoundationDrop,
    this.stockKey,
    this.wasteKey,
    this.foundationKeys,
    this.hiddenCardIds = const {},
  });

  final List<SolitairePlayingCard> stock;
  final List<SolitairePlayingCard> waste;
  final List<List<SolitairePlayingCard>> foundations;
  final SolitaireSelection? selected;
  final SolitaireHint? hint;
  final Animation<double> hintAnimation;
  final bool isDark;
  final bool drawThree;
  final bool Function(SolitairePlayingCard card, int foundationIdx)
  canPlaceOnFoundation;
  final VoidCallback onStockTap;
  final VoidCallback onWasteTap;
  final VoidCallback onWasteDragStarted;
  final void Function(int f) onFoundationTap;
  final void Function(int f) onFoundationDrop;
  final GlobalKey? stockKey;
  final GlobalKey? wasteKey;
  final List<GlobalKey>? foundationKeys;
  final Set<String> hiddenCardIds;

  /// Horizontal offset between fanned cards in Draw 3 mode.
  static double wasteFanStepFor(double colWidth, double gap) =>
      min(colWidth * 0.42, (colWidth + gap) * 0.48);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final colWidth = (constraints.maxWidth - gap * 6) / 7;
        final cardHeight = colWidth * 1.42;
        final wasteAreaWidth = colWidth * 2 + gap;
        final fanStep = wasteFanStepFor(colWidth, gap);

        return SizedBox(
          height: cardHeight,
          child: Row(
            children: [
              // Stock
              SizedBox(
                key: stockKey,
                width: colWidth,
                height: cardHeight,
                child: SolitaireHintGlow(
                  active: hint?.drawStock ?? false,
                  animation: hintAnimation,
                  child: SolitaireStockSlot(
                    hasCards: stock.isNotEmpty,
                    canRecycle: waste.isNotEmpty,
                    isDark: isDark,
                    onTap: onStockTap,
                  ),
                ),
              ),
              const SizedBox(width: gap),

              // Waste + Spacer combined so Draw 3 can fan up to 3 cards cleanly
              SizedBox(
                key: wasteKey,
                width: wasteAreaWidth,
                height: cardHeight,
                child: _buildWastePile(colWidth, cardHeight, fanStep),
              ),

              // 4 Foundation piles
              for (int f = 0; f < 4; f++) ...[
                const SizedBox(width: gap),
                SizedBox(
                  key: foundationKeys != null && f < foundationKeys!.length
                      ? foundationKeys![f]
                      : null,
                  width: colWidth,
                  height: cardHeight,
                  child: _buildFoundation(f, colWidth, cardHeight),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildWastePile(double colWidth, double cardHeight, double fanStep) {
    if (waste.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: colWidth,
          height: cardHeight,
          child: SolitaireEmptySlot(isDark: isDark, label: ''),
        ),
      );
    }

    final visibleCount = drawThree ? min(3, waste.length) : 1;
    final visibleCards = waste.sublist(waste.length - visibleCount);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Subtle base slot underneath the fanned waste cards
        Positioned(
          left: 0,
          top: 0,
          width: colWidth,
          height: cardHeight,
          child: SolitaireEmptySlot(isDark: isDark, label: ''),
        ),
        for (int i = 0; i < visibleCards.length; i++)
          _buildWasteCard(
            card: visibleCards[i],
            left: drawThree ? i * fanStep : 0,
            isTop: i == visibleCards.length - 1,
            colWidth: colWidth,
            cardHeight: cardHeight,
          ),
      ],
    );
  }

  Widget _buildWasteCard({
    required SolitairePlayingCard card,
    required double left,
    required bool isTop,
    required double colWidth,
    required double cardHeight,
  }) {
    final isHidden = hiddenCardIds.contains(card.id);

    final Widget inner = isTop
        ? SolitaireHintGlow(
            active: hint?.from?.zone == SolitairePileZone.waste,
            animation: hintAnimation,
            child: SolitaireDraggableCard(
              card: card,
              width: colWidth,
              height: cardHeight,
              isDark: isDark,
              isSelected: selected?.zone == SolitairePileZone.waste,
              dragCards: [card],
              onDragStarted: onWasteDragStarted,
              onTap: onWasteTap,
            ),
          )
        : IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
                    blurRadius: 3,
                    offset: const Offset(-1, 1),
                  ),
                ],
              ),
              child: SolitaireCardFace(
                card: card,
                width: colWidth,
                height: cardHeight,
                isDark: isDark,
              ),
            ),
          );

    return AnimatedPositioned(
      key: ValueKey('w_${card.id}'),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      left: left,
      top: 0,
      width: colWidth,
      height: cardHeight,
      child: Opacity(opacity: isHidden ? 0.0 : 1.0, child: inner),
    );
  }

  Widget _buildFoundation(int f, double colWidth, double cardHeight) {
    return DragTarget<List<SolitairePlayingCard>>(
      onWillAcceptWithDetails: (details) {
        final cards = details.data;
        return cards.length == 1 && canPlaceOnFoundation(cards.first, f);
      },
      onAcceptWithDetails: (_) => onFoundationDrop(f),
      builder: (context, candidate, _) {
        final pile = foundations[f];
        // While the top card is flying in, show the card directly underneath it.
        SolitairePlayingCard? displayCard;
        if (pile.isNotEmpty) {
          if (hiddenCardIds.contains(pile.last.id)) {
            displayCard = pile.length >= 2 ? pile[pile.length - 2] : null;
          } else {
            displayCard = pile.last;
          }
        }

        final isSelected =
            selected?.zone == SolitairePileZone.foundation &&
            selected?.pileIndex == f;
        final hinted =
            hint?.toZone == SolitairePileZone.foundation && hint?.toIndex == f;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onFoundationTap(f),
          child: displayCard == null
              ? SolitaireHintGlow(
                  active: hinted,
                  animation: hintAnimation,
                  child: SolitaireEmptySlot(
                    isDark: isDark,
                    label: '',
                    suit: SolitaireSuit.values[f],
                    highlighted: candidate.isNotEmpty,
                  ),
                )
              : TweenAnimationBuilder<double>(
                  key: ValueKey('f_${f}_${displayCard.id}'),
                  tween: Tween<double>(begin: 0.90, end: 1.0),
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: SolitaireHintGlow(
                    active: hinted,
                    animation: hintAnimation,
                    child: SolitaireCardFace(
                      card: displayCard,
                      width: colWidth,
                      height: cardHeight,
                      isDark: isDark,
                      isSelected: isSelected,
                    ),
                  ),
                ),
        );
      },
    );
  }
}
