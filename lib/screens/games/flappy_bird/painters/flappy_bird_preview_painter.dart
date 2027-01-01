import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_world.dart';
import 'package:quibspace/screens/games/flappy_bird/painters/flappy_bird_painter.dart';
import 'package:quibspace/screens/games/flappy_bird/theme/flappy_bird_palette.dart';

/// Close-up of the bird, drawn by the game's own [FlappyBirdPainter].
class FlappyBirdPreviewPainter extends CustomPainter {
  FlappyBirdPreviewPainter({required this.isDark});

  final bool isDark;

  /// How far to zoom in on the bird.
  static const double _zoom = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final world = FlappyBirdWorld()
      ..birdY = 185.0
      ..birdVy =
          -100.0 // slight upward tilt
      ..wing = 0.4
      ..cloudOffset = 130.0; // puts a cloud just behind the bird
    final repaint = ValueNotifier<int>(0);
    final painter = FlappyBirdPainter(
      world: world,
      palette: FlappyBirdPalette(isDark),
      repaint: repaint,
    );

    final scale = size.height / kWorldH;
    final bird = Offset(size.width * kBirdXFrac, world.birdY * scale);

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(_zoom);
    canvas.translate(-bird.dx, -bird.dy);
    painter.paint(canvas, size);
    canvas.restore();

    repaint.dispose();
  }

  @override
  bool shouldRepaint(covariant FlappyBirdPreviewPainter old) =>
      old.isDark != isDark;
}
