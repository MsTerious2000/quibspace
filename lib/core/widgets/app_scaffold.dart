import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/routes/app_routes.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/core/widgets/user_avatar_circle.dart';
import 'package:quibspace/data/providers/auth_providers.dart';

class AppScaffold extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const AppScaffold({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Null when signed out (or while the session is still loading).
    final avatarUrl = ref
        .watch(accountSessionProvider)
        .asData
        ?.value
        ?.avatarUrl;

    List<BottomNavigationBarItem> bottomNavigationBarItems = [
      BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
      BottomNavigationBarItem(
        icon: Icon(Icons.handyman_rounded),
        label: 'Tools',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.sports_esports_rounded),
        label: 'Games',
      ),
      BottomNavigationBarItem(
        icon: Icon(Icons.settings_rounded),
        label: 'Settings',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: TitleRichText(
          onAppBar: true,
          segments: [
            TitleSegment.cyan('Quib'),
            TitleSegment.foreground('Space'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => context.push(AppRoutes.account),
            icon: UserAvatarCircle(imageUrl: avatarUrl, size: 40),
          ),
        ],
      ),
      body: navigationShell,
      bottomNavigationBar: BottomAppBar(
        padding: EdgeInsets.zero,
        child: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
          type: BottomNavigationBarType.fixed,
          items: bottomNavigationBarItems,
        ),
      ),
    );
  }
}
