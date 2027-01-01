import 'package:quibspace/screens/games/solitaire/logic/solitaire_move_analysis.dart';
import 'package:quibspace/screens/games/solitaire/logic/solitaire_board.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_hint.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';

extension SolitaireHintFinder on SolitaireBoard {
  /// Picks the most useful move: foundation moves first, then moves that flip
  /// a face-down card, then other useful tableau moves, then waste -> tableau,
  /// and finally drawing from the stock.
  SolitaireHint? findHint(bool drawThree) {
    String label(SolitairePlayingCard c) => '${c.rankLabel}${c.suit.symbol}';

    // 1. Waste card to a foundation.
    if (waste.isNotEmpty) {
      final card = waste.last;
      for (int f = 0; f < 4; f++) {
        if (canPlaceOnFoundation(card, f)) {
          return SolitaireHint(
            message: 'Hint: move ${label(card)} to the foundation',
            from: const SolitaireSelection(
              zone: SolitairePileZone.waste,
              pileIndex: 0,
            ),
            toZone: SolitairePileZone.foundation,
            toIndex: f,
          );
        }
      }
    }

    // 2. Tableau card to a foundation.
    for (int s = 0; s < 7; s++) {
      final pile = tableau[s];
      if (pile.isEmpty || !pile.last.faceUp) continue;
      for (int f = 0; f < 4; f++) {
        if (canPlaceOnFoundation(pile.last, f)) {
          return SolitaireHint(
            message: 'Hint: move ${label(pile.last)} to the foundation',
            from: SolitaireSelection(
              zone: SolitairePileZone.tableau,
              pileIndex: s,
              cardIndex: pile.length - 1,
            ),
            toZone: SolitairePileZone.foundation,
            toIndex: f,
          );
        }
      }
    }

    // 3. Tableau -> tableau (first moves that flip a card, then the rest).
    final reachable = reachableStockCards(drawThree);
    for (final revealPass in const [true, false]) {
      for (int s = 0; s < 7; s++) {
        final src = tableau[s];
        for (int i = 0; i < src.length; i++) {
          if (!src[i].faceUp) continue;
          final reveals = i > 0 && !src[i - 1].faceUp;
          final bool useful;
          if (revealPass) {
            useful = reveals;
          } else if (i == 0) {
            useful =
                src[i].rank != 13 && kingAvailableForEmptyColumn(s, reachable);
          } else {
            useful = !reveals && canGoToAnyFoundation(src[i - 1]);
          }
          if (!useful) continue;

          for (int d = 0; d < 7; d++) {
            if (d == s || !canPlaceOnTableau(src[i], d)) continue;
            final dest = tableau[d];
            return SolitaireHint(
              message: dest.isEmpty
                  ? 'Hint: move ${label(src[i])} to the empty column'
                  : 'Hint: move ${label(src[i])} onto ${label(dest.last)}',
              from: SolitaireSelection(
                zone: SolitairePileZone.tableau,
                pileIndex: s,
                cardIndex: i,
              ),
              toZone: SolitairePileZone.tableau,
              toIndex: d,
            );
          }
        }
      }
    }

    // 4. Waste card to the tableau.
    if (waste.isNotEmpty) {
      final card = waste.last;
      for (int d = 0; d < 7; d++) {
        if (canPlaceOnTableau(card, d)) {
          final dest = tableau[d];
          return SolitaireHint(
            message: dest.isEmpty
                ? 'Hint: move ${label(card)} to the empty column'
                : 'Hint: move ${label(card)} onto ${label(dest.last)}',
            from: const SolitaireSelection(
              zone: SolitairePileZone.waste,
              pileIndex: 0,
            ),
            toZone: SolitairePileZone.tableau,
            toIndex: d,
          );
        }
      }
    }

    // 5. Nothing on the board: draw (or recycle) the stock.
    if (stock.isNotEmpty) {
      return const SolitaireHint(
        message: 'Hint: draw a card from the stock',
        drawStock: true,
      );
    }
    if (waste.isNotEmpty) {
      return const SolitaireHint(
        message: 'Hint: tap the stock to recycle the waste',
        drawStock: true,
      );
    }
    return null;
  }
}
