// -----------------------------------------------------------------------------
// Tuning. The game runs in a virtual world of _kWorldW x _kWorldH units that is
// scaled to the screen width, so it plays the same on every device.
// -----------------------------------------------------------------------------

abstract final class TRexRunnerConstants {
  static const double worldW = 600;
  static const double worldH = 300;
  static const double groundY = 240; // y of the ground line

  static const double startSpeed = 260; // units / s
  static const double maxSpeed = 640;
  static const double accel = 4.5; // units / s^2
  static const double distPerPoint = 25; // world units per score point

  static const double jumpV = 640; // units / s (upwards)
  static const double gravity = 2200;
  static const double fastFall = 3.2; // gravity multiplier while ducking in air

  static const double dinoX = 50;
  static const double dinoH = 48;
  static const double duckH = 28;

  static const int birdsFromScore = 150;
  static const double minGap = 200;
}
