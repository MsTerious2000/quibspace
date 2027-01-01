import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/trex_runner/theme/trex_runner_palette.dart';

/// Big on-screen button that reacts the instant a finger touches it (and can be
/// held, e.g. to duck).
class TRexRunnerControlButton extends StatefulWidget {
  const TRexRunnerControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.palette,
    required this.onDown,
    this.onUp,
  });

  final IconData icon;
  final String label;
  final TRexRunnerPalette palette;
  final VoidCallback onDown;
  final VoidCallback? onUp;

  @override
  State<TRexRunnerControlButton> createState() =>
      _TRexRunnerControlButtonState();
}

class _TRexRunnerControlButtonState extends State<TRexRunnerControlButton> {
  bool _pressed = false;

  void _down() {
    setState(() => _pressed = true);
    widget.onDown();
  }

  void _up() {
    if (!_pressed) return;
    setState(() => _pressed = false);
    widget.onUp?.call();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _down(),
      onPointerUp: (_) => _up(),
      onPointerCancel: (_) => _up(),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        decoration: BoxDecoration(
          color: _pressed ? p.primary.withValues(alpha: 0.18) : p.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: _pressed ? p.primary : p.border,
            width: _pressed ? 2 : 1.5,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 40, color: p.primary),
              Text(
                widget.label,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: p.fgPrimary, letterSpacing: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
