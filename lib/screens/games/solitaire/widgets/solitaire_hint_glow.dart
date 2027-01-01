import 'package:material_ui/material_ui.dart';

const Color kHintColor = Color(0xFFFFB300);

/// Pulsing glow used to highlight hinted cards and slots.
///
/// The widget structure is identical whether or not [active] is true, so the
/// child's state (e.g. an in-progress drag/tap) is never reset when a hint
/// appears or disappears.
class SolitaireHintGlow extends StatelessWidget {
  const SolitaireHintGlow({
    super.key,
    required this.active,
    required this.animation,
    required this.child,
  }) : radius = 6;

  final bool active;
  final Animation<double> animation;
  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        if (!active) {
          return DecoratedBox(
            decoration: const BoxDecoration(),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: const BoxDecoration(),
              child: child,
            ),
          );
        }
        final t = Curves.easeInOut.transform(animation.value);
        final borderRadius = BorderRadius.circular(radius);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: kHintColor.withValues(alpha: 0.25 + 0.35 * t),
                blurRadius: 6 + 10 * t,
                spreadRadius: 1 + 2 * t,
              ),
            ],
          ),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              border: Border.all(
                color: kHintColor.withValues(alpha: 0.55 + 0.45 * t),
                width: 2.5,
              ),
            ),
            child: child,
          ),
        );
      },
    );
  }
}
