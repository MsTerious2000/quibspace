import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';

class GameStatPill extends StatelessWidget {
  const GameStatPill({
    super.key,
    required this.label,
    required this.value,
    this.isDark,
    this.surfaceColor,
    this.borderColor,
    this.labelColor,
    this.valueColor,
    this.animateChanges = true,
    this.tabularFigures = false,
  });

  final String label;
  final String value;
  final bool? isDark;
  final Color? surfaceColor;
  final Color? borderColor;
  final Color? labelColor;
  final Color? valueColor;
  final bool animateChanges;
  final bool tabularFigures;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = isDark ?? (theme.brightness == Brightness.dark);

    final surface =
        surfaceColor ?? (dark ? AppColors.surfaceDark : AppColors.surfaceLight);
    final border =
        borderColor ?? (dark ? AppColors.borderDark : AppColors.borderLight);
    final fgLabel =
        labelColor ??
        (dark
            ? AppColors.foregroundSecondaryDark
            : AppColors.foregroundSecondaryLight);
    final fgValue =
        valueColor ??
        (dark
            ? AppColors.foregroundPrimaryDark
            : AppColors.foregroundPrimaryLight);

    var textStyle = AppTypography.mono(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: fgValue,
    );
    if (tabularFigures) {
      textStyle = textStyle.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      );
    }

    final Widget textWidget = Text(value, style: textStyle);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: fgLabel,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          if (!animateChanges)
            textWidget
          else
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.5),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: KeyedSubtree(key: ValueKey(value), child: textWidget),
            ),
        ],
      ),
    );
  }
}

class GameValueStatPill extends StatelessWidget {
  const GameValueStatPill({
    super.key,
    required this.label,
    required this.valueListenable,
    this.padWidth = 0,
    this.isDark,
    this.surfaceColor,
    this.borderColor,
    this.labelColor,
    this.valueColor,
    this.animateChanges = false,
    this.tabularFigures = true,
  });

  final String label;
  final ValueListenable<int> valueListenable;
  final int padWidth;
  final bool? isDark;
  final Color? surfaceColor;
  final Color? borderColor;
  final Color? labelColor;
  final Color? valueColor;
  final bool animateChanges;
  final bool tabularFigures;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: valueListenable,
      builder: (context, v, _) {
        final formatted = padWidth > 0
            ? v.toString().padLeft(padWidth, '0')
            : '$v';
        return GameStatPill(
          label: label,
          value: formatted,
          isDark: isDark,
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          labelColor: labelColor,
          valueColor: valueColor,
          animateChanges: animateChanges,
          tabularFigures: tabularFigures,
        );
      },
    );
  }
}
