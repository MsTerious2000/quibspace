import 'dart:async';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pitch_detector_dart/pitch_detector.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:record/record.dart';

class TunerView extends StatefulWidget {
  final Color accentColor;

  const TunerView({super.key, required this.accentColor});

  @override
  State<TunerView> createState() => _TunerViewState();
}

class _TunerViewState extends State<TunerView> {
  static const double _sampleRate = 44100.0;
  static const int _bufferSize = 2048;

  double _a4Reference = 440.0;
  double _currentFrequency = 440.0;
  bool _hasDetectedPitch = false;
  bool _isListening = false;
  bool _isProcessingChunk = false;
  String? _statusMessage;

  final AudioRecorder _audioRecorder = AudioRecorder();
  StreamSubscription<Uint8List>? _audioSubscription;
  final PitchDetector _pitchDetector = PitchDetector(
    audioSampleRate: _sampleRate,
    bufferSize: _bufferSize,
  );
  final List<double> _sampleBuffer = <double>[];

  static const List<String> _noteNames = [
    'C',
    'C#',
    'D',
    'D#',
    'E',
    'F',
    'F#',
    'G',
    'G#',
    'A',
    'A#',
    'B',
  ];

  final Map<String, double> _referenceNotes = {
    'E2': 82.41,
    'A2': 110.00,
    'D3': 146.83,
    'G3': 196.00,
    'B3': 246.94,
    'E4': 329.63,
  };

  @override
  void dispose() {
    _stopListening();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
    } else {
      await _startListening();
    }
  }

  Future<void> _startListening() async {
    final bool hasPermission = await _audioRecorder.hasPermission();
    if (!hasPermission) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _hasDetectedPitch = false;
        _statusMessage = 'Microphone permission is required';
      });
      return;
    }

    _sampleBuffer.clear();
    setState(() {
      _isListening = true;
      _hasDetectedPitch = false;
      _statusMessage = null;
    });

    try {
      if (!_isListening || !mounted) return;
      final stream = await _audioRecorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 44100,
          numChannels: 1,
          streamBufferSize: 2048,
        ),
      );
      _audioSubscription = stream.listen(
        _onAudioSamples,
        onError: _onAudioError,
        onDone: _onAudioStreamDone,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isListening = false;
        _hasDetectedPitch = false;
        _statusMessage = 'Could not access the microphone. Please try again.';
      });
    }
  }

  Future<void> _stopListening() async {
    if (mounted) {
      setState(() {
        _isListening = false;
        _hasDetectedPitch = false;
      });
    } else {
      _isListening = false;
      _hasDetectedPitch = false;
    }

    try {
      await _audioSubscription?.cancel();
      _audioSubscription = null;
      await _audioRecorder.stop();
    } catch (_) {
      // Ignore stop errors if capture wasn't active
    }
    _sampleBuffer.clear();
    if (mounted) {
      setState(() {
        _isListening = false;
        _hasDetectedPitch = false;
      });
    }
  }

  void _onAudioSamples(Uint8List data) {
    if (!_isListening || !mounted) return;

    final bytes = data.buffer.asByteData(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    for (var i = 0; i + 1 < data.lengthInBytes; i += 2) {
      final int sample = bytes.getInt16(i, Endian.little);
      _sampleBuffer.add(sample / 32768.0);
    }

    if (!_isProcessingChunk && _sampleBuffer.length >= _bufferSize) {
      _processQueuedAudio();
    }
  }

  Future<void> _processQueuedAudio() async {
    _isProcessingChunk = true;
    try {
      while (_isListening && mounted && _sampleBuffer.length >= _bufferSize) {
        final chunk = _sampleBuffer.sublist(0, _bufferSize);
        _sampleBuffer.removeRange(0, _bufferSize);

        final result = await _pitchDetector.getPitchFromFloatBuffer(chunk);
        if (!_isListening || !mounted) return;

        if (result.pitched && result.pitch > 20 && result.pitch < 5000) {
          setState(() {
            _currentFrequency = result.pitch;
            _hasDetectedPitch = true;
            _statusMessage = null;
          });
        }
      }
    } finally {
      _isProcessingChunk = false;
    }
  }

  void _onAudioError(Object error) {
    if (!mounted) return;
    setState(() {
      _isListening = false;
      _hasDetectedPitch = false;
      _statusMessage = 'Audio capture failed. Please try again.';
    });
  }

  void _onAudioStreamDone() {
    if (!mounted || !_isListening) return;
    setState(() {
      _isListening = false;
      _hasDetectedPitch = false;
      _statusMessage = 'Microphone stream ended';
    });
  }

  void _selectTargetFrequency(double freq) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentFrequency = freq;
      _hasDetectedPitch = true;
    });
  }

  _PitchResult _calculatePitch(double freq) {
    if (freq <= 0) {
      return _PitchResult(note: '--', octave: '', cents: 0.0);
    }
    final double midiFloat =
        69.0 + 12.0 * (math.log(freq / _a4Reference) / math.ln2);
    final int midiNote = midiFloat.round();
    final double cents = (midiFloat - midiNote) * 100.0;

    int noteIndex = midiNote % 12;
    if (noteIndex < 0) noteIndex += 12;
    final int octave = (midiNote ~/ 12) - 1;

    return _PitchResult(
      note: _noteNames[noteIndex],
      octave: octave.toString(),
      cents: cents.clamp(-50.0, 50.0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final Color elevatedSurface = isDark
        ? AppColors.surfaceElevatedDark
        : AppColors.surfaceElevatedLight;
    final Color borderColor = isDark
        ? AppColors.borderDark
        : AppColors.borderLight;
    final Color primaryText = isDark
        ? AppColors.foregroundPrimaryDark
        : AppColors.foregroundPrimaryLight;
    final Color secondaryText = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;
    final Color onAccent = isDark
        ? AppColors.onPrimaryDark
        : AppColors.onPrimaryLight;

    final bool showPitch = _isListening && _hasDetectedPitch;
    final pitch = _calculatePitch(_currentFrequency);
    final bool isInTune = showPitch && pitch.cents.abs() <= 5.0;

    final Color statusColor = !showPitch
        ? secondaryText
        : isInTune
        ? (isDark ? AppColors.successDark : AppColors.successLight)
        : pitch.cents < 0
        ? (isDark ? AppColors.warningDark : AppColors.warningLight)
        : (isDark ? AppColors.errorDark : AppColors.errorLight);

    final String guidanceText = _statusMessage != null
        ? _statusMessage!.toUpperCase()
        : !_isListening
        ? 'STANDBY'
        : !_hasDetectedPitch
        ? 'LISTENING...'
        : isInTune
        ? 'IN TUNE'
        : (pitch.cents < 0 ? 'TOO FLAT (TUNE UP)' : 'TOO SHARP (TUNE DOWN)');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: ListView(
        children: [
          // A4 Calibration Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'A4 CALIBRATION',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline, size: 20),
                      color: secondaryText,
                      onPressed: () {
                        setState(() {
                          if (_a4Reference > 415) _a4Reference -= 1;
                        });
                      },
                    ),
                    Text(
                      '${_a4Reference.toInt()} Hz',
                      style: AppTypography.mono(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: widget.accentColor,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 20),
                      color: secondaryText,
                      onPressed: () {
                        setState(() {
                          if (_a4Reference < 465) _a4Reference += 1;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Analog Needle Gauge
          SizedBox(
            height: 190,
            width: double.infinity,
            child: CustomPaint(
              painter: TunerGaugePainter(
                cents: showPitch ? pitch.cents : 0.0,
                activeColor: statusColor,
                isActive: showPitch,
                trackColor: borderColor,
                tickColor: secondaryText.withValues(alpha: 0.45),
                centerMarkColor: isDark
                    ? AppColors.successDark
                    : AppColors.successLight,
              ),
            ),
          ),

          // Note & Octave Display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                showPitch ? pitch.note : '--',
                style: AppTypography.mono(
                  fontSize: 80,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                  letterSpacing: -2,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                showPitch ? pitch.octave : '',
                style: AppTypography.mono(
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  color: statusColor.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),

          // Frequency & Cents Readout
          Center(
            child: Text(
              showPitch
                  ? '${_currentFrequency.toStringAsFixed(1)} Hz  •  ${pitch.cents >= 0 ? '+' : ''}${pitch.cents.toStringAsFixed(0)} cents'
                  : _isListening
                  ? 'Play a note near the microphone'
                  : 'Tap microphone to start tuning',
              textAlign: TextAlign.center,
              style: showPitch
                  ? AppTypography.mono(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: secondaryText,
                    )
                  : Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: secondaryText),
            ),
          ),

          const SizedBox(height: 12),

          // Tuning Guidance Pill
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.tint(statusColor, isDark),
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: statusColor.withValues(alpha: 0.45)),
              ),
              child: Text(
                guidanceText,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Standard Reference Tone Buttons
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'STANDARD GUITAR REFERENCE',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.1),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _referenceNotes.entries.map((entry) {
              final bool isSelected =
                  showPitch && (_currentFrequency - entry.value).abs() < 5.0;
              return GestureDetector(
                onTap: () => _selectTargetFrequency(entry.value),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isDark
                              ? AppColors.primaryContainerDark
                              : AppColors.primaryContainerLight)
                        : elevatedSurface,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(
                      color: isSelected ? widget.accentColor : borderColor,
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Text(
                    entry.key,
                    style: AppTypography.mono(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? (isDark
                                ? AppColors.foregroundPrimaryDark
                                : AppColors.foregroundPrimaryLight)
                          : primaryText,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          // Mic Start/Stop Button
          Center(
            child: GestureDetector(
              onTap: _toggleListening,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening
                      ? (isDark ? AppColors.errorDark : AppColors.errorLight)
                      : widget.accentColor,
                  boxShadow: [
                    BoxShadow(
                      color:
                          (_isListening
                                  ? (isDark
                                        ? AppColors.errorDark
                                        : AppColors.errorLight)
                                  : widget.accentColor)
                              .withValues(alpha: 0.35),
                      blurRadius: 18,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  _isListening ? Icons.mic_off_rounded : Icons.mic_rounded,
                  color: _isListening
                      ? (isDark
                            ? AppColors.onErrorDark
                            : AppColors.onErrorLight)
                      : onAccent,
                  size: 34,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _PitchResult {
  final String note;
  final String octave;
  final double cents;

  _PitchResult({required this.note, required this.octave, required this.cents});
}

class TunerGaugePainter extends CustomPainter {
  final double cents; // -50 to +50
  final Color activeColor;
  final bool isActive;
  final Color trackColor;
  final Color tickColor;
  final Color centerMarkColor;

  TunerGaugePainter({
    required this.cents,
    required this.activeColor,
    required this.isActive,
    required this.trackColor,
    required this.tickColor,
    required this.centerMarkColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.9);
    final radius = math.min(size.width * 0.45, size.height * 0.8);

    final arcPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 1.15,
      math.pi * 0.7,
      false,
      arcPaint,
    );

    for (int i = -50; i <= 50; i += 10) {
      final fraction = (i + 50) / 100.0;
      final angle = math.pi * 1.15 + (math.pi * 0.7 * fraction);
      final isCenter = i == 0;
      final tickLength = isCenter ? 18.0 : 10.0;

      final p1 = Offset(
        center.dx + (radius - tickLength) * math.cos(angle),
        center.dy + (radius - tickLength) * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + (radius + 4) * math.cos(angle),
        center.dy + (radius + 4) * math.sin(angle),
      );

      final tickPaint = Paint()
        ..color = isCenter ? centerMarkColor : tickColor
        ..strokeWidth = isCenter ? 3.5 : 2.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(p1, p2, tickPaint);
    }

    final normalized = (cents.clamp(-50.0, 50.0) + 50.0) / 100.0;
    final needleAngle = math.pi * 1.15 + (math.pi * 0.7 * normalized);

    final needleTip = Offset(
      center.dx + (radius - 12) * math.cos(needleAngle),
      center.dy + (radius - 12) * math.sin(needleAngle),
    );

    final needlePaint = Paint()
      ..color = isActive ? activeColor : tickColor
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(center, needleTip, needlePaint);

    canvas.drawCircle(
      center,
      8,
      Paint()..color = isActive ? activeColor : tickColor,
    );
  }

  @override
  bool shouldRepaint(covariant TunerGaugePainter oldDelegate) {
    return oldDelegate.cents != cents ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.isActive != isActive ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.tickColor != tickColor;
  }
}
