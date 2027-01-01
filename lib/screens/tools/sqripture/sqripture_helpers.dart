import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

int clampInt(int value, int low, int high) =>
    value < low ? low : (value > high ? high : value);

/// `[0,1,2,4]` -> `1–3, 5`
String formatVerseRanges(Iterable<int> zeroBased) {
  final List<int> sorted = zeroBased.toSet().toList()..sort();
  if (sorted.isEmpty) return '';
  String range(int a, int b) => a == b ? '${a + 1}' : '${a + 1}–${b + 1}';

  final List<String> parts = <String>[];
  int start = sorted.first;
  int prev = start;
  for (final int v in sorted.skip(1)) {
    if (v == prev + 1) {
      prev = v;
      continue;
    }
    parts.add(range(start, prev));
    start = v;
    prev = v;
  }
  parts.add(range(start, prev));
  return parts.join(', ');
}

String referenceLabel(String bookName, int chapter, Iterable<int> verses) {
  final String ranges = formatVerseRanges(verses);
  return ranges.isEmpty
      ? '$bookName ${chapter + 1}'
      : '$bookName ${chapter + 1}:$ranges';
}

List<String> splitTerms(String query) => query
    .toLowerCase()
    .split(RegExp(r'\s+'))
    .where((String t) => t.isNotEmpty)
    .toList();

final RegExp _refPattern = RegExp(
  r'^\s*(\d?\s*[^\d:]+?)\s*(?:(\d+)(?:\s*[:.]\s*(\d+))?)?\s*$',
);

String _normalize(String s) => s.toLowerCase().replaceAll(RegExp(r'[\s.]'), '');

/// Parses input such as `john 3:16`, `1 cor 13`, `gen` into a [VerseRef].
VerseRef? parseReference(String input, List<BibleBook> books) {
  final RegExpMatch? match = _refPattern.firstMatch(input);
  if (match == null) return null;

  final String query = _normalize(match.group(1)!);
  if (query.length < 2) return null;

  int found = -1;
  for (final BibleBook b in books) {
    if (_normalize(b.name) == query || b.abbrev.toLowerCase() == query) {
      found = b.index;
      break;
    }
  }
  if (found < 0) {
    for (final BibleBook b in books) {
      if (_normalize(b.name).startsWith(query)) {
        found = b.index;
        break;
      }
    }
  }
  if (found < 0) return null;

  final BibleBook book = books[found];
  final int chapter = match.group(2) == null
      ? 0
      : int.parse(match.group(2)!) - 1;
  if (chapter < 0 || chapter >= book.chapterCount) return null;

  int? verse;
  if (match.group(3) != null) {
    final int v = int.parse(match.group(3)!) - 1;
    if (v >= 0 && v < book.versesOf(chapter).length) verse = v;
  }
  return VerseRef(bookIndex: found, chapter: chapter, verse: verse);
}

enum SearchScope { all, oldTestament, newTestament, currentBook }

class SearchResult {
  const SearchResult({required this.hits, required this.truncated});

  final List<SearchHit> hits;
  final bool truncated;
}

/// Case-insensitive AND search: every word must appear in the verse.
SearchResult searchBible(
  BibleText text,
  String query,
  SearchScope scope, {
  required int currentBook,
  int limit = 300,
}) {
  final List<String> terms = splitTerms(query);
  if (terms.isEmpty) return const SearchResult(hits: [], truncated: false);

  bool inScope(int i) {
    switch (scope) {
      case SearchScope.all:
        return true;
      case SearchScope.oldTestament:
        return !text.hasStandardCanon || text.isOldTestament(i);
      case SearchScope.newTestament:
        return !text.hasStandardCanon || !text.isOldTestament(i);
      case SearchScope.currentBook:
        return i == currentBook;
    }
  }

  final List<SearchHit> hits = <SearchHit>[];
  bool truncated = false;

  outer:
  for (final BibleBook book in text.books) {
    if (!inScope(book.index)) continue;
    for (int c = 0; c < book.chapters.length; c++) {
      final List<String> verses = book.chapters[c];
      for (int v = 0; v < verses.length; v++) {
        final String lower = verses[v].toLowerCase();
        if (terms.every(lower.contains)) {
          if (hits.length >= limit) {
            truncated = true;
            break outer;
          }
          hits.add(
            SearchHit(
              bookIndex: book.index,
              chapter: c,
              verse: v,
              bookName: book.name,
              text: verses[v],
            ),
          );
        }
      }
    }
  }
  return SearchResult(hits: hits, truncated: truncated);
}
