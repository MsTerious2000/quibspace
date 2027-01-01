import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_helpers.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_repository.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_storage.dart';

class SQriptureController extends ChangeNotifier {
  SQriptureController({BibleRepository? repository, SQriptureStorage? storage})
    : _repository = repository ?? BibleRepository(),
      _storage = storage ?? SQriptureStorage();

  static const double minFontSize = 14;
  static const double maxFontSize = 34;

  final BibleRepository _repository;
  final SQriptureStorage _storage;
  bool _disposed = false;

  bool isLoading = true;
  bool isSwitchingVersion = false;
  String? error;

  List<BibleVersion> versions = const <BibleVersion>[];
  BibleVersion? version;
  BibleText? text;

  int bookIndex = 0;
  int chapterIndex = 0;

  /// Verse (zero-based) briefly emphasized after a jump from search/bookmarks.
  int? focusVerse;

  double fontSize = 18;
  bool useSerif = false;

  final Set<int> selectedVerses = <int>{};

  List<Bookmark> bookmarks = <Bookmark>[];
  final Set<String> _bookmarkKeys = <String>{};

  final List<BibleVersion> compareVersions = <BibleVersion>[];

  // ---------------------------------------------------------------- getters

  BibleBook? get book {
    final BibleText? t = text;
    if (t == null || bookIndex < 0 || bookIndex >= t.books.length) return null;
    return t.books[bookIndex];
  }

  List<String> get verses => book?.versesOf(chapterIndex) ?? const <String>[];

  bool get hasPrevious => chapterIndex > 0 || bookIndex > 0;

  bool get hasNext {
    final BibleText? t = text;
    final BibleBook? b = book;
    if (t == null || b == null) return false;
    return chapterIndex + 1 < b.chapterCount || bookIndex + 1 < t.books.length;
  }

  // ------------------------------------------------------------------- init

  Future<void> init() async {
    try {
      final SQriptureSettings saved = await _storage.loadSettings();
      bookmarks = await _storage.loadBookmarks();
      _rebuildBookmarkKeys();
      fontSize = clampInt(
        saved.fontSize.round(),
        minFontSize.toInt(),
        maxFontSize.toInt(),
      ).toDouble();
      useSerif = saved.useSerif;

      versions = await _repository.discoverVersions();
      if (versions.isEmpty) {
        error =
            'No Bible files found in ${BibleRepository.assetDir}.\n\n'
            'Copy the JSON files there and declare the folder under '
            '"flutter: assets:" in pubspec.yaml.';
      } else {
        final BibleVersion initial = versions.firstWhere(
          (BibleVersion v) => v.id == saved.versionId,
          orElse: _defaultVersion,
        );
        version = initial;
        text = await _repository.load(initial);
        bookIndex = clampInt(saved.bookIndex, 0, text!.books.length - 1);
        chapterIndex = clampInt(
          saved.chapterIndex,
          0,
          (book!.chapterCount - 1).clamp(0, 9999),
        );
      }
    } catch (e, st) {
      debugPrint('SQripture init failed: $e\n$st');
      error = kDebugMode
          ? 'Could not load the Bible. Please try again.\n\n[DEBUG] $e'
          : 'Could not load the Bible. Please try again.';
    }
    isLoading = false;
    _notify();
  }

  BibleVersion _defaultVersion() {
    return versions.firstWhere(
      (BibleVersion v) => v.id == 'en_kjv',
      orElse: () => versions.firstWhere(
        (BibleVersion v) => v.languageCode == 'en',
        orElse: () => versions.first,
      ),
    );
  }

  // ------------------------------------------------------------- navigation

  void goTo(int book, int chapter, {int? verse}) {
    final BibleText? t = text;
    if (t == null) return;
    final int b = clampInt(book, 0, t.books.length - 1);
    final int maxChapter = t.books[b].chapterCount;
    bookIndex = b;
    chapterIndex = maxChapter == 0 ? 0 : clampInt(chapter, 0, maxChapter - 1);
    focusVerse = verse;
    selectedVerses.clear();
    _persist();
    _notify();
  }

  void nextChapter() {
    final BibleText? t = text;
    final BibleBook? b = book;
    if (t == null || b == null) return;
    if (chapterIndex + 1 < b.chapterCount) {
      goTo(bookIndex, chapterIndex + 1);
    } else if (bookIndex + 1 < t.books.length) {
      goTo(bookIndex + 1, 0);
    }
  }

  void previousChapter() {
    final BibleText? t = text;
    if (t == null) return;
    if (chapterIndex > 0) {
      goTo(bookIndex, chapterIndex - 1);
    } else if (bookIndex > 0) {
      goTo(bookIndex - 1, t.books[bookIndex - 1].chapterCount - 1);
    }
  }

  // --------------------------------------------------------------- versions

  /// Returns false if the file could not be loaded.
  Future<bool> selectVersion(BibleVersion next) async {
    if (next.id == version?.id) return true;
    isSwitchingVersion = true;
    _notify();
    try {
      final BibleText loaded = await _repository.load(next);
      version = next;
      text = loaded;
      bookIndex = clampInt(bookIndex, 0, loaded.books.length - 1);
      final int chapters = loaded.books[bookIndex].chapterCount;
      chapterIndex = clampInt(
        chapterIndex,
        0,
        chapters == 0 ? 0 : chapters - 1,
      );
      selectedVerses.clear();
      compareVersions.removeWhere((BibleVersion v) => v.id == next.id);
      _persist();
      return true;
    } catch (e) {
      debugPrint('SQripture: failed to switch version: $e');
      return false;
    } finally {
      isSwitchingVersion = false;
      _notify();
    }
  }

  Future<BibleText> loadText(BibleVersion v) => _repository.load(v);

  void addCompareVersion(BibleVersion v) {
    if (v.id == version?.id || compareVersions.contains(v)) return;
    compareVersions.add(v);
    _notify();
  }

  void removeCompareVersion(BibleVersion v) {
    compareVersions.remove(v);
    _notify();
  }

  // -------------------------------------------------------------- selection

  void toggleSelect(int verse) {
    focusVerse = null;
    if (!selectedVerses.remove(verse)) selectedVerses.add(verse);
    _notify();
  }

  void clearSelection() {
    if (selectedVerses.isEmpty) return;
    selectedVerses.clear();
    _notify();
  }

  String selectionAsText() {
    final BibleBook? b = book;
    final BibleVersion? v = version;
    if (b == null || v == null || selectedVerses.isEmpty) return '';
    final List<int> sorted = selectedVerses.toList()..sort();
    final List<String> chapterVerses = verses;
    final List<String> lines = <String>[
      for (final int i in sorted)
        if (i < chapterVerses.length)
          sorted.length == 1
              ? chapterVerses[i]
              : '${i + 1} ${chapterVerses[i]}',
    ];
    final String ref = referenceLabel(b.name, chapterIndex, sorted);
    return '${lines.join('\n')}\n— $ref (${v.label})';
  }

  // -------------------------------------------------------------- bookmarks

  String _key(int b, int c, int v) => '$b:$c:$v';

  bool isBookmarked(int verse) =>
      _bookmarkKeys.contains(_key(bookIndex, chapterIndex, verse));

  bool get selectionFullyBookmarked =>
      selectedVerses.isNotEmpty && selectedVerses.every(isBookmarked);

  void toggleSelectionBookmarks() {
    final bool removing = selectionFullyBookmarked;
    for (final int verse in selectedVerses) {
      final String key = _key(bookIndex, chapterIndex, verse);
      if (removing) {
        bookmarks.removeWhere((Bookmark b) => b.key == key);
      } else if (!_bookmarkKeys.contains(key)) {
        bookmarks.insert(
          0,
          Bookmark(
            bookIndex: bookIndex,
            chapter: chapterIndex,
            verse: verse,
            createdAt: DateTime.now(),
          ),
        );
      }
    }
    _rebuildBookmarkKeys();
    unawaited(_storage.saveBookmarks(bookmarks));
    _notify();
  }

  void removeBookmark(Bookmark bookmark) {
    bookmarks.removeWhere((Bookmark b) => b.key == bookmark.key);
    _rebuildBookmarkKeys();
    unawaited(_storage.saveBookmarks(bookmarks));
    _notify();
  }

  void _rebuildBookmarkKeys() {
    _bookmarkKeys
      ..clear()
      ..addAll(bookmarks.map((Bookmark b) => b.key));
  }

  // --------------------------------------------------------------- settings

  void setFontSize(double value) {
    fontSize = value.clamp(minFontSize, maxFontSize);
    _persist();
    _notify();
  }

  void setSerif(bool value) {
    useSerif = value;
    _persist();
    _notify();
  }

  void _persist() {
    unawaited(
      _storage.saveSettings(
        SQriptureSettings(
          versionId: version?.id,
          bookIndex: bookIndex,
          chapterIndex: chapterIndex,
          fontSize: fontSize,
          useSerif: useSerif,
        ),
      ),
    );
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
