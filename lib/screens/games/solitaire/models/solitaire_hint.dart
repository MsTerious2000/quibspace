import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';

/// A suggested move, shown after the player has been idle for a while.
class SolitaireHint {
  const SolitaireHint({
    required this.message,
    this.from,
    this.toZone,
    this.toIndex = 0,
    this.drawStock = false,
  });

  final String message;
  final SolitaireSelection? from;
  final SolitairePileZone? toZone;
  final int toIndex;
  final bool drawStock;
}
