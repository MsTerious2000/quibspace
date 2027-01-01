import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/trex_runner/constants/trex_runner_constants.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_obstacle.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_phase.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_world.dart';
import 'package:quibspace/screens/games/trex_runner/theme/trex_runner_palette.dart';

class TRexRunnerPainter extends CustomPainter {
  TRexRunnerPainter({
    required this.world,
    required this.palette,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final TRexRunnerWorld world;
  final TRexRunnerPalette palette;

  // (x as fraction of the loop width, y, size)
  static const List<(double, double, double)> _clouds = [
    (0.1, 40.0, 1.0),
    (0.5, 85.0, 0.7),
    (0.82, 30.0, 0.85),
  ];

  // Ground texture: (x, y below the ground line, width), repeating every
  // worldW units.
  static const List<(double, double, double)> _bumps = [
    (20.0, 10.0, 4.0),
    (70.0, 18.0, 8.0),
    (130.0, 8.0, 3.0),
    (190.0, 15.0, 6.0),
    (250.0, 9.0, 4.0),
    (300.0, 20.0, 10.0),
    (360.0, 11.0, 3.0),
    (420.0, 16.0, 7.0),
    (480.0, 8.0, 4.0),
    (540.0, 19.0, 6.0),
  ];

  static double _wrap(double v, double m) => ((v % m) + m) % m;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / TRexRunnerConstants.worldW;
    canvas.save();
    canvas.scale(scale);

    // Sky
    canvas.drawRect(
      const Rect.fromLTWH(
        0,
        0,
        TRexRunnerConstants.worldW,
        TRexRunnerConstants.worldH,
      ),
      Paint()..color = palette.sky,
    );

    // Clouds (slow parallax)
    final cloudPaint = Paint()
      ..color = Colors.white.withValues(alpha: palette.isDark ? 0.07 : 0.55);
    const loopW = TRexRunnerConstants.worldW + 120;
    for (final (frac, y, s) in _clouds) {
      final x = _wrap(frac * loopW - world.cloudOffset, loopW) - 60;
      _drawCloud(canvas, x, y, s, cloudPaint);
    }

    _drawGround(canvas);

    for (final o in world.obstacles) {
      if (o.kind == TRexRunnerObstacleKind.cactus) {
        _drawCactus(canvas, o);
      } else {
        _drawBird(canvas, o);
      }
    }

    _drawDino(canvas);

    canvas.restore();
  }

  void _drawCloud(Canvas canvas, double x, double y, double s, Paint paint) {
    canvas.drawCircle(Offset(x, y), 10 * s, paint);
    canvas.drawCircle(Offset(x + 13 * s, y - 6 * s), 13 * s, paint);
    canvas.drawCircle(Offset(x + 28 * s, y), 10 * s, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 4 * s, y, 42 * s, 10 * s),
        Radius.circular(5 * s),
      ),
      paint,
    );
  }

  void _drawGround(Canvas canvas) {
    const groundY = TRexRunnerConstants.groundY;
    const worldW = TRexRunnerConstants.worldW;

    final line = Paint()
      ..color = palette.fgSecondary
      ..strokeWidth = 2;
    canvas.drawLine(
      const Offset(0, groundY),
      const Offset(worldW, groundY),
      line,
    );

    final bump = Paint()..color = palette.fgSecondary.withValues(alpha: 0.6);
    for (final (bx, by, bw) in _bumps) {
      final x = _wrap(bx - world.groundOffset, worldW);
      canvas.drawRect(Rect.fromLTWH(x, groundY + by, bw, 2), bump);
    }
  }

  void _drawCactus(Canvas canvas, TRexRunnerObstacle o) {
    final paint = Paint()..color = palette.cactus;
    final unitW = o.large ? 22.0 : 16.0;
    final top = TRexRunnerConstants.groundY - o.h;

    for (var i = 0; i < o.units; i++) {
      final left = o.x + i * (unitW + 4);
      final trunkW = unitW * 0.4;
      final trunkX = left + (unitW - trunkW) / 2;

      // Trunk
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(trunkX, top, trunkW, o.h),
          Radius.circular(trunkW / 2),
        ),
        paint,
      );
      // Left arm
      final armY = top + o.h * 0.45;
      canvas.drawRect(Rect.fromLTWH(left, armY, trunkX - left + 1, 4), paint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, armY - o.h * 0.22, 4, o.h * 0.22 + 4),
          const Radius.circular(2),
        ),
        paint,
      );
      // Right arm
      final armY2 = top + o.h * 0.3;
      canvas.drawRect(
        Rect.fromLTWH(
          trunkX + trunkW - 1,
          armY2,
          left + unitW - trunkX - trunkW + 1,
          4,
        ),
        paint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + unitW - 4, armY2 - o.h * 0.2, 4, o.h * 0.2 + 4),
          const Radius.circular(2),
        ),
        paint,
      );
    }
  }

  void _drawBird(Canvas canvas, TRexRunnerObstacle o) {
    final x = o.x;
    final y = TRexRunnerConstants.groundY - o.bottom - o.h;
    final paint = Paint()..color = palette.bird;
    final wingUp = ((world.time * 8).floor() % 2) == 0;

    // Body
    canvas.drawOval(Rect.fromLTWH(x + 10, y + 9, 30, 12), paint);
    // Head
    canvas.drawCircle(Offset(x + 9, y + 14), 6, paint);
    // Beak (the bird flies to the left)
    canvas.drawPath(
      Path()
        ..moveTo(x + 4, y + 11)
        ..lineTo(x - 6, y + 15)
        ..lineTo(x + 4, y + 18)
        ..close(),
      paint,
    );
    // Tail
    canvas.drawPath(
      Path()
        ..moveTo(x + 38, y + 12)
        ..lineTo(x + 46, y + 10)
        ..lineTo(x + 46, y + 20)
        ..lineTo(x + 38, y + 18)
        ..close(),
      paint,
    );
    // Wing
    final wing = Path();
    if (wingUp) {
      wing
        ..moveTo(x + 16, y + 11)
        ..lineTo(x + 32, y + 11)
        ..lineTo(x + 30, y + 1)
        ..close();
    } else {
      wing
        ..moveTo(x + 16, y + 19)
        ..lineTo(x + 32, y + 19)
        ..lineTo(x + 30, y + 27)
        ..close();
    }
    canvas.drawPath(wing, paint);
    // Eye
    canvas.drawCircle(Offset(x + 9, y + 12), 1.8, Paint()..color = palette.sky);
  }

  void _drawDino(Canvas canvas) {
    final w = world;
    final paint = Paint()..color = palette.fgPrimary;
    final eyePaint = Paint()..color = palette.sky;
    final frame = (w.time * 12).floor() % 2;
    final running = !w.dead && w.onGround && w.speed > 0 && w.distance > 0;
    const dx = TRexRunnerConstants.dinoX;

    void px(double x, double y, double width, double height, [Paint? p]) {
      canvas.drawRect(Rect.fromLTWH(dx + x, y, width, height), p ?? paint);
    }

    if (w.ducking) {
      final top =
          TRexRunnerConstants.groundY - w.lift - TRexRunnerConstants.duckH;

      px(0, top + 6, 4, 8);
      px(4, top + 8, 4, 8);
      px(8, top + 10, 4, 8);

      px(12, top + 8, 22, 12);
      px(16, top + 6, 18, 2);

      px(30, top + 20, 4, 2);
      px(32, top + 22, 2, 2);

      px(34, top + 2, 22, 12);
      px(36, top, 18, 2);
      px(44, top + 14, 12, 2);
      px(42, top + 16, 10, 2);

      _drawEye(canvas, Offset(dx + 40, top + 5), eyePaint, w.dead);

      if (!running) {
        px(16, top + 20, 4, 8);
        px(16, top + 26, 6, 2);
        px(24, top + 20, 4, 8);
        px(24, top + 26, 6, 2);
      } else if (frame == 0) {
        px(16, top + 20, 4, 8);
        px(16, top + 26, 6, 2);
        px(24, top + 20, 4, 4);
        px(26, top + 22, 4, 2);
      } else {
        px(16, top + 20, 4, 4);
        px(18, top + 22, 4, 2);
        px(24, top + 20, 4, 8);
        px(24, top + 26, 6, 2);
      }
      return;
    }

    final top =
        TRexRunnerConstants.groundY - w.lift - TRexRunnerConstants.dinoH;

    px(22, top, 20, 2);
    px(20, top + 2, 24, 10);
    px(20, top + 12, 14, 2);
    px(20, top + 14, 20, 4);

    px(18, top + 18, 14, 6);
    px(14, top + 24, 18, 12);
    px(16, top + 36, 14, 2);

    px(10, top + 26, 4, 10);
    px(6, top + 24, 4, 10);
    px(2, top + 20, 4, 10);
    px(0, top + 16, 2, 10);

    px(32, top + 22, 6, 2);
    px(36, top + 24, 2, 4);

    _drawEye(canvas, Offset(dx + 26, top + 5), eyePaint, w.dead);

    if (!running) {
      px(16, top + 38, 4, 10);
      px(16, top + 46, 6, 2);
      px(24, top + 38, 4, 10);
      px(24, top + 46, 6, 2);
    } else if (frame == 0) {
      px(16, top + 38, 4, 10);
      px(16, top + 46, 6, 2);
      px(24, top + 38, 4, 4);
      px(26, top + 40, 4, 2);
    } else {
      px(16, top + 38, 4, 4);
      px(18, top + 40, 4, 2);
      px(24, top + 38, 4, 10);
      px(24, top + 46, 6, 2);
    }
  }

  void _drawEye(Canvas canvas, Offset c, Paint paint, bool dead) {
    if (!dead) {
      canvas.drawRect(
        Rect.fromCenter(center: c, width: 3.5, height: 3.5),
        paint,
      );
      return;
    }
    const s = 2.0;
    canvas.drawRect(Rect.fromLTWH(c.dx - s, c.dy - s, s, s), paint);
    canvas.drawRect(Rect.fromLTWH(c.dx + s, c.dy - s, s, s), paint);
    canvas.drawRect(Rect.fromLTWH(c.dx, c.dy, s, s), paint);
    canvas.drawRect(Rect.fromLTWH(c.dx - s, c.dy + s, s, s), paint);
    canvas.drawRect(Rect.fromLTWH(c.dx + s, c.dy + s, s, s), paint);
  }

  @override
  bool shouldRepaint(covariant TRexRunnerPainter old) =>
      old.palette.isDark != palette.isDark || old.world != world;
}
