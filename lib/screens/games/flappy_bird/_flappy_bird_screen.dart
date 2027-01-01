import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/mixins/game_pause_mixin.dart';
import 'package:quibspace/core/widgets/game_stat_pill.dart';
import 'package:quibspace/core/widgets/resume_countdown_overlay.dart';
import 'package:quibspace/data/mixins/game_save_mixin.dart';
import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';
import 'package:quibspace/screens/games/flappy_bird/logic/flappy_bird_collision.dart';
import 'package:quibspace/screens/games/flappy_bird/logic/flappy_bird_pipe_spawner.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_phase.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_world.dart';
import 'package:quibspace/screens/games/flappy_bird/theme/flappy_bird_palette.dart';
import 'package:quibspace/screens/games/flappy_bird/widgets/flappy_bird_playfield.dart';

class FlappyBirdScreen extends StatefulWidget {
  const FlappyBirdScreen({super.key});

  @override
  State<FlappyBirdScreen> createState() => _FlappyBirdScreenState();
}

class _FlappyBirdScreenState extends State<FlappyBirdScreen>
    with
        TickerProviderStateMixin,
        GameSaveMixin<FlappyBirdScreen>,
        GamePauseMixin<FlappyBirdScreen> {
  final Random _random = Random();
  final FocusNode _focusNode = FocusNode();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final FlappyBirdWorld _w = FlappyBirdWorld();

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  Timer? _resultTimer;

  FlappyBirdPhase _phase = FlappyBirdPhase.ready;
  int _score = 0;
  int _best = 0;
  bool _newBest = false;
  bool _showResult = false;
  bool _hasUsedRewardedAd = false;
  bool _ready = false; // save loaded

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    loadSave();
  }

  @override
  void dispose() {
    disposePauseMixin();
    disposeSaving();
    _resultTimer?.cancel();
    _ticker.dispose();
    _frame.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Save / restore. The high score lives in its own column. A run in progress
  // is only stored while paused, so it can be resumed after a restart.
  // ---------------------------------------------------------------------------

  @override
  String get saveKey => 'flappybird';

  @override
  int get saveScore => _score;

  @override
  int get saveHighScore => _best;

  @override
  Map<String, dynamic> encodeSave() => {
    'best': _best,
    'paused': isGamePaused,
    // The run is only stored while paused; any other save drops it.
    if (isGamePaused && _phase == FlappyBirdPhase.playing)
      'run': {..._w.toRunJson(), 'score': _score},
  };

  @override
  void onSaveLoaded(Map<String, dynamic>? data, int highScore) {
    setState(() {
      if (highScore > _best) _best = highScore;
      cancelPauseCountdown();

      // Restore a run that was saved while paused.
      final run = data?['run'];
      final score = run is Map ? run['score'] : null;
      if (data?['paused'] == true && score is int && _w.restoreRun(run)) {
        _phase = FlappyBirdPhase.playing;
        _score = score;
        _newBest = false;
        setPausedDirect(true);
      } else {
        setPausedDirect(false);
      }
      _ready = true;
    });
    // _onTick returns early while paused, so repaint the restored world.
    _frame.value++;
  }

  // ---------------------------------------------------------------------------
  // Game loop
  // ---------------------------------------------------------------------------

  /// Restart is pointless before the first flap.
  bool get _canRestart => _phase != FlappyBirdPhase.ready;

  @override
  bool get canPauseNow =>
      _phase == FlappyBirdPhase.playing && !_showResult && !isCountingDown;

  @override
  void onPauseStateChanged(bool paused) {
    scheduleSave();
    if (paused) flushSave();
  }

  double get _birdX => _w.worldW * kBirdXFrac;

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    if (dt <= 0) return;
    if (isGamePaused || isCountingDown) return;
    dt = min(dt, 1 / 30); // don't tunnel after a hitch / resume

    _w.time += dt;
    switch (_phase) {
      case FlappyBirdPhase.ready:
        _w.birdY = kStartY + sin(_w.time * 4) * 6;
        _w.wing = sin(_w.time * 14) * 0.5;
        _w.groundOffset += kPipeSpeed * dt;
        _w.cloudOffset += kPipeSpeed * 0.15 * dt;
      case FlappyBirdPhase.playing:
        _step(dt);
      case FlappyBirdPhase.dead:
        _stepDead(dt);
    }
    _w.flash = max(0, _w.flash - dt * 3);
    _frame.value++;
  }

  void _step(double dt) {
    final w = _w;
    w.birdVy = min(w.birdVy + kGravity * dt, kMaxFall);
    w.birdY += w.birdVy * dt;
    w.wing = sin(w.time * 20) * 0.5;
    w.groundOffset += kPipeSpeed * dt;
    w.cloudOffset += kPipeSpeed * 0.15 * dt;

    for (final p in w.pipes) {
      p.x -= kPipeSpeed * dt;
    }
    w.pipes.removeWhere((p) => p.x + kPipeW + 8 < 0);
    spawnPipes(w, _random);

    // Ceiling: bump, don't die.
    if (w.birdY - kBirdR < 0) {
      w.birdY = kBirdR;
      w.birdVy = 0;
    }

    // Score.
    for (final p in w.pipes) {
      if (!p.passed && p.x + kPipeW < _birdX) {
        p.passed = true;
        _addPoint();
      }
    }

    // Ground.
    if (w.birdY + kBirdR >= kGroundTop) {
      w.birdY = kGroundTop - kBirdR;
      _die();
      return;
    }

    // Pipes (slightly forgiving hit circle).
    const r = kBirdR - 2;
    for (final p in w.pipes) {
      final hitsTop = circleHitsRect(
        _birdX,
        w.birdY,
        r,
        p.x,
        -100,
        p.x + kPipeW,
        p.gapTop,
      );
      final hitsBottom = circleHitsRect(
        _birdX,
        w.birdY,
        r,
        p.x,
        p.gapBottom,
        p.x + kPipeW,
        kGroundTop,
      );
      if (hitsTop || hitsBottom) {
        _die();
        return;
      }
    }
  }

  void _stepDead(double dt) {
    final w = _w;
    if (w.birdY + kBirdR >= kGroundTop) return; // already landed
    w.birdVy = min(w.birdVy + kGravity * dt, kMaxFall);
    w.birdY += w.birdVy * dt;
    if (w.birdY + kBirdR >= kGroundTop) {
      w.birdY = kGroundTop - kBirdR;
      w.birdVy = 0;
    }
  }

  void _addPoint() {
    setState(() {
      _score++;
      if (_score > _best) {
        _best = _score;
        _newBest = true;
      }
    });
  }

  void _die() {
    _phase = FlappyBirdPhase.dead;
    _w.dead = true;
    _w.flash = 1;
    _w.birdVy = -180; // little hop on impact
    _resultTimer?.cancel();
    _resultTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _showResult = true);
    });
    setState(() {});
    scheduleSave();
  }

  void _flap() {
    if (isGamePaused || isCountingDown) return;
    switch (_phase) {
      case FlappyBirdPhase.ready:
        setState(() => _phase = FlappyBirdPhase.playing);
        _w.birdVy = -kFlapSpeed;
      case FlappyBirdPhase.playing:
        _w.birdVy = -kFlapSpeed;
      case FlappyBirdPhase.dead:
        break;
    }
  }

  void _reset() {
    setPausedDirect(false);
    _resultTimer?.cancel();
    _w
      ..pipes.clear()
      ..birdY = kStartY
      ..birdVy = 0
      ..dead = false
      ..flash = 0;
    setState(() {
      _phase = FlappyBirdPhase.ready;
      _score = 0;
      _newBest = false;
      _showResult = false;
      _hasUsedRewardedAd = false;
    });
    scheduleSave();
  }

  void _markRewardedAdUsed() {
    setState(() => _hasUsedRewardedAd = true);
    flushSave();
  }

  void _reviveAfterReward() {
    if (_phase != FlappyBirdPhase.dead) return;
    setPausedDirect(false);
    _resultTimer?.cancel();
    _w
      ..pipes.clear()
      ..birdY = kStartY
      ..birdVy = -kFlapSpeed
      ..dead = false
      ..flash = 0;
    setState(() {
      _phase = FlappyBirdPhase.playing;
      _showResult = false;
    });
    scheduleSave();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
      if ((canPauseNow || isGamePaused) && !isCountingDown) {
        togglePause();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    if (key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW) {
      if (_phase == FlappyBirdPhase.dead) {
        if (_showResult) _reset();
      } else {
        _flap();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = FlappyBirdPalette(isDark);

    return Scaffold(
      appBar: AppBar(title: const Text('FLAPPY BIRD'), centerTitle: true),
      body: SafeArea(
        child: Focus(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GameStatPill(
                        label: 'SCORE',
                        value: '$_score',
                        surfaceColor: p.surface,
                        borderColor: p.border,
                        labelColor: p.fgSecondary,
                        valueColor: p.fgPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GameStatPill(
                        label: 'BEST',
                        value: '$_best',
                        surfaceColor: p.surface,
                        borderColor: p.border,
                        labelColor: p.fgSecondary,
                        valueColor: p.fgPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed:
                            (canPauseNow || isGamePaused) && !isCountingDown
                            ? togglePause
                            : null,
                        icon: Icon(
                          isGamePaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                        ),
                        label: Text(
                          isCountingDown
                              ? 'Resuming in $resumeCountdown...'
                              : (isGamePaused ? 'Resume' : 'Pause'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _canRestart ? _reset : null,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Restart'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          FlappyBirdPlayfield(
                            world: _w,
                            palette: p,
                            frame: _frame,
                            phase: _phase,
                            score: _score,
                            best: _best,
                            newBest: _newBest,
                            showResult: _showResult,
                            hasUsedRewardedAd: _hasUsedRewardedAd,
                            onFlap: _flap,
                            onPlayAgain: _reset,
                            onRewarded: _reviveAfterReward,
                            onAdAttempted: _markRewardedAdUsed,
                          ),
                          if (isCountingDown)
                            ResumeCountdownOverlay(
                              seconds: resumeCountdown!,
                              isDark: isDark,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
