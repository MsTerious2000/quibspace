import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/tictactoe/theme/tictactoe_palette.dart';

class TicTacToeTurnChip extends StatelessWidget {
  const TicTacToeTurnChip({
    super.key,
    required this.label,
    required this.active,
    required this.palette,
    this.color,
  });

  final String label;
  final bool active;
  final TicTacToePalette palette;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final accent = color ?? palette.primary;
    return AnimatedScale(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      scale: active ? 1.06 : 1.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? accent.withValues(alpha: 0.14) : palette.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: active ? accent : palette.border,
            width: active ? 1.8 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.mono(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? accent : palette.fgSecondary,
          ),
        ),
      ),
    );
  }
}
