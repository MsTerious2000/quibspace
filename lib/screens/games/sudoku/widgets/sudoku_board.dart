import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/sudoku/logic/sudoku_utils.dart';
import 'package:quibspace/screens/games/sudoku/painters/sudoku_grid_painter.dart';
import 'package:quibspace/screens/games/sudoku/theme/sudoku_palette.dart';
import 'package:quibspace/screens/games/sudoku/widgets/sudoku_notes_grid.dart';

/// The 9x9 board: cells, highlights, intro wave, completion ripple, error
/// shake and the grid lines. Sizes itself to the largest square that fits.
class SudokuBoard extends StatelessWidget {
  const SudokuBoard({
    super.key,
    required this.values,
    required this.notes,
    required this.solution,
    required this.given,
    required this.selected,
    required this.flashCells,
    required this.flashOrigin,
    required this.errorIndex,
    required this.introController,
    required this.flashController,
    required this.errorController,
    required this.cellAnimation,
    required this.palette,
    required this.onCellTap,
  });

  final List<int> values;
  final List<int> notes;
  final List<int> solution;
  final List<bool> given;
  final int? selected;
  final Set<int> flashCells;
  final int flashOrigin;
  final int errorIndex;
  final AnimationController introController;
  final AnimationController flashController;
  final AnimationController errorController;
  final Listenable cellAnimation;
  final SudokuPalette palette;
  final void Function(int index) onCellTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = min(constraints.maxWidth, constraints.maxHeight);
        final cell = size / 9;
        final p = palette;

        return SizedBox(
          width: size,
          height: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: Stack(
              children: [
                for (int i = 0; i < 81; i++)
                  Positioned(
                    left: (i % 9) * cell,
                    top: (i ~/ 9) * cell,
                    width: cell,
                    height: cell,
                    child: _buildCell(i, cell),
                  ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: SudokuGridPainter(
                        thin: p.border,
                        thick: p.fgSecondary.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCell(int i, double cell) {
    final p = palette;
    final r = i ~/ 9;
    final c = i % 9;
    final value = values[i];
    final sel = selected;
    final selValue = sel == null ? 0 : values[sel];
    final isSelected = sel == i;
    final isRelated = sel != null && !isSelected && sameUnit(sel, i);
    final isSame = selValue != 0 && value == selValue && !isSelected;
    final isWrong = value != 0 && value != solution[i];
    final isGiven = given[i];

    var bg = p.cell;
    if (isRelated) bg = Color.alphaBlend(p.primary.withValues(alpha: 0.07), bg);
    if (isSame) bg = Color.alphaBlend(p.primary.withValues(alpha: 0.18), bg);
    if (isSelected) {
      bg = Color.alphaBlend(p.primary.withValues(alpha: 0.28), bg);
    }
    if (isWrong) bg = Color.alphaBlend(p.error.withValues(alpha: 0.14), bg);

    final textColor = isWrong ? p.error : (isGiven ? p.fgPrimary : p.primary);
    final textStyle = AppTypography.mono(
      fontSize: cell * 0.52,
      fontWeight: isGiven ? FontWeight.w800 : FontWeight.w600,
      color: textColor,
    );

    Widget? content;
    if (value != 0) {
      content = isGiven
          ? Text('$value', style: textStyle)
          : TweenAnimationBuilder<double>(
              key: ValueKey('v_${i}_$value'),
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 280),
              builder: (context, t, child) => Opacity(
                opacity: clamp01(t * 2),
                child: Transform.scale(
                  scale: 0.5 + 0.5 * Curves.easeOutBack.transform(t),
                  child: child,
                ),
              ),
              child: Text('$value', style: textStyle),
            );
    } else if (notes[i] != 0) {
      content = SudokuNotesGrid(
        mask: notes[i],
        highlight: selValue,
        cell: cell,
        palette: p,
      );
    }

    final flashRow = flashOrigin ~/ 9;
    final flashCol = flashOrigin % 9;
    final flashDelay = ((r - flashRow).abs() + (c - flashCol).abs()) * 0.035;
    final introDelay = (r + c) * 0.03;

    return AnimatedBuilder(
      animation: cellAnimation,
      builder: (context, _) {
        // Cells pop in as a diagonal wave when a puzzle starts.
        final intro = Interval(
          introDelay,
          min(1.0, introDelay + 0.4),
          curve: Curves.easeOutCubic,
        ).transform(introController.value);

        // Ripple for a completed row/column/box (and the whole board on a win).
        var flash = 0.0;
        if (flashCells.contains(i)) {
          final ft = clamp01((flashController.value - flashDelay) / 0.4);
          flash = sin(pi * ft);
        }

        // Shake the cell when a wrong number is entered.
        var dx = 0.0;
        if (errorIndex == i) {
          final t = errorController.value;
          dx = sin(t * pi * 6) * 5 * (1 - t);
        }

        return Opacity(
          opacity: intro,
          child: Transform.translate(
            offset: Offset(dx, 0),
            child: Transform.scale(
              scale: 0.7 + 0.3 * intro,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onCellTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  curve: Curves.easeOutCubic,
                  color: bg,
                  child: Container(
                    color: p.primary.withValues(alpha: 0.35 * flash),
                    alignment: Alignment.center,
                    child: content,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
