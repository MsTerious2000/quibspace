import 'package:material_ui/material_ui.dart';

/// Text with every occurrence of [terms] (already lower-cased) highlighted.
class SQriptureHighlightedText extends StatelessWidget {
  const SQriptureHighlightedText({
    super.key,
    required this.text,
    required this.terms,
    required this.style,
    required this.highlightColor,
  });

  final String text;
  final List<String> terms;
  final TextStyle? style;
  final Color highlightColor;

  @override
  Widget build(BuildContext context) {
    final String lower = text.toLowerCase();
    // toLowerCase can change length for a few Unicode characters; skip then.
    if (terms.isEmpty || lower.length != text.length) {
      return Text(text, style: style);
    }

    final List<List<int>> ranges = <List<int>>[];
    for (final String term in terms) {
      if (term.isEmpty) continue;
      int i = lower.indexOf(term);
      while (i != -1) {
        ranges.add(<int>[i, i + term.length]);
        i = lower.indexOf(term, i + term.length);
      }
    }
    if (ranges.isEmpty) return Text(text, style: style);

    ranges.sort((List<int> a, List<int> b) => a[0].compareTo(b[0]));
    final List<List<int>> merged = <List<int>>[ranges.first];
    for (final List<int> r in ranges.skip(1)) {
      if (r[0] <= merged.last[1]) {
        if (r[1] > merged.last[1]) merged.last[1] = r[1];
      } else {
        merged.add(r);
      }
    }

    final List<InlineSpan> spans = <InlineSpan>[];
    int cursor = 0;
    for (final List<int> r in merged) {
      if (r[0] > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, r[0])));
      }
      spans.add(
        TextSpan(
          text: text.substring(r[0], r[1]),
          style: TextStyle(
            backgroundColor: highlightColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      cursor = r[1];
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));

    return Text.rich(TextSpan(children: spans), style: style);
  }
}
