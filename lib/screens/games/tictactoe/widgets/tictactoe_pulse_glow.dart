import 'package:material_ui/material_ui.dart';

/// Pulsing glow used for hinted squares and the winning line.
///
/// The widget structure is identical whether or not [active] is true, so the
/// child's state (e.g. an in-progress tap) is never reset when a glow appears
/// or disappears.
class TicTacToePulseGlow extends StatelessWidget {
  const TicTacToePulseGlow({
    super.key,
    required this.active,
    required this.color,
    required this.animation,
    required this.child,
    this.radius = 5,
  });

  final bool active;
  final Color color;
  final Animation<double> animation;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = active ? Curves.easeInOut.transform(animation.value) : 0.0;

        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.25 + 0.35 * t),
                      blurRadius: 6 + 10 * t,
                      spreadRadius: 1 + 2 * t,
                    ),
                  ]
                : null,
          ),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: active
                  ? Border.all(
                      color: color.withValues(alpha: 0.55 + 0.45 * t),
                      width: 2.5,
                    )
                  : null,
            ),
            child: child,
          ),
        );
      },
    );
  }
}
