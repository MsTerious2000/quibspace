import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

TextStyle verseTextStyle(
  BuildContext context, {
  required double fontSize,
  required bool serif,
}) {
  final Color color = Theme.of(context).colorScheme.onSurface;
  return GoogleFonts.blinker(
    fontSize: serif ? fontSize + 1 : fontSize + 2,
    height: serif ? 1.6 : 1.5,
    fontWeight: FontWeight.w400,
    color: color,
  );
}

/// A verse number (small, accent-coloured) followed by the verse text.
TextSpan buildVerseSpan({
  required int number,
  required String text,
  required TextStyle style,
  required Color numberColor,
}) {
  return TextSpan(
    children: <InlineSpan>[
      TextSpan(
        text: '$number',
        style: style.copyWith(
          fontSize: (style.fontSize ?? 16) * 0.65,
          fontWeight: FontWeight.w700,
          color: numberColor,
        ),
      ),
      const WidgetSpan(child: SizedBox(width: 6)),
      TextSpan(text: text),
    ],
  );
}

class SQriptureVerseTile extends StatelessWidget {
  const SQriptureVerseTile({
    super.key,
    required this.number,
    required this.text,
    required this.style,
    required this.isSelected,
    required this.isBookmarked,
    required this.isFocused,
    required this.onTap,
  });

  final int number;
  final String text;
  final TextStyle style;
  final bool isSelected;
  final bool isBookmarked;
  final bool isFocused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    final Color background = isSelected
        ? AppColors.tint(scheme.primary, isDark)
        : isFocused
        ? AppColors.tint(scheme.tertiary, isDark)
        : Colors.transparent;

    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text.rich(
                  buildVerseSpan(
                    number: number,
                    text: text,
                    style: style,
                    numberColor: scheme.primary,
                  ),
                  style: style,
                ),
              ),
              if (isBookmarked)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 2),
                  child: Icon(Icons.bookmark_rounded, color: scheme.tertiary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
