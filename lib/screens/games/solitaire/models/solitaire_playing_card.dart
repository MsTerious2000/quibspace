import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';

/// Named SolitairePlayingCard to avoid clashing with Flutter's Card widget.
class SolitairePlayingCard {
  const SolitairePlayingCard({
    required this.suit,
    required this.rank,
    this.faceUp = false,
  });

  final SolitaireSuit suit;
  final int rank; // 1 = Ace .. 13 = King
  final bool faceUp;

  String get rankLabel => switch (rank) {
    1 => 'A',
    11 => 'J',
    12 => 'Q',
    13 => 'K',
    _ => '$rank',
  };

  bool get isRed => suit.isRed;

  /// Stable unique identifier for this card (used for widget keys and flight tracking).
  String get id => '${suit.name}_$rank';

  SolitairePlayingCard copyWith({bool? faceUp}) => SolitairePlayingCard(
    suit: suit,
    rank: rank,
    faceUp: faceUp ?? this.faceUp,
  );

  /// Stored as [suitIndex, rank, faceUp(0/1)].
  List<int> toJson() => [suit.index, rank, faceUp ? 1 : 0];

  /// Returns null when [raw] is not a valid saved card.
  static SolitairePlayingCard? tryDecode(Object? raw) {
    if (raw is! List || raw.length != 3) return null;
    final s = raw[0];
    final r = raw[1];
    final u = raw[2];
    if (s is! int || r is! int || u is! int) return null;
    if (s < 0 || s >= SolitaireSuit.values.length || r < 1 || r > 13) {
      return null;
    }
    return SolitairePlayingCard(
      suit: SolitaireSuit.values[s],
      rank: r,
      faceUp: u == 1,
    );
  }
}
