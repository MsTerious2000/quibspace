import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Pure color conversion and formatting helpers for Qolor.
abstract final class QolorColorMath {
  /// Converts a [Color] to `#RRGGBB` (or `#RRGGBBAA` when [includeAlpha] is
  /// true and opacity < 100%).
  static String toHex(Color color, {bool includeAlpha = true}) {
    final r = (color.r * 255).round().clamp(0, 255);
    final g = (color.g * 255).round().clamp(0, 255);
    final b = (color.b * 255).round().clamp(0, 255);
    final a = (color.a * 255).round().clamp(0, 255);
    String hex(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
    if (includeAlpha && a < 255) {
      return '#${hex(r)}${hex(g)}${hex(b)}${hex(a)}';
    }
    return '#${hex(r)}${hex(g)}${hex(b)}';
  }

  /// Parses `#RGB`, `RGB`, `#RRGGBB`, `RRGGBB`, or `#RRGGBBAA` into a [Color].
  /// Returns `null` when the input is not a valid hex color string.
  static Color? parseHex(String input) {
    final raw = input.trim().replaceFirst('#', '');
    if (raw.isEmpty) return null;
    if (!RegExp(r'^[0-9a-fA-F]+$').hasMatch(raw)) return null;

    if (raw.length == 3) {
      final r = int.parse(raw[0] * 2, radix: 16);
      final g = int.parse(raw[1] * 2, radix: 16);
      final b = int.parse(raw[2] * 2, radix: 16);
      return Color.fromARGB(255, r, g, b);
    }
    if (raw.length == 6) {
      final value = int.parse(raw, radix: 16);
      return Color(0xFF000000 | value);
    }
    if (raw.length == 8) {
      final r = int.parse(raw.substring(0, 2), radix: 16);
      final g = int.parse(raw.substring(2, 4), radix: 16);
      final b = int.parse(raw.substring(4, 6), radix: 16);
      final a = int.parse(raw.substring(6, 8), radix: 16);
      return Color.fromARGB(a, r, g, b);
    }
    return null;
  }

  static String toRgb(Color color) {
    final r = (color.r * 255).round().clamp(0, 255);
    final g = (color.g * 255).round().clamp(0, 255);
    final b = (color.b * 255).round().clamp(0, 255);
    if (color.a < 0.999) {
      return 'rgba($r, $g, $b, ${color.a.toStringAsFixed(2)})';
    }
    return 'rgb($r, $g, $b)';
  }

  static String toHsl(Color color) {
    final hsl = HSLColor.fromColor(color);
    final h = hsl.hue.round() % 360;
    final s = (hsl.saturation * 100).round();
    final l = (hsl.lightness * 100).round();
    if (color.a < 0.999) {
      return 'hsla($h, $s%, $l%, ${color.a.toStringAsFixed(2)})';
    }
    return 'hsl($h, $s%, $l%)';
  }

  static String toHsv(Color color) {
    final hsv = HSVColor.fromColor(color);
    final h = hsv.hue.round() % 360;
    final s = (hsv.saturation * 100).round();
    final v = (hsv.value * 100).round();
    if (color.a < 0.999) {
      return 'hsv($h, $s%, $v%, ${color.a.toStringAsFixed(2)})';
    }
    return 'hsv($h, $s%, $v%)';
  }

  static String toCmyk(Color color) {
    final r = color.r;
    final g = color.g;
    final b = color.b;
    final k = 1.0 - math.max(r, math.max(g, b));
    if (k >= 0.9999) return 'cmyk(0%, 0%, 0%, 100%)';
    final c = ((1.0 - r - k) / (1.0 - k) * 100).round();
    final m = ((1.0 - g - k) / (1.0 - k) * 100).round();
    final y = ((1.0 - b - k) / (1.0 - k) * 100).round();
    return 'cmyk($c%, $m%, $y%, ${(k * 100).round()}%)';
  }

  /// Exact sRGB -> linear RGB -> LMS -> OKLab -> OKLCH conversion.
  static String toOklch(Color color) {
    final r = _srgbToLinear(color.r);
    final g = _srgbToLinear(color.g);
    final b = _srgbToLinear(color.b);

    final l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
    final m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
    final s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

    final l_ = _cbrt(l);
    final m_ = _cbrt(m);
    final s_ = _cbrt(s);

    final okL = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_;
    final okA = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_;
    final okB = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_;

    final c = math.sqrt(okA * okA + okB * okB);
    var h = math.atan2(okB, okA) * 180.0 / math.pi;
    if (h < 0) h += 360.0;

    final lPct = (okL * 100).toStringAsFixed(1);
    final cStr = c.toStringAsFixed(3);
    final hStr = c < 0.001 ? '0' : h.toStringAsFixed(1);

    if (color.a < 0.999) {
      return 'oklch($lPct% $cStr $hStr / ${color.a.toStringAsFixed(2)})';
    }
    return 'oklch($lPct% $cStr $hStr)';
  }

  static double _srgbToLinear(double c) => c <= 0.04045
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  static double _cbrt(double x) {
    if (x == 0) return 0;
    return x < 0
        ? -math.pow(-x, 1.0 / 3.0).toDouble()
        : math.pow(x, 1.0 / 3.0).toDouble();
  }

  /// High-contrast foreground text color for labels placed over [background].
  static Color contrastColor(Color background) =>
      background.computeLuminance() > 0.48
      ? const Color(0xFF0F172A)
      : const Color(0xFFF8FAFC);
}
