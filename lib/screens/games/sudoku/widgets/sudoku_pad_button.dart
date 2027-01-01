import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/games/sudoku/theme/sudoku_palette.dart';
import 'package:quibspace/screens/games/sudoku/widgets/sudoku_press_scale.dart';

class SudokuPadButton extends StatelessWidget {
  const SudokuPadButton({
    super.key,
    required this.number,
    required this.remaining,
    required this.enabled,
    required this.notesMode,
    required this.palette,
    required this.onTap,
  });

  final int number;
  final int remaining;
  final bool enabled;
  final bool notesMode;
  final SudokuPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SudokuPressScale(
      enabled: enabled,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.3,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: 54,
          decoration: BoxDecoration(
            color: notesMode
                ? palette.primary.withValues(alpha: 0.08)
                : palette.surface,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: palette.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$number',
                style: AppTypography.mono(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: notesMode ? palette.fgSecondary : palette.primary,
                ),
              ),
              Text(
                '$remaining',
                style: AppTypography.mono(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: palette.fgSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The 1-9 row of number buttons.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.remaining,
    required this.enabled,
    required this.notesMode,
    required this.palette,
    required this.onNumber,
  });

  /// How many of digit n are still to be placed.
  final int Function(int n) remaining;
  final bool enabled;
  final bool notesMode;
  final SudokuPalette palette;
  final void Function(int n) onNumber;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (int n = 1; n <= 9; n++) ...[
          if (n > 1) const SizedBox(width: 4),
          Expanded(
            child: SudokuPadButton(
              number: n,
              remaining: remaining(n),
              enabled: enabled && remaining(n) > 0,
              notesMode: notesMode,
              palette: palette,
              onTap: () => onNumber(n),
            ),
          ),
        ],
      ],
    );
  }
}
