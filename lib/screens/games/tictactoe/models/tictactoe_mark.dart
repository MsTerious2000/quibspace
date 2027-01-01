enum TicTacToeMark { x, o }

extension TicTacToeMarkX on TicTacToeMark {
  String get label => this == TicTacToeMark.x ? 'X' : 'O';
  TicTacToeMark get other =>
      this == TicTacToeMark.x ? TicTacToeMark.o : TicTacToeMark.x;
}
