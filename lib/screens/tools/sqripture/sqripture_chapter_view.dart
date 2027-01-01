import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_verse_tile.dart';

/// Renders one chapter. Rebuilt by the screen whenever the controller changes.
class SQriptureChapterView extends StatefulWidget {
  const SQriptureChapterView({super.key, required this.controller});

  final SQriptureController controller;

  @override
  State<SQriptureChapterView> createState() => _SQriptureChapterViewState();
}

class _SQriptureChapterViewState extends State<SQriptureChapterView> {
  final GlobalKey _focusKey = GlobalKey();
  int? _lastFocus;

  @override
  void initState() {
    super.initState();
    _scrollToFocus();
  }

  @override
  void didUpdateWidget(covariant SQriptureChapterView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller.focusVerse != _lastFocus) _scrollToFocus();
  }

  void _scrollToFocus() {
    _lastFocus = widget.controller.focusVerse;
    if (_lastFocus == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final BuildContext? target = _focusKey.currentContext;
      if (target != null && mounted) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          alignment: 0.25,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final SQriptureController c = widget.controller;
    final ThemeData theme = Theme.of(context);
    final List<String> verses = c.verses;
    final TextStyle style = verseTextStyle(
      context,
      fontSize: c.fontSize,
      serif: c.useSerif,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(c.book?.name ?? '', style: theme.textTheme.headlineMedium),
                Text(
                  'Chapter ${c.chapterIndex + 1}',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (verses.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'This chapter is empty in this version.',
                style: theme.textTheme.bodyLarge,
              ),
            ),
          for (int i = 0; i < verses.length; i++)
            SQriptureVerseTile(
              key: c.focusVerse == i ? _focusKey : null,
              number: i + 1,
              text: verses[i],
              style: style,
              isSelected: c.selectedVerses.contains(i),
              isBookmarked: c.isBookmarked(i),
              isFocused: c.focusVerse == i,
              onTap: () => c.toggleSelect(i),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: c.hasPrevious
                      ? OutlinedButton.icon(
                          onPressed: c.previousChapter,
                          icon: const Icon(Icons.chevron_left_rounded),
                          label: const Text('Previous'),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: c.hasNext
                      ? OutlinedButton.icon(
                          onPressed: c.nextChapter,
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(Icons.chevron_right_rounded),
                          label: const Text('Next'),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
