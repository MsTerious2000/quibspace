import 'package:quibspace/screens/games/game_2048/logic/game_2048_board_logic.dart';

class Game2048UndoSnapshot {
  const Game2048UndoSnapshot({
    required this.board,
    required this.score,
    required this.isGameOver,
  });

  final List<List<int>> board;
  final int score;
  final bool isGameOver;

  Map<String, dynamic> toJson() => {
    'board': board,
    'score': score,
    'gameOver': isGameOver,
  };

  /// Returns null when [raw] is not a valid saved snapshot.
  static Game2048UndoSnapshot? tryDecode(Object? raw) {
    if (raw is! Map) return null;
    final board = Game2048BoardLogic.decodeBoard(raw['board']);
    final score = raw['score'];
    if (board == null || score is! int) return null;
    return Game2048UndoSnapshot(
      board: board,
      score: score,
      isGameOver: raw['gameOver'] == true,
    );
  }
}
