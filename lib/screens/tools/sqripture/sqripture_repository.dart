import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_constants.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

/// Top-level so it can run inside `compute`.
///
/// Expected format (thiagobodruk/bible):
/// `[{"abbrev":"gn","name":"Genesis","chapters":[["verse", ...], ...]}, ...]`
List<BibleBook> parseBibleBooks(String raw) {
  final String cleaned = raw.startsWith('\uFEFF') ? raw.substring(1) : raw;
  final List<dynamic> decoded = jsonDecode(cleaned) as List<dynamic>;
  final List<BibleBook> books = <BibleBook>[];

  for (int i = 0; i < decoded.length; i++) {
    final Map<String, dynamic> map = decoded[i] as Map<String, dynamic>;
    final String abbrev = (map['abbrev'] ?? '').toString();
    final String? rawName = (map['name'] as String?)?.trim();
    final String name = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (i < kCanonicalBookNames.length
              ? kCanonicalBookNames[i]
              : abbrev.toUpperCase());

    final List<List<String>> chapters = (map['chapters'] as List<dynamic>)
        .map(
          (dynamic chapter) => (chapter as List<dynamic>)
              .map((dynamic v) => v.toString().trim())
              .toList(growable: false),
        )
        .toList(growable: false);

    books.add(
      BibleBook(index: i, abbrev: abbrev, name: name, chapters: chapters),
    );
  }
  return books;
}

class BibleRepository {
  /// Folder declared in pubspec.yaml that holds the `xx_abbr.json` files.
  static const String assetDir = 'assets/bible/';
  static const int _maxCached = 4;

  final Map<String, BibleText> _cache = <String, BibleText>{};
  final Map<String, Future<BibleText>> _inflight =
      <String, Future<BibleText>>{};

  Future<List<BibleVersion>> discoverVersions() async {
    final AssetManifest manifest = await AssetManifest.loadFromAssetBundle(
      rootBundle,
    );
    final List<BibleVersion> versions =
        manifest
            .listAssets()
            .where(
              (String p) =>
                  p.startsWith(assetDir) && p.toLowerCase().endsWith('.json'),
            )
            .map(BibleVersion.fromAsset)
            .toList()
          ..sort((BibleVersion a, BibleVersion b) {
            final int byLang = a.languageName.compareTo(b.languageName);
            return byLang != 0 ? byLang : a.label.compareTo(b.label);
          });
    return versions;
  }

  Future<BibleText> load(BibleVersion version) {
    final BibleText? cached = _cache.remove(version.id);
    if (cached != null) {
      _cache[version.id] = cached; // refresh LRU position
      return Future<BibleText>.value(cached);
    }

    return _inflight.putIfAbsent(version.id, () async {
      try {
        final String raw = await rootBundle.loadString(version.assetPath);
        final List<BibleBook> books = await compute(parseBibleBooks, raw);
        if (books.isEmpty) throw const FormatException('Empty Bible file');

        final BibleText text = BibleText(version: version, books: books);
        _cache[version.id] = text;
        while (_cache.length > _maxCached) {
          _cache.remove(_cache.keys.first);
        }
        return text;
      } finally {
        _inflight.remove(version.id);
      }
    });
  }
}
