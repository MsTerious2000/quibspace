import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

Future<void> showSQriptureBookmarksSheet(
  BuildContext context,
  SQriptureController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    builder: (BuildContext _) =>
        SQriptureBookmarksSheet(controller: controller),
  );
}

class SQriptureBookmarksSheet extends StatefulWidget {
  const SQriptureBookmarksSheet({super.key, required this.controller});

  final SQriptureController controller;

  @override
  State<SQriptureBookmarksSheet> createState() =>
      _SQriptureBookmarksSheetState();
}

class _SQriptureBookmarksSheetState extends State<SQriptureBookmarksSheet> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return FractionallySizedBox(
      heightFactor: 0.8,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (BuildContext context, Widget? _) {
          final BibleText? text = widget.controller.text;
          final List<Bookmark> items = widget.controller.bookmarks;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text('Bookmarks', style: theme.textTheme.titleLarge),
                    if (items.isNotEmpty)
                      Text(
                        '${items.length}',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
              Expanded(
                child: ClipRect(
                  child: items.isEmpty || text == null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'No bookmarks yet.\nTap a verse, then the bookmark icon.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                        )
                      : Scrollbar(
                          controller: _scrollController,
                          radius: const Radius.circular(8),
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
                            itemCount: items.length,
                            itemBuilder: (BuildContext context, int index) {
                              final Bookmark b = items[index];
                              final String bookName =
                                  b.bookIndex < text.books.length
                                  ? text.books[b.bookIndex].name
                                  : '?';
                              final String verseText =
                                  text.verseAt(
                                    b.bookIndex,
                                    b.chapter,
                                    b.verse,
                                  ) ??
                                  '';

                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Dismissible(
                                  key: ValueKey<String>(b.key),
                                  direction: DismissDirection.endToStart,
                                  onDismissed: (_) =>
                                      widget.controller.removeBookmark(b),
                                  background: Container(
                                    decoration: BoxDecoration(
                                      color: scheme.error,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(right: 20),
                                    child: Icon(
                                      Icons.delete_rounded,
                                      color: scheme.onError,
                                    ),
                                  ),
                                  child: Material(
                                    color: scheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(5),
                                    clipBehavior: Clip.antiAlias,
                                    child: ListTile(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 2,
                                          ),
                                      leading: Icon(
                                        Icons.bookmark_rounded,
                                        color: scheme.tertiary,
                                      ),
                                      title: Text(
                                        '$bookName ${b.chapter + 1}:${b.verse + 1}',
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      subtitle: Text(
                                        verseText,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                      ),
                                      onTap: () {
                                        widget.controller.goTo(
                                          b.bookIndex,
                                          b.chapter,
                                          verse: b.verse,
                                        );
                                        Navigator.of(context).pop();
                                      },
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
