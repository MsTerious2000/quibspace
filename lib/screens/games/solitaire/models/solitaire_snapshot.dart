import 'package:quibspace/screens/games/solitaire/logic/solitaire_board.dart';

/// One undo step: the board plus the counters at that moment.
class SolitaireSnapshot {
  const SolitaireSnapshot({
    required this.board,
    required this.moves,
    required this.score,
  });

  final SolitaireBoard board;
  final int moves;
  final int score;

  Map<String, dynamic> toJson() => {
    ...board.toJson(),
    'moves': moves,
    'score': score,
  };

  /// Returns null when [raw] is not a valid saved snapshot.
  static SolitaireSnapshot? tryDecode(Object? raw) {
    if (raw is! Map) return null;
    final board = SolitaireBoard.tryDecode(raw);
    final moves = raw['moves'];
    final score = raw['score'];
    if (board == null || moves is! int || score is! int) return null;
    return SolitaireSnapshot(board: board, moves: moves, score: score);
  }
}
