import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/tictactoe/models/tictactoe_mark.dart';

/// Draws an X (two strokes, one after the other) or an O (sweeping arc).
class TicTacToeMarkPainter extends CustomPainter {
  TicTacToeMarkPainter({
    required this.mark,
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final TicTacToeMark mark;
  final double progress;
  final Color color;
  final double strokeWidth;

  double _unit(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final pad = size.width * 0.24;
    final rect = Rect.fromLTWH(
      pad,
      pad,
      size.width - pad * 2,
      size.height - pad * 2,
    );

    if (mark == TicTacToeMark.x) {
      final first = _unit(progress * 2);
      final second = _unit(progress * 2 - 1);
      canvas.drawLine(
        rect.topLeft,
        Offset.lerp(rect.topLeft, rect.bottomRight, first)!,
        paint,
      );
      if (second > 0) {
        canvas.drawLine(
          rect.topRight,
          Offset.lerp(rect.topRight, rect.bottomLeft, second)!,
          paint,
        );
      }
    } else {
      canvas.drawArc(rect, -pi / 2, 2 * pi * progress, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant TicTacToeMarkPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.mark != mark ||
      old.strokeWidth != strokeWidth;
}
