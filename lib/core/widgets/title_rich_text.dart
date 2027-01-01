import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

enum TitleSegmentColor { cyan, foreground }

enum TitleFontSize { sm, md, lg }

class TitleSegment {
  final String text;
  final TitleSegmentColor color;

  const TitleSegment.cyan(this.text) : color = TitleSegmentColor.cyan;
  const TitleSegment.foreground(this.text)
    : color = TitleSegmentColor.foreground;
}

class TitleRichText extends StatelessWidget {
  final IconData? icon;
  final List<TitleSegment> segments;
  final TitleFontSize fontSize;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? letterSpacing;
  final bool onAppBar;

  const TitleRichText({
    super.key,
    this.icon,
    required this.segments,
    this.fontSize = TitleFontSize.md,
    this.style,
    this.maxLines,
    this.overflow,
    this.letterSpacing = 1.5,
    this.onAppBar = false,
  });

  double get _resolvedFontSize {
    switch (fontSize) {
      case TitleFontSize.sm:
        return 16;
      case TitleFontSize.md:
        return 24;
      case TitleFontSize.lg:
        return 30;
    }
  }

  double get _resolvedIconSize {
    switch (fontSize) {
      case TitleFontSize.sm:
        return 18;
      case TitleFontSize.md:
        return 26;
      case TitleFontSize.lg:
        return 32;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color cyanColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final Color foregroundColor = onAppBar
        ? (theme.appBarTheme.foregroundColor ?? theme.colorScheme.onSurface)
        : (isDark
              ? AppColors.foregroundPrimaryDark
              : AppColors.foregroundPrimaryLight);

    final TextStyle fallbackStyle =
        style ??
        (onAppBar
            ? theme.appBarTheme.titleTextStyle
            : theme.textTheme.titleMedium) ??
        TextStyle(
          fontSize: _resolvedFontSize,
          fontWeight: FontWeight.bold,
          letterSpacing: letterSpacing,
          color: foregroundColor,
        );

    final TextStyle baseStyle = fallbackStyle.copyWith(
      fontSize: _resolvedFontSize,
      letterSpacing: letterSpacing,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Icon(icon, color: cyanColor, size: _resolvedIconSize),
          ),
        RichText(
          maxLines: maxLines,
          overflow: overflow ?? TextOverflow.clip,
          text: TextSpan(
            style: baseStyle,
            children: [
              for (final segment in segments)
                if (segment.text.isNotEmpty)
                  TextSpan(
                    text: segment.text,
                    style: TextStyle(
                      color: segment.color == TitleSegmentColor.cyan
                          ? cyanColor
                          : foregroundColor,
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}
