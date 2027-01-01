import 'dart:math';

import 'package:quibspace/screens/games/sudoku/logic/sudoku_solver.dart';
import 'package:quibspace/screens/games/sudoku/models/sudoku_difficulty.dart';
import 'package:quibspace/screens/games/sudoku/models/sudoku_puzzle.dart';

/// Builds a random solved grid, then removes clues one by one while the
/// puzzle still has exactly one solution.
SudokuPuzzle generatePuzzle(SudokuDifficulty difficulty, Random random) {
  final solver = SudokuSolver(List.filled(81, 0), random: random, limit: 1)
    ..run();
  final solution = solver.firstSolution!;
  final puzzle = List<int>.of(solution);

  final order = List.generate(81, (i) => i)..shuffle(random);
  var clues = 81;
  for (final idx in order) {
    if (clues <= difficulty.clues) break;
    final backup = puzzle[idx];
    puzzle[idx] = 0;
    final solutions = (SudokuSolver(puzzle)..run()).count;
    if (solutions == 1) {
      clues--;
    } else {
      puzzle[idx] = backup; // removing it would make the puzzle ambiguous
    }
  }
  return SudokuPuzzle(puzzle: puzzle, solution: solution);
}
