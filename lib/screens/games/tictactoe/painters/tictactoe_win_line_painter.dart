import 'package:material_ui/material_ui.dart';

/// Animated line struck through the three winning cells.
class TicTacToeWinLinePainter extends CustomPainter {
  TicTacToeWinLinePainter({
    required this.animation,
    required this.line,
    required this.cell,
    required this.gap,
    required this.color,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final List<int> line;
  final double cell;
  final double gap;
  final Color color;

  Offset _center(int idx) => Offset(
    (idx % 3) * (cell + gap) + cell / 2,
    (idx ~/ 3) * (cell + gap) + cell / 2,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final a = _center(line.first);
    final b = _center(line.last);
    final dir = (b - a) / (b - a).distance;
    final start = a - dir * (cell * 0.35);
    final end = b + dir * (cell * 0.35);
    final t = Curves.easeOutCubic.transform(animation.value);
    final tip = Offset.lerp(start, end, t)!;

    final glow = Paint()
      ..color = color.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.16
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.08
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(start, tip, glow);
    canvas.drawLine(start, tip, stroke);
  }

  @override
  bool shouldRepaint(covariant TicTacToeWinLinePainter old) =>
      old.line != line || old.cell != cell || old.color != color;
}
