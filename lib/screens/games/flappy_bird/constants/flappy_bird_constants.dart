// Tuning. The game runs in a virtual world that is always kWorldH units tall;
// it is scaled to fit the screen, so it plays the same on every device.

const double kWorldH = 640;
const double kGroundH = 90;
const double kGroundTop = kWorldH - kGroundH;
const double kGravity = 1500; // units / s^2
const double kFlapSpeed = 470; // units / s (upwards)
const double kMaxFall = 820;
const double kPipeSpeed = 150; // units / s
const double kPipeW = 62;
const double kPipeCapH = 22;
const double kGap = 175;
const double kPipeSpacing = 215;
const double kBirdR = 15;
const double kBirdXFrac = 0.3;
const double kStartY = kGroundTop / 2;
