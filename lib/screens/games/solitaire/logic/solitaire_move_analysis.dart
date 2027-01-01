// Game-over detection.
//
// The game is over when the player has not won and no *productive* move is
// left, even after cycling through the stock/waste as many times as they like.
// Moves that merely shuffle cards back and forth (e.g. foundation -> tableau,
// or moving a sequence between two columns with no benefit) don't count,
// otherwise the game could never be declared over.
import 'dart:math';

import 'package:quibspace/screens/games/solitaire/logic/solitaire_board.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';

extension SolitaireMoveAnalysis on SolitaireBoard {
  /// Every stock/waste card that can eventually be turned up on the waste if
  /// the player keeps drawing/recycling (respects draw-1 / draw-3).
  List<SolitairePlayingCard> reachableStockCards(bool drawThree) {
    var drawPile = List<SolitairePlayingCard>.from(stock);
    final wastePile = List<SolitairePlayingCard>.from(waste);
    final reachable = <SolitairePlayingCard>[];
    if (wastePile.isNotEmpty) reachable.add(wastePile.last);

    final total = drawPile.length + wastePile.length;
    if (total == 0) return reachable;

    final drawCount = drawThree ? 3 : 1;
    // Generous cap: the cycle repeats well within this many draws.
    final maxSteps = total * (total + 1) + 1;

    for (int step = 0; step < maxSteps; step++) {
      if (drawPile.isNotEmpty) {
        final count = min(drawCount, drawPile.length);
        for (int i = 0; i < count; i++) {
          wastePile.add(drawPile.removeLast());
        }
        reachable.add(wastePile.last);
      } else if (wastePile.isNotEmpty) {
        drawPile = wastePile.reversed.toList();
        wastePile.clear();
      } else {
        break;
      }
    }
    return reachable;
  }

  /// True if a King (other than one already at the bottom of [excludeCol])
  /// could be moved into an empty column.
  bool kingAvailableForEmptyColumn(
    int excludeCol,
    List<SolitairePlayingCard> reachable,
  ) {
    if (reachable.any((c) => c.rank == 13)) return true;
    for (int col = 0; col < 7; col++) {
      if (col == excludeCol) continue;
      final pile = tableau[col];
      for (int k = 1; k < pile.length; k++) {
        if (pile[k].faceUp && pile[k].rank == 13) return true;
      }
    }
    return false;
  }

  bool hasProductiveMove(bool drawThree) {
    final reachable = reachableStockCards(drawThree);

    // 1. Anything that can go up to a foundation.
    for (final card in reachable) {
      if (canGoToAnyFoundation(card)) return true;
    }
    for (final pile in tableau) {
      if (pile.isNotEmpty &&
          pile.last.faceUp &&
          canGoToAnyFoundation(pile.last)) {
        return true;
      }
    }

    // 2. Any stock/waste card that fits on the tableau.
    for (final card in reachable) {
      for (int col = 0; col < 7; col++) {
        if (canPlaceOnTableau(card, col)) return true;
      }
    }

    // 3. Tableau -> tableau moves that actually achieve something.
    for (int s = 0; s < 7; s++) {
      final src = tableau[s];
      for (int i = 0; i < src.length; i++) {
        if (!src[i].faceUp) continue;
        for (int d = 0; d < 7; d++) {
          if (d == s || !canPlaceOnTableau(src[i], d)) continue;

          if (i == 0) {
            // Empties the column: only useful if a King can take its place.
            if (src[i].rank != 13 &&
                kingAvailableForEmptyColumn(s, reachable)) {
              return true;
            }
          } else if (!src[i - 1].faceUp || canGoToAnyFoundation(src[i - 1])) {
            // Flips a face-down card, or exposes a card that can go up.
            return true;
          }
        }
      }
    }

    return false;
  }

  /// True when the game is guaranteed winnable and ready for Auto-Complete:
  /// no cards remain in stock/waste and every tableau card is face-up.
  bool get canAutoComplete {
    if (hasWon) return false;
    if (stock.isNotEmpty || waste.isNotEmpty) return false;
    return tableau.every((pile) => pile.every((card) => card.faceUp));
  }

  /// Finds the next tableau card that can move up to a foundation during
  /// Auto-Complete, picking the lowest rank first for a clean cascade.
  ({SolitaireSelection from, int foundationIndex})? nextAutoCompleteMove() {
    ({SolitaireSelection from, int foundationIndex})? best;
    int bestRank = 14;

    for (int col = 0; col < 7; col++) {
      final pile = tableau[col];
      if (pile.isEmpty || !pile.last.faceUp) continue;
      final card = pile.last;
      if (card.rank >= bestRank) continue;

      for (int f = 0; f < 4; f++) {
        if (canPlaceOnFoundation(card, f)) {
          bestRank = card.rank;
          best = (
            from: SolitaireSelection(
              zone: SolitairePileZone.tableau,
              pileIndex: col,
              cardIndex: pile.length - 1,
            ),
            foundationIndex: f,
          );
          break;
        }
      }
    }

    return best;
  }
}
