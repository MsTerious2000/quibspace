import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_pipe.dart';

/// Mutable game world, read by the painter every frame.
class FlappyBirdWorld {
  double birdY = kStartY;
  double birdVy = 0;
  double groundOffset = 0;
  double cloudOffset = 0;
  double time = 0;
  double flash = 0;
  double wing = 0;
  double worldW = 225; // updated from the layout
  bool dead = false;
  final List<FlappyBirdPipe> pipes = [];

  /// The parts of a run that are needed to continue it later (used when the
  /// game is saved while paused).
  Map<String, dynamic> toRunJson() => {
    'birdY': birdY,
    'birdVy': birdVy,
    'groundOffset': groundOffset,
    'cloudOffset': cloudOffset,
    'time': time,
    'pipes': [
      for (final p in pipes) [p.x, p.gapY, p.passed ? 1 : 0],
    ],
  };

  /// Restores a run saved by [toRunJson]. Returns false (and changes nothing)
  /// if [raw] is not a valid saved run.
  bool restoreRun(Object? raw) {
    if (raw is! Map) return false;
    final y = raw['birdY'];
    final vy = raw['birdVy'];
    final rawPipes = raw['pipes'];
    if (y is! num || vy is! num || rawPipes is! List) return false;

    final restored = <FlappyBirdPipe>[];
    for (final e in rawPipes) {
      if (e is! List || e.length != 3 || e[0] is! num || e[1] is! num) {
        return false;
      }
      restored.add(
        FlappyBirdPipe((e[0] as num).toDouble(), (e[1] as num).toDouble())
          ..passed = e[2] == 1,
      );
    }

    birdY = y.toDouble();
    birdVy = vy.toDouble();
    groundOffset = (raw['groundOffset'] as num?)?.toDouble() ?? 0;
    cloudOffset = (raw['cloudOffset'] as num?)?.toDouble() ?? 0;
    time = (raw['time'] as num?)?.toDouble() ?? 0;
    flash = 0;
    dead = false;
    pipes
      ..clear()
      ..addAll(restored);
    return true;
  }
}
