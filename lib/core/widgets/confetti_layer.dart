import 'dart:math';

import 'package:material_ui/material_ui.dart';

class ConfettiParticle {
  const ConfettiParticle({
    required this.x,
    required this.offset,
    required this.speed,
    required this.sway,
    required this.phase,
    required this.spin,
    required this.size,
    required this.color,
  });

  static const defaultColors = [
    Color(0xFFFFB300),
    Color(0xFFE53935),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
    Color(0xFF8E24AA),
    Color(0xFFFF7043),
  ];

  factory ConfettiParticle.random(
    Random r, {
    List<Color> colors = defaultColors,
  }) {
    return ConfettiParticle(
      x: r.nextDouble(),
      offset: r.nextDouble(),
      // Whole numbers so the animation loops seamlessly.
      speed: (r.nextInt(2) + 1).toDouble(),
      sway: (r.nextInt(3) + 1).toDouble(),
      phase: r.nextDouble() * 2 * pi,
      spin: (r.nextInt(3) + 1).toDouble(),
      size: 7 + r.nextDouble() * 6,
      color: colors[r.nextInt(colors.length)],
    );
  }

  /// Helper to generate a list of random particles at once.
  static List<ConfettiParticle> generate(
    int count, {
    Random? random,
    List<Color> colors = defaultColors,
  }) {
    final r = random ?? Random();
    return List.generate(
      count,
      (_) => ConfettiParticle.random(r, colors: colors),
    );
  }

  final double x;
  final double offset;
  final double speed;
  final double sway;
  final double phase;
  final double spin;
  final double size;
  final Color color;
}

class ConfettiPainter extends CustomPainter {
  ConfettiPainter({required this.animation, required this.particles})
    : super(repaint: animation);

  final Animation<double> animation;
  final List<ConfettiParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final paint = Paint();
    for (final p in particles) {
      final progress = (t * p.speed + p.offset) % 1.0;
      final dx = p.x * size.width + sin(t * 2 * pi * p.sway + p.phase) * 18;
      final dy = progress * (size.height + 40) - 20;
      paint.color = p.color;
      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(t * 2 * pi * p.spin + p.phase);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.6,
          ),
          const Radius.circular(1.5),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ConfettiPainter oldDelegate) =>
      oldDelegate.particles != particles || oldDelegate.animation != animation;
}

/// Full-screen confetti. Must be placed directly inside a [Stack].
class ConfettiLayer extends StatelessWidget {
  const ConfettiLayer({
    super.key,
    required this.animation,
    required this.particles,
  });

  final Animation<double> animation;
  final List<ConfettiParticle> particles;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: ConfettiPainter(animation: animation, particles: particles),
        ),
      ),
    );
  }
}
