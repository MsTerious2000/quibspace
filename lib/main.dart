import 'dart:async';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/constants/app_info.dart';
import 'package:quibspace/core/routes/app_routes.dart';
import 'package:quibspace/core/services/ad_consent_service.dart';
import 'package:quibspace/core/services/rewarded_ad_service.dart';
import 'package:quibspace/core/theme/app_theme.dart';
import 'package:quibspace/core/theme/theme_mode_provider.dart';
import 'package:quibspace/data/providers/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: 'assets/app.env');
  } catch (e) {
    debugPrint('.env not loaded: $e');
  }

  final container = ProviderContainer(retry: (retryCount, error) => null);

  runApp(
    UncontrolledProviderScope(container: container, child: const QuibSpace()),
  );

  // Defer database, sync, and ad initialization until after the first frame
  // so startup stays responsive and avoids dropping frames on the main thread.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_warmUpServices(container));
  });
}

Future<void> _warmUpServices(ProviderContainer container) async {
  container.read(cloudSyncServiceProvider);
  unawaited(AdConsentService.instance.initialize());
  unawaited(RewardedAdService.instance.initialize());
  try {
    await container.read(profileProvider.future);
  } catch (e, stack) {
    debugPrint('STARTUP ERROR: $e');
    debugPrintStack(stackTrace: stack);
  }
}

class QuibSpace extends ConsumerWidget {
  const QuibSpace({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode =
        ref.watch(themeModeProvider).asData?.value ?? ThemeMode.system;

    return MaterialApp.router(
      title: AppInfo.appName,
      routerConfig: router,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      scrollBehavior: const _AppScrollBehavior(),
      builder: (context, child) => child!,
    );
  }
}

/// Prevents widgets from stretching or bouncing past their container bounds,
/// especially when content fits inside the viewport and has nothing to scroll.
class _AppScrollBehavior extends MaterialScrollBehavior {
  const _AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}
