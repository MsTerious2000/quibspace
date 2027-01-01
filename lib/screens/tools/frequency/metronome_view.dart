import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';

class MetronomeView extends StatefulWidget {
  final Color accentColor;

  const MetronomeView({super.key, required this.accentColor});

  @override
  State<MetronomeView> createState() => _MetronomeViewState();
}

class _MetronomeViewState extends State<MetronomeView> {
  int _bpm = 120;
  int _beatsPerBar = 4;
  final int _beatUnit = 4;
  int _currentBeat = 0;
  bool _isPlaying = false;
  bool _accentFirstBeat = true;

  Timer? _timer;
  final List<DateTime> _tapTimes = [];

  late final AudioPlayer _accentPlayer;
  late final AudioPlayer _normalPlayer;
  late final Uint8List _accentClickWav;
  late final Uint8List _normalClickWav;
  bool _audioReady = false;

  @override
  void initState() {
    super.initState();
    _accentClickWav = _generateClickWav(frequencyHz: 1320.0, durationMs: 28);
    _normalClickWav = _generateClickWav(frequencyHz: 880.0, durationMs: 22);
    _accentPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
    _normalPlayer = AudioPlayer()..setReleaseMode(ReleaseMode.stop);
    _initPlayers();
  }

  Future<void> _initPlayers() async {
    try {
      await _accentPlayer.setSourceBytes(_accentClickWav);
      await _normalPlayer.setSourceBytes(_normalClickWav);
      if (mounted) {
        setState(() {
          _audioReady = true;
        });
      }
    } catch (_) {
      // Falls back to SystemSound + HapticFeedback if audio playback fails
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _accentPlayer.dispose();
    _normalPlayer.dispose();
    super.dispose();
  }

  void _toggleMetronome() {
    setState(() {
      _isPlaying = !_isPlaying;
    });

    if (_isPlaying) {
      _startTimer();
    } else {
      _timer?.cancel();
      setState(() {
        _currentBeat = 0;
      });
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _triggerBeat();
    final intervalMs = (60000 / _bpm).round();
    _timer = Timer.periodic(Duration(milliseconds: intervalMs), (timer) {
      if (!mounted) return;
      _triggerBeat();
    });
  }

  void _triggerBeat() {
    setState(() {
      _currentBeat = (_currentBeat % _beatsPerBar) + 1;
    });

    final bool isAccentBeat = _currentBeat == 1 && _accentFirstBeat;
    if (isAccentBeat) {
      HapticFeedback.heavyImpact();
    } else {
      HapticFeedback.lightImpact();
    }

    _playClickSound(isAccent: isAccentBeat);
  }

  Future<void> _playClickSound({required bool isAccent}) async {
    if (!_audioReady) {
      SystemSound.play(SystemSoundType.click);
      return;
    }

    try {
      final player = isAccent ? _accentPlayer : _normalPlayer;
      await player.stop();
      await player.resume();
    } catch (_) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  /// Generates a crisp 16-bit mono PCM WAV click buffer in memory.
  Uint8List _generateClickWav({
    required double frequencyHz,
    required int durationMs,
    int sampleRate = 44100,
  }) {
    final int numSamples = (sampleRate * durationMs) ~/ 1000;
    final int dataSize = numSamples * 2; // 16-bit = 2 bytes per sample
    final ByteData buffer = ByteData(44 + dataSize);

    // RIFF header
    _writeAscii(buffer, 0, 'RIFF');
    buffer.setUint32(4, 36 + dataSize, Endian.little);
    _writeAscii(buffer, 8, 'WAVE');

    // fmt subchunk
    _writeAscii(buffer, 12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
    buffer.setUint16(22, 1, Endian.little); // NumChannels = 1 (Mono)
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    buffer.setUint16(32, 2, Endian.little); // BlockAlign
    buffer.setUint16(34, 16, Endian.little); // BitsPerSample

    // data subchunk
    _writeAscii(buffer, 36, 'data');
    buffer.setUint32(40, dataSize, Endian.little);

    for (int i = 0; i < numSamples; i++) {
      final double t = i / sampleRate;
      final double progress = i / numSamples;
      // Fast exponential decay envelope + initial transient snap
      final double envelope = math.exp(-progress * 9.5) * (1.0 - progress);
      final double wave =
          0.8 * math.sin(2.0 * math.pi * frequencyHz * t) +
          0.2 * math.sin(2.0 * math.pi * (frequencyHz * 2.5) * t);
      final double sample = (wave * envelope * 0.85).clamp(-1.0, 1.0);
      final int pcmSample = (sample * 32767.0).round();
      buffer.setInt16(44 + i * 2, pcmSample, Endian.little);
    }

    return buffer.buffer.asUint8List();
  }

  void _writeAscii(ByteData data, int offset, String value) {
    for (int i = 0; i < value.length; i++) {
      data.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  void _updateBpm(int newBpm) {
    final clamped = newBpm.clamp(30, 260);
    if (clamped == _bpm) return;
    setState(() {
      _bpm = clamped;
    });
    if (_isPlaying) {
      _startTimer();
    }
  }

  void _handleTapTempo() {
    HapticFeedback.selectionClick();
    final now = DateTime.now();

    if (_tapTimes.isNotEmpty &&
        now.difference(_tapTimes.last).inMilliseconds > 2000) {
      _tapTimes.clear();
    }

    _tapTimes.add(now);
    if (_tapTimes.length > 5) {
      _tapTimes.removeAt(0);
    }

    if (_tapTimes.length >= 2) {
      int totalMs = 0;
      for (int i = 1; i < _tapTimes.length; i++) {
        totalMs += _tapTimes[i].difference(_tapTimes[i - 1]).inMilliseconds;
      }
      final avgMs = totalMs / (_tapTimes.length - 1);
      final calculatedBpm = (60000 / avgMs).round();
      _updateBpm(calculatedBpm);
    }
  }

  String _getTempoMarking(int bpm) {
    if (bpm < 60) return 'Largo';
    if (bpm < 66) return 'Larghetto';
    if (bpm < 76) return 'Adagio';
    if (bpm < 108) return 'Andante';
    if (bpm < 120) return 'Moderato';
    if (bpm < 156) return 'Allegro';
    if (bpm < 176) return 'Vivace';
    return 'Presto';
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color surfaceColor = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        children: [
          // Visual Beat Indicator Dots
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(_beatsPerBar, (index) {
                final beatNumber = index + 1;
                final isActive = _isPlaying && _currentBeat == beatNumber;
                final isAccent = beatNumber == 1 && _accentFirstBeat;

                Color dotColor = borderColor;
                if (isActive) {
                  dotColor = isAccent
                      ? (isDark ? AppColors.errorDark : AppColors.errorLight)
                      : widget.accentColor;
                }

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 80),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                    border: Border.all(
                      color: isAccent
                          ? (isDark
                                    ? AppColors.errorDark
                                    : AppColors.errorLight)
                                .withValues(alpha: 0.6)
                          : borderColor,
                      width: 2,
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: dotColor.withValues(alpha: 0.55),
                              blurRadius: 14,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$beatNumber',
                    style: AppTypography.mono(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                      color: isActive
                          ? (isAccent
                                ? (isDark
                                      ? AppColors.onErrorDark
                                      : AppColors.onErrorLight)
                                : onAccent)
                          : secondaryText,
                    ),
                  ),
                );
              }),
            ),
          ),

          const Spacer(),

          // Tempo Marking & Large BPM Display
          Text(
            _getTempoMarking(_bpm).toUpperCase(),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: widget.accentColor,
              fontWeight: FontWeight.w800,
              letterSpacing: 2.0,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                iconSize: 36,
                icon: const Icon(Icons.remove_circle_outline),
                color: secondaryText,
                onPressed: () => _updateBpm(_bpm - 1),
              ),
              const SizedBox(width: 16),
              Column(
                children: [
                  Text(
                    '$_bpm',
                    style: AppTypography.mono(
                      fontSize: 80,
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                      letterSpacing: -2,
                    ),
                  ),
                  Text(
                    'BPM',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              IconButton(
                iconSize: 36,
                icon: const Icon(Icons.add_circle_outline),
                color: secondaryText,
                onPressed: () => _updateBpm(_bpm + 1),
              ),
            ],
          ),

          // BPM Slider
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: widget.accentColor,
              inactiveTrackColor: borderColor,
              thumbColor: widget.accentColor,
              overlayColor: AppColors.tint(widget.accentColor, isDark),
            ),
            child: Slider(
              min: 30,
              max: 260,
              value: _bpm.toDouble(),
              onChanged: (val) => _updateBpm(val.round()),
            ),
          ),

          const Spacer(),

          // Time Signature & Accent Controls
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: surfaceColor,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: borderColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'TIME SIG',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      DropdownButton<int>(
                        value: _beatsPerBar,
                        dropdownColor: surfaceColor,
                        underline: const SizedBox(),
                        style: AppTypography.mono(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: widget.accentColor,
                          letterSpacing: 0,
                        ),
                        items: [2, 3, 4, 5, 6, 7].map((beats) {
                          return DropdownMenuItem(
                            value: beats,
                            child: Text('$beats/$_beatUnit'),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _beatsPerBar = val;
                              _currentBeat = 0;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _accentFirstBeat = !_accentFirstBeat;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    decoration: BoxDecoration(
                      color: _accentFirstBeat
                          ? AppColors.tint(widget.accentColor, isDark)
                          : surfaceColor,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: _accentFirstBeat
                            ? widget.accentColor
                            : borderColor,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'ACCENT 1',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Icon(
                          _accentFirstBeat
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          color: _accentFirstBeat
                              ? widget.accentColor
                              : secondaryText,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Play/Stop & Tap Tempo Buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _handleTapTempo,
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryText,
                  side: BorderSide(color: borderColor, width: 1.5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 18,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                icon: Icon(Icons.touch_app_rounded, color: widget.accentColor),
                label: Text(
                  'TAP',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),

              const SizedBox(width: 24),

              GestureDetector(
                onTap: _toggleMetronome,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isPlaying
                        ? (isDark ? AppColors.errorDark : AppColors.errorLight)
                        : widget.accentColor,
                    boxShadow: [
                      BoxShadow(
                        color:
                            (_isPlaying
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
                    _isPlaying ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    color: _isPlaying
                        ? (isDark
                              ? AppColors.onErrorDark
                              : AppColors.onErrorLight)
                        : onAccent,
                    size: 38,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
