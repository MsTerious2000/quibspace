import 'package:quibspace/screens/games/sudoku/logic/sudoku_utils.dart';

/// One undo step.
class SudokuSnapshot {
  const SudokuSnapshot({
    required this.values,
    required this.notes,
    required this.mistakes,
  });

  final List<int> values;
  final List<int> notes;
  final int mistakes;

  Map<String, dynamic> toJson() => {
    'values': values,
    'notes': notes,
    'mistakes': mistakes,
  };

  /// Returns null when [raw] is not a valid saved snapshot.
  static SudokuSnapshot? tryDecode(Object? raw) {
    if (raw is! Map) return null;
    final v = decodeInts(raw['values'], max: 9);
    final n = decodeInts(raw['notes'], max: 0x3FE);
    final m = raw['mistakes'];
    if (v == null || n == null || m is! int) return null;
    return SudokuSnapshot(values: v, notes: n, mistakes: m);
  }
}
