import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/game_preview_renderer.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';

/// A fan of three face-up cards, styled like the game's card faces.
class SolitairePreviewPainter extends CustomPainter {
  SolitairePreviewPainter({required this.isDark});

  final bool isDark;

  static const double _cardW = 118;
  static const double _cardH = _cardW * 1.42;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 300);

    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 300, 300),
      Paint()
        ..color = isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
    );

    const pivot = Offset(150, 225);
    _drawCard(canvas, pivot, -0.32, 'K', SolitaireSuit.spades);
    _drawCard(canvas, pivot, 0.32, 'Q', SolitaireSuit.diamonds);
    _drawCard(canvas, pivot, 0, 'A', SolitaireSuit.hearts);

    canvas.restore();
  }

  void _drawCard(
    Canvas canvas,
    Offset pivot,
    double angle,
    String rank,
    SolitaireSuit suit,
  ) {
    const w = _cardW;
    const h = _cardH;
    const pad = 4.0;

    final bg = isDark ? const Color(0xFFF1F5F9) : AppColors.white;
    final suitColor = suit.isRed
        ? AppColors.errorLight
        : AppColors.foregroundPrimaryLight;
    final rrect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-w / 2, -h, w, h),
      const Radius.circular(5),
    );

    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angle);

    // Shadow, face and border
    canvas.drawRRect(
      rrect.shift(const Offset(0, 2)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(rrect, Paint()..color = bg);
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = isDark
            ? Colors.black.withValues(alpha: 0.35)
            : AppColors.borderLight,
    );

    // Rank and small suit in the top row
    final rankSize = max(11.0, w * 0.24);
    final rankBox = paintTextAt(
      canvas,
      rank,
      AppTypography.mono(
        fontSize: rankSize,
        fontWeight: FontWeight.w800,
        color: suitColor,
        letterSpacing: 0,
      ),
      const Offset(-w / 2 + pad, -h + pad),
    );
    final smallIcon = max(11.0, w * 0.22);
    paintIconGlyph(
      canvas,
      suit.icon,
      smallIcon,
      suitColor,
      Offset(w / 2 - pad - smallIcon / 2, -h + pad + rankBox.height / 2),
    );

    // Big suit in the middle of the remaining space
    final bigIcon = max(18.0, w * 0.44);
    final rowBottom = -h + pad + rankBox.height;
    paintIconGlyph(
      canvas,
      suit.icon,
      bigIcon,
      suitColor.withValues(alpha: 0.9),
      Offset(0, (rowBottom + (-pad)) / 2),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SolitairePreviewPainter old) =>
      old.isDark != isDark;
}
