// https://github.com/thiagobodruk/bible

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_book_chapter_picker_sheet.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_bookmarks_sheet.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_chapter_view.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_compare_sheet.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_insight_sheet.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_search_screen.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_selection_bar.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_settings_sheet.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_version_picker.dart';

class SQriptureScreen extends StatefulWidget {
  const SQriptureScreen({super.key});

  @override
  State<SQriptureScreen> createState() => _SQriptureScreenState();
}

class _SQriptureScreenState extends State<SQriptureScreen> {
  final SQriptureController _controller = SQriptureController();

  @override
  void initState() {
    super.initState();
    _controller.init();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickVersion() async {
    final BibleVersion? picked = await showVersionPicker(
      context,
      versions: _controller.versions,
      selectedId: _controller.version?.id,
    );
    if (picked == null || !mounted) return;

    final bool ok = await _controller.selectVersion(picked);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Could not load ${picked.label}.')),
        );
    }
  }

  void _openSearch() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext _) =>
            SQriptureSearchScreen(controller: _controller),
      ),
    );
  }

  Future<void> _copySelection() async {
    final String text = _controller.selectionAsText().trim();
    if (text.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: text));
    _controller.clearSelection();
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Copied to clipboard')));
  }

  void _handleHorizontalSwipe(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0;
    if (velocity < -300 && _controller.hasNext) {
      _controller.clearSelection();
      _controller.nextChapter();
    } else if (velocity > 300 && _controller.hasPrevious) {
      _controller.clearSelection();
      _controller.previousChapter();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (BuildContext context, Widget? _) {
        final BibleBook? book = _controller.book;
        final BibleVersion? version = _controller.version;
        final bool ready =
            !_controller.isLoading &&
            _controller.error == null &&
            _controller.text != null;
        final double bottomHeight = ready
            ? (_controller.isSwitchingVersion ? 52.0 : 50.0)
            : (_controller.isSwitchingVersion ? 2.0 : 0.0);

        return Scaffold(
          appBar: AppBar(
            centerTitle: true,
            title: TitleRichText(
              onAppBar: true,
              icon: Icons.auto_stories_rounded,
              segments: [
                TitleSegment.foreground('S'),
                TitleSegment.cyan('Q'),
                TitleSegment.foreground('ripture'),
              ],
            ),
            bottom: bottomHeight > 0
                ? PreferredSize(
                    preferredSize: Size.fromHeight(bottomHeight),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (ready)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 0, 6),
                            child: Row(
                              children: <Widget>[
                                if (book != null)
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(5),
                                        onTap: () => showBookChapterPicker(
                                          context,
                                          _controller,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 6,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Flexible(
                                                child: Text(
                                                  '${book.name} ${_controller.chapterIndex + 1}',
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: theme
                                                      .textTheme
                                                      .titleSmall
                                                      ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              const Icon(
                                                Icons.arrow_drop_down_rounded,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  const Spacer(),
                                if (version != null)
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 96,
                                    ),
                                    child: TextButton(
                                      onPressed: _pickVersion,
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        minimumSize: const Size(0, 34),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: Text(
                                        version.label,
                                        maxLines: 1,
                                        softWrap: false,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                              color: scheme.primary,
                                            ),
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  tooltip: 'Search',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 36,
                                    height: 36,
                                  ),
                                  icon: const Icon(
                                    Icons.search_rounded,
                                    size: 20,
                                  ),
                                  onPressed: _openSearch,
                                ),
                                IconButton(
                                  tooltip: 'Bookmarks',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 36,
                                    height: 36,
                                  ),
                                  icon: const Icon(
                                    Icons.bookmarks_outlined,
                                    size: 20,
                                  ),
                                  onPressed: () => showSQriptureBookmarksSheet(
                                    context,
                                    _controller,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Reading settings',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints.tightFor(
                                    width: 36,
                                    height: 36,
                                  ),
                                  icon: const Icon(
                                    Icons.text_format_rounded,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      showReadingSettings(context, _controller),
                                ),
                              ],
                            ),
                          ),
                        if (_controller.isSwitchingVersion)
                          const LinearProgressIndicator(minHeight: 2),
                      ],
                    ),
                  )
                : null,
          ),
          body: _buildBody(theme, scheme),
          bottomNavigationBar: _controller.selectedVerses.isNotEmpty
              ? SQriptureSelectionBar(
                  count: _controller.selectedVerses.length,
                  allBookmarked: _controller.selectionFullyBookmarked,
                  onCopy: _copySelection,
                  onBookmark: _controller.toggleSelectionBookmarks,
                  onCompare: () =>
                      showSQriptureCompareSheet(context, _controller),
                  onInsight: () =>
                      showSQriptureInsightSheet(context, _controller),
                  onClear: _controller.clearSelection,
                )
              : null,
        );
      },
    );
  }

  Widget _buildBody(ThemeData theme, ColorScheme scheme) {
    if (_controller.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.error_outline_rounded, size: 40, color: scheme.error),
              const SizedBox(height: 12),
              Text(
                _controller.error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: _controller.init,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_controller.text == null) {
      return Center(
        child: Text('No scripture loaded.', style: theme.textTheme.bodyLarge),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: _handleHorizontalSwipe,
      child: SQriptureChapterView(controller: _controller),
    );
  }
}
