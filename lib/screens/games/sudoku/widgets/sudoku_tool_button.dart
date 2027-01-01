import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/sudoku/theme/sudoku_palette.dart';
import 'package:quibspace/screens/games/sudoku/widgets/sudoku_press_scale.dart';

class SudokuToolButton extends StatelessWidget {
  const SudokuToolButton({
    super.key,
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.active = false,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final SudokuPalette palette;
  final VoidCallback onTap;
  final bool active;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SudokuPressScale(
      enabled: enabled,
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: enabled ? 1.0 : 0.4,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              width: 52,
              height: 40,
              decoration: BoxDecoration(
                color: active
                    ? palette.primary.withValues(alpha: 0.16)
                    : palette.surface,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: active ? palette.primary : palette.border,
                  width: active ? 1.8 : 1.0,
                ),
              ),
              child: Icon(
                icon,
                size: 22,
                color: active ? palette.primary : palette.fgPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: active ? palette.primary : palette.fgSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
