import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';

enum _Phase { idle, ping, download, upload }

class QonnectionScreen extends StatefulWidget {
  const QonnectionScreen({super.key});

  @override
  State<QonnectionScreen> createState() => _QonnectionScreenState();
}

class _QonnectionScreenState extends State<QonnectionScreen> {
  static const _downloadUrl = 'https://speed.cloudflare.com/__down';
  static const _uploadUrl = 'https://speed.cloudflare.com/__up';

  static const _testDuration = Duration(seconds: 8);
  static const _streams = 4;
  static const _downloadChunkBytes = 10 * 1000 * 1000; // 10 MB per request
  static const _uploadChunk = 64 * 1024;
  static const _uploadChunksPerPost = 160; // ~10.5 MB per request

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Origin': 'https://speed.cloudflare.com',
        'Referer': 'https://speed.cloudflare.com/',
      },
    ),
  );

  /// Value shown on the readout; eased toward [_liveTarget].
  final ValueNotifier<double> _live = ValueNotifier<double>(0);
  double _liveTarget = 0;
  Timer? _smoother;

  /// Speed samples (Mbps) of the current phase, for the sparkline.
  final List<double> _samples = [];

  /// The token of the phase that is running right now.
  CancelToken? _token;

  _Phase _phase = _Phase.idle;
  _Phase _last = _Phase.download; // phase shown on the readout
  double? _ping;
  double? _download;
  double? _upload;
  String? _error;

  bool get _busy => _phase != _Phase.idle;
  bool get _hasResult => _download != null || _upload != null || _ping != null;

  // ---------------------------------------------------------------------------
  // Measurements
  // ---------------------------------------------------------------------------

  /// Every phase gets its own token: the previous phase ends by cancelling its
  /// token, so reusing it would stop the next phase before it starts.
  CancelToken _newToken() {
    final token = CancelToken();
    _token = token;
    return token;
  }

  /// Median round-trip time in milliseconds.
  Future<double> _measurePing() async {
    final token = _newToken();
    final times = <double>[];
    for (var i = 0; i < 7; i++) {
      final sw = Stopwatch()..start();
      await _dio.get(
        _downloadUrl,
        queryParameters: {'bytes': 0},
        cancelToken: token,
        options: Options(responseType: ResponseType.bytes),
      );
      sw.stop();
      // The first request includes TLS setup, so it's discarded.
      if (i > 0) times.add(sw.elapsedMicroseconds / 1000);
    }
    times.sort();
    return times[times.length ~/ 2];
  }

  Future<void> _downloadWorker(
    CancelToken token,
    void Function(int bytes) onBytes,
  ) async {
    try {
      while (!token.isCancelled) {
        final res = await _dio.get<ResponseBody>(
          _downloadUrl,
          queryParameters: {'bytes': _downloadChunkBytes},
          cancelToken: token,
          options: Options(responseType: ResponseType.stream),
        );
        await for (final chunk in res.data!.stream) {
          onBytes(chunk.length);
        }
      }
    } catch (_) {
      // Ending the test by cancelling is expected; anything else is a failure.
      if (!token.isCancelled) rethrow;
    }
  }

  Future<void> _uploadWorker(
    CancelToken token,
    void Function(int sent) onSent,
  ) async {
    final block = Uint8List(_uploadChunk);
    const postBytes = _uploadChunk * _uploadChunksPerPost;
    var completed = 0;

    Stream<List<int>> body() async* {
      for (var i = 0; i < _uploadChunksPerPost; i++) {
        yield block;
      }
    }

    try {
      while (!token.isCancelled) {
        await _dio.post(
          _uploadUrl,
          data: body(),
          cancelToken: token,
          options: Options(
            contentType: 'application/octet-stream',
            headers: {Headers.contentLengthHeader: postBytes},
          ),
          onSendProgress: (sent, _) => onSent(completed + sent),
        );
        completed += postBytes;
        onSent(completed);
      }
    } catch (_) {
      if (!token.isCancelled) rethrow;
    }
  }

  /// Runs workers in parallel for [_testDuration], reporting live speed from a
  /// byte counter. Returns the final speed in Mbps.
  Future<double> _timedTransfer(
    CancelToken token,
    int Function() totalBytes,
    Future<void> Function() runWorkers,
  ) async {
    final sw = Stopwatch()..start();
    int? warmMicros;
    var warmBytes = 0;

    double speed() {
      final t = sw.elapsedMicroseconds;
      if (t == 0) return 0;
      final w = warmMicros;
      // After a 1 s warm-up, measure only the steady-state window.
      if (w != null && t - w > 500000) {
        return (totalBytes() - warmBytes) * 8 / (t - w);
      }
      return totalBytes() * 8 / t;
    }

    final ticker = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (warmMicros == null && sw.elapsedMicroseconds >= 1000000) {
        warmMicros = sw.elapsedMicroseconds;
        warmBytes = totalBytes();
      }
      _liveTarget = speed();
      if (sw.elapsedMilliseconds >= 300) _samples.add(_liveTarget);
    });
    final deadline = Timer(_testDuration, token.cancel);

    try {
      await runWorkers();
    } finally {
      ticker.cancel();
      deadline.cancel();
    }
    sw.stop();

    if (totalBytes() == 0) throw Exception('No data transferred');
    return speed(); // bits / microseconds == megabits / second
  }

  Future<double> _measureDownload() {
    final token = _newToken();
    var bytes = 0;
    return _timedTransfer(
      token,
      () => bytes,
      () => Future.wait(
        List.generate(
          _streams,
          (_) => _downloadWorker(token, (n) => bytes += n),
        ),
      ),
    );
  }

  Future<double> _measureUpload() {
    final token = _newToken();
    final sent = List<int>.filled(_streams, 0);
    return _timedTransfer(
      token,
      () => sent.fold<int>(0, (a, b) => a + b),
      () => Future.wait(
        List.generate(
          _streams,
          (i) => _uploadWorker(token, (s) => sent[i] = s),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Orchestration
  // ---------------------------------------------------------------------------

  void _enter(_Phase phase) {
    setState(() {
      _phase = phase;
      _last = phase;
      if (phase == _Phase.download || phase == _Phase.upload) _samples.clear();
    });
  }

  Future<void> _run() async {
    if (_busy) return;

    setState(() {
      _error = null;
      _ping = null;
      _download = null;
      _upload = null;
      _samples.clear();
    });
    _liveTarget = 0;
    _live.value = 0;
    _smoother = Timer.periodic(const Duration(milliseconds: 33), (_) {
      final d = _liveTarget - _live.value;
      _live.value = d.abs() < 0.01 ? _liveTarget : _live.value + d * 0.18;
    });

    try {
      _enter(_Phase.ping);
      final ping = await _measurePing();
      if (!mounted) return;
      setState(() => _ping = ping);

      _enter(_Phase.download);
      final down = await _measureDownload();
      if (!mounted) return;
      _liveTarget = down;
      setState(() => _download = down);
      await Future<void>.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;

      _liveTarget = 0;
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      _enter(_Phase.upload);
      final up = await _measureUpload();
      if (!mounted) return;
      _liveTarget = up;
      setState(() => _upload = up);
      await Future<void>.delayed(const Duration(milliseconds: 800));
    } catch (e, st) {
      debugPrint('Speed test failed: $e\n$st');
      if (!mounted) return;
      final status = e is DioException ? e.response?.statusCode : null;
      setState(() {
        _error = status != null
            ? 'The test server refused the request (HTTP $status).'
            : _phase == _Phase.upload
            ? 'Upload test failed. Check your connection and try again.'
            : 'Couldn’t reach the test server. Check your connection and try again.';
      });
    } finally {
      _smoother?.cancel();
      _token = null;
      if (mounted) setState(() => _phase = _Phase.idle);
    }
  }

  @override
  void dispose() {
    _token?.cancel();
    _smoother?.cancel();
    _live.dispose();
    _dio.close(force: true);
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  static String _fmtSpeed(double? v) {
    if (v == null) return '—';
    return v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  }

  static String _fmtPing(double? v) => v == null ? '—' : v.toStringAsFixed(0);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final text = theme.textTheme;

    final phaseColor = _last == _Phase.upload
        ? scheme.secondary
        : scheme.primary;

    // What the readout shows when no test is running.
    final double? idleValue = _last == _Phase.download
        ? _download
        : _last == _Phase.upload
        ? _upload
        : null;

    final String label = _busy
        ? switch (_phase) {
            _Phase.ping => 'Checking latency',
            _Phase.download => 'Testing download',
            _Phase.upload => 'Testing upload',
            _Phase.idle => '',
          }
        : idleValue == null
        ? 'Ready'
        : (_last == _Phase.upload ? 'Upload speed' : 'Download speed');

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.wifi_rounded,
          segments: [
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('onnection'),
          ],
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      ValueListenableBuilder<double>(
                        valueListenable: _live,
                        builder: (context, v, _) {
                          final isPing = _busy && _phase == _Phase.ping;
                          final value = _busy ? (isPing ? null : v) : idleValue;
                          return _SpeedometerCard(
                            label: label,
                            color: phaseColor,
                            valueText: value == null ? '—' : _fmtSpeed(value),
                            meterValue: value ?? 0,
                            samples: _samples,
                            sampleCount: _samples.length,
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _ResultTile(
                              icon: Icons.network_ping_rounded,
                              label: 'Ping',
                              value: _fmtPing(_ping),
                              unit: 'ms',
                              color: scheme.secondary,
                              active: _phase == _Phase.ping,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ResultTile(
                              icon: Icons.south_rounded,
                              label: 'Download',
                              value: _fmtSpeed(_download),
                              unit: 'Mbps',
                              color: scheme.primary,
                              active: _phase == _Phase.download,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _ResultTile(
                              icon: Icons.north_rounded,
                              label: 'Upload',
                              value: _fmtSpeed(_upload),
                              unit: 'Mbps',
                              color: scheme.secondary,
                              active: _phase == _Phase.upload,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_error != null)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.error_outline, color: scheme.error),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: text.bodyLarge?.copyWith(
                                  color: scheme.error,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          _busy
                              ? 'Keep this screen open until the test finishes.'
                              : _hasResult
                              ? 'Run it again any time to compare.'
                              : 'Measures ping, download and upload speed.',
                          style: text.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _run,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          _hasResult
                              ? Icons.refresh_rounded
                              : Icons.play_arrow_rounded,
                        ),
                  label: Text(
                    _busy
                        ? 'Testing…'
                        : _hasResult
                        ? 'Test again'
                        : 'Start test',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Download and upload each run for about 8 seconds and use data.',
                style: text.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Readout panel: live number, segmented level meter, throughput sparkline
// -----------------------------------------------------------------------------

/// Each dial step is equally spaced, so 5 Mbps and 500 Mbps both read well.
const _meterMarks = <double>[0, 5, 10, 25, 50, 100, 250, 500, 1000];
const _meterLabels = ['0', '5', '10', '25', '50', '100', '250', '500', '1K'];

double _meterFraction(double v) {
  if (v <= 0) return 0;
  if (v >= _meterMarks.last) return 1;
  for (var i = 0; i < _meterMarks.length - 1; i++) {
    if (v < _meterMarks[i + 1]) {
      return (i +
              (v - _meterMarks[i]) / (_meterMarks[i + 1] - _meterMarks[i])) /
          (_meterMarks.length - 1);
    }
  }
  return 1;
}

class _SpeedometerCard extends StatelessWidget {
  const _SpeedometerCard({
    required this.label,
    required this.color,
    required this.valueText,
    required this.meterValue,
    required this.samples,
    required this.sampleCount,
  });

  final String label;
  final Color color;
  final String valueText;
  final double meterValue;
  final List<double> samples;
  final int sampleCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fraction = _meterFraction(meterValue);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.titleLarge?.copyWith(color: color),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 230,
            width: 260,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _SpeedometerPainter(
                      fraction: fraction,
                      accentColor: color,
                      trackColor: scheme.outline.withValues(alpha: 0.35),
                      tickColor: scheme.onSurfaceVariant,
                      labelStyle: AppTypography.mono(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 24,
                  left: 36,
                  right: 36,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          valueText,
                          style: AppTypography.mono(
                            fontSize: 44,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                            letterSpacing: -0.5,
                            height: 1.05,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Mbps',
                        style: AppTypography.mono(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: CustomPaint(
              painter: _SparkPainter(
                samples: samples,
                count: sampleCount,
                color: color,
                baseline: scheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 240-degree radial speedometer gauge with active progress arc, major/minor
/// tick marks, scale labels, and a tapered indicator needle.
class _SpeedometerPainter extends CustomPainter {
  _SpeedometerPainter({
    required this.fraction,
    required this.accentColor,
    required this.trackColor,
    required this.tickColor,
    required this.labelStyle,
  });

  final double fraction;
  final Color accentColor;
  final Color trackColor;
  final Color tickColor;
  final TextStyle labelStyle;

  // Sweep from 150° (bottom-left) clockwise 240° to 30° (bottom-right).
  static const double _startAngle = 5 * math.pi / 6;
  static const double _sweepAngle = 4 * math.pi / 3;
  static const double _arcStroke = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.56);
    final radius = math.min(size.width / 2 - 22, size.height * 0.50);
    final arcRect = Rect.fromCircle(center: center, radius: radius);

    // Background track arc
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = _arcStroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _startAngle, _sweepAngle, false, trackPaint);

    // Active progress arc + subtle glow
    final clamped = fraction.clamp(0.0, 1.0);
    if (clamped > 0.002) {
      final activeSweep = _sweepAngle * clamped;
      final glowPaint = Paint()
        ..color = accentColor.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = _arcStroke + 8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawArc(arcRect, _startAngle, activeSweep, false, glowPaint);

      final activePaint = Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = _arcStroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(arcRect, _startAngle, activeSweep, false, activePaint);
    }

    // Major and minor ticks + radial labels
    final majorCount = _meterLabels.length - 1;
    const subTicks = 3;
    final totalSteps = majorCount * subTicks;
    final tickPaint = Paint()..strokeCap = StrokeCap.round;

    for (var i = 0; i <= totalSteps; i++) {
      final t = i / totalSteps;
      final angle = _startAngle + _sweepAngle * t;
      final isMajor = i % subTicks == 0;
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);

      final outerR = radius - _arcStroke / 2 - 4;
      final innerR = outerR - (isMajor ? 10 : 5);
      final isLit = t <= clamped;

      tickPaint
        ..color = isLit
            ? accentColor.withValues(alpha: isMajor ? 0.95 : 0.65)
            : tickColor.withValues(alpha: isMajor ? 0.55 : 0.28)
        ..strokeWidth = isMajor ? 2.0 : 1.1;

      canvas.drawLine(
        Offset(center.dx + cosA * outerR, center.dy + sinA * outerR),
        Offset(center.dx + cosA * innerR, center.dy + sinA * innerR),
        tickPaint,
      );

      if (isMajor) {
        final labelIdx = i ~/ subTicks;
        final labelR = radius + 18;
        final tp = TextPainter(
          text: TextSpan(text: _meterLabels[labelIdx], style: labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final lx = center.dx + cosA * labelR - tp.width / 2;
        final ly = center.dy + sinA * labelR - tp.height / 2;
        tp.paint(canvas, Offset(lx, ly));
      }
    }

    // Tapered indicator needle
    final needleAngle = _startAngle + _sweepAngle * clamped;
    final needleLen = radius - _arcStroke - 8;
    final tip = Offset(
      center.dx + math.cos(needleAngle) * needleLen,
      center.dy + math.sin(needleAngle) * needleLen,
    );
    final perpAngle = needleAngle + math.pi / 2;
    const baseHalfW = 4.0;
    const backLen = 14.0;
    final back = Offset(
      center.dx - math.cos(needleAngle) * backLen,
      center.dy - math.sin(needleAngle) * backLen,
    );

    final needlePath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(
        center.dx + math.cos(perpAngle) * baseHalfW,
        center.dy + math.sin(perpAngle) * baseHalfW,
      )
      ..lineTo(back.dx, back.dy)
      ..lineTo(
        center.dx - math.cos(perpAngle) * baseHalfW,
        center.dy - math.sin(perpAngle) * baseHalfW,
      )
      ..close();

    canvas.drawPath(needlePath, Paint()..color = accentColor);

    // Center hub pivot
    canvas.drawCircle(center, 7, Paint()..color = accentColor);
    canvas.drawCircle(center, 3.2, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_SpeedometerPainter old) =>
      old.fraction != fraction ||
      old.accentColor != accentColor ||
      old.trackColor != trackColor ||
      old.tickColor != tickColor;
}

/// Throughput over the current test; grows left to right as samples arrive.
class _SparkPainter extends CustomPainter {
  _SparkPainter({
    required this.samples,
    required this.count,
    required this.color,
    required this.baseline,
  });

  final List<double> samples;
  final int count;
  final Color color;
  final Color baseline;

  // 8 s test, one sample per 100 ms.
  static const _maxSamples = 80;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = baseline
        ..strokeWidth = 1,
    );
    if (count < 2) return;

    final data = samples.take(count).toList();
    final maxY = math.max(1.0, data.reduce(math.max) * 1.2);
    final dx = size.width / (_maxSamples - 1);

    final line = Path();
    for (var i = 0; i < data.length; i++) {
      final p = Offset(i * dx, size.height - (data[i] / maxY) * size.height);
      i == 0 ? line.moveTo(p.dx, p.dy) : line.lineTo(p.dx, p.dy);
    }

    final fill = Path.from(line)
      ..lineTo((data.length - 1) * dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: 0.16));
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.count != count || old.color != color || old.baseline != baseline;
}

// -----------------------------------------------------------------------------
// Result tile
// -----------------------------------------------------------------------------

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
    required this.active,
  });

  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: active ? color : scheme.outline,
          width: active ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  style: theme.textTheme.bodyMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.mono(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: active ? color : scheme.onSurface,
              ),
            ),
          ),
          Text(
            unit,
            style: AppTypography.mono(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
