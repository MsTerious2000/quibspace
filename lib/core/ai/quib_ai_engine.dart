import 'package:quibspace/core/ai/quib_ai_locales.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

export 'package:quibspace/core/ai/quib_ai_locales.dart'
    show SQriptureInsightLabels;

/// Structured offline reflection generated for a passage in SQripture.
class SQriptureInsight {
  const SQriptureInsight({
    required this.reference,
    required this.verseText,
    required this.bookContext,
    required this.themes,
    required this.explanation,
    required this.wordStudy,
    required this.reflectionQuestions,
    required this.prayer,
    required this.relatedVerses,
    required this.labels,
    required this.languageCode,
  });

  final String reference;
  final String verseText;
  final String bookContext;
  final List<String> themes;
  final String explanation;
  final List<SQriptureWordNote> wordStudy;
  final List<String> reflectionQuestions;
  final String prayer;
  final List<SearchHit> relatedVerses;
  final SQriptureInsightLabels labels;
  final String languageCode;

  String toShareText() {
    final buf = StringBuffer()
      ..writeln('$reference — ${labels.shareSubtitle}')
      ..writeln()
      ..writeln('"$verseText"')
      ..writeln()
      ..writeln('${labels.shareThemes}: ${themes.join(', ')}')
      ..writeln()
      ..writeln('${labels.shareContext}: $bookContext')
      ..writeln()
      ..writeln('${labels.shareExplanation}:')
      ..writeln(explanation)
      ..writeln();
    if (wordStudy.isNotEmpty) {
      buf.writeln('${labels.shareKeyTerms}:');
      for (final note in wordStudy) {
        buf.writeln('• ${note.term}: ${note.note}');
      }
      buf.writeln();
    }
    buf.writeln('${labels.shareReflection}:');
    for (int i = 0; i < reflectionQuestions.length; i++) {
      buf.writeln('${i + 1}. ${reflectionQuestions[i]}');
    }
    buf
      ..writeln()
      ..writeln('${labels.sharePrayer}:')
      ..writeln(prayer);
    return buf.toString().trim();
  }
}

class SQriptureWordNote {
  const SQriptureWordNote({required this.term, required this.note});

  final String term;
  final String note;
}

/// QuibSpace's lightweight, 100% offline internal AI engine.
///
/// Uses deterministic local NLP (theme scoring, discourse-marker analysis,
/// curated biblical lexicon, literary genre context, and live local
/// cross-reference retrieval) localized to match the active Bible version's
/// language (`en`, `ceb`, `tl`, `es`, `pt`, with graceful fallback to `en`).
abstract final class QuibAiEngine {
  static final RegExp _tokenRegex = RegExp(r"[\p{L}'-]+", unicode: true);

  /// Generates a complete offline insight for the selected verse(s),
  /// matching the language of [bibleText.version].
  static SQriptureInsight analyze({
    required BibleText bibleText,
    required int bookIndex,
    required int chapterIndex,
    required List<int> sortedVerseIndices,
    required String reference,
    required String combinedText,
  }) {
    final AiLocalePack locale = aiLocaleFor(bibleText.version.languageCode);
    final book = bibleText.books[bookIndex];
    final lowerText = combinedText.toLowerCase();
    final tokens = _tokenize(lowerText);

    // 1. Score themes using active locale keywords
    final scored = <(AiThemeSpec, int)>[];
    for (final spec in locale.themes) {
      int score = 0;
      for (final kw in spec.keywords) {
        if (tokens.contains(kw)) {
          score += 2;
        } else if (lowerText.contains(kw) && kw.length >= 4) {
          score += 1;
        }
      }
      if (score > 0) scored.add((spec, score));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));

    final topThemes = scored.isEmpty
        ? <AiThemeSpec>[
            for (final idx in locale.fallbackThemeIndices) locale.themes[idx],
          ]
        : scored.take(3).map((e) => e.$1).toList();

    // 2. Book & genre context
    final bookContext = locale.genreContextBuilder(
      book.index,
      book.name,
      bibleText.hasStandardCanon,
    );

    // 3. Key word study (match whole token or root inside compound word)
    final wordStudy = <SQriptureWordNote>[];
    for (final entry in locale.lexicon.entries) {
      if (tokens.contains(entry.key) ||
          (entry.key.length >= 5 && lowerText.contains(entry.key))) {
        wordStudy.add(
          SQriptureWordNote(
            term: _capitalize(entry.key),
            note: entry.value,
          ),
        );
      }
      if (wordStudy.length >= 5) break;
    }

    // 4. Discourse / literary cue detection
    final cues = <String>[];
    if (_matchesAnyMarker(lowerText, tokens, locale.conclusionMarkers)) {
      cues.add(locale.cueConclusion);
    } else if (_matchesAnyMarker(lowerText, tokens, locale.reasonMarkers)) {
      cues.add(locale.cueReason);
    }
    if (_matchesAnyMarker(lowerText, tokens, locale.contrastMarkers)) {
      cues.add(locale.cueContrast);
    }
    if (combinedText.contains('?')) {
      cues.add(locale.cueQuestion);
    }
    if (sortedVerseIndices.length == 1 &&
        sortedVerseIndices.first > 0 &&
        chapterIndex < book.chapterCount) {
      final prevVerses = book.versesOf(chapterIndex);
      final prevIdx = sortedVerseIndices.first - 1;
      if (prevIdx >= 0 && prevIdx < prevVerses.length) {
        cues.add(locale.cuePrevVerse(prevIdx + 1));
      }
    }

    // 5. Explanation synthesis
    final primary = topThemes.first;
    final secondary = topThemes.length > 1 ? topThemes[1] : null;
    final expBuf = StringBuffer()
      ..write(
        locale.explainLead(book.name, chapterIndex + 1, primary.summary),
      );
    if (secondary != null) {
      expBuf.write(locale.explainSecondary(secondary.name));
    }
    expBuf.write('.');
    if (cues.isNotEmpty) {
      expBuf
        ..write(' ')
        ..write(cues.join(' '));
    }
    if (wordStudy.isNotEmpty) {
      final termNames = wordStudy
          .take(2)
          .map((w) => '"${w.term}"')
          .join(' ${locale.andWord} ');
      expBuf.write(locale.explainTerms(termNames));
    }

    // 6. Reflection prompts
    final questions = <String>[
      for (final t in topThemes.take(2)) t.question,
      locale.reflectionExtra,
    ];

    // 7. Prayer starter
    final prayer = locale.prayerBuilder(
      reference,
      primary.prayerLine,
      secondary?.prayerLine,
    );

    // 8. Live offline cross-references from the loaded Bible
    final related = _findRelatedVerses(
      bibleText: bibleText,
      excludeBook: bookIndex,
      excludeChapter: chapterIndex,
      excludeVerses: sortedVerseIndices.toSet(),
      keywords: topThemes.first.keywords.take(5).toList(),
      maxHits: 4,
    );

    return SQriptureInsight(
      reference: reference,
      verseText: combinedText,
      bookContext: bookContext,
      themes: topThemes.map((t) => t.name).toList(),
      explanation: expBuf.toString(),
      wordStudy: wordStudy,
      reflectionQuestions: questions,
      prayer: prayer,
      relatedVerses: related,
      labels: locale.labels,
      languageCode: locale.code,
    );
  }

  static bool _matchesAnyMarker(
    String lowerText,
    Set<String> tokens,
    List<String> markers,
  ) {
    for (final m in markers) {
      if (m.contains(' ')) {
        if (lowerText.contains(m)) return true;
      } else if (tokens.contains(m)) {
        return true;
      }
    }
    return false;
  }

  static Set<String> _tokenize(String text) {
    return {for (final m in _tokenRegex.allMatches(text)) m.group(0)!};
  }

  static String _capitalize(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';

  static List<SearchHit> _findRelatedVerses({
    required BibleText bibleText,
    required int excludeBook,
    required int excludeChapter,
    required Set<int> excludeVerses,
    required List<String> keywords,
    required int maxHits,
  }) {
    if (keywords.isEmpty) return const [];
    final hits = <SearchHit>[];
    final seenBooks = <int>{};

    // Spread searches across books starting with Psalms/Proverbs/Gospels if standard
    final preferredOrder = <int>[];
    for (int i = 0; i < bibleText.books.length; i++) {
      if (bibleText.hasStandardCanon &&
          (i == 18 || i == 19 || i == 42 || i == 44)) {
        preferredOrder.insert(0, i);
      } else {
        preferredOrder.add(i);
      }
    }

    for (final bIdx in preferredOrder) {
      if (hits.length >= maxHits) break;
      final book = bibleText.books[bIdx];
      for (int cIdx = 0; cIdx < book.chapterCount; cIdx++) {
        if (hits.length >= maxHits || seenBooks.contains(bIdx)) break;
        final verses = book.versesOf(cIdx);
        for (int vIdx = 0; vIdx < verses.length; vIdx++) {
          if (bIdx == excludeBook &&
              cIdx == excludeChapter &&
              excludeVerses.contains(vIdx)) {
            continue;
          }
          final vText = verses[vIdx];
          if (vText.length < 35 || vText.length > 220) continue;
          final lower = vText.toLowerCase();
          int matchCount = 0;
          for (final kw in keywords) {
            if (lower.contains(kw)) matchCount++;
          }
          if (matchCount >= 2) {
            hits.add(
              SearchHit(
                bookIndex: bIdx,
                chapter: cIdx,
                verse: vIdx,
                bookName: book.name,
                text: vText,
              ),
            );
            seenBooks.add(bIdx);
            break;
          }
        }
      }
    }
    return hits;
  }
}
