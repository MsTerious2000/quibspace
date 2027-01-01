import 'dart:math';

import 'package:quibspace/screens/games/game_2048/logic/game_2048_tile_id_generator.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_animated_tile.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_move_direction.dart';

const int kGridSize = 4;

class MoveResult {
  const MoveResult({
    required this.board,
    required this.tiles,
    required this.gainedScore,
  });

  final List<List<int>> board;
  final List<Game2048AnimatedTile> tiles;
  final int gainedScore;
}

/// Pure 2048 rules: no Flutter, no widget state.
abstract final class Game2048BoardLogic {
  static List<List<int>> emptyBoard() =>
      List.generate(kGridSize, (_) => List.filled(kGridSize, 0));

  static List<List<int>> cloneBoard(List<List<int>> source) =>
      List.generate(kGridSize, (r) => List<int>.from(source[r]));

  static List<List<int>>? decodeBoard(Object? raw) {
    if (raw is! List || raw.length != kGridSize) return null;
    final board = <List<int>>[];
    for (final row in raw) {
      if (row is! List || row.length != kGridSize) return null;
      final cells = <int>[];
      for (final v in row) {
        if (v is! int || v < 0) return null;
        cells.add(v);
      }
      board.add(cells);
    }
    return board;
  }

  static bool canMove(List<List<int>> board) {
    for (int r = 0; r < kGridSize; r++) {
      for (int c = 0; c < kGridSize; c++) {
        final val = board[r][c];
        if (val == 0) return true;
        if (c + 1 < kGridSize && board[r][c + 1] == val) return true;
        if (r + 1 < kGridSize && board[r + 1][c] == val) return true;
      }
    }
    return false;
  }

  /// Row/column of the smallest non-zero tile, or null if the board is empty.
  static (int, int)? lowestTileCell(List<List<int>> board) {
    (int, int)? best;
    var lowest = 0x7fffffff;
    for (var r = 0; r < kGridSize; r++) {
      for (var c = 0; c < kGridSize; c++) {
        final v = board[r][c];
        if (v > 0 && v < lowest) {
          lowest = v;
          best = (r, c);
        }
      }
    }
    return best;
  }

  /// Places a 2 (90%) or 4 (10%) on a random empty cell of [board].
  /// Returns (row, col, value), or null if the board is full.
  static (int, int, int)? spawnTile(List<List<int>> board, Random random) {
    final emptyCells = <(int, int)>[];
    for (int r = 0; r < kGridSize; r++) {
      for (int c = 0; c < kGridSize; c++) {
        if (board[r][c] == 0) emptyCells.add((r, c));
      }
    }
    if (emptyCells.isEmpty) return null;

    final (r, c) = emptyCells[random.nextInt(emptyCells.length)];
    final value = random.nextInt(10) == 0 ? 4 : 2;
    board[r][c] = value;
    return (r, c, value);
  }

  static Game2048AnimatedTile _spawnedTile(
    (int, int, int) spawn,
    Game2048TileIdGenerator ids,
  ) {
    return Game2048AnimatedTile(
      id: ids.next(),
      value: spawn.$3,
      fromRow: spawn.$1,
      fromCol: spawn.$2,
      toRow: spawn.$1,
      toCol: spawn.$2,
      isSpawned: true,
    );
  }

  /// A fresh board with two spawned tiles.
  static ({List<List<int>> board, List<Game2048AnimatedTile> tiles}) newGame(
    Random random,
    Game2048TileIdGenerator ids,
  ) {
    final board = emptyBoard();
    final tiles = <Game2048AnimatedTile>[];
    for (var i = 0; i < 2; i++) {
      final spawn = spawnTile(board, random);
      if (spawn != null) tiles.add(_spawnedTile(spawn, ids));
    }
    return (board: board, tiles: tiles);
  }

  /// Static (non-animating) tiles for every filled cell.
  static List<Game2048AnimatedTile> tilesFromBoard(
    List<List<int>> board,
    Game2048TileIdGenerator ids,
  ) {
    final tiles = <Game2048AnimatedTile>[];
    for (int r = 0; r < kGridSize; r++) {
      for (int c = 0; c < kGridSize; c++) {
        final v = board[r][c];
        if (v != 0) {
          tiles.add(
            Game2048AnimatedTile(
              id: ids.next(),
              value: v,
              fromRow: r,
              fromCol: c,
              toRow: r,
              toCol: c,
            ),
          );
        }
      }
    }
    return tiles;
  }

  static (int, int) _coords(
    int lineIndex,
    int posInLine,
    Game2048MoveDirection d,
  ) {
    switch (d) {
      case Game2048MoveDirection.left:
        return (lineIndex, posInLine);
      case Game2048MoveDirection.right:
        return (lineIndex, kGridSize - 1 - posInLine);
      case Game2048MoveDirection.up:
        return (posInLine, lineIndex);
      case Game2048MoveDirection.down:
        return (kGridSize - 1 - posInLine, lineIndex);
    }
  }

  /// Applies a move to [board] (which is not mutated). Returns null when the
  /// move changes nothing.
  static MoveResult? computeMove({
    required List<List<int>> board,
    required Game2048MoveDirection direction,
    required Random random,
    required Game2048TileIdGenerator ids,
  }) {
    final nextBoard = emptyBoard();
    final tiles = <Game2048AnimatedTile>[];
    bool moved = false;
    int gainedScore = 0;

    for (int lineIdx = 0; lineIdx < kGridSize; lineIdx++) {
      final entries = <({int value, int origPos})>[];
      for (int pos = 0; pos < kGridSize; pos++) {
        final (r, c) = _coords(lineIdx, pos, direction);
        final v = board[r][c];
        if (v != 0) entries.add((value: v, origPos: pos));
      }

      int targetPos = 0;
      int i = 0;
      while (i < entries.length) {
        final (toR, toC) = _coords(lineIdx, targetPos, direction);

        if (i + 1 < entries.length &&
            entries[i].value == entries[i + 1].value) {
          final mergedVal = entries[i].value * 2;
          final (fromR1, fromC1) = _coords(
            lineIdx,
            entries[i].origPos,
            direction,
          );
          final (fromR2, fromC2) = _coords(
            lineIdx,
            entries[i + 1].origPos,
            direction,
          );

          nextBoard[toR][toC] = mergedVal;
          gainedScore += mergedVal;
          if (entries[i].origPos != targetPos ||
              entries[i + 1].origPos != targetPos) {
            moved = true;
          }

          // The two constituent tiles slide into the merge cell...
          tiles.add(
            Game2048AnimatedTile(
              id: ids.next(),
              value: entries[i].value,
              fromRow: fromR1,
              fromCol: fromC1,
              toRow: toR,
              toCol: toC,
            ),
          );
          tiles.add(
            Game2048AnimatedTile(
              id: ids.next(),
              value: entries[i + 1].value,
              fromRow: fromR2,
              fromCol: fromC2,
              toRow: toR,
              toCol: toC,
            ),
          );
          // ...and the merged tile pops in on top.
          tiles.add(
            Game2048AnimatedTile(
              id: ids.next(),
              value: mergedVal,
              fromRow: toR,
              fromCol: toC,
              toRow: toR,
              toCol: toC,
              isMerged: true,
            ),
          );

          targetPos++;
          i += 2;
        } else {
          final (fromR, fromC) = _coords(
            lineIdx,
            entries[i].origPos,
            direction,
          );

          nextBoard[toR][toC] = entries[i].value;
          if (entries[i].origPos != targetPos) moved = true;

          tiles.add(
            Game2048AnimatedTile(
              id: ids.next(),
              value: entries[i].value,
              fromRow: fromR,
              fromCol: fromC,
              toRow: toR,
              toCol: toC,
            ),
          );

          targetPos++;
          i += 1;
        }
      }
    }

    if (!moved) return null;

    final spawn = spawnTile(nextBoard, random);
    if (spawn != null) tiles.add(_spawnedTile(spawn, ids));

    return MoveResult(board: nextBoard, tiles: tiles, gainedScore: gainedScore);
  }
}
