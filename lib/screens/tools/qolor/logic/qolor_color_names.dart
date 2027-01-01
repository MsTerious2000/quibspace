import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class QolorNamedColor {
  const QolorNamedColor(this.name, this.hex);

  final String name;
  final int hex;

  Color get color => Color(0xFF000000 | hex);
}

class QolorNameMatch {
  const QolorNameMatch({
    required this.name,
    required this.color,
    required this.similarity,
  });

  final String name;
  final Color color;

  /// Perceptual similarity between 0.0 and 1.0 (1.0 = exact match).
  final double similarity;

  bool get isExact => similarity >= 0.999;
}

/// Returns the [count] closest named colors to [target], sorted best-first,
/// using weighted redmean perceptual RGB distance.
List<QolorNameMatch> findNearestColorNames(Color target, {int count = 4}) {
  final r1 = (target.r * 255).round();
  final g1 = (target.g * 255).round();
  final b1 = (target.b * 255).round();

  // Max weighted redmean distance between pure black (0,0,0) and white (255,255,255).
  const double maxDistance = 764.833;

  final scored = <QolorNameMatch>[];
  for (final entry in _kNamedColors) {
    final r2 = (entry.hex >> 16) & 0xFF;
    final g2 = (entry.hex >> 8) & 0xFF;
    final b2 = entry.hex & 0xFF;

    final rMean = (r1 + r2) / 2.0;
    final dr = (r1 - r2).toDouble();
    final dg = (g1 - g2).toDouble();
    final db = (b1 - b2).toDouble();

    final dist = math.sqrt(
      (2.0 + rMean / 256.0) * dr * dr +
          4.0 * dg * dg +
          (2.0 + (255.0 - rMean) / 256.0) * db * db,
    );

    final similarity = (1.0 - dist / maxDistance).clamp(0.0, 1.0);
    scored.add(
      QolorNameMatch(
        name: entry.name,
        color: entry.color,
        similarity: similarity,
      ),
    );
  }

  scored.sort((a, b) => b.similarity.compareTo(a.similarity));
  return scored.take(count).toList();
}

const List<QolorNamedColor> _kNamedColors = [
  // Neutrals & Grays
  QolorNamedColor('Black', 0x000000),
  QolorNamedColor('Charcoal', 0x36454F),
  QolorNamedColor('Graphite', 0x383E42),
  QolorNamedColor('Obsidian', 0x1B1F23),
  QolorNamedColor('Slate Dark', 0x0F172A),
  QolorNamedColor('Dim Gray', 0x696969),
  QolorNamedColor('Gray', 0x808080),
  QolorNamedColor('Slate Gray', 0x708090),
  QolorNamedColor('Cool Gray', 0x94A3B8),
  QolorNamedColor('Silver', 0xC0C0C0),
  QolorNamedColor('Light Gray', 0xD3D3D3),
  QolorNamedColor('Platinum', 0xE5E4E2),
  QolorNamedColor('Snow', 0xF8FAFC),
  QolorNamedColor('Ivory', 0xFFFFF0),
  QolorNamedColor('Beige', 0xF5F5DC),
  QolorNamedColor('Cream', 0xFFFDD0),
  QolorNamedColor('White', 0xFFFFFF),

  // Reds & Pinks
  QolorNamedColor('Maroon', 0x800000),
  QolorNamedColor('Burgundy', 0x800020),
  QolorNamedColor('Crimson', 0xDC143C),
  QolorNamedColor('Ruby', 0xE0115F),
  QolorNamedColor('Scarlet', 0xFF2400),
  QolorNamedColor('Red', 0xFF0000),
  QolorNamedColor('Firebrick', 0xB22222),
  QolorNamedColor('Vermilion', 0xE34234),
  QolorNamedColor('Coral Red', 0xFF4040),
  QolorNamedColor('Coral', 0xFF7F50),
  QolorNamedColor('Salmon', 0xFA8072),
  QolorNamedColor('Rose', 0xFF007F),
  QolorNamedColor('Hot Pink', 0xFF69B4),
  QolorNamedColor('Deep Pink', 0xFF1493),
  QolorNamedColor('Magenta', 0xFF00FF),
  QolorNamedColor('Fuchsia', 0xE83E8C),
  QolorNamedColor('Blush', 0xDE5D83),
  QolorNamedColor('Pink', 0xFFC0CB),
  QolorNamedColor('Light Pink', 0xFFB6C1),
  QolorNamedColor('Dusty Rose', 0xC08081),
  QolorNamedColor('Burgundy Wine', 0x722F37),

  // Oranges & Browns
  QolorNamedColor('Chocolate', 0x7B3F00),
  QolorNamedColor('Espresso', 0x4E342E),
  QolorNamedColor('Brown', 0x8B4513),
  QolorNamedColor('Sienna', 0xA0522D),
  QolorNamedColor('Rust', 0xB7410E),
  QolorNamedColor('Terracotta', 0xE2725B),
  QolorNamedColor('Copper', 0xB87333),
  QolorNamedColor('Bronze', 0xCD7F32),
  QolorNamedColor('Burnt Orange', 0xCC5500),
  QolorNamedColor('Orange', 0xFFA500),
  QolorNamedColor('Tangerine', 0xF28500),
  QolorNamedColor('Amber', 0xFFBF00),
  QolorNamedColor('Peach', 0xFFCBA4),
  QolorNamedColor('Apricot', 0xFBCEB1),
  QolorNamedColor('Sand', 0xC2B280),
  QolorNamedColor('Tan', 0xD2B48C),
  QolorNamedColor('Taupe', 0x8B8589),

  // Yellows
  QolorNamedColor('Gold', 0xFFD700),
  QolorNamedColor('Mustard', 0xFFDB58),
  QolorNamedColor('Yellow', 0xFFFF00),
  QolorNamedColor('Lemon', 0xFFF44F),
  QolorNamedColor('Canary', 0xFFEF00),
  QolorNamedColor('Sunburst', 0xF59E0B),
  QolorNamedColor('Honey', 0xEBA832),
  QolorNamedColor('Khaki', 0xF0E68C),

  // Greens
  QolorNamedColor('Olive', 0x808000),
  QolorNamedColor('Moss', 0x8A9A5B),
  QolorNamedColor('Forest Green', 0x228B22),
  QolorNamedColor('Dark Green', 0x006400),
  QolorNamedColor('Pine', 0x01796F),
  QolorNamedColor('Emerald', 0x10B981),
  QolorNamedColor('Jade', 0x00A86B),
  QolorNamedColor('Green', 0x008000),
  QolorNamedColor('Kelly Green', 0x4CBB17),
  QolorNamedColor('Lime', 0x00FF00),
  QolorNamedColor('Chartreuse', 0x7FFF00),
  QolorNamedColor('Sage', 0x9DC183),
  QolorNamedColor('Mint', 0x98FF98),
  QolorNamedColor('Seafoam', 0x93E9BE),

  // Cyans & Teals
  QolorNamedColor('Teal', 0x008080),
  QolorNamedColor('Dark Cyan', 0x008B8B),
  QolorNamedColor('Cyan', 0x00FFFF),
  QolorNamedColor('Aqua', 0x06B6D4),
  QolorNamedColor('Turquoise', 0x40E0D0),
  QolorNamedColor('Electric Cyan', 0x22D3EE),
  QolorNamedColor('Cerulean', 0x007BA7),
  QolorNamedColor('Ice Blue', 0xB0E0E6),

  // Blues
  QolorNamedColor('Midnight Blue', 0x191970),
  QolorNamedColor('Navy', 0x000080),
  QolorNamedColor('Deep Blue', 0x0B3D91),
  QolorNamedColor('Royal Blue', 0x4169E1),
  QolorNamedColor('Cobalt', 0x0047AB),
  QolorNamedColor('Sapphire', 0x0F52BA),
  QolorNamedColor('Blue', 0x0000FF),
  QolorNamedColor('Dodger Blue', 0x1E90FF),
  QolorNamedColor('Azure', 0x007FFF),
  QolorNamedColor('Steel Blue', 0x4682B4),
  QolorNamedColor('Sky Blue', 0x38BDF8),
  QolorNamedColor('Cornflower', 0x6495ED),
  QolorNamedColor('Periwinkle', 0xCCCCFF),
  QolorNamedColor('Baby Blue', 0x89CFF0),
  QolorNamedColor('Denim', 0x1560BD),

  // Purples & Violets
  QolorNamedColor('Indigo', 0x4B0082),
  QolorNamedColor('Deep Purple', 0x3B0764),
  QolorNamedColor('Plum', 0x8E4585),
  QolorNamedColor('Purple', 0x800080),
  QolorNamedColor('Violet', 0x8F00FF),
  QolorNamedColor('Amethyst', 0x9966CC),
  QolorNamedColor('Orchid', 0xDA70D6),
  QolorNamedColor('Lilac', 0xC8A2C8),
  QolorNamedColor('Lavender', 0xE6E6FA),
  QolorNamedColor('Grape', 0x6F2DA8),
  QolorNamedColor('Electric Violet', 0x7C3AED),
];
