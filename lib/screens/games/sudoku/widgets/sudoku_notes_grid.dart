import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/sudoku/theme/sudoku_palette.dart';

/// Pencil marks laid out on a 3x3 grid inside a cell.
class SudokuNotesGrid extends StatelessWidget {
  const SudokuNotesGrid({
    super.key,
    required this.mask,
    required this.highlight,
    required this.cell,
    required this.palette,
  });

  final int mask;
  final int highlight;
  final double cell;
  final SudokuPalette palette;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(cell * 0.06),
      child: Column(
        children: [
          for (int row = 0; row < 3; row++)
            Expanded(
              child: Row(
                children: [
                  for (int col = 0; col < 3; col++)
                    Expanded(child: _note(row * 3 + col + 1)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _note(int d) {
    if ((mask & (1 << d)) == 0) return const SizedBox.shrink();
    final hot = d == highlight;
    return Center(
      child: Text(
        '$d',
        style: AppTypography.mono(
          fontSize: cell * 0.22,
          fontWeight: hot ? FontWeight.w800 : FontWeight.w600,
          color: hot ? palette.primary : palette.fgSecondary,
        ),
      ),
    );
  }
}
