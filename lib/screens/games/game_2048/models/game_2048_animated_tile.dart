class Game2048AnimatedTile {
  const Game2048AnimatedTile({
    required this.id,
    required this.value,
    required this.fromRow,
    required this.fromCol,
    required this.toRow,
    required this.toCol,
    this.isSpawned = false,
    this.isMerged = false,
  });

  final int id;
  final int value;
  final int fromRow;
  final int fromCol;
  final int toRow;
  final int toCol;
  final bool isSpawned;
  final bool isMerged;
}
