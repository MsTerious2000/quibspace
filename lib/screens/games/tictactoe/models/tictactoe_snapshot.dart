import 'package:quibspace/screens/games/tictactoe/models/tictactoe_mark.dart';

class TictactoeSnapshot {
  const TictactoeSnapshot({
    required this.board,
    required this.turn,
    required this.xWins,
    required this.oWins,
    required this.draws,
  });

  final List<TicTacToeMark?> board;
  final TicTacToeMark turn;
  final int xWins;
  final int oWins;
  final int draws;
}
