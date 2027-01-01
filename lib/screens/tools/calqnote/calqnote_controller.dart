import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'calqnote_evaluator.dart';
import 'calqnote_text_controller.dart';

const String kCalQSampleNote = '''# Monthly budget
income = 3200

# Expenses
rent = 1100
Groceries: 420 + 85
Transport: 12 * 22
Phone: 35
Total expenses: total
Left over: income - prev
Savings goal: income * 15%

# Quick maths
18% of 250
\$49.99 * 3 + 8%
Last quarter \$42k
This quarter \$48.3k
\$42,000 to \$48,300 as %

# Trip
Leave August 10
Hotel \$150 × 4 nights
contractor = \$85/hr × 8 hrs
May 5 + 43 days
''';

/// One editable line of the note.
class CalQLine {
  CalQLine(String content)
    : text = CalQTextController(text: '${CalQTextController.sentinel}$content'),
      focus = FocusNode();

  final CalQTextController text;
  final FocusNode focus;
  CalQLineResult result = const CalQLineResult(CalQLineKind.blank);

  String get content => text.text.replaceAll(CalQTextController.sentinel, '');

  void dispose() {
    text.dispose();
    focus.dispose();
  }
}

/// Holds the lines of the note, keeps results up to date and handles
/// splitting / merging of lines.
class CalQNoteController extends ChangeNotifier {
  CalQNoteController({String? initialText}) {
    _replaceAll((initialText ?? kCalQSampleNote).trimRight().split('\n'));
  }

  static const String _s = CalQTextController.sentinel;

  final List<CalQLine> _lines = [];
  CalQLine? _active;
  bool _disposed = false;

  List<CalQLine> get lines => List.unmodifiable(_lines);

  /// The note's raw text (what gets stored in the database).
  String get content => _lines.map((l) => l.content).join('\n');

  // ------------------------------------------------------------ public API

  /// Called by a line's TextField whenever its text changed.
  void onLineChanged(CalQLine line) {
    final int idx = _lines.indexOf(line);
    if (idx == -1) return;

    String raw = line.text.text;
    if (!raw.startsWith(_s)) {
      // The sentinel was deleted: backspace at the start of the line.
      if (idx > 0) {
        _mergeIntoPrevious(idx, raw);
        return;
      }
      raw = '$_s$raw';
      line.text.value = TextEditingValue(
        text: raw,
        selection: const TextSelection.collapsed(offset: 1),
      );
    }
    if (raw.contains('\n') || raw.contains('\r')) {
      _split(idx, raw);
      return;
    }
    _recompute();
  }

  /// Inserts [insert] at the caret of the active line (used by the toolbar).
  void insertAtCursor(String insert) {
    final CalQLine line = _active ?? _lines.last;
    final TextEditingValue value = line.text.value;
    final String text = value.text;
    final TextSelection sel = value.selection;
    final int start = sel.isValid
        ? math.max(1, math.min(sel.start, text.length))
        : text.length;
    final int end = sel.isValid
        ? math.max(start, math.min(sel.end, text.length))
        : text.length;
    line.text.value = TextEditingValue(
      text: text.replaceRange(start, end, insert),
      selection: TextSelection.collapsed(offset: start + insert.length),
    );
    line.focus.requestFocus();
    onLineChanged(line);
  }

  void moveFocus(CalQLine line, int delta) {
    final int target = _lines.indexOf(line) + delta;
    if (target < 0 || target >= _lines.length) return;
    final CalQLine next = _lines[target];
    final int offset = line.text.selection.baseOffset;
    next.text.selection = TextSelection.collapsed(
      offset: math.max(1, math.min(offset, next.text.text.length)),
    );
    next.focus.requestFocus();
  }

  /// Tap below the last line: focus it (adding a fresh line if it has text).
  void focusEnd() {
    if (_lines.last.content.trim().isNotEmpty) {
      _lines.add(_makeLine(''));
      _recompute();
    }
    final CalQLine last = _lines.last;
    last.text.selection = TextSelection.collapsed(
      offset: last.text.text.length,
    );
    _afterFrame(() => last.focus.requestFocus());
  }

  void clear() => _replaceAll(['']);

  /// Plain-text export: `line   =   result`.
  String toPlainText() {
    return _lines
        .map((l) {
          final String? r = l.result.display;
          return r == null ? l.content : '${l.content}  =  $r';
        })
        .join('\n');
  }

  @override
  void dispose() {
    _disposed = true;
    for (final CalQLine l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------- internals

  CalQLine _makeLine(String content) {
    final CalQLine line = CalQLine(content);
    line.focus.addListener(() {
      if (line.focus.hasFocus) _active = line;
    });
    return line;
  }

  void _replaceAll(List<String> contents) {
    final List<CalQLine> old = List.of(_lines);
    _lines
      ..clear()
      ..addAll(contents.map(_makeLine));
    _active = null;
    _recompute();
    if (old.isNotEmpty) {
      _afterFrame(() {
        for (final CalQLine l in old) {
          l.dispose();
        }
      }, always: true);
    }
  }

  void _recompute() {
    final CalQEvaluation eval = CalQEvaluator.evaluate([
      for (final CalQLine l in _lines) l.content,
    ]);
    for (int i = 0; i < _lines.length; i++) {
      _lines[i].result = eval.lines[i];
      _lines[i].text.updateHighlight(eval.variables, eval.lines[i].kind);
    }
    notifyListeners();
  }

  void _mergeIntoPrevious(int idx, String raw) {
    final CalQLine prev = _lines[idx - 1];
    final CalQLine removed = _lines.removeAt(idx);
    final String prevContent = prev.content;
    prev.text.value = TextEditingValue(
      text: '$_s$prevContent$raw',
      selection: TextSelection.collapsed(offset: 1 + prevContent.length),
    );
    _afterFrame(removed.dispose, always: true);
    _afterFrame(prev.focus.requestFocus);
    onLineChanged(prev); // re-evaluates (and splits if raw had line breaks)
  }

  void _split(int idx, String raw) {
    final CalQLine line = _lines[idx];
    final String normalized = raw
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n');
    final List<String> parts = normalized.substring(1).split('\n');

    // Work out which part the caret belongs to.
    final int cursor = line.text.selection.baseOffset;
    int targetPart = parts.length - 1;
    int targetOffset = parts.last.length;
    if (cursor >= 0) {
      int start = 1;
      for (int k = 0; k < parts.length; k++) {
        if (cursor >= start && cursor <= start + parts[k].length) {
          targetPart = k;
          targetOffset = cursor - start;
          break;
        }
        start += parts[k].length + 1;
      }
    }

    line.text.value = TextEditingValue(
      text: '$_s${parts.first}',
      selection: TextSelection.collapsed(offset: 1 + parts.first.length),
    );
    final List<CalQLine> added = [
      for (int k = 1; k < parts.length; k++) _makeLine(parts[k]),
    ];
    _lines.insertAll(idx + 1, added);

    final CalQLine target = targetPart == 0 ? line : added[targetPart - 1];
    target.text.selection = TextSelection.collapsed(offset: 1 + targetOffset);
    _recompute();
    _afterFrame(target.focus.requestFocus);
  }

  void _afterFrame(VoidCallback callback, {bool always = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (always || !_disposed) callback();
    });
  }
}
