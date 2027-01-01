import 'dart:math';

import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';

/// The four card areas of a game plus the basic placement rules.
/// No Flutter and no widget state; scoring and selection live in the screen.
class SolitaireBoard {
  SolitaireBoard({
    required this.stock,
    required this.waste,
    required this.foundations,
    required this.tableau,
  });

  factory SolitaireBoard.empty() => SolitaireBoard(
    stock: [],
    waste: [],
    foundations: List.generate(4, (_) => <SolitairePlayingCard>[]),
    tableau: List.generate(7, (_) => <SolitairePlayingCard>[]),
  );

  /// A freshly shuffled and dealt game.
  factory SolitaireBoard.deal(Random random) {
    final deck = <SolitairePlayingCard>[
      for (final suit in SolitaireSuit.values)
        for (int rank = 1; rank <= 13; rank++)
          SolitairePlayingCard(suit: suit, rank: rank, faceUp: false),
    ]..shuffle(random);

    final tableau = List.generate(7, (_) => <SolitairePlayingCard>[]);
    int cursor = 0;
    for (int col = 0; col < 7; col++) {
      for (int row = 0; row <= col; row++) {
        final card = deck[cursor++];
        tableau[col].add(card.copyWith(faceUp: row == col));
      }
    }

    final stock = deck
        .sublist(cursor)
        .map((c) => c.copyWith(faceUp: false))
        .toList();

    return SolitaireBoard(
      stock: stock,
      waste: [],
      foundations: List.generate(4, (_) => <SolitairePlayingCard>[]),
      tableau: tableau,
    );
  }

  List<SolitairePlayingCard> stock;
  List<SolitairePlayingCard> waste;
  List<List<SolitairePlayingCard>> foundations;
  List<List<SolitairePlayingCard>> tableau;

  bool get hasWon => foundations.every((pile) => pile.length == 13);

  int get totalCards =>
      stock.length +
      waste.length +
      foundations.fold<int>(0, (n, p) => n + p.length) +
      tableau.fold<int>(0, (n, p) => n + p.length);

  // ---------------------------------------------------------------------------
  // Placement rules
  // ---------------------------------------------------------------------------

  bool canPlaceOnFoundation(SolitairePlayingCard card, int foundationIdx) {
    final pile = foundations[foundationIdx];
    if (pile.isEmpty) return card.rank == 1;
    final top = pile.last;
    return top.suit == card.suit && card.rank == top.rank + 1;
  }

  bool canPlaceOnTableau(SolitairePlayingCard leadCard, int tableauIdx) {
    final pile = tableau[tableauIdx];
    if (pile.isEmpty) return leadCard.rank == 13;
    final top = pile.last;
    if (!top.faceUp) return false;
    return top.isRed != leadCard.isRed && leadCard.rank == top.rank - 1;
  }

  bool canGoToAnyFoundation(SolitairePlayingCard card) {
    for (int f = 0; f < 4; f++) {
      if (canPlaceOnFoundation(card, f)) return true;
    }
    return false;
  }

  /// The cards that would move if [sel] were dragged / moved.
  List<SolitairePlayingCard> movingCardsFor(SolitaireSelection sel) {
    if (sel.zone == SolitairePileZone.waste) {
      if (waste.isEmpty) return const [];
      return [waste.last];
    }
    if (sel.zone == SolitairePileZone.foundation) {
      final pile = foundations[sel.pileIndex];
      if (pile.isEmpty) return const [];
      return [pile.last];
    }
    final pile = tableau[sel.pileIndex];
    if (sel.cardIndex < 0 || sel.cardIndex >= pile.length) return const [];
    final slice = pile.sublist(sel.cardIndex);
    if (slice.any((c) => !c.faceUp)) return const [];
    return slice;
  }

  // ---------------------------------------------------------------------------
  // Copy / save
  // ---------------------------------------------------------------------------

  static List<SolitairePlayingCard> _cloneCards(
    List<SolitairePlayingCard> list,
  ) => list.map((c) => c.copyWith()).toList();

  SolitaireBoard clone() => SolitaireBoard(
    stock: _cloneCards(stock),
    waste: _cloneCards(waste),
    foundations: foundations.map(_cloneCards).toList(),
    tableau: tableau.map(_cloneCards).toList(),
  );

  static List<List<int>> _encodeCards(List<SolitairePlayingCard> cards) => [
    for (final c in cards) c.toJson(),
  ];

  static List<List<List<int>>> _encodeMatrix(
    List<List<SolitairePlayingCard>> m,
  ) => [for (final pile in m) _encodeCards(pile)];

  static List<SolitairePlayingCard>? _decodeCards(Object? raw) {
    if (raw is! List) return null;
    final cards = <SolitairePlayingCard>[];
    for (final e in raw) {
      final card = SolitairePlayingCard.tryDecode(e);
      if (card == null) return null;
      cards.add(card);
    }
    return cards;
  }

  static List<List<SolitairePlayingCard>>? _decodeMatrix(
    Object? raw,
    int count,
  ) {
    if (raw is! List || raw.length != count) return null;
    final matrix = <List<SolitairePlayingCard>>[];
    for (final pile in raw) {
      final cards = _decodeCards(pile);
      if (cards == null) return null;
      matrix.add(cards);
    }
    return matrix;
  }

  Map<String, dynamic> toJson() => {
    'stock': _encodeCards(stock),
    'waste': _encodeCards(waste),
    'foundations': _encodeMatrix(foundations),
    'tableau': _encodeMatrix(tableau),
  };

  /// Returns null when any of the four areas is missing or malformed.
  static SolitaireBoard? tryDecode(Map raw) {
    final stock = _decodeCards(raw['stock']);
    final waste = _decodeCards(raw['waste']);
    final foundations = _decodeMatrix(raw['foundations'], 4);
    final tableau = _decodeMatrix(raw['tableau'], 7);
    if (stock == null ||
        waste == null ||
        foundations == null ||
        tableau == null) {
      return null;
    }
    return SolitaireBoard(
      stock: stock,
      waste: waste,
      foundations: foundations,
      tableau: tableau,
    );
  }
}
