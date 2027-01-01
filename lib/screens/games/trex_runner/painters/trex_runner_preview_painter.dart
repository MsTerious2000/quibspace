import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_obstacle.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_phase.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_world.dart';
import 'package:quibspace/screens/games/trex_runner/painters/trex_runner_painter.dart';
import 'package:quibspace/screens/games/trex_runner/theme/trex_runner_palette.dart';

/// The left square of the running world (dino, cacti, a bird, a cloud and the
/// ground), drawn by the game's own [TRexRunnerPainter].
class TRexRunnerPreviewPainter extends CustomPainter {
  TRexRunnerPreviewPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final world = TRexRunnerWorld()..cloudOffset = -10.0;
    world.obstacles.addAll([
      TRexRunnerObstacle(
        kind: TRexRunnerObstacleKind.cactus,
        x: 150,
        w: 48,
        h: 50,
        units: 2,
        large: true,
      ),
      TRexRunnerObstacle(
        kind: TRexRunnerObstacleKind.bird,
        x: 240,
        w: 42,
        h: 28,
        bottom: 42,
      ),
    ]);

    final repaint = ValueNotifier<int>(0);
    final painter = TRexRunnerPainter(
      world: world,
      palette: TRexRunnerPalette(isDark),
      repaint: repaint,
    );

    // The world is 600x300 and scales to the painter's width. Painting at
    // twice the width shows its left half (300x300 units) as a square.
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(-20, -30);
    painter.paint(canvas, Size(size.width * 2, size.height));
    canvas.restore();

    repaint.dispose();
  }

  @override
  bool shouldRepaint(covariant TRexRunnerPreviewPainter old) =>
      old.isDark != isDark;
}
