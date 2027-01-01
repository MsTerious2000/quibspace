import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/ad_banner_shell.dart';
import 'package:quibspace/core/widgets/app_scaffold.dart';
import 'package:quibspace/screens/games/game_2048/_2048_screen.dart';
import 'package:quibspace/screens/games/_games_screen.dart';
import 'package:quibspace/screens/games/flappy_bird/_flappy_bird_screen.dart';
import 'package:quibspace/screens/games/solitaire/_solitaire_screen.dart';
import 'package:quibspace/screens/games/sudoku/_sudoku_screen.dart';
import 'package:quibspace/screens/games/tictactoe/_tictactoe_screen.dart';
import 'package:quibspace/screens/games/trex_runner/_trex_runner_screen.dart';
import 'package:quibspace/screens/home_screen.dart';
import 'package:quibspace/screens/settings/account_screen.dart';
import 'package:quibspace/screens/settings/preferences_screen.dart';
import 'package:quibspace/screens/settings_screen.dart';
import 'package:quibspace/screens/splash_screen.dart';
import 'package:quibspace/screens/tools/_tools_screen.dart';
import 'package:quibspace/screens/tools/calqnote/_calqnote_screen.dart';
import 'package:quibspace/screens/tools/calqnote/calqnote_editor_screen.dart';
import 'package:quibspace/screens/tools/foreqast/_foreqast_screen.dart';
import 'package:quibspace/screens/tools/frequency/_frequency_screen.dart';
import 'package:quibspace/screens/tools/qolor/_qolor_screen.dart';
import 'package:quibspace/screens/tools/qompass/_qompass_screen.dart';
import 'package:quibspace/screens/tools/qonnection/_qonnection_screen.dart';
import 'package:quibspace/screens/tools/qonvert/_qonvert_screen.dart';
import 'package:quibspace/screens/tools/sqan/_sqan_screen.dart';
import 'package:quibspace/screens/tools/sqripture/_sqripture_screen.dart';
import 'package:quibspace/screens/tools/tasq/_tasq_screen.dart';

/// Centralized route paths so navigation stays type-safe and typo-free.
abstract final class AppRoutes {
  static const splash = '/splash';
  static const home = '/home';
  static const tools = '/tools';
  static const games = '/games';
  static const settings = '/settings';

  // Tools
  static const calqnote = '/calqnote';
  static const calqnoteEditorPattern = '/calqnote/:id';
  static String calqnoteEditor(String id) => '$calqnote/$id';
  static const foreqast = '/foreqast';
  static const frequency = '/frequency';
  static const qolor = '/qolor';
  static const qompass = '/qompass';
  static const qonnection = '/qonnection';
  static const qonvert = '/qonvert';
  static const sqan = '/sqan';
  static const sqripture = '/sqripture';
  static const tasq = '/tasq';

  // Settings
  static const account = '/account';
  static const preferences = '/preferences';

  // Games
  static const game2048 = '/2048';
  static const flappyBird = '/flappybird';
  static const solitaire = '/solitaire';
  static const trexRunner = '/trexrunner';
  static const sudoku = '/sudoku';
  static const ticTacToe = '/tictactoe';
}

Widget _withBanner(Widget child) =>
    AdBannerShell(useSafeArea: true, child: child);

class _AnimatedBranchContainer extends StatelessWidget {
  const _AnimatedBranchContainer({
    required this.currentIndex,
    required this.children,
  });

  final int currentIndex;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(opacity: animation, child: child);
      },
      child: KeyedSubtree(
        key: ValueKey(currentIndex),
        child: children[currentIndex],
      ),
    );
  }
}

final router = GoRouter(
  initialLocation: AppRoutes.splash,
  routes: [
    GoRoute(
      path: AppRoutes.splash,
      builder: (context, state) => const SplashScreen(),
    ),
    StatefulShellRoute(
      builder: (context, state, navigationShell) {
        return AppScaffold(navigationShell: navigationShell);
      },
      navigatorContainerBuilder: (context, navigationShell, children) {
        return _AnimatedBranchContainer(
          currentIndex: navigationShell.currentIndex,
          children: children,
        );
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              builder: (context, state) {
                return const HomeScreen();
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.tools,
              builder: (context, state) {
                return const ToolsScreen();
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.games,
              builder: (context, state) {
                return const GamesScreen();
              },
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              builder: (context, state) {
                return const SettingsScreen();
              },
            ),
          ],
        ),
      ],
    ),

    GoRoute(
      path: AppRoutes.calqnote,
      builder: (context, state) => _withBanner(const CalQNoteScreen()),
    ),
    GoRoute(
      path: AppRoutes.calqnoteEditorPattern,
      builder: (context, state) => _withBanner(
        CalQNoteEditorScreen(noteId: state.pathParameters['id']!),
      ),
    ),
    GoRoute(
      path: AppRoutes.foreqast,
      builder: (context, state) => _withBanner(const ForeQastScreen()),
    ),
    GoRoute(
      path: AppRoutes.frequency,
      builder: (context, state) => _withBanner(const FreQuencyScreen()),
    ),
    GoRoute(
      path: AppRoutes.qolor,
      builder: (context, state) => _withBanner(const QolorScreen()),
    ),
    GoRoute(
      path: AppRoutes.qompass,
      builder: (context, state) => _withBanner(const QompassScreen()),
    ),
    GoRoute(
      path: AppRoutes.qonnection,
      builder: (context, state) => _withBanner(const QonnectionScreen()),
    ),
    GoRoute(
      path: AppRoutes.qonvert,
      builder: (context, state) => _withBanner(const QonvertScreen()),
    ),
    GoRoute(
      path: AppRoutes.sqan,
      builder: (context, state) => _withBanner(const SQanScreen()),
    ),
    GoRoute(
      path: AppRoutes.sqripture,
      builder: (context, state) => _withBanner(const SQriptureScreen()),
    ),
    GoRoute(
      path: AppRoutes.tasq,
      builder: (context, state) => _withBanner(const TasQScreen()),
    ),

    // SETTINGS
    GoRoute(
      path: AppRoutes.account,
      builder: (context, state) => const AccountScreen(),
    ),
    GoRoute(
      path: AppRoutes.preferences,
      builder: (context, state) => const PreferencesScreen(),
    ),
    // GAMES
    GoRoute(
      path: AppRoutes.game2048,
      builder: (context, state) => _withBanner(const Game2048Screen()),
    ),
    GoRoute(
      path: AppRoutes.flappyBird,
      builder: (context, state) => _withBanner(const FlappyBirdScreen()),
    ),
    GoRoute(
      path: AppRoutes.solitaire,
      builder: (context, state) => _withBanner(const SolitaireScreen()),
    ),
    GoRoute(
      path: AppRoutes.trexRunner,
      builder: (context, state) => _withBanner(const TRexRunnerScreen()),
    ),
    GoRoute(
      path: AppRoutes.sudoku,
      builder: (context, state) => _withBanner(const SudokuScreen()),
    ),
    GoRoute(
      path: AppRoutes.ticTacToe,
      builder: (context, state) => _withBanner(const TicTacToeScreen()),
    ),
  ],
);
