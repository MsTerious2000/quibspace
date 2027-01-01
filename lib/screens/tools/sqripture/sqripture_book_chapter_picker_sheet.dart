import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_constants.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

Future<void> showBookChapterPicker(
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
        SQriptureBookChapterPickerSheet(controller: controller),
  );
}

class SQriptureBookChapterPickerSheet extends StatefulWidget {
  const SQriptureBookChapterPickerSheet({super.key, required this.controller});

  final SQriptureController controller;

  @override
  State<SQriptureBookChapterPickerSheet> createState() =>
      _SQriptureBookChapterPickerSheetState();
}

class _SQriptureBookChapterPickerSheetState
    extends State<SQriptureBookChapterPickerSheet> {
  int? _openBook;

  @override
  Widget build(BuildContext context) {
    final BibleText? text = widget.controller.text;
    if (text == null) return const SizedBox.shrink();

    return FractionallySizedBox(
      heightFactor: 0.9,
      child: _openBook == null
          ? _BookPickerBody(
              text: text,
              currentBook: widget.controller.bookIndex,
              onSelect: (int i) => setState(() => _openBook = i),
            )
          : _ChapterGrid(
              book: text.books[_openBook!],
              currentChapter: _openBook == widget.controller.bookIndex
                  ? widget.controller.chapterIndex
                  : -1,
              onBack: () => setState(() => _openBook = null),
              onSelect: (int chapter) {
                widget.controller.goTo(_openBook!, chapter);
                Navigator.of(context).pop();
              },
            ),
    );
  }
}

class _BookPickerBody extends StatelessWidget {
  const _BookPickerBody({
    required this.text,
    required this.currentBook,
    required this.onSelect,
  });

  final BibleText text;
  final int currentBook;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    if (!text.hasStandardCanon) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Books', style: theme.textTheme.titleLarge),
          ),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
          Expanded(
            child: ClipRect(
              child: _BookList(
                books: text.books,
                currentBook: currentBook,
                onSelect: onSelect,
              ),
            ),
          ),
        ],
      );
    }

    final int initialTab = currentBook >= kOldTestamentBookCount ? 1 : 0;
    final List<BibleBook> oldTestament = text.books
        .take(kOldTestamentBookCount)
        .toList();
    final List<BibleBook> newTestament = text.books
        .skip(kOldTestamentBookCount)
        .toList();

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text('Books', style: theme.textTheme.titleLarge),
          ),
          TabBar(
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: scheme.outlineVariant.withValues(alpha: 0.5),
            tabs: const <Widget>[
              Tab(text: 'Old Testament'),
              Tab(text: 'New Testament'),
            ],
          ),
          Expanded(
            child: ClipRect(
              child: TabBarView(
                children: <Widget>[
                  _BookList(
                    books: oldTestament,
                    currentBook: currentBook,
                    onSelect: onSelect,
                  ),
                  _BookList(
                    books: newTestament,
                    currentBook: currentBook,
                    onSelect: onSelect,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookList extends StatefulWidget {
  const _BookList({
    required this.books,
    required this.currentBook,
    required this.onSelect,
  });

  final List<BibleBook> books;
  final int currentBook;
  final ValueChanged<int> onSelect;

  @override
  State<_BookList> createState() => _BookListState();
}

class _BookListState extends State<_BookList>
    with AutomaticKeepAliveClientMixin {
  static const double _itemExtent = 56.0;
  final ScrollController _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final int localIndex = widget.books.indexWhere(
        (BibleBook b) => b.index == widget.currentBook,
      );
      if (localIndex > 2) {
        final double maxScroll = _scrollController.position.maxScrollExtent;
        final double targetOffset = ((localIndex - 2) * _itemExtent).clamp(
          0.0,
          maxScroll,
        );
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return Scrollbar(
      controller: _scrollController,
      radius: const Radius.circular(8),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
        itemExtent: _itemExtent,
        itemCount: widget.books.length,
        itemBuilder: (BuildContext context, int index) {
          final BibleBook book = widget.books[index];
          final bool current = book.index == widget.currentBook;

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Material(
              color: current
                  ? Color.alphaBlend(
                      scheme.primaryContainer.withValues(alpha: 0.45),
                      scheme.surfaceContainerLow,
                    )
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(5),
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                selected: current,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                title: Text(
                  book.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                    color: current ? scheme.primary : scheme.onSurface,
                  ),
                ),
                trailing: Text(
                  '${book.chapterCount}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: current ? FontWeight.w700 : FontWeight.w400,
                    color: current ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                onTap: () => widget.onSelect(book.index),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ChapterGrid extends StatefulWidget {
  const _ChapterGrid({
    required this.book,
    required this.currentChapter,
    required this.onBack,
    required this.onSelect,
  });

  final BibleBook book;
  final int currentChapter;
  final VoidCallback onBack;
  final ValueChanged<int> onSelect;

  @override
  State<_ChapterGrid> createState() => _ChapterGridState();
}

class _ChapterGridState extends State<_ChapterGrid> {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 16, 4),
          child: Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Back to books',
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Text(
                  widget.book.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
        ),
        Divider(height: 1, color: scheme.outlineVariant.withValues(alpha: 0.5)),
        Expanded(
          child: ClipRect(
            child: Scrollbar(
              controller: _scrollController,
              radius: const Radius.circular(8),
              child: GridView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 64,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: widget.book.chapterCount,
                itemBuilder: (BuildContext context, int i) {
                  final bool selected = i == widget.currentChapter;
                  return Material(
                    color: selected
                        ? scheme.primary
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(5),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap: () => widget.onSelect(i),
                      child: Center(
                        child: Text(
                          '${i + 1}',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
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
  }
}
