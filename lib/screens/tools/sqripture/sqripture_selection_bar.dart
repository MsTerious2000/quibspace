import 'package:material_ui/material_ui.dart';

class SQriptureSelectionBar extends StatelessWidget {
  const SQriptureSelectionBar({
    super.key,
    required this.count,
    required this.allBookmarked,
    required this.onCopy,
    required this.onBookmark,
    required this.onCompare,
    required this.onInsight,
    required this.onClear,
  });

  final int count;
  final bool allBookmarked;
  final VoidCallback onCopy;
  final VoidCallback onBookmark;
  final VoidCallback onCompare;
  final VoidCallback onInsight;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHighest,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Clear selection',
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded),
              ),
              Expanded(
                child: Text(
                  count == 1 ? '1 verse' : '$count verses',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: 'Explain & reflect (Offline AI)',
                onPressed: onInsight,
                icon: Icon(Icons.auto_awesome_rounded, color: scheme.primary),
              ),
              IconButton(
                tooltip: 'Copy',
                onPressed: onCopy,
                icon: const Icon(Icons.copy_rounded),
              ),
              IconButton(
                tooltip: allBookmarked ? 'Remove bookmark' : 'Bookmark',
                onPressed: onBookmark,
                icon: Icon(
                  allBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Compare versions',
                onPressed: onCompare,
                icon: const Icon(Icons.compare_arrows_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
