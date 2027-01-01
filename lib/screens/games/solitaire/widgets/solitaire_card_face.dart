import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';

class SolitaireCardFace extends StatelessWidget {
  const SolitaireCardFace({
    super.key,
    required this.card,
    required this.width,
    required this.height,
    required this.isDark,
    this.isSelected = false,
  });

  final SolitairePlayingCard card;
  final double width;
  final double height;
  final bool isDark;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFFF1F5F9) : AppColors.white;
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final suitColor = card.isRed
        ? AppColors.errorLight
        : AppColors.foregroundPrimaryLight;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOutCubic,
      width: width,
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: isSelected
              ? primary
              : (isDark
                    ? Colors.black.withValues(alpha: 0.35)
                    : AppColors.borderLight),
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: [
          if (isSelected)
            BoxShadow(
              color: primary.withValues(alpha: 0.45),
              blurRadius: 8,
              offset: const Offset(0, 3),
            )
          else if (isDark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 2,
              offset: const Offset(0, 1),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                card.rankLabel,
                style: AppTypography.mono(
                  fontSize: max(11, width * 0.24),
                  fontWeight: FontWeight.w800,
                  color: suitColor,
                  letterSpacing: 0,
                ),
              ),
              Icon(
                card.suit.icon,
                size: max(11, width * 0.22),
                color: suitColor,
              ),
            ],
          ),
          Expanded(
            child: Center(
              child: Icon(
                card.suit.icon,
                size: max(18, width * 0.44),
                color: suitColor.withValues(alpha: 0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
