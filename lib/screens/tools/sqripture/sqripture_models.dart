import 'package:quibspace/screens/tools/sqripture/sqripture_constants.dart';

/// A Bible translation discovered from the asset folder (e.g. `en_kjv.json`).
class BibleVersion {
  const BibleVersion({
    required this.id,
    required this.assetPath,
    required this.languageCode,
    required this.abbreviation,
  });

  factory BibleVersion.fromAsset(String assetPath) {
    final String file = assetPath.split('/').last;
    final String stem = file.toLowerCase().endsWith('.json')
        ? file.substring(0, file.length - 5)
        : file;
    final int sep = stem.indexOf('_');
    return BibleVersion(
      id: stem.toLowerCase(),
      assetPath: assetPath,
      languageCode: sep > 0 ? stem.substring(0, sep).toLowerCase() : 'xx',
      abbreviation: sep > 0 ? stem.substring(sep + 1) : stem,
    );
  }

  final String id;
  final String assetPath;
  final String languageCode;
  final String abbreviation;

  String get label => abbreviation.toUpperCase();
  String get languageName => languageNameFor(languageCode);

  @override
  bool operator ==(Object other) => other is BibleVersion && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

class BibleBook {
  const BibleBook({
    required this.index,
    required this.abbrev,
    required this.name,
    required this.chapters,
  });

  final int index;
  final String abbrev;
  final String name;
  final List<List<String>> chapters;

  int get chapterCount => chapters.length;

  List<String> versesOf(int chapter) =>
      chapter >= 0 && chapter < chapters.length
      ? chapters[chapter]
      : const <String>[];
}

class BibleText {
  const BibleText({required this.version, required this.books});

  final BibleVersion version;
  final List<BibleBook> books;

  bool get hasStandardCanon => books.length == kStandardCanonSize;

  bool isOldTestament(int bookIndex) =>
      hasStandardCanon && bookIndex < kOldTestamentBookCount;

  String? verseAt(int book, int chapter, int verse) {
    if (book < 0 || book >= books.length) return null;
    final List<String> verses = books[book].versesOf(chapter);
    if (verse < 0 || verse >= verses.length) return null;
    return verses[verse];
  }
}

/// Zero-based reference. [verse] is null when pointing at a whole chapter.
class VerseRef {
  const VerseRef({required this.bookIndex, required this.chapter, this.verse});

  final int bookIndex;
  final int chapter;
  final int? verse;
}

class SearchHit {
  const SearchHit({
    required this.bookIndex,
    required this.chapter,
    required this.verse,
    required this.bookName,
    required this.text,
  });

  final int bookIndex;
  final int chapter;
  final int verse;
  final String bookName;
  final String text;
}

class Bookmark {
  const Bookmark({
    required this.bookIndex,
    required this.chapter,
    required this.verse,
    required this.createdAt,
  });

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
    bookIndex: json['b'] as int,
    chapter: json['c'] as int,
    verse: json['v'] as int,
    createdAt: DateTime.fromMillisecondsSinceEpoch(json['t'] as int),
  );

  final int bookIndex;
  final int chapter;
  final int verse;
  final DateTime createdAt;

  String get key => '$bookIndex:$chapter:$verse';

  Map<String, dynamic> toJson() => {
    'b': bookIndex,
    'c': chapter,
    'v': verse,
    't': createdAt.millisecondsSinceEpoch,
  };
}
