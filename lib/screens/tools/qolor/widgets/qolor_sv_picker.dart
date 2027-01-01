import 'package:material_ui/material_ui.dart';

/// Interactive 2D Saturation / Value gradient pad with draggable ring indicator.
class QolorSvPicker extends StatelessWidget {
  const QolorSvPicker({
    super.key,
    required this.hsv,
    required this.onChanged,
    this.height = 200,
    this.borderRadius = 14,
  });

  final HSVColor hsv;
  final ValueChanged<HSVColor> onChanged;
  final double height;
  final double borderRadius;

  void _updateFromLocal(Offset local, Size size) {
    final s = (local.dx / size.width).clamp(0.0, 1.0);
    final v = (1.0 - local.dy / size.height).clamp(0.0, 1.0);
    onChanged(hsv.withSaturation(s).withValue(v));
  }

  @override
  Widget build(BuildContext context) {
    final pureHueColor = HSVColor.fromAHSV(1.0, hsv.hue, 1.0, 1.0).toColor();
    final currentColor = hsv.toColor();

    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, height);
        final thumbX = hsv.saturation * size.width;
        final thumbY = (1.0 - hsv.value) * size.height;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateFromLocal(d.localPosition, size),
          onPanStart: (d) => _updateFromLocal(d.localPosition, size),
          onPanUpdate: (d) => _updateFromLocal(d.localPosition, size),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: Stack(
                children: [
                  // Base hue -> white horizontal gradient
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, pureHueColor],
                        ),
                      ),
                    ),
                  ),
                  // Transparent -> black vertical gradient
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black],
                        ),
                      ),
                    ),
                  ),
                  // Thumb ring
                  Positioned(
                    left: thumbX - 13,
                    top: thumbY - 13,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: currentColor.withValues(alpha: 1.0),
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.4),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Interactive horizontal Hue slider (0° - 360°) with smooth rainbow bar.
class QolorHueSlider extends StatelessWidget {
  const QolorHueSlider({
    super.key,
    required this.hue,
    required this.onChanged,
  });

  final double hue;
  final ValueChanged<double> onChanged;

  static const _rainbow = [
    Color(0xFFFF0000),
    Color(0xFFFFFF00),
    Color(0xFF00FF00),
    Color(0xFF00FFFF),
    Color(0xFF0000FF),
    Color(0xFFFF00FF),
    Color(0xFFFF0000),
  ];

  void _updateFromLocal(Offset local, double width) {
    final nextHue = ((local.dx / width).clamp(0.0, 1.0)) * 360.0;
    onChanged(nextHue);
  }

  @override
  Widget build(BuildContext context) {
    final thumbColor = HSVColor.fromAHSV(1.0, hue, 1.0, 1.0).toColor();

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final frac = (hue / 360.0).clamp(0.0, 1.0);
        final thumbX = frac * (width - 24);

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _updateFromLocal(d.localPosition, width),
          onPanStart: (d) => _updateFromLocal(d.localPosition, width),
          onPanUpdate: (d) => _updateFromLocal(d.localPosition, width),
          child: SizedBox(
            height: 30,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 16,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: const LinearGradient(colors: _rainbow),
                  ),
                ),
                Positioned(
                  left: thumbX,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: thumbColor,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
