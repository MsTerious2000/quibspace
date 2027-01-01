import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/core/widgets/rewarded_continue_button.dart';

/// Reusable game-over / end-of-round overlay.
///
/// Renders either as a full-area `Positioned.fill` overlay inside a [Stack]
/// (when [fillStack] is `true`) or as a centered card/panel (when [fillStack]
/// is `false`).
class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.visible,
    required this.onRestart,
    this.title = 'GAME OVER',
    this.titleColor,
    this.subtitle,
    this.statsText,
    this.statsWidget,
    this.badgeWidget,
    this.isNewBest = false,
    this.newBestLabel = 'NEW BEST!',
    this.restartLabel = 'Play Again',
    this.restartIcon = Icons.refresh_rounded,
    this.rewardLabel,
    this.onRewarded,
    this.onAdAttempted,
    this.hasUsedRewardedAd = false,
    this.onUndo,
    this.undoLabel = 'Undo',
    this.onSecondaryAction,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onDismiss,
    this.dismissLabel = 'View board',
    this.isDark,
    this.backgroundColor,
    this.surfaceColor,
    this.borderColor,
    this.primaryColor,
    this.foregroundColor,
    this.secondaryTextColor,
    this.backgroundAlpha = 0.94,
    this.fillStack = true,
    this.cardMaxWidth = 360,
    this.animateScale = false,
    this.duration = const Duration(milliseconds: 240),
  });

  final bool visible;
  final VoidCallback onRestart;

  final String title;
  final Color? titleColor;
  final String? subtitle;
  final String? statsText;
  final Widget? statsWidget;
  final Widget? badgeWidget;

  final bool isNewBest;
  final String newBestLabel;

  final String restartLabel;
  final IconData restartIcon;

  final String? rewardLabel;
  final VoidCallback? onRewarded;
  final VoidCallback? onAdAttempted;
  final bool hasUsedRewardedAd;

  final VoidCallback? onUndo;
  final String undoLabel;

  final VoidCallback? onSecondaryAction;
  final String? secondaryLabel;
  final IconData? secondaryIcon;

  final VoidCallback? onDismiss;
  final String dismissLabel;

  final bool? isDark;
  final Color? backgroundColor;
  final Color? surfaceColor;
  final Color? borderColor;
  final Color? primaryColor;
  final Color? foregroundColor;
  final Color? secondaryTextColor;

  final double backgroundAlpha;
  final bool fillStack;
  final double cardMaxWidth;
  final bool animateScale;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = isDark ?? (theme.brightness == Brightness.dark);

    final bg =
        backgroundColor ??
        (dark ? AppColors.backgroundDark : AppColors.backgroundLight);
    final surface =
        surfaceColor ?? (dark ? AppColors.surfaceDark : AppColors.surfaceLight);
    final border =
        borderColor ?? (dark ? AppColors.borderDark : AppColors.borderLight);
    final primary =
        primaryColor ?? (dark ? AppColors.primaryDark : AppColors.primaryLight);
    final fg =
        foregroundColor ??
        (dark
            ? AppColors.foregroundPrimaryDark
            : AppColors.foregroundPrimaryLight);
    final fgSecondary =
        secondaryTextColor ??
        (dark
            ? AppColors.foregroundSecondaryDark
            : AppColors.foregroundSecondaryLight);

    final showReward = rewardLabel != null && onRewarded != null;
    final hasSecondaryActions =
        onUndo != null || (onSecondaryAction != null && secondaryLabel != null);

    Widget card = Container(
      constraints: BoxConstraints(maxWidth: cardMaxWidth),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: fillStack ? bg.withValues(alpha: backgroundAlpha) : surface,
        borderRadius: BorderRadius.circular(5),
        border: fillStack ? null : Border.all(color: border),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: theme.textTheme.displaySmall?.copyWith(
                  color: titleColor ?? primary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            if (badgeWidget != null) ...[
              const SizedBox(height: 10),
              badgeWidget!,
            ],
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: theme.textTheme.bodyMedium?.copyWith(color: fgSecondary),
                textAlign: TextAlign.center,
              ),
            ],
            if (statsWidget != null) ...[
              const SizedBox(height: 12),
              statsWidget!,
            ] else if (statsText != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: border),
                ),
                child: Text(
                  statsText!,
                  style: AppTypography.mono(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
            if (isNewBest) ...[
              const SizedBox(height: 10),
              Text(
                newBestLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: primary,
                  letterSpacing: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 20),
            if (showReward) ...[
              RewardedContinueButton(
                label: rewardLabel!,
                onRewarded: onRewarded!,
                hasUsedAd: hasUsedRewardedAd,
                onAdAttempted: onAdAttempted ?? () {},
              ),
              const SizedBox(height: 10),
            ],
            _buildActions(hasSecondaryActions),
            if (onDismiss != null) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: onDismiss, child: Text(dismissLabel)),
            ],
          ],
        ),
      ),
    );

    if (fillStack) {
      card = Center(child: card);
    }

    Widget animated = AnimatedOpacity(
      duration: duration,
      curve: Curves.easeOutCubic,
      opacity: visible ? 1.0 : 0.0,
      child: animateScale
          ? AnimatedScale(
              duration: duration,
              curve: Curves.easeOutBack,
              scale: visible ? 1.0 : 0.94,
              child: card,
            )
          : card,
    );

    animated = IgnorePointer(ignoring: !visible, child: animated);
    return fillStack ? Positioned.fill(child: animated) : animated;
  }

  Widget _buildActions(bool hasSecondaryActions) {
    final restartButton = FilledButton.icon(
      onPressed: onRestart,
      icon: Icon(restartIcon),
      label: Text(restartLabel),
    );

    if (!hasSecondaryActions) return restartButton;

    return Wrap(
      spacing: 12,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        if (onUndo != null)
          OutlinedButton.icon(
            onPressed: onUndo,
            icon: const Icon(Icons.undo_rounded),
            label: Text(undoLabel),
          ),
        if (onSecondaryAction != null && secondaryLabel != null)
          OutlinedButton.icon(
            onPressed: onSecondaryAction,
            icon: Icon(secondaryIcon ?? Icons.grid_view_rounded),
            label: Text(secondaryLabel!),
          ),
        restartButton,
      ],
    );
  }
}
