import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/games/trex_runner/constants/trex_runner_constants.dart';
import 'package:quibspace/screens/games/trex_runner/models/trex_runner_phase.dart';

class TRexRunnerObstacle {
  TRexRunnerObstacle({
    required this.kind,
    required this.x,
    required this.w,
    required this.h,
    this.bottom = 0,
    this.units = 1,
    this.large = false,
  });

  final TRexRunnerObstacleKind kind;
  double x;
  final double w;
  final double h;
  final double bottom; // height of the obstacle's underside above the ground
  final int units; // cactus count in a cluster
  final bool large;

  Rect get rect =>
      Rect.fromLTWH(x, TRexRunnerConstants.groundY - bottom - h, w, h);

  /// Stored as [kindIndex, x, w, h, bottom, units, large(0/1)].
  List<num> toJson() => [kind.index, x, w, h, bottom, units, large ? 1 : 0];

  /// Returns null when [raw] is not a valid saved obstacle.
  static TRexRunnerObstacle? tryDecode(Object? raw) {
    if (raw is! List || raw.length != 7) return null;
    final k = raw[0];
    if (k is! int || k < 0 || k >= TRexRunnerObstacleKind.values.length) {
      return null;
    }
    for (var i = 1; i <= 5; i++) {
      if (raw[i] is! num) return null;
    }
    return TRexRunnerObstacle(
      kind: TRexRunnerObstacleKind.values[k],
      x: (raw[1] as num).toDouble(),
      w: (raw[2] as num).toDouble(),
      h: (raw[3] as num).toDouble(),
      bottom: (raw[4] as num).toDouble(),
      units: (raw[5] as num).toInt(),
      large: raw[6] == 1,
    );
  }
}
