import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';

class SolitaireCardBack extends StatelessWidget {
  const SolitaireCardBack({
    super.key,
    required this.width,
    required this.height,
    required this.isDark,
  });

  final double width;
  final double height;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final container = isDark
        ? AppColors.primaryContainerDark
        : AppColors.primaryContainerLight;

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: container,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: primary.withValues(alpha: 0.5)),
        ),
        child: Center(
          child: Icon(
            Icons.auto_awesome_mosaic_rounded,
            size: max(14, width * 0.34),
            color: primary.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }
}
