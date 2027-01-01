import 'dart:async';
import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/routes/app_routes.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';

/// Animated startup splash screen displaying the QuibSpace logo with a
/// minimal hammer-strike animation and title before navigating to
/// [AppRoutes.home].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _logoFade;
  late final Animation<double> _hammerAngle;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _barProgress;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.0, 0.22, curve: Curves.easeOutCubic),
      ),
    );

    // Smooth hammer-effect swing: starts cocked back at 45°, swings smoothly
    // down to 0°, then settles with a gentle damped bounce.
    _hammerAngle = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: math.pi / 4, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 44,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: math.pi / 30)
            .chain(CurveTween(curve: Curves.easeOutSine)),
        weight: 18,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: math.pi / 30, end: -math.pi / 150)
            .chain(CurveTween(curve: Curves.easeInOutSine)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -math.pi / 150, end: 0.0)
            .chain(CurveTween(curve: Curves.easeOutSine)),
        weight: 18,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.06, 0.78),
      ),
    );

    _textFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.82, curve: Curves.easeOutCubic),
      ),
    );

    _textSlide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.38, 0.82, curve: Curves.easeOutCubic),
      ),
    );

    _barProgress = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: const Interval(0.22, 1.0, curve: Curves.easeInOutCubic),
      ),
    );

    _introController.forward();

    _navTimer = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      context.go(AppRoutes.home);
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _introController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color background = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;
    final Color accent = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final Color foreground = isDark
        ? AppColors.foregroundPrimaryDark
        : AppColors.foregroundPrimaryLight;
    final Color border = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo without background or border, pivoting like a hammer
                FadeTransition(
                  opacity: _logoFade,
                  child: AnimatedBuilder(
                    animation: _hammerAngle,
                    builder: (BuildContext context, Widget? child) {
                      return Transform.rotate(
                        angle: _hammerAngle.value,
                        alignment: Alignment.bottomRight,
                        child: child,
                      );
                    },
                    child: SizedBox(
                      width: 136,
                      height: 136,
                      child: Image.asset(
                        'assets/images/quibspace-logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Title: "QuibSpace: Tools & Games"
                FadeTransition(
                  opacity: _textFade,
                  child: SlideTransition(
                    position: _textSlide,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: (theme.textTheme.headlineMedium ??
                                    const TextStyle(fontSize: 22))
                                .copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: foreground,
                                ),
                            children: [
                              TextSpan(
                                text: 'Quib',
                                style: TextStyle(color: accent),
                              ),
                              const TextSpan(text: 'Space: Tools & Games'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Minimal animated progress bar
                        SizedBox(
                          width: 120,
                          height: 3.5,
                          child: AnimatedBuilder(
                            animation: _barProgress,
                            builder: (BuildContext context, Widget? _) {
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: _barProgress.value,
                                  backgroundColor: border.withValues(
                                    alpha: isDark ? 0.35 : 0.45,
                                  ),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    accent,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'LOADING',
                          style: AppTypography.mono(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 2.0,
                            color: isDark
                                ? AppColors.foregroundSecondaryDark
                                : AppColors.foregroundSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
