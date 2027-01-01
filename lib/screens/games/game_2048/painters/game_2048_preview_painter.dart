import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/game_2048/theme/game_2048_palette.dart';
import 'package:quibspace/screens/games/game_preview_renderer.dart';

/// A mid-game board using the game's own tile colors.
class Game2048PreviewPainter extends CustomPainter {
  Game2048PreviewPainter({required this.isDark});

  final bool isDark;

  static const List<int> _values = [
    2, 4, 8, 16, //
    0, 2, 32, 64,
    4, 0, 128, 256,
    2, 8, 512, 1024,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300);

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 300),
      Paint()
        ..color = isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
    );

    const margin = 14.0;
    const boardSize = 300 - margin * 2;
    const pad = 10.0;
    const spacing = 8.0;
    const tile = (boardSize - pad * 2 - spacing * 3) / 4;

    // Board
    final boardRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(margin, margin, boardSize, boardSize),
      const Radius.circular(5),
    );
    canvas.drawRRect(
      boardRect,
      Paint()..color = isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
    );
    canvas.drawRRect(
      boardRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isDark ? 1.4 : 1.2
        ..color = isDark ? AppColors.borderDark : AppColors.borderLight,
    );

    // Slots and tiles
    for (var i = 0; i < 16; i++) {
      final left = margin + pad + (i % 4) * (tile + spacing);
      final top = margin + pad + (i ~/ 4) * (tile + spacing);
      final value = _values[i];
      final palette = Game2048Palette.forValue(value, isDark);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, tile, tile),
        const Radius.circular(5),
      );
      canvas.drawRRect(rect, Paint()..color = palette.background);
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = value >= 128 ? 1.5 : 1.0
          ..color = palette.border,
      );
      if (value != 0) {
        paintCenteredText(
          canvas,
          '$value',
          AppTypography.mono(
            fontSize: Game2048Palette.fontSizeFor(value, tile),
            fontWeight: FontWeight.w800,
            color: palette.foreground,
          ),
          Offset(left + tile / 2, top + tile / 2),
        );
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant Game2048PreviewPainter old) =>
      old.isDark != isDark;
}
