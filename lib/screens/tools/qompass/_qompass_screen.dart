import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';

class QompassScreen extends StatefulWidget {
  const QompassScreen({super.key});

  @override
  State<QompassScreen> createState() => _QompassScreenState();
}

class _QompassScreenState extends State<QompassScreen>
    with SingleTickerProviderStateMixin {
  /// How quickly the dial chases the sensor. Higher = snappier, lower = smoother.
  static const _followSpeed = 14.0;

  /// Stop animating once the dial is this close (degrees) to the target.
  static const _settleThreshold = 0.05;

  // Updated every frame. Only the widgets listening to these rebuild.
  final _dialDegrees = ValueNotifier<double>(0);
  final _labelDegrees = ValueNotifier<int>(0); // only notifies on change

  late final Ticker _ticker;
  StreamSubscription<CompassEvent>? _subscription;
  Duration _lastTick = Duration.zero;
  double _target = 0;
  double _current = 0;
  bool _hasHeading = false;
  bool _isAvailable = true;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);

    final events = FlutterCompass.events;
    if (events == null) {
      _isAvailable = false;
      return;
    }
    _subscription = events.listen(_onCompassEvent);
  }

  /// Sensor readings only set the target; they never rebuild anything.
  void _onCompassEvent(CompassEvent event) {
    final heading = event.heading;
    if (heading == null) return;

    _target = (heading + 360) % 360;

    if (!_hasHeading) {
      _current = _target;
      _publish();
      setState(() => _hasHeading = true);
      return;
    }

    if (!_ticker.isActive) {
      _lastTick = Duration.zero;
      _ticker.start();
    }
  }

  /// Runs once per display frame (60/90/120 Hz), so motion matches the screen.
  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;

    final diff = _angleDiff(_current, _target);
    if (diff.abs() < _settleThreshold) {
      _current = _target;
      _publish();
      _ticker.stop(); // idle when still, saves battery
      return;
    }

    // Frame-rate independent easing toward the target along the shortest arc.
    final factor = 1 - math.exp(-_followSpeed * dt);
    _current = (_current + diff * factor + 360) % 360;
    _publish();
  }

  void _publish() {
    _dialDegrees.value = _current;
    _labelDegrees.value = _current.round() % 360;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _ticker.dispose();
    _dialDegrees.dispose();
    _labelDegrees.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.explore_rounded,
          segments: [TitleSegment.cyan('Q'), TitleSegment.foreground('ompass')],
        ),
      ),
      body: Center(
        child: !_isAvailable
            ? Text(
                'Compass is not available on this device.',
                style: textTheme.bodyLarge,
              )
            : !_hasHeading
            ? const CircularProgressIndicator()
            : _CompassView(
                dialDegrees: _dialDegrees,
                labelDegrees: _labelDegrees,
              ),
      ),
    );
  }
}

/// Shortest signed difference from [from] to [to], in degrees (-180..180).
double _angleDiff(double from, double to) => ((to - from + 540) % 360) - 180;

class _CompassView extends StatelessWidget {
  const _CompassView({required this.dialDegrees, required this.labelDegrees});

  final ValueListenable<double> dialDegrees;
  final ValueListenable<int> labelDegrees;

  static const _codes = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];
  static const _names = [
    'North',
    'Northeast',
    'East',
    'Southeast',
    'South',
    'Southwest',
    'West',
    'Northwest',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final isDark = theme.brightness == Brightness.dark;

    // Everything here follows the app theme, so light/dark just work.
    final dial = RepaintBoundary(
      child: CustomPaint(
        painter: _DialPainter(
          faceCenter: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          faceEdge: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          ring: scheme.outline,
          tickBright: scheme.onSurface,
          tickDim: scheme.onSurfaceVariant,
          north: AppColors.errorDark,
          cardinalStyle: textTheme.headlineLarge!.copyWith(
            fontSize: 26,
            color: scheme.onSurface,
          ),
          numberStyle: AppTypography.mono(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
            color: scheme.onSurfaceVariant,
          ),
          intercardinalStyle: textTheme.titleMedium!.copyWith(
            fontSize: 13,
            letterSpacing: 1,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 380),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 26,
              height: 20,
              child: CustomPaint(painter: _PointerPainter(scheme.primary)),
            ),
            const SizedBox(height: 4),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.tint(scheme.primary, isDark),
                    blurRadius: 36,
                  ),
                ],
              ),
              child: AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // The dial is built once (not per frame) and painted once.
                    // Each frame only the rotation transform changes.
                    ValueListenableBuilder<double>(
                      valueListenable: dialDegrees,
                      child: dial,
                      builder: (context, degrees, child) => Transform.rotate(
                        angle: -degrees * math.pi / 180,
                        child: child,
                      ),
                    ),
                    Center(
                      child: ValueListenableBuilder<int>(
                        valueListenable: labelDegrees,
                        builder: (context, degrees, _) {
                          final index = ((degrees + 22.5) / 45).floor() % 8;
                          return _Readout(
                            degrees: degrees,
                            code: _codes[index],
                            name: _names[index],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Digital readout in the middle of the dial.
class _Readout extends StatelessWidget {
  const _Readout({
    required this.degrees,
    required this.code,
    required this.name,
  });

  final int degrees;
  final String code;
  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          code,
          style: textTheme.titleLarge!.copyWith(
            color: scheme.primary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: 4,
          ),
        ),
        Text(
          '$degrees°',
          style: AppTypography.mono(
            fontSize: 48,
            color: scheme.onSurface,
            letterSpacing: 0,
          ).copyWith(height: 1.1),
        ),
        Text(
          name.toUpperCase(),
          style: textTheme.bodyMedium!.copyWith(letterSpacing: 2),
        ),
      ],
    );
  }
}

/// Fixed marker above the dial showing the direction the device is facing.
class _PointerPainter extends CustomPainter {
  const _PointerPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PointerPainter oldDelegate) => oldDelegate.color != color;
}

/// The rotating dial: face, ticks, degree numbers and compass points.
class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.faceCenter,
    required this.faceEdge,
    required this.ring,
    required this.tickBright,
    required this.tickDim,
    required this.north,
    required this.cardinalStyle,
    required this.numberStyle,
    required this.intercardinalStyle,
  }) : super(repaint: PaintingBinding.instance.systemFonts);
  // ^ Repaint when Google Fonts finish loading. TextPainter doesn't pick up
  //   late-loading fonts on its own, and this dial is otherwise painted once.

  final Color faceCenter;
  final Color faceEdge;
  final Color ring;
  final Color tickBright;
  final Color tickDim;
  final Color north;
  final TextStyle cardinalStyle;
  final TextStyle numberStyle;
  final TextStyle intercardinalStyle;

  static const _tickInset = 10.0;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;

    // Face and bezel.
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [faceCenter, faceEdge])
            .createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(
      center,
      radius - 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = ring,
    );

    // Faint inner ring that frames the digital readout.
    canvas.drawCircle(
      center,
      radius * 0.55,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ring.withValues(alpha: 0.6),
    );

    _drawTicks(canvas, center, radius);
    _drawLabels(canvas, center, radius);
  }

  void _drawTicks(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..strokeCap = StrokeCap.round;

    for (var deg = 0; deg < 360; deg += 5) {
      final isMajor = deg % 30 == 0;
      final isMedium = deg % 10 == 0;
      final length = isMajor ? 16.0 : (isMedium ? 11.0 : 6.0);

      paint
        ..strokeWidth = isMajor ? 2.5 : (isMedium ? 1.8 : 1.2)
        ..color = deg == 0 ? north : (isMajor ? tickBright : tickDim);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(deg * math.pi / 180);
      canvas.drawLine(
        Offset(0, -(radius - _tickInset)),
        Offset(0, -(radius - _tickInset - length)),
        paint,
      );
      canvas.restore();
    }
  }

  void _drawLabels(Canvas canvas, Offset center, double radius) {
    const cardinals = {0: 'N', 90: 'E', 180: 'S', 270: 'W'};
    const intercardinals = {45: 'NE', 135: 'SE', 225: 'SW', 315: 'NW'};

    final outerRadius = radius - 46;
    final innerRadius = radius - 72;

    for (var deg = 0; deg < 360; deg += 30) {
      final cardinal = cardinals[deg];
      if (cardinal != null) {
        _drawLabel(
          canvas,
          center,
          deg,
          outerRadius,
          cardinal,
          deg == 0 ? cardinalStyle.copyWith(color: north) : cardinalStyle,
        );
      } else {
        _drawLabel(canvas, center, deg, outerRadius, '$deg', numberStyle);
      }
    }

    intercardinals.forEach((deg, text) {
      _drawLabel(canvas, center, deg, innerRadius, text, intercardinalStyle);
    });
  }

  void _drawLabel(
    Canvas canvas,
    Offset center,
    int degrees,
    double distanceFromCenter,
    String text,
    TextStyle style,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(degrees * math.pi / 180);
    canvas.translate(0, -distanceFromCenter);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.faceCenter != faceCenter ||
      old.faceEdge != faceEdge ||
      old.ring != ring ||
      old.tickBright != tickBright ||
      old.tickDim != tickDim ||
      old.north != north ||
      old.cardinalStyle != cardinalStyle ||
      old.numberStyle != numberStyle ||
      old.intercardinalStyle != intercardinalStyle;
}
