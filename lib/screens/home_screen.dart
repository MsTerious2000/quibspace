import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/constants/greeting_const.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/utils/app_error_logger.dart';
import 'package:quibspace/core/utils/context_extensions.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/data/recent_items.dart';
import 'package:quibspace/screens/games/_games_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _recentItems = RecentItems.instance;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    _recentItems.addListener(_onRecentItemsChanged);
    _loadRecentItems();
  }

  @override
  void dispose() {
    _recentItems.removeListener(_onRecentItemsChanged);
    super.dispose();
  }

  void _onRecentItemsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadRecentItems() async {
    try {
      await _recentItems.load();
      if (mounted) setState(() => _loadError = null);
    } catch (error) {
      if (mounted) setState(() => _loadError = error);
    }
  }

  Future<void> _openRecent(RecentItem item) async {
    try {
      await _recentItems.record(item);
    } catch (error, stackTrace) {
      if (mounted) {
        context.showAppSnackBar(
          formatUserError(
            'Could not save recent item.',
            error,
            context: 'HomeScreen.openRecent',
            stackTrace: stackTrace,
          ),
        );
      }
    }
    if (mounted) context.push(item.route);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tools = _recentItems.items
        .where((item) => item.type == RecentItemType.tool)
        .toList();
    final games = _recentItems.items
        .where((item) => item.type == RecentItemType.game)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(15),
      children: [
        GreetingConst.getGreeting('User'),
        const SizedBox(height: 20),
        if (_loadError != null)
          ListTile(
            leading: const Icon(Icons.error_outline_rounded),
            title: const Text('Could not load recent items'),
            subtitle: Text(
              formatUserError(
                'Please try again.',
                _loadError!,
                context: 'HomeScreen.loadRecentItems',
              ),
            ),
            trailing: IconButton(
              tooltip: 'Retry',
              onPressed: _loadRecentItems,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        Text('Recent Tools', style: textTheme.headlineSmall),
        const SizedBox(height: 10),
        if (tools.isEmpty)
          const _EmptyRecentMessage(
            message: 'Tools you open will show up here.',
          )
        else
          ...tools.map(
            (item) => _RecentItemTile(
              item: item,
              onTap: () => _openRecent(item),
            ),
          ),
        const SizedBox(height: 20),
        Text('Recent Games', style: textTheme.headlineSmall),
        const SizedBox(height: 10),
        if (games.isEmpty)
          const _EmptyRecentMessage(
            message: 'Games you play will show up here.',
          )
        else
          ...games.map(
            (item) => _RecentItemTile(
              item: item,
              onTap: () => _openRecent(item),
            ),
          ),
      ],
    );
  }
}

class _EmptyRecentMessage extends StatelessWidget {
  const _EmptyRecentMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      message,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

List<TitleSegment> _toolTitleSegments(String name) {
  final int qIndex = name.indexOf('Q');
  if (qIndex < 0) return [TitleSegment.foreground(name)];
  return [
    if (qIndex > 0) TitleSegment.foreground(name.substring(0, qIndex)),
    const TitleSegment.cyan('Q'),
    if (qIndex + 1 < name.length)
      TitleSegment.foreground(name.substring(qIndex + 1)),
  ];
}

class _RecentItemTile extends StatelessWidget {
  const _RecentItemTile({required this.item, required this.onTap});

  final RecentItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final isDark = brightness == Brightness.dark;
    final iconColor = isDark ? AppColors.primaryDark : AppColors.primaryLight;

    final Widget leading;
    final Widget title;
    if (item.type == RecentItemType.game) {
      final previewFuture = GamesScreen.previewImageForRoute(
        item.route,
        brightness,
      );
      leading = previewFuture == null
          ? Icon(item.icon, color: iconColor)
          : FutureBuilder<ImageProvider>(
              future: previewFuture,
              builder: (context, snapshot) {
                final image = snapshot.data;
                if (image == null) {
                  return Icon(item.icon, color: iconColor);
                }
                return ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image(
                    image: image,
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                  ),
                );
              },
            );
      title = Text(item.title);
    } else {
      leading = Icon(item.icon, color: iconColor);
      title = TitleRichText(
        fontSize: TitleFontSize.sm,
        segments: _toolTitleSegments(item.title),
      );
    }

    return ListTile(
      leading: leading,
      title: title,
      subtitle: Text(
        item.subtitle,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: isDark
            ? AppColors.foregroundSecondaryDark
            : AppColors.foregroundSecondaryLight,
      ),
      onTap: onTap,
      dense: true,
    );
  }
}
