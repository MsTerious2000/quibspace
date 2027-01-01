import 'package:material_ui/material_ui.dart';

/// Animated single-line status / hint message shared across puzzle and
/// turn-based games.
class GameStatusText extends StatelessWidget {
  const GameStatusText({
    super.key,
    required this.text,
    this.color,
    this.style,
    this.textAlign = TextAlign.center,
    this.duration = const Duration(milliseconds: 220),
  });

  final String text;
  final Color? color;
  final TextStyle? style;
  final TextAlign textAlign;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? Theme.of(context).textTheme.bodySmall;

    return AnimatedSwitcher(
      duration: duration,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: Text(
        text,
        key: ValueKey(text),
        style: color != null ? baseStyle?.copyWith(color: color) : baseStyle,
        textAlign: textAlign,
      ),
    );
  }
}
