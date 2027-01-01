import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:quibspace/data/remote/sync_metadata.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SQriptureSettings {
  const SQriptureSettings({
    this.versionId,
    this.bookIndex = 0,
    this.chapterIndex = 0,
    this.fontSize = 18,
    this.useSerif = false,
  });

  final String? versionId;
  final int bookIndex;
  final int chapterIndex;
  final double fontSize;
  final bool useSerif;
}

/// All persistence for SQripture lives here, so swapping the backend
/// (Hive, Drift, Supabase...) only touches this file.
class SQriptureStorage {
  static const String _kVersion = 'sqripture.version';
  static const String _kBook = 'sqripture.book';
  static const String _kChapter = 'sqripture.chapter';
  static const String _kFontSize = 'sqripture.fontSize';
  static const String _kSerif = 'sqripture.serif';
  static const String _kBookmarks = 'sqripture.bookmarks';

  Future<SQriptureSettings> loadSettings() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      return SQriptureSettings(
        versionId: p.getString(_kVersion),
        bookIndex: p.getInt(_kBook) ?? 0,
        chapterIndex: p.getInt(_kChapter) ?? 0,
        fontSize: p.getDouble(_kFontSize) ?? 18,
        useSerif: p.getBool(_kSerif) ?? false,
      );
    } catch (e) {
      debugPrint('SQripture: failed to load settings: $e');
      return const SQriptureSettings();
    }
  }

  Future<void> saveSettings(SQriptureSettings s) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      if (s.versionId != null) await p.setString(_kVersion, s.versionId!);
      await p.setInt(_kBook, s.bookIndex);
      await p.setInt(_kChapter, s.chapterIndex);
      await p.setDouble(_kFontSize, s.fontSize);
      await p.setBool(_kSerif, s.useSerif);
      await markAppStateChanged(p);
    } catch (e) {
      debugPrint('SQripture: failed to save settings: $e');
    }
  }

  Future<List<Bookmark>> loadBookmarks() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final String? raw = p.getString(_kBookmarks);
      if (raw == null) return <Bookmark>[];
      return (jsonDecode(raw) as List<dynamic>)
          .map((dynamic e) => Bookmark.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('SQripture: failed to load bookmarks: $e');
      return <Bookmark>[];
    }
  }

  Future<void> saveBookmarks(List<Bookmark> bookmarks) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      await p.setString(
        _kBookmarks,
        jsonEncode(bookmarks.map((Bookmark b) => b.toJson()).toList()),
      );
      await markAppStateChanged(p);
    } catch (e) {
      debugPrint('SQripture: failed to save bookmarks: $e');
    }
  }
}
