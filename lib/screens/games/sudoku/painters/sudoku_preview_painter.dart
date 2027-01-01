import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/game_preview_renderer.dart';
import 'package:quibspace/screens/games/sudoku/logic/sudoku_utils.dart';
import 'package:quibspace/screens/games/sudoku/painters/sudoku_grid_painter.dart';
import 'package:quibspace/screens/games/sudoku/theme/sudoku_palette.dart';

/// A puzzle in progress: given digits, a few entered ones and a selected cell
/// with its row/column/box and matching digits highlighted. The grid lines come
/// from the game's own [SudokuGridPainter].
class SudokuPreviewPainter extends CustomPainter {
  SudokuPreviewPainter({required this.isDark});

  final bool isDark;

  static const String _givens =
      '530070000600195000098000060800060003400803001700020006060000280000419005000080079';
  static const Map<int, int> _entered = {2: 4, 3: 6, 10: 7, 11: 2};
  static const int _selected = 10; // row 1, column 1 (a 7)

  int _valueAt(int i) {
    final given = _givens.codeUnitAt(i) - 0x30;
    return given != 0 ? given : (_entered[i] ?? 0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final p = SudokuPalette(isDark);
    canvas.save();
    canvas.scale(size.width / 300);

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 300),
      Paint()..color = p.background,
    );

    const margin = 12.0;
    const board = 300 - margin * 2;
    const cell = board / 9;
    canvas.translate(margin, margin);

    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, board, board),
        const Radius.circular(5),
      ),
    );

    final selValue = _valueAt(_selected);
    for (var i = 0; i < 81; i++) {
      final r = i ~/ 9;
      final c = i % 9;
      final value = _valueAt(i);
      final isGiven = _givens.codeUnitAt(i) != 0x30;
      final isSelected = i == _selected;
      final isRelated = !isSelected && sameUnit(_selected, i);
      final isSame = selValue != 0 && value == selValue && !isSelected;

      var bg = p.cell;
      if (isRelated) {
        bg = Color.alphaBlend(p.primary.withValues(alpha: 0.07), bg);
      }
      if (isSame) bg = Color.alphaBlend(p.primary.withValues(alpha: 0.18), bg);
      if (isSelected) {
        bg = Color.alphaBlend(p.primary.withValues(alpha: 0.28), bg);
      }

      canvas.drawRect(
        Rect.fromLTWH(c * cell, r * cell, cell, cell),
        Paint()..color = bg,
      );

      if (value != 0) {
        paintCenteredText(
          canvas,
          '$value',
          AppTypography.mono(
            fontSize: cell * 0.52,
            fontWeight: isGiven ? FontWeight.w800 : FontWeight.w600,
            color: isGiven ? p.fgPrimary : p.primary,
          ),
          Offset(c * cell + cell / 2, r * cell + cell / 2),
        );
      }
    }

    SudokuGridPainter(
      thin: p.border,
      thick: p.fgSecondary.withValues(alpha: 0.85),
    ).paint(canvas, const Size(board, board));

    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SudokuPreviewPainter old) =>
      old.isDark != isDark;
}
