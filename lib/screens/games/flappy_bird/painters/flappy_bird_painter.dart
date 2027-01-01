import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_world.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_pipe.dart';
import 'package:quibspace/screens/games/flappy_bird/theme/flappy_bird_palette.dart';

class FlappyBirdPainter extends CustomPainter {
  FlappyBirdPainter({
    required this.world,
    required this.palette,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final FlappyBirdWorld world;
  final FlappyBirdPalette palette;

  // (x as fraction of the loop width, y, size)
  static const List<(double, double, double)> _clouds = [
    (0.08, 90.0, 1.0),
    (0.45, 170.0, 0.7),
    (0.78, 60.0, 0.85),
  ];

  static double _wrap(double v, double m) => ((v % m) + m) % m;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / kWorldH;
    final worldW = size.width / scale;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);

    // Sky
    canvas.drawRect(
      Rect.fromLTWH(0, 0, worldW, kWorldH),
      Paint()..color = palette.sky,
    );

    // Clouds (slow parallax)
    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: palette.isDark ? 0.07 : 0.55);
    final loopW = worldW + 160;
    for (final (frac, y, s) in _clouds) {
      final x = _wrap(frac * loopW - world.cloudOffset, loopW) - 80;
      _drawCloud(canvas, x, y, s, cloudPaint);
    }

    // Pipes
    for (final p in world.pipes) {
      _drawPipe(canvas, p);
    }

    // Ground
    _drawGround(canvas, worldW);

    // Bird
    _drawBird(canvas, worldW * kBirdXFrac);

    // Hit flash
    if (world.flash > 0) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, worldW, kWorldH),
        Paint()..color = Colors.white.withValues(alpha: world.flash * 0.6),
      );
    }

    canvas.restore();
  }

  void _drawCloud(Canvas canvas, double x, double y, double s, Paint paint) {
    canvas.drawCircle(Offset(x, y), 16 * s, paint);
    canvas.drawCircle(Offset(x + 18 * s, y - 8 * s), 20 * s, paint);
    canvas.drawCircle(Offset(x + 40 * s, y), 15 * s, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 6 * s, y, 58 * s, 16 * s),
        Radius.circular(8 * s),
      ),
      paint,
    );
  }

  void _drawPipe(Canvas canvas, FlappyBirdPipe p) {
    final fill = Paint()..color = palette.pipe;
    final edge = Paint()
      ..color = palette.pipeEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final shine = Paint()..color = Colors.white.withValues(alpha: 0.18);

    void body(Rect r) {
      canvas.drawRect(r, fill);
      canvas.drawRect(Rect.fromLTWH(r.left + 8, r.top, 6, r.height), shine);
      canvas.drawRect(r, edge);
    }

    void cap(Rect r) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(5));
      canvas.drawRRect(rr, fill);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(r.left + 6, r.top, 6, r.height),
          const Radius.circular(2),
        ),
        shine,
      );
      canvas.drawRRect(rr, edge);
    }

    // Top pipe (from the ceiling down to the gap)
    body(Rect.fromLTRB(p.x, -10, p.x + kPipeW, p.gapTop));
    cap(Rect.fromLTWH(p.x - 4, p.gapTop - kPipeCapH, kPipeW + 8, kPipeCapH));
    // Bottom pipe (from the gap down to the ground)
    body(Rect.fromLTRB(p.x, p.gapBottom, p.x + kPipeW, kGroundTop + 2));
    cap(Rect.fromLTWH(p.x - 4, p.gapBottom, kPipeW + 8, kPipeCapH));
  }

  void _drawGround(Canvas canvas, double worldW) {
    canvas.drawRect(
      Rect.fromLTWH(0, kGroundTop, worldW, kGroundH),
      Paint()..color = palette.ground,
    );
    canvas.drawLine(
      const Offset(0, kGroundTop),
      Offset(worldW, kGroundTop),
      Paint()
        ..color = palette.border
        ..strokeWidth = 4,
    );
    final stripe = Paint()..color = palette.border.withValues(alpha: 0.45);
    const step = 32.0;
    for (var x = -(world.groundOffset % step); x < worldW; x += step) {
      canvas.drawRect(Rect.fromLTWH(x, kGroundTop + 16, 16, 8), stripe);
    }
  }

  void _drawBird(Canvas canvas, double x) {
    final angle = world.dead
        ? 1.3
        : (world.birdVy / 700).clamp(-0.45, 1.2).toDouble();

    canvas.save();
    canvas.translate(x, world.birdY);
    canvas.rotate(angle);

    final body = Paint()..color = palette.bird;
    final edge = Paint()
      ..color = palette.birdEdge
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    // Body
    canvas.drawCircle(Offset.zero, kBirdR, body);
    canvas.drawCircle(Offset.zero, kBirdR, edge);

    // Wing
    canvas.save();
    canvas.translate(-5, 3);
    canvas.rotate(world.dead ? 0.7 : world.wing);
    final wing = Rect.fromCenter(center: Offset.zero, width: 15, height: 9);
    canvas.drawOval(wing, Paint()..color = palette.birdEdge);
    canvas.restore();

    // Beak
    final beak = Path()
      ..moveTo(kBirdR - 2, -2)
      ..quadraticBezierTo(kBirdR + 7.5, -0.5, kBirdR + 8.5, 2)
      ..quadraticBezierTo(kBirdR + 7.5, 4.5, kBirdR - 2, 6)
      ..quadraticBezierTo(kBirdR - 3.5, 2, kBirdR - 2, -2)
      ..close();
    canvas.drawPath(beak, Paint()..color = palette.beak);

    // Eye
    canvas.drawCircle(const Offset(6, -5), 4.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(world.dead ? 6 : 7.5, -5),
      2,
      Paint()..color = const Color(0xFF15343A),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant FlappyBirdPainter old) =>
      old.palette.isDark != palette.isDark || old.world != world;
}
