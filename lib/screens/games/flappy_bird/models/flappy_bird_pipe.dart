import 'package:quibspace/screens/games/flappy_bird/constants/flappy_bird_constants.dart';

class FlappyBirdPipe {
  FlappyBirdPipe(this.x, this.gapY);

  double x;
  final double gapY; // centre of the gap
  bool passed = false;

  double get gapTop => gapY - kGap / 2;
  double get gapBottom => gapY + kGap / 2;
}
