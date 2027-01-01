import 'dart:math';

import 'package:quibspace/screens/games/sudoku/logic/sudoku_utils.dart';

/// Backtracking solver (most-constrained cell first, bitmask candidates).
/// Used both to build a random solved grid and to count solutions so every
/// generated puzzle has exactly one.
class SudokuSolver {
  SudokuSolver(List<int> start, {this.random, this.limit = 2})
    : grid = List<int>.of(start) {
    for (int i = 0; i < 81; i++) {
      final v = grid[i];
      if (v != 0) _mark(i, v);
    }
  }

  final List<int> grid;
  final Random? random;
  final int limit;
  int count = 0;
  List<int>? firstSolution;

  final List<int> _rows = List.filled(9, 0);
  final List<int> _cols = List.filled(9, 0);
  final List<int> _boxes = List.filled(9, 0);

  void _mark(int i, int v) {
    final bit = 1 << v;
    _rows[i ~/ 9] |= bit;
    _cols[i % 9] |= bit;
    _boxes[boxOf(i)] |= bit;
  }

  void _unmark(int i, int v) {
    final bit = ~(1 << v);
    _rows[i ~/ 9] &= bit;
    _cols[i % 9] &= bit;
    _boxes[boxOf(i)] &= bit;
  }

  void run() => _search();

  void _search() {
    if (count >= limit) return;

    var best = -1;
    var bestMask = 0;
    var bestCount = 10;
    for (int i = 0; i < 81; i++) {
      if (grid[i] != 0) continue;
      final avail = ~(_rows[i ~/ 9] | _cols[i % 9] | _boxes[boxOf(i)]) & 0x3FE;
      final n = popCount(avail);
      if (n == 0) return; // dead end
      if (n < bestCount) {
        bestCount = n;
        best = i;
        bestMask = avail;
        if (n == 1) break;
      }
    }

    if (best == -1) {
      count++;
      firstSolution ??= List<int>.of(grid);
      return;
    }

    final values = [
      for (int v = 1; v <= 9; v++)
        if ((bestMask & (1 << v)) != 0) v,
    ];
    if (random != null) values.shuffle(random);

    for (final v in values) {
      grid[best] = v;
      _mark(best, v);
      _search();
      _unmark(best, v);
      grid[best] = 0;
      if (count >= limit) return;
    }
  }
}
