import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_helpers.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_verse_tile.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_version_picker.dart';

Future<void> showSQriptureCompareSheet(
  BuildContext context,
  SQriptureController controller,
) {
  final List<int> verses = controller.selectedVerses.toList()..sort();
  if (verses.isEmpty) return Future<void>.value();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (BuildContext _) => SQriptureCompareSheet(
      controller: controller,
      bookIndex: controller.bookIndex,
      chapterIndex: controller.chapterIndex,
      verses: verses,
    ),
  );
}

class SQriptureCompareSheet extends StatelessWidget {
  const SQriptureCompareSheet({
    super.key,
    required this.controller,
    required this.bookIndex,
    required this.chapterIndex,
    required this.verses,
  });

  final SQriptureController controller;
  final int bookIndex;
  final int chapterIndex;
  final List<int> verses;

  Future<void> _addVersion(BuildContext context) async {
    final Set<String> taken = <String>{
      if (controller.version != null) controller.version!.id,
      ...controller.compareVersions.map((BibleVersion v) => v.id),
    };
    final BibleVersion? picked = await showVersionPicker(
      context,
      versions: controller.versions
          .where((BibleVersion v) => !taken.contains(v.id))
          .toList(),
      title: 'Add version to compare',
    );
    if (picked != null) controller.addCompareVersion(picked);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return FractionallySizedBox(
      heightFactor: 0.85,
      child: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, Widget? _) {
          final BibleText? current = controller.text;
          if (current == null) return const SizedBox.shrink();

          final String bookName = current.books[bookIndex].name;
          final String reference = referenceLabel(
            bookName,
            chapterIndex,
            verses,
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(reference, style: theme.textTheme.titleLarge),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  children: <Widget>[
                    _CompareBlock(
                      key: ValueKey<String>('current-${current.version.id}'),
                      version: current.version,
                      load: () => Future<BibleText>.value(current),
                      bookIndex: bookIndex,
                      chapterIndex: chapterIndex,
                      verses: verses,
                      fontSize: controller.fontSize - 2,
                      serif: controller.useSerif,
                    ),
                    for (final BibleVersion v in controller.compareVersions)
                      _CompareBlock(
                        key: ValueKey<String>('cmp-${v.id}'),
                        version: v,
                        load: () => controller.loadText(v),
                        bookIndex: bookIndex,
                        chapterIndex: chapterIndex,
                        verses: verses,
                        fontSize: controller.fontSize - 2,
                        serif: controller.useSerif,
                        onRemove: () => controller.removeCompareVersion(v),
                      ),
                    if (controller.compareVersions.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(
                          'Add another version to read it side by side.',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _addVersion(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add version'),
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

class _CompareBlock extends StatefulWidget {
  const _CompareBlock({
    super.key,
    required this.version,
    required this.load,
    required this.bookIndex,
    required this.chapterIndex,
    required this.verses,
    required this.fontSize,
    required this.serif,
    this.onRemove,
  });

  final BibleVersion version;
  final Future<BibleText> Function() load;
  final int bookIndex;
  final int chapterIndex;
  final List<int> verses;
  final double fontSize;
  final bool serif;
  final VoidCallback? onRemove;

  @override
  State<_CompareBlock> createState() => _CompareBlockState();
}

class _CompareBlockState extends State<_CompareBlock> {
  late final Future<BibleText> _future = widget.load();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle style = verseTextStyle(
      context,
      fontSize: widget.fontSize,
      serif: widget.serif,
    );

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${widget.version.label} · ${widget.version.languageName}',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                if (widget.onRemove != null)
                  IconButton(
                    tooltip: 'Remove',
                    visualDensity: VisualDensity.compact,
                    onPressed: widget.onRemove,
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            FutureBuilder<BibleText>(
              future: _future,
              builder: (BuildContext context, AsyncSnapshot<BibleText> snap) {
                if (snap.hasError) {
                  return Text(
                    'Could not load this version.',
                    style: theme.textTheme.bodyLarge,
                  );
                }
                final BibleText? t = snap.data;
                if (t == null) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 8, right: 6),
                    child: LinearProgressIndicator(minHeight: 2),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (final int v in widget.verses)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text.rich(
                            buildVerseSpan(
                              number: v + 1,
                              text:
                                  t.verseAt(
                                    widget.bookIndex,
                                    widget.chapterIndex,
                                    v,
                                  ) ??
                                  '—',
                              style: style,
                              numberColor: theme.colorScheme.primary,
                            ),
                            style: style,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
