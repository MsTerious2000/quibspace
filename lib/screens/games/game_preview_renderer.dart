import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Turns a [CustomPainter] into an image, so a painter-drawn game preview can
/// be used anywhere an [ImageProvider] is expected (e.g. GameCard).
abstract final class GamePreviewRenderer {
  /// Painters draw into a square of this logical size.
  static const double logicalSize = 300;

  static final Map<String, Future<ImageProvider?>> _cache = {};

  /// Renders (once per [cacheKey]) the painter made by [painterBuilder].
  /// Resolves to null if rendering fails.
  static Future<ImageProvider?> render(
    String cacheKey,
    CustomPainter Function() painterBuilder, {
    int pixels = 600,
  }) {
    return _cache.putIfAbsent(
      cacheKey,
      () => _render(painterBuilder(), pixels),
    );
  }

  static Future<ImageProvider?> _render(
    CustomPainter painter,
    int pixels,
  ) async {
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.scale(pixels / logicalSize);
      painter.paint(canvas, const Size(logicalSize, logicalSize));
      final picture = recorder.endRecording();
      final image = await picture.toImage(pixels, pixels);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      picture.dispose();
      if (data == null) return null;
      return MemoryImage(data.buffer.asUint8List());
    } catch (_) {
      return null;
    }
  }
}

/// Draws [text] centred on [center].
void paintCenteredText(
  Canvas canvas,
  String text,
  TextStyle style,
  Offset center,
) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}

/// Draws [text] with its top-left corner at [topLeft] and returns its size.
Size paintTextAt(Canvas canvas, String text, TextStyle style, Offset topLeft) {
  final tp = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, topLeft);
  return tp.size;
}

/// Draws an icon glyph (e.g. a CupertinoIcons suit) centred on [center].
void paintIconGlyph(
  Canvas canvas,
  IconData icon,
  double size,
  Color color,
  Offset center,
) {
  final tp = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: size,
        color: color,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
}
