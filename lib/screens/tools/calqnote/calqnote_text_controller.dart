import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'calqnote_evaluator.dart';

/// Text controller for one note line.
///
/// Every line's text starts with an invisible [sentinel] character. It lets us
/// detect "backspace at the start of the line" on soft keyboards (the sentinel
/// disappears), so the line can be merged into the previous one.
class CalQTextController extends TextEditingController {
  CalQTextController({super.text});

  static const String sentinel = '\u200B';

  Set<String> _names = const {};
  CalQLineKind _kind = CalQLineKind.text;
  RegExp _regex = _buildRegex(const {});

  /// Updates which words count as known names and how the line is classified.
  void updateHighlight(Set<String> names, CalQLineKind kind) {
    if (_kind == kind && setEquals(_names, names)) return;
    if (!setEquals(_names, names)) _regex = _buildRegex(names);
    _names = names;
    _kind = kind;
    notifyListeners();
  }

  /// Groups: 1 comment, 2 #tag, 3 multi-word variable, 4 number, 5 word,
  /// 6 operator, 7 currency symbol.
  static RegExp _buildRegex(Set<String> names) {
    final List<String> multi = names.where((n) => n.contains(' ')).toList()
      ..sort((a, b) => b.length - a.length);
    final String namesPattern = multi.isEmpty
        ? '(?!)'
        : multi.map(RegExp.escape).join('|');
    return RegExp(
      r'(//.*)|(#\w+)|(' + namesPattern + r')|(\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)?|\.\d+)|([A-Za-z_]\w*)|([+\-*/^×÷−–()%=,])|([$€£¥₱₹])',
      caseSensitive: false,
    );
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String full = text;
    final bool hasSentinel = full.startsWith(sentinel);
    final String body = hasSentinel ? full.substring(1) : full;

    final TextStyle dim = TextStyle(color: scheme.onSurfaceVariant);
    final TextStyle comment = TextStyle(
      color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
      fontStyle: FontStyle.italic,
    );

    final List<InlineSpan> children = [
      if (hasSentinel) const TextSpan(text: sentinel),
    ];

    switch (_kind) {
      case CalQLineKind.heading:
        children.add(
          TextSpan(
            text: body,
            style: TextStyle(
              color: scheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        );
      case CalQLineKind.comment:
        children.add(TextSpan(text: body, style: comment));
      default:
        children.addAll(_highlight(body, scheme, dim, comment));
    }
    return TextSpan(style: style, children: children);
  }

  List<InlineSpan> _highlight(
    String body,
    ColorScheme scheme,
    TextStyle dim,
    TextStyle comment,
  ) {
    final List<InlineSpan> spans = [];
    // "Rent: 1200" -> everything up to and including ':' is a dimmed label.
    final int colon = body.indexOf(':');
    final int labelEnd = (colon > 0 && !body.substring(0, colon).contains('//'))
        ? colon + 1
        : -1;

    int last = 0;
    for (final RegExpMatch m in _regex.allMatches(body)) {
      if (m.start > last) {
        spans.add(
          _plain(body.substring(last, m.start), m.start, labelEnd, dim),
        );
      }
      final String tok = m[0]!;
      TextStyle? tokStyle;
      if (m.start < labelEnd) {
        tokStyle = dim;
      } else if (m[1] != null) {
        tokStyle = comment;
      } else if (m[2] != null || m[3] != null) {
        tokStyle = TextStyle(color: scheme.tertiary);
      } else if (m[5] != null) {
        final String key = tok.toLowerCase();
        final bool known = _names.contains(key) || CalQEvaluator.isKeyword(key);
        tokStyle = known ? TextStyle(color: scheme.tertiary) : dim;
      } else if (m[6] != null || m[7] != null) {
        tokStyle = TextStyle(color: scheme.primary);
      }
      spans.add(TextSpan(text: tok, style: tokStyle));
      last = m.end;
    }
    if (last < body.length) {
      spans.add(_plain(body.substring(last), last, labelEnd, dim));
    }
    return spans;
  }

  TextSpan _plain(String text, int start, int labelEnd, TextStyle dim) =>
      TextSpan(text: text, style: start < labelEnd ? dim : null);
}

/// Keeps the caret from being placed in front of the sentinel character.
class CalQSelectionFormatter extends TextInputFormatter {
  const CalQSelectionFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.text.startsWith(CalQTextController.sentinel)) return newValue;
    final TextSelection sel = newValue.selection;
    if (!sel.isValid || (sel.baseOffset >= 1 && sel.extentOffset >= 1)) {
      return newValue;
    }
    return newValue.copyWith(
      selection: TextSelection(
        baseOffset: math.max(1, sel.baseOffset),
        extentOffset: math.max(1, sel.extentOffset),
        affinity: sel.affinity,
      ),
    );
  }
}
