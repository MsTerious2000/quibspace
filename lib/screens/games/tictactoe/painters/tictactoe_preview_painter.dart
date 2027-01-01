import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/screens/games/tictactoe/models/tictactoe_mark.dart';
import 'package:quibspace/screens/games/tictactoe/painters/tictactoe_mark_painter.dart';
import 'package:quibspace/screens/games/tictactoe/painters/tictactoe_win_line_painter.dart';
import 'package:quibspace/screens/games/tictactoe/theme/tictactoe_palette.dart';

/// A finished game: the board with real X and O marks (drawn by the game's own
/// [TicTacToeMarkPainter]) and the winning line.
class TicTacToePreviewPainter extends CustomPainter {
  TicTacToePreviewPainter({required this.isDark});

  final bool isDark;

  static const List<TicTacToeMark?> _marks = [
    TicTacToeMark.x, TicTacToeMark.o, null, //
    null, TicTacToeMark.x, TicTacToeMark.o,
    null, null, TicTacToeMark.x,
  ];
  static const List<int> _winLine = [0, 4, 8];

  @override
  void paint(Canvas canvas, Size size) {
    final p = TicTacToePalette(isDark);
    canvas.save();
    canvas.scale(size.width / 300);

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 300),
      Paint()
        ..color = isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
    );

    const gap = 10.0;
    const pad = 12.0;
    final cell = ((264 - pad * 2 - gap * 2) / 3).floorToDouble();
    final boardSize = cell * 3 + gap * 2 + pad * 2;
    final origin = (300 - boardSize) / 2;
    canvas.translate(origin, origin);

    // Board
    final boardRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, boardSize, boardSize),
      const Radius.circular(5),
    );
    canvas.drawRRect(boardRect, Paint()..color = p.surface);
    canvas.drawRRect(
      boardRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = p.border,
    );

    canvas.translate(pad, pad);
    final accent = p.primary;

    // Cells and marks
    for (var i = 0; i < 9; i++) {
      final left = (i % 3) * (cell + gap);
      final top = (i ~/ 3) * (cell + gap);
      final isWinCell = _winLine.contains(i);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, cell, cell),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..color = isWinCell
              ? Color.alphaBlend(accent.withValues(alpha: 0.14), p.cell)
              : p.cell,
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = isWinCell ? 2.0 : 1.0
          ..color = isWinCell ? accent : p.border,
      );

      final mark = _marks[i];
      if (mark != null) {
        canvas.save();
        canvas.translate(left, top);
        TicTacToeMarkPainter(
          mark: mark,
          progress: 1,
          color: mark == TicTacToeMark.x ? p.primary : p.error,
          strokeWidth: cell * 0.09,
        ).paint(canvas, Size(cell, cell));
        canvas.restore();
      }
    }

    // Winning line
    final inner = cell * 3 + gap * 2;
    TicTacToeWinLinePainter(
      animation: const AlwaysStoppedAnimation<double>(1),
      line: _winLine,
      cell: cell,
      gap: gap,
      color: accent,
    ).paint(canvas, Size(inner, inner));

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TicTacToePreviewPainter old) =>
      old.isDark != isDark;
}
