import 'dart:async';
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/mixins/game_pause_mixin.dart';
import 'package:quibspace/core/widgets/game_over_overlay.dart';
import 'package:quibspace/core/widgets/game_stat_pill.dart';
import 'package:quibspace/core/widgets/resume_countdown_overlay.dart';
import 'package:quibspace/data/mixins/game_save_mixin.dart';
import 'package:quibspace/screens/games/trex_runner/constants/trex_runner_constants.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_obstacle.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_phase.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_world.dart';
import 'package:quibspace/screens/games/trex_runner/theme/trex_runner_palette.dart';
import 'package:quibspace/screens/games/trex_runner/widgets/trex_runner_control_button.dart';
import 'package:quibspace/screens/games/trex_runner/widgets/trex_runner_playfield.dart';

class TRexRunnerScreen extends StatefulWidget {
  const TRexRunnerScreen({super.key});

  @override
  State<TRexRunnerScreen> createState() => _TRexRunnerScreenState();
}

class _TRexRunnerScreenState extends State<TRexRunnerScreen>
    with
        TickerProviderStateMixin,
        GameSaveMixin<TRexRunnerScreen>,
        GamePauseMixin<TRexRunnerScreen> {
  final Random _random = Random();
  final FocusNode _focusNode = FocusNode();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  final ValueNotifier<int> _scoreN = ValueNotifier<int>(0);
  final ValueNotifier<int> _bestN = ValueNotifier<int>(0);
  final TRexRunnerWorld _w = TRexRunnerWorld();

  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  Timer? _resultTimer;

  TRexRunnerPhase _phase = TRexRunnerPhase.ready;
  bool _duckHeld = false;
  bool _newBest = false;
  bool _showResult = false;
  bool _hasUsedRewardedAd = false;
  bool _ready = false;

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
    _scoreN.dispose();
    _bestN.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Save / restore. A run in progress is only stored while paused, so it can
  // be resumed after a restart.
  // ---------------------------------------------------------------------------

  @override
  String get saveKey => 'trex';

  @override
  int get saveScore => _scoreN.value;

  @override
  int get saveHighScore => _bestN.value;

  @override
  Map<String, dynamic> encodeSave() => {
    'best': _bestN.value,
    'paused': isGamePaused,
    // The run is only stored while paused; any other save drops it.
    if (isGamePaused && _phase == TRexRunnerPhase.playing)
      'run': _w.toRunJson(),
  };

  @override
  void onSaveLoaded(Map<String, dynamic>? data, int highScore) {
    setState(() {
      if (highScore > _bestN.value) _bestN.value = highScore;
      cancelPauseCountdown();

      // Restore a run that was saved while paused.
      if (data?['paused'] == true && _w.restoreRun(data?['run'])) {
        _phase = TRexRunnerPhase.playing;
        _duckHeld = false;
        _newBest = false;
        _scoreN.value = (_w.distance / TRexRunnerConstants.distPerPoint)
            .floor();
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

  /// Restart is pointless before the first jump.
  bool get _canRestart => _phase != TRexRunnerPhase.ready;

  @override
  bool get canPauseNow =>
      _phase == TRexRunnerPhase.playing && !_showResult && !isCountingDown;

  @override
  void onEnteringPause() {
    _duckHeld = false;
  }

  @override
  void onPauseStateChanged(bool paused) {
    scheduleSave();
    if (paused) flushSave();
  }

  void _onTick(Duration elapsed) {
    var dt = (elapsed - _lastElapsed).inMicroseconds / 1e6;
    _lastElapsed = elapsed;
    if (dt <= 0) return;
    if (isGamePaused || isCountingDown) return;
    dt = min(dt, 1 / 30);

    _w.time += dt;
    switch (_phase) {
      case TRexRunnerPhase.ready:
        _w.cloudOffset += TRexRunnerConstants.startSpeed * 0.1 * dt;
      case TRexRunnerPhase.playing:
        _step(dt);
      case TRexRunnerPhase.dead:
        _stepDead(dt);
    }
    _frame.value++;
  }

  void _applyDinoPhysics(double dt) {
    final w = _w;
    if (w.onGround && w.vy <= 0) {
      w.lift = 0;
      w.vy = 0;
      return;
    }
    final g =
        TRexRunnerConstants.gravity *
        (_duckHeld && !w.dead ? TRexRunnerConstants.fastFall : 1);
    w.vy -= g * dt;
    w.lift += w.vy * dt;
    if (w.lift <= 0) {
      w.lift = 0;
      w.vy = 0;
    }
  }

  void _step(double dt) {
    final w = _w;
    w.speed = min(
      TRexRunnerConstants.maxSpeed,
      w.speed + TRexRunnerConstants.accel * dt,
    );
    w.distance += w.speed * dt;
    w.groundOffset += w.speed * dt;
    w.cloudOffset += w.speed * 0.1 * dt;

    _applyDinoPhysics(dt);
    w.ducking = _duckHeld && w.onGround;

    for (final o in w.obstacles) {
      o.x -= (w.speed + (o.kind == TRexRunnerObstacleKind.bird ? 40 : 0)) * dt;
    }
    w.obstacles.removeWhere((o) => o.x + o.w < -20);

    w.untilNext -= w.speed * dt;
    if (w.untilNext <= 0) _spawn();

    final s = (w.distance / TRexRunnerConstants.distPerPoint).floor();
    if (s != _scoreN.value) {
      _scoreN.value = s;
      if (s > _bestN.value) {
        _bestN.value = s;
        _newBest = true;
      }
    }

    final boxes = _dinoBoxes();
    for (final o in w.obstacles) {
      final r = o.rect.deflate(o.kind == TRexRunnerObstacleKind.bird ? 4 : 3);
      for (final b in boxes) {
        if (b.overlaps(r)) {
          _die();
          return;
        }
      }
    }
  }

  void _stepDead(double dt) {
    final w = _w;
    if (w.onGround) return;
    w.vy -= TRexRunnerConstants.gravity * dt;
    w.lift += w.vy * dt;
    if (w.lift <= 0) {
      w.lift = 0;
      w.vy = 0;
    }
  }

  List<Rect> _dinoBoxes() {
    final w = _w;
    const dx = TRexRunnerConstants.dinoX;
    if (w.ducking) {
      final top =
          TRexRunnerConstants.groundY - w.lift - TRexRunnerConstants.duckH;
      return [
        Rect.fromLTWH(dx + 38, top + 2, 16, 12),
        Rect.fromLTWH(dx + 4, top + 6, 36, 20),
      ];
    }
    final top =
        TRexRunnerConstants.groundY - w.lift - TRexRunnerConstants.dinoH;
    return [
      Rect.fromLTWH(dx + 20, top + 2, 22, 16),
      Rect.fromLTWH(dx + 8, top + 14, 22, 32),
    ];
  }

  void _spawn() {
    final w = _w;
    final score = _scoreN.value;
    final canBird = score >= TRexRunnerConstants.birdsFromScore;

    if (canBird && _random.nextDouble() < 0.28) {
      const bottoms = [14.0, 42.0, 78.0];
      w.obstacles.add(
        TRexRunnerObstacle(
          kind: TRexRunnerObstacleKind.bird,
          x: TRexRunnerConstants.worldW + 20,
          w: 42,
          h: 28,
          bottom: bottoms[_random.nextInt(bottoms.length)],
        ),
      );
    } else {
      final large = _random.nextDouble() < 0.4;
      final units = 1 + _random.nextInt(large ? 2 : 3);
      final unitW = large ? 22.0 : 16.0;
      w.obstacles.add(
        TRexRunnerObstacle(
          kind: TRexRunnerObstacleKind.cactus,
          x: TRexRunnerConstants.worldW + 20,
          w: units * unitW + (units - 1) * 4,
          h: large ? 50 : 36,
          units: units,
          large: large,
        ),
      );
    }
    w.untilNext =
        TRexRunnerConstants.minGap +
        w.speed * 0.55 +
        _random.nextDouble() * w.speed * 0.5;
  }

  void _die() {
    _phase = TRexRunnerPhase.dead;
    _w
      ..dead = true
      ..ducking = false;
    _resultTimer?.cancel();
    _resultTimer = Timer(const Duration(milliseconds: 500), () {
      if (!mounted) return;
      setState(() => _showResult = true);
    });
    setState(() {});
    scheduleSave();
  }

  // ---------------------------------------------------------------------------
  // Input
  // ---------------------------------------------------------------------------

  void _launch() {
    if (_w.onGround) _w.vy = TRexRunnerConstants.jumpV;
  }

  void _jump() {
    if (isGamePaused || isCountingDown) return;
    switch (_phase) {
      case TRexRunnerPhase.ready:
        setState(() => _phase = TRexRunnerPhase.playing);
        _launch();
      case TRexRunnerPhase.playing:
        _launch();
      case TRexRunnerPhase.dead:
        if (_showResult) {
          _startFreshRun();
        }
    }
  }

  void _startFreshRun() {
    _reset();
    setState(() => _phase = TRexRunnerPhase.playing);
    _launch();
  }

  void _setDuck(bool held) {
    if (held && (isGamePaused || isCountingDown)) return;
    _duckHeld = held;
  }

  void _reset() {
    setPausedDirect(false);
    _duckHeld = false;
    _resultTimer?.cancel();
    _w
      ..obstacles.clear()
      ..lift = 0
      ..vy = 0
      ..ducking = false
      ..dead = false
      ..speed = TRexRunnerConstants.startSpeed
      ..distance = 0
      ..untilNext = 450;
    _scoreN.value = 0;
    setState(() {
      _phase = TRexRunnerPhase.ready;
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
    if (_phase != TRexRunnerPhase.dead) return;
    setPausedDirect(false);
    _duckHeld = false;
    _resultTimer?.cancel();
    _w
      ..obstacles.clear()
      ..lift = 0
      ..vy = 0
      ..ducking = false
      ..dead = false
      ..untilNext = max(450, _w.speed * 1.4);
    setState(() {
      _phase = TRexRunnerPhase.playing;
      _showResult = false;
    });
    scheduleSave();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape) {
      if (event is KeyDownEvent &&
          (canPauseNow || isGamePaused) &&
          !isCountingDown) {
        togglePause();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final isJump =
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.arrowUp ||
        key == LogicalKeyboardKey.keyW;
    final isDuck =
        key == LogicalKeyboardKey.arrowDown || key == LogicalKeyboardKey.keyS;

    if (isJump) {
      if (event is KeyDownEvent) _jump();
      return KeyEventResult.handled;
    }
    if (isDuck) {
      if (event is KeyDownEvent) _setDuck(true);
      if (event is KeyUpEvent) _setDuck(false);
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
    final p = TRexRunnerPalette(isDark);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(title: const Text('T-REX RUNNER'), centerTitle: true),
          body: SafeArea(
            child: Focus(
              focusNode: _focusNode,
              autofocus: true,
              onKeyEvent: _onKey,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: GameValueStatPill(
                                label: 'SCORE',
                                valueListenable: _scoreN,
                                padWidth: 5,
                                surfaceColor: p.surface,
                                borderColor: p.border,
                                labelColor: p.fgSecondary,
                                valueColor: p.fgPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GameValueStatPill(
                                label: 'BEST',
                                valueListenable: _bestN,
                                padWidth: 5,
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
                                    (canPauseNow || isGamePaused) &&
                                        !isCountingDown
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
                        AspectRatio(
                          aspectRatio:
                              TRexRunnerConstants.worldW /
                              TRexRunnerConstants.worldH,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              TRexRunnerPlayfield(
                                world: _w,
                                palette: p,
                                frame: _frame,
                                phase: _phase,
                                onJump: _jump,
                              ),
                              if (isCountingDown)
                                ResumeCountdownOverlay(
                                  seconds: resumeCountdown!,
                                  isDark: isDark,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(
                                child: TRexRunnerControlButton(
                                  icon: Icons.keyboard_arrow_down_rounded,
                                  label: 'DUCK',
                                  palette: p,
                                  onDown: () => _setDuck(true),
                                  onUp: () => _setDuck(false),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TRexRunnerControlButton(
                                  icon: Icons.keyboard_arrow_up_rounded,
                                  label: 'JUMP',
                                  palette: p,
                                  onDown: _jump,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        GameOverOverlay(
          visible: _showResult,
          isDark: p.isDark,
          title: 'GAME OVER',
          titleColor: p.error,
          statsText: 'Score: ${_scoreN.value} • Best: ${_bestN.value}',
          surfaceColor: p.surface,
          borderColor: p.border,
          primaryColor: p.primary,
          foregroundColor: p.fgPrimary,
          secondaryTextColor: p.fgSecondary,
          isNewBest: _newBest,
          newBestLabel: 'NEW BEST!',
          restartLabel: 'Play Again',
          restartIcon: Icons.refresh_rounded,
          rewardLabel: 'Watch ad to revive',
          onRewarded: _reviveAfterReward,
          hasUsedRewardedAd: _hasUsedRewardedAd,
          onAdAttempted: _markRewardedAdUsed,
          onRestart: _startFreshRun,
          duration: const Duration(milliseconds: 250),
          backgroundAlpha: 0.92,
        ),
      ],
    );
  }
}
