import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';

/// Displays a single formatted color code (e.g. HEX, RGB, OKLCH) with one-tap
/// copy feedback.
class QolorCodeTile extends StatefulWidget {
  const QolorCodeTile({
    super.key,
    required this.label,
    required this.value,
    required this.isDark,
  });

  final String label;
  final String value;
  final bool isDark;

  @override
  State<QolorCodeTile> createState() => _QolorCodeTileState();
}

class _QolorCodeTileState extends State<QolorCodeTile> {
  bool _copied = false;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    setState(() => _copied = true);
    _resetTimer?.cancel();
    _resetTimer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _copied = false);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied ${widget.label}: ${widget.value}'),
          duration: const Duration(milliseconds: 1200),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final primary = widget.isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final fgSecondary = widget.isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;
    final fgPrimary = widget.isDark
        ? AppColors.foregroundPrimaryDark
        : AppColors.foregroundPrimaryLight;

    return InkWell(
      onTap: _copy,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 58,
              child: Text(
                widget.label,
                style: AppTypography.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: fgSecondary,
                ),
              ),
            ),
            Expanded(
              child: Text(
                widget.value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.mono(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0,
                  color: fgPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: Icon(
                _copied ? Icons.check_rounded : Icons.copy_rounded,
                key: ValueKey(_copied),
                size: 18,
                color: _copied ? primary : fgSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
