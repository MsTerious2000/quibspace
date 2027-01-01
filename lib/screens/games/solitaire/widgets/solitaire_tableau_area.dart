import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_hint.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_tableau_column.dart';

/// The row of 7 tableau columns.
class SolitaireTableauArea extends StatelessWidget {
  const SolitaireTableauArea({
    super.key,
    required this.tableau,
    required this.selected,
    required this.hint,
    required this.hintAnimation,
    required this.dealAnimation,
    required this.isDark,
    required this.canPlaceOnTableau,
    required this.onDrop,
    required this.onCardTap,
    required this.onEmptyTap,
    required this.onDragStarted,
    this.tableauKeys,
    this.hiddenCardIds = const {},
  });

  final List<List<SolitairePlayingCard>> tableau;
  final SolitaireSelection? selected;
  final SolitaireHint? hint;
  final Animation<double> hintAnimation;
  final Animation<double> dealAnimation;
  final bool isDark;
  final bool Function(SolitairePlayingCard card, int col) canPlaceOnTableau;
  final void Function(int col) onDrop;
  final void Function(int col, int cardIdx) onCardTap;
  final void Function(int col) onEmptyTap;
  final void Function(int col, int cardIdx) onDragStarted;
  final List<GlobalKey>? tableauKeys;
  final Set<String> hiddenCardIds;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 6.0;
        final colWidth = (constraints.maxWidth - gap * 6) / 7;
        final cardHeight = colWidth * 1.42;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int col = 0; col < 7; col++) ...[
              if (col > 0) const SizedBox(width: gap),
              SizedBox(
                key: tableauKeys != null && col < tableauKeys!.length
                    ? tableauKeys![col]
                    : null,
                width: colWidth,
                height: constraints.maxHeight,
                child: SolitaireTableauColumn(
                  colIndex: col,
                  pile: tableau[col],
                  colWidth: colWidth,
                  cardHeight: cardHeight,
                  maxHeight: constraints.maxHeight,
                  isDark: isDark,
                  selected: selected,
                  hintFromIndex:
                      (hint?.from?.zone == SolitairePileZone.tableau &&
                          hint?.from?.pileIndex == col)
                      ? hint!.from!.cardIndex
                      : null,
                  hintTarget:
                      hint?.toZone == SolitairePileZone.tableau &&
                      hint?.toIndex == col,
                  hintAnimation: hintAnimation,
                  dealAnimation: dealAnimation,
                  hiddenCardIds: hiddenCardIds,
                  canAccept: (cards) =>
                      cards.isNotEmpty && canPlaceOnTableau(cards.first, col),
                  onAcceptDrag: () => onDrop(col),
                  onCardTap: (cardIdx) => onCardTap(col, cardIdx),
                  onEmptyTap: () => onEmptyTap(col),
                  onDragStarted: (cardIdx) => onDragStarted(col, cardIdx),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
