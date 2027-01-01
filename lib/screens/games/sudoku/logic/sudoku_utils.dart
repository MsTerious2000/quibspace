int boxOf(int i) => ((i ~/ 9) ~/ 3) * 3 + (i % 9) ~/ 3;

bool sameUnit(int a, int b) =>
    a ~/ 9 == b ~/ 9 || a % 9 == b % 9 || boxOf(a) == boxOf(b);

int popCount(int x) {
  var n = 0;
  while (x != 0) {
    x &= x - 1;
    n++;
  }
  return n;
}

/// Clamps [v] to 0..1.
double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

/// Decodes a saved list of 81 ints in 0..[max], or returns null.
List<int>? decodeInts(Object? raw, {required int max}) {
  if (raw is! List || raw.length != 81) return null;
  final out = <int>[];
  for (final v in raw) {
    if (v is! int || v < 0 || v > max) return null;
    out.add(v);
  }
  return out;
}
