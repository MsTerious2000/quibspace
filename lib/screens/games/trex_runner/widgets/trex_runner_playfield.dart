import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_phase.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_world.dart';
import 'package:quibspace/screens/games/trex_runner/painters/trex_runner_painter.dart';
import 'package:quibspace/screens/games/trex_runner/theme/trex_runner_palette.dart';

class TRexRunnerPlayfield extends StatelessWidget {
  const TRexRunnerPlayfield({
    super.key,
    required this.world,
    required this.palette,
    required this.frame,
    required this.phase,
    required this.onJump,
  });

  final TRexRunnerWorld world;
  final TRexRunnerPalette palette;
  final Listenable frame;
  final TRexRunnerPhase phase;
  final VoidCallback onJump;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = palette;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: p.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => onJump(),
            child: CustomPaint(
              painter: TRexRunnerPainter(
                world: world,
                palette: p,
                repaint: frame,
              ),
              size: Size.infinite,
            ),
          ),

          // Start hint
          if (phase == TRexRunnerPhase.ready)
            Align(
              alignment: const Alignment(0, -0.45),
              child: IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'TAP TO START',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: p.fgPrimary,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Jump the cacti, duck the birds',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: p.fgSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
