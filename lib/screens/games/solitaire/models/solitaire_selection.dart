import 'solitaire_pile_zone.dart';

class SolitaireSelection {
  const SolitaireSelection({
    required this.zone,
    required this.pileIndex,
    this.cardIndex = 0,
  });

  final SolitairePileZone zone;
  final int pileIndex;
  final int cardIndex;
}
