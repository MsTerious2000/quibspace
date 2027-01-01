import 'package:quibspace/screens/games/trex_runner/constants/trex_runner_constants.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_obstacle.dart';

/// Mutable game world, read by the painter every frame.
class TRexRunnerWorld {
  double lift = 0; // dino's height above the ground
  double vy = 0; // upwards positive
  bool ducking = false;
  bool dead = false;

  double speed = TRexRunnerConstants.startSpeed;
  double distance = 0;
  double untilNext = 450;
  double groundOffset = 0;
  double cloudOffset = 0;
  double time = 0;

  final List<TRexRunnerObstacle> obstacles = [];

  bool get onGround => lift <= 0.01;

  /// The parts of a run needed to continue it later (used when the game is
  /// saved while paused). The score is derived from [distance].
  Map<String, dynamic> toRunJson() => {
    'lift': lift,
    'vy': vy,
    'speed': speed,
    'distance': distance,
    'untilNext': untilNext,
    'groundOffset': groundOffset,
    'cloudOffset': cloudOffset,
    'time': time,
    'obstacles': [for (final o in obstacles) o.toJson()],
  };

  /// Restores a run saved by [toRunJson]. Returns false (and changes nothing)
  /// if [raw] is not a valid saved run.
  bool restoreRun(Object? raw) {
    if (raw is! Map) return false;
    final nextLift = raw['lift'];
    final nextVy = raw['vy'];
    final nextSpeed = raw['speed'];
    final nextDistance = raw['distance'];
    final nextUntil = raw['untilNext'];
    final rawObstacles = raw['obstacles'];
    if (nextLift is! num ||
        nextVy is! num ||
        nextSpeed is! num ||
        nextDistance is! num ||
        nextUntil is! num ||
        rawObstacles is! List) {
      return false;
    }

    final restored = <TRexRunnerObstacle>[];
    for (final e in rawObstacles) {
      final obstacle = TRexRunnerObstacle.tryDecode(e);
      if (obstacle == null) return false;
      restored.add(obstacle);
    }

    lift = nextLift.toDouble();
    vy = nextVy.toDouble();
    speed = nextSpeed.toDouble();
    distance = nextDistance.toDouble();
    untilNext = nextUntil.toDouble();
    groundOffset = (raw['groundOffset'] as num?)?.toDouble() ?? 0;
    cloudOffset = (raw['cloudOffset'] as num?)?.toDouble() ?? 0;
    time = (raw['time'] as num?)?.toDouble() ?? 0;
    ducking = false;
    dead = false;
    obstacles
      ..clear()
      ..addAll(restored);
    return true;
  }
}
