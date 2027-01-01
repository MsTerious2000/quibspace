import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_suit.dart';

class SolitaireEmptySlot extends StatelessWidget {
  const SolitaireEmptySlot({
    super.key,
    required this.isDark,
    required this.label,
    this.suit,
    this.highlighted = false,
  });

  final bool isDark;
  final String label;
  final SolitaireSuit? suit;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final bg = isDark
        ? AppColors.surfaceDark.withValues(alpha: 0.55)
        : AppColors.surfaceLight.withValues(alpha: 0.7);
    final borderColor = highlighted
        ? primary
        : (isDark
              ? AppColors.borderDark.withValues(alpha: 0.65)
              : AppColors.borderLight);

    final suitColor = suit == null
        ? primary.withValues(alpha: 0.55)
        : (suit!.isRed
                  ? (isDark ? const Color(0xFFFF6B6B) : AppColors.errorLight)
                  : (isDark
                        ? const Color(0xFFF1F5F9)
                        : AppColors.foregroundPrimaryLight))
              .withValues(alpha: 0.55);

    return AnimatedScale(
      duration: const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      scale: highlighted ? 1.03 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: highlighted ? primary.withValues(alpha: 0.14) : bg,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: borderColor,
            width: highlighted ? 1.8 : 1.0,
          ),
        ),
        alignment: Alignment.center,
        child: suit != null
            ? Icon(suit!.icon, color: suitColor)
            : label.isEmpty
            ? null
            : Text(
                label,
                style: AppTypography.mono(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: primary.withValues(alpha: 0.55),
                ),
              ),
      ),
    );
  }
}
