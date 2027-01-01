import 'package:material_ui/material_ui.dart';

class SudokuGridPainter extends CustomPainter {
  SudokuGridPainter({required this.thin, required this.thick});

  final Color thin;
  final Color thick;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 9;
    final thinPaint = Paint()
      ..color = thin
      ..strokeWidth = 1;
    final thickPaint = Paint()
      ..color = thick
      ..strokeWidth = 2.2;

    for (int k = 1; k < 9; k++) {
      if (k % 3 == 0) continue;
      canvas.drawLine(
        Offset(k * cell, 0),
        Offset(k * cell, size.height),
        thinPaint,
      );
      canvas.drawLine(
        Offset(0, k * cell),
        Offset(size.width, k * cell),
        thinPaint,
      );
    }
    for (int k = 3; k < 9; k += 3) {
      canvas.drawLine(
        Offset(k * cell, 0),
        Offset(k * cell, size.height),
        thickPaint,
      );
      canvas.drawLine(
        Offset(0, k * cell),
        Offset(size.width, k * cell),
        thickPaint,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Offset.zero & size,
        const Radius.circular(5),
      ).deflate(1.1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = thick,
    );
  }

  @override
  bool shouldRepaint(covariant SudokuGridPainter old) =>
      old.thin != thin || old.thick != thick;
}
