import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_helpers.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_highlighted_text.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

/// Full-text search in the current version, plus "go to John 3:16" jumps.
class SQriptureSearchScreen extends StatefulWidget {
  const SQriptureSearchScreen({super.key, required this.controller});

  final SQriptureController controller;

  @override
  State<SQriptureSearchScreen> createState() => _SQriptureSearchScreenState();
}

class _SQriptureSearchScreenState extends State<SQriptureSearchScreen> {
  final TextEditingController _input = TextEditingController();
  Timer? _debounce;

  SearchScope _scope = SearchScope.all;
  SearchResult? _result;
  VerseRef? _jump;
  List<String> _terms = const <String>[];
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _run);
  }

  void _run() {
    final BibleText? text = widget.controller.text;
    final String q = _input.text.trim();
    if (!mounted) return;

    if (text == null || q.isEmpty) {
      setState(() {
        _query = '';
        _result = null;
        _jump = null;
        _terms = const <String>[];
      });
      return;
    }

    final SearchResult result = searchBible(
      text,
      q,
      _scope,
      currentBook: widget.controller.bookIndex,
    );
    setState(() {
      _query = q;
      _result = result;
      _jump = parseReference(q, text.books);
      _terms = splitTerms(q);
    });
  }

  void _open(int book, int chapter, int? verse) {
    widget.controller.goTo(book, chapter, verse: verse);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final BibleText? text = widget.controller.text;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _input,
          autofocus: true,
          onChanged: _onChanged,
          onSubmitted: (_) => _run(),
          textInputAction: TextInputAction.search,
          style: theme.textTheme.titleMedium,
          decoration: const InputDecoration(
            hintText: 'Search words or go to John 3:16',
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
        ),
        actions: <Widget>[
          if (_input.text.isNotEmpty)
            IconButton(
              tooltip: 'Clear',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                _input.clear();
                _run();
              },
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: <Widget>[
                _scopeChip('All', SearchScope.all),
                if (text?.hasStandardCanon ?? false) ...<Widget>[
                  _scopeChip('Old Testament', SearchScope.oldTestament),
                  _scopeChip('New Testament', SearchScope.newTestament),
                ],
                _scopeChip('This book', SearchScope.currentBook),
              ],
            ),
          ),
          Expanded(child: _buildResults(theme, isDark, text)),
        ],
      ),
    );
  }

  Widget _scopeChip(String label, SearchScope scope) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _scope == scope,
        onSelected: (_) {
          setState(() => _scope = scope);
          _run();
        },
      ),
    );
  }

  Widget _buildResults(ThemeData theme, bool isDark, BibleText? text) {
    if (text == null) return const SizedBox.shrink();

    if (_query.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Type a word or phrase, or a reference like "1 cor 13".',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ),
      );
    }

    final SearchResult result = _result!;
    final VerseRef? jump = _jump;
    final bool hasJump = jump != null;

    if (!hasJump && result.hits.isEmpty) {
      return Center(
        child: Text(
          'No verses found for "$_query".',
          style: theme.textTheme.bodyLarge,
        ),
      );
    }

    final int headerCount = result.hits.isEmpty ? 0 : 1;
    final int itemCount = (hasJump ? 1 : 0) + headerCount + result.hits.length;

    return ListView.builder(
      itemCount: itemCount,
      itemBuilder: (BuildContext context, int index) {
        int i = index;

        if (hasJump) {
          if (i == 0) {
            final BibleBook b = text.books[jump.bookIndex];
            return ListTile(
              leading: Icon(
                Icons.arrow_forward_rounded,
                color: theme.colorScheme.primary,
              ),
              title: Text(
                'Go to ${referenceLabel(b.name, jump.chapter, jump.verse == null ? const <int>[] : <int>[jump.verse!])}',
              ),
              onTap: () => _open(jump.bookIndex, jump.chapter, jump.verse),
            );
          }
          i -= 1;
        }

        if (headerCount == 1) {
          if (i == 0) {
            final String count =
                '${result.hits.length}${result.truncated ? '+' : ''}';
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                '$count ${result.hits.length == 1 ? 'verse' : 'verses'}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            );
          }
          i -= 1;
        }

        final SearchHit hit = result.hits[i];
        return ListTile(
          title: Text(
            '${hit.bookName} ${hit.chapter + 1}:${hit.verse + 1}',
            style: theme.textTheme.titleMedium,
          ),
          subtitle: SQriptureHighlightedText(
            text: hit.text,
            terms: _terms,
            style: theme.textTheme.bodyLarge,
            highlightColor: AppColors.tint(theme.colorScheme.primary, isDark),
          ),
          onTap: () => _open(hit.bookIndex, hit.chapter, hit.verse),
        );
      },
    );
  }
}
