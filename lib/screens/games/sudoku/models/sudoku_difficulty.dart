enum SudokuDifficulty { easy, medium, hard }

extension SudokuDifficultyX on SudokuDifficulty {
  String get label => switch (this) {
    SudokuDifficulty.easy => 'Easy',
    SudokuDifficulty.medium => 'Medium',
    SudokuDifficulty.hard => 'Hard',
  };

  /// Number of given digits to aim for (the generator keeps the puzzle unique,
  /// so very low targets may end up with a few more clues).
  int get clues => switch (this) {
    SudokuDifficulty.easy => 40,
    SudokuDifficulty.medium => 32,
    SudokuDifficulty.hard => 27,
  };
}
