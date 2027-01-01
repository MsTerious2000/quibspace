import 'package:material_ui/material_ui.dart';

/// Tap target that squishes slightly while pressed.
class SudokuPressScale extends StatefulWidget {
  const SudokuPressScale({
    super.key,
    required this.onTap,
    required this.child,
    this.enabled = true,
  });

  final VoidCallback onTap;
  final Widget child;
  final bool enabled;

  @override
  State<SudokuPressScale> createState() => _SudokuPressScaleState();
}

class _SudokuPressScaleState extends State<SudokuPressScale> {
  bool _down = false;

  void _setDown(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.enabled ? (_) => _setDown(true) : null,
      onTapUp: (_) => _setDown(false),
      onTapCancel: () => _setDown(false),
      onTap: widget.enabled ? widget.onTap : null,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOutCubic,
        scale: _down ? 0.92 : 1.0,
        child: widget.child,
      ),
    );
  }
}
