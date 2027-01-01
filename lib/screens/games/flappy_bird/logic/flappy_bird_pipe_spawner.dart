import 'dart:math';

import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_world.dart';
import 'package:quibspace/screens/games/flappy_bird/models/flappy_bird_pipe.dart';

double randomGapY(Random random) {
  const margin = 55.0;
  const minY = kGap / 2 + margin;
  const maxY = kGroundTop - kGap / 2 - margin;
  return minY + random.nextDouble() * (maxY - minY);
}

/// Adds a new pipe off-screen to the right when the last one has moved far
/// enough.
void spawnPipes(FlappyBirdWorld w, Random random) {
  if (w.pipes.isEmpty) {
    w.pipes.add(FlappyBirdPipe(w.worldW + 60, randomGapY(random)));
    return;
  }
  final last = w.pipes.last;
  if (last.x + kPipeSpacing <= w.worldW + 20) {
    w.pipes.add(
      FlappyBirdPipe(
        max(w.worldW + 20, last.x + kPipeSpacing),
        randomGapY(random),
      ),
    );
  }
}
