import 'dart:typed_data';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/routes/app_routes.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/utils/context_extensions.dart';
import 'package:quibspace/core/widgets/game_card.dart';
import 'package:quibspace/data/recent_items.dart';
import 'package:quibspace/screens/games/game_2048/_2048_screen.dart';
import 'package:quibspace/screens/games/game_2048/painters/game_2048_preview_painter.dart';
import 'package:quibspace/screens/games/flappy_bird/_flappy_bird_screen.dart';
import 'package:quibspace/screens/games/flappy_bird/painters/flappy_bird_preview_painter.dart';
import 'package:quibspace/screens/games/game_preview_renderer.dart';
import 'package:quibspace/screens/games/solitaire/_solitaire_screen.dart';
import 'package:quibspace/screens/games/solitaire/painters/solitaire_preview_painter.dart';
import 'package:quibspace/screens/games/sudoku/_sudoku_screen.dart';
import 'package:quibspace/screens/games/sudoku/painters/sudoku_preview_painter.dart';
import 'package:quibspace/screens/games/tictactoe/_tictactoe_screen.dart';
import 'package:quibspace/screens/games/tictactoe/painters/tictactoe_preview_painter.dart';
import 'package:quibspace/screens/games/trex_runner/_trex_runner_screen.dart';
import 'package:quibspace/screens/games/trex_runner/painters/trex_runner_preview_painter.dart';

/// A 1x1 transparent PNG, shown until a preview is ready (NetworkImage('')
/// would throw).
final Uint8List _transparentPixel = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class GameItem {
  final String title;

  /// Optional fixed image for light mode (http(s) URL or asset path). When
  /// empty, the game's live preview is drawn instead.
  final String imageUrl;

  /// Optional fixed image for dark mode. Falls back to [imageUrl].
  final String darkImageUrl;

  /// Draws the game's preview, using the game's own painters and palette, for
  /// the given theme. Used when no image is set.
  final CustomPainter Function(bool isDark)? previewBuilder;
  final String? route;
  final Widget? screen;
  final bool isPro;

  const GameItem({
    required this.title,
    this.imageUrl = '',
    this.darkImageUrl = '',
    this.previewBuilder,
    this.route,
    this.screen,
    this.isPro = false,
  });

  /// The card image for [brightness]: a fixed image if one is set, otherwise
  /// the game's rendered preview, otherwise a transparent pixel.
  Future<ImageProvider> loadImage(Brightness brightness) async {
    final isDark = brightness == Brightness.dark;
    final preferred = isDark ? darkImageUrl : imageUrl;
    final fallback = isDark ? imageUrl : darkImageUrl;
    final path = preferred.isNotEmpty ? preferred : fallback;

    if (path.isNotEmpty) {
      if (path.startsWith('http://') || path.startsWith('https://')) {
        return NetworkImage(path);
      }
      return AssetImage(path);
    }

    final builder = previewBuilder;
    if (builder != null) {
      final rendered = await GamePreviewRenderer.render(
        '$title|${isDark ? 'dark' : 'light'}',
        () => builder(isDark),
      );
      if (rendered != null) return rendered;
    }
    return MemoryImage(_transparentPixel);
  }
}

class GamesScreen extends StatelessWidget {
  const GamesScreen({super.key});

  /// One image future per game and theme, so rebuilds don't restart loading.
  static final Map<String, Future<ImageProvider>> _images = {};

  static Future<ImageProvider> _imageFor(GameItem game, Brightness brightness) {
    return _images.putIfAbsent(
      '${game.title}|${brightness.name}',
      () => game.loadImage(brightness),
    );
  }

  /// Returns the rendered preview image matching [route] for [brightness],
  /// or `null` if no game matches.
  static Future<ImageProvider>? previewImageForRoute(
    String route,
    Brightness brightness,
  ) {
    for (final game in _games) {
      if (game.route == route) {
        return _imageFor(game, brightness);
      }
    }
    return null;
  }

  static final List<GameItem> _games = [
    GameItem(
      title: '2048',
      previewBuilder: (isDark) => Game2048PreviewPainter(isDark: isDark),
      route: AppRoutes.game2048,
      screen: const Game2048Screen(),
    ),
    GameItem(
      title: 'Flappy Bird',
      previewBuilder: (isDark) => FlappyBirdPreviewPainter(isDark: isDark),
      route: AppRoutes.flappyBird,
      screen: const FlappyBirdScreen(),
    ),
    GameItem(
      title: 'Solitaire',
      previewBuilder: (isDark) => SolitairePreviewPainter(isDark: isDark),
      route: AppRoutes.solitaire,
      screen: const SolitaireScreen(),
    ),
    GameItem(
      title: 'Sudoku',
      previewBuilder: (isDark) => SudokuPreviewPainter(isDark: isDark),
      route: AppRoutes.sudoku,
      screen: const SudokuScreen(),
    ),
    GameItem(
      title: 'Tic-Tac-Toe',
      previewBuilder: (isDark) => TicTacToePreviewPainter(isDark: isDark),
      route: AppRoutes.ticTacToe,
      screen: const TicTacToeScreen(),
    ),
    GameItem(
      title: 'T-Rex Runner',
      previewBuilder: (isDark) => TRexRunnerPreviewPainter(isDark: isDark),
      route: AppRoutes.trexRunner,
      screen: const TRexRunnerScreen(),
    ),
  ];

  Future<void> _openGame(BuildContext context, GameItem game) async {
    if (game.route != null) {
      try {
        await RecentItems.instance.record(
          RecentItem(
            id: game.route!,
            type: RecentItemType.game,
            title: game.title,
            subtitle: 'Game',
            route: game.route!,
            iconName: 'sports_esports_rounded',
          ),
        );
      } catch (_) {
        if (context.mounted) {
          context.showAppSnackBar('Could not save recent item.');
        }
      }
      if (!context.mounted) return;
      context.push(game.route!);
      return;
    }
    if (game.screen != null) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => game.screen!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final brightness = theme.brightness;
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
      ),
      padding: const EdgeInsets.all(10),
      itemCount: _games.length,
      itemBuilder: (context, index) {
        final game = _games[index];
        return GestureDetector(
          onTap: () => _openGame(context, game),
          child: FutureBuilder<ImageProvider>(
            future: _imageFor(game, brightness),
            builder: (context, snapshot) => GameCard(
              image: snapshot.data ?? MemoryImage(_transparentPixel),
              title: game.title,
              aspectRatio: 1,
              isDark: brightness == Brightness.dark,
              badge: game.isPro
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        'PRO',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.onPrimaryLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        );
      },
    );
  }
}
