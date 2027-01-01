import 'dart:math' as math;

/// What a line in the note turned out to be.
enum CalQLineKind { blank, heading, comment, value, text }

class CalQLineResult {
  const CalQLineResult(this.kind, {this.display, this.value});

  final CalQLineKind kind;

  /// Formatted result (e.g. `$1,200.50`, `15%`, `Jun 17`). Null when none.
  final String? display;
  final double? value;
}

class CalQEvaluation {
  const CalQEvaluation(this.lines, this.variables);

  final List<CalQLineResult> lines;

  /// Lower-cased names of variables defined in the note (may contain spaces).
  final Set<String> variables;
}

/// Exchange rates used by `X in EUR` style conversions.
///
/// The evaluator is offline, so fill this from your own source (an API, a
/// cached JSON, ...). Values are *units of the currency per 1 USD*:
/// `CalQRates.perUsd = {'EUR': 0.92, 'PHP': 58.4};`
/// Without rates, currency conversion lines simply show no result.
abstract final class CalQRates {
  static Map<String, double> perUsd = {};
}

abstract final class CalQFormat {
  /// 1234567.5 -> `1,234,567.5`; trims float noise (0.1 + 0.2 -> `0.3`).
  static String number(double v) {
    if (!v.isFinite) throw const FormatException('not finite');
    if (v == 0) return '0';
    final double abs = v.abs();
    if (abs >= 1e15 || abs < 1e-8) {
      final List<String> parts = v.toStringAsExponential(6).split('e');
      final String mantissa = parts[0].replaceFirst(RegExp(r'\.?0+$'), '');
      return '${mantissa}e${parts[1]}';
    }
    String s = v.toStringAsFixed(8);
    if (s.contains('.')) {
      s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    }
    final bool negative = s.startsWith('-');
    if (negative) s = s.substring(1);
    final int dot = s.indexOf('.');
    final String intPart = dot == -1 ? s : s.substring(0, dot);
    final String frac = dot == -1 ? '' : s.substring(dot);
    final String grouped = intPart.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final String out = '$grouped$frac';
    return (negative && out != '0') ? '-$out' : out;
  }

  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// `Jun 17` (current year) or `Jan 4, 1999`.
  static String date(DateTime d) {
    final String base = '${_monthNames[d.month - 1]} ${d.day}';
    return d.year == DateTime.now().year ? base : '$base, ${d.year}';
  }
}

// ------------------------------------------------------------- unit tables

class _Unit {
  const _Unit(this.name, this.dim, this.factor);

  final String name;
  final String dim;

  /// Size relative to the dimension's base unit (s, m, kg, l).
  final double factor;
}

const _Unit _second = _Unit('s', 'time', 1);
const _Unit _minute = _Unit('min', 'time', 60);
const _Unit _hour = _Unit('hr', 'time', 3600);
const _Unit _day = _Unit('day', 'time', 86400);
const _Unit _week = _Unit('week', 'time', 604800);
const _Unit _month = _Unit('month', 'time', 2629800);
const _Unit _year = _Unit('year', 'time', 31557600);

const _Unit _mm = _Unit('mm', 'length', 0.001);
const _Unit _cm = _Unit('cm', 'length', 0.01);
const _Unit _m = _Unit('m', 'length', 1);
const _Unit _km = _Unit('km', 'length', 1000);
const _Unit _inch = _Unit('in', 'length', 0.0254);
const _Unit _ft = _Unit('ft', 'length', 0.3048);
const _Unit _yd = _Unit('yd', 'length', 0.9144);
const _Unit _mi = _Unit('mi', 'length', 1609.344);

const _Unit _mg = _Unit('mg', 'mass', 0.000001);
const _Unit _g = _Unit('g', 'mass', 0.001);
const _Unit _kg = _Unit('kg', 'mass', 1);
const _Unit _lb = _Unit('lb', 'mass', 0.45359237);
const _Unit _oz = _Unit('oz', 'mass', 0.028349523125);

const _Unit _ml = _Unit('ml', 'volume', 0.001);
const _Unit _l = _Unit('l', 'volume', 1);
const _Unit _tsp = _Unit('tsp', 'volume', 0.00492892);
const _Unit _tbsp = _Unit('tbsp', 'volume', 0.0147868);
const _Unit _cup = _Unit('cup', 'volume', 0.236588);
const _Unit _gal = _Unit('gal', 'volume', 3.78541);

// "in" is deliberately not a unit key: it is the conversion keyword.
const Map<String, _Unit> _units = {
  's': _second,
  'sec': _second,
  'secs': _second,
  'second': _second,
  'seconds': _second,
  'min': _minute,
  'mins': _minute,
  'minute': _minute,
  'minutes': _minute,
  'h': _hour,
  'hr': _hour,
  'hrs': _hour,
  'hour': _hour,
  'hours': _hour,
  'day': _day,
  'days': _day,
  'night': _day,
  'nights': _day,
  'week': _week,
  'weeks': _week,
  'wk': _week,
  'wks': _week,
  'month': _month,
  'months': _month,
  'year': _year,
  'years': _year,
  'yr': _year,
  'yrs': _year,
  'mm': _mm,
  'cm': _cm,
  'm': _m,
  'km': _km,
  'meter': _m,
  'meters': _m,
  'metre': _m,
  'metres': _m,
  'kilometer': _km,
  'kilometers': _km,
  'kilometre': _km,
  'kilometres': _km,
  'inch': _inch,
  'inches': _inch,
  'ft': _ft,
  'foot': _ft,
  'feet': _ft,
  'yd': _yd,
  'mi': _mi,
  'mile': _mi,
  'miles': _mi,
  'mg': _mg,
  'g': _g,
  'kg': _kg,
  'lb': _lb,
  'lbs': _lb,
  'oz': _oz,
  'ml': _ml,
  'l': _l,
  'liter': _l,
  'liters': _l,
  'litre': _l,
  'litres': _l,
  'tsp': _tsp,
  'tbsp': _tbsp,
  'cup': _cup,
  'cups': _cup,
  'gal': _gal,
};

const Map<String, String> _currencySymbols = {
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'JPY': '¥',
  'PHP': '₱',
  'INR': '₹',
};

const Map<String, String> _symbolCodes = {
  r'$': 'USD',
  '€': 'EUR',
  '£': 'GBP',
  '¥': 'JPY',
  '₱': 'PHP',
  '₹': 'INR',
};

const Set<String> _currencyCodes = {
  'USD', 'EUR', 'GBP', 'JPY', 'PHP', 'INR', 'CAD', 'AUD', 'NZD', 'CHF', //
  'CNY', 'KRW', 'SGD', 'HKD', 'THB', 'MXN', 'BRL', 'SEK', 'NOK', 'DKK',
  'IDR', 'MYR', 'VND', 'AED', 'SAR', 'ZAR', 'PLN',
};

const Map<String, int> _months = {
  'jan': 1,
  'january': 1,
  'feb': 2,
  'february': 2,
  'mar': 3,
  'march': 3,
  'apr': 4,
  'april': 4,
  'may': 5,
  'jun': 6,
  'june': 6,
  'jul': 7,
  'july': 7,
  'aug': 8,
  'august': 8,
  'sep': 9,
  'sept': 9,
  'september': 9,
  'oct': 10,
  'october': 10,
  'nov': 11,
  'november': 11,
  'dec': 12,
  'december': 12,
};

String _symbolOf(String code) => _currencySymbols[code] ?? '$code ';

// --------------------------------------------------------------- evaluator

abstract final class CalQEvaluator {
  static const Set<String> builtinNames = {
    'sqrt',
    'abs',
    'floor',
    'ceil',
    'round',
    'ln',
    'log',
    'exp',
    'sin',
    'cos', //
    'tan', 'asin', 'acos', 'atan', 'pow', 'min', 'max',
    'pi', 'e', 'prev', 'ans', 'sum', 'total', 'avg', 'average', 'of', 'mod',
  };

  static const Set<String> _keywords = {
    ...builtinNames,
    'per', 'in', 'to', 'into', 'as', 'percent', //
    'today', 'tomorrow', 'yesterday', 'now',
  };

  /// True for words with a built-in meaning (functions, units, months, ...).
  static bool isKeyword(String word) {
    final String k = word.toLowerCase();
    return _keywords.contains(k) ||
        _units.containsKey(k) ||
        _months.containsKey(k) ||
        _currencyCodes.contains(k.toUpperCase());
  }

  static final RegExp _assignRe = RegExp(
    r'^([A-Za-z_][A-Za-z0-9_ ]*?) ?= ?(.+)$',
  );
  static final RegExp _labelRe = RegExp(r'^([^:]+): ?(.+)$');
  static final RegExp _tagTotalRe = RegExp(
    r'^#(\w+) (?:total|sum)$',
    caseSensitive: false,
  );
  static final RegExp _tagRe = RegExp(r' #(\w+)');
  static final RegExp _lineRefRe = RegExp(r'^line(\d+)$');

  static CalQEvaluation evaluate(List<String> lines) {
    final _Ctx ctx = _Ctx();
    final List<CalQLineResult> results = [];
    for (final String raw in lines) {
      final (CalQLineResult result, _Value? value) = _evaluateLine(raw, ctx);
      results.add(result);
      ctx.kinds.add(result.kind);
      ctx.values.add(value);
    }
    return CalQEvaluation(results, ctx.vars.keys.toSet());
  }

  static (CalQLineResult, _Value?) _valueResult(_Value value) => (
    CalQLineResult(CalQLineKind.value, display: value.display, value: value.n),
    value,
  );

  static (CalQLineResult, _Value?) _evaluateLine(String raw, _Ctx ctx) {
    String text = raw
        .replaceAll('\u200B', '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.isEmpty) return (const CalQLineResult(CalQLineKind.blank), null);

    // "#jude total" -> sum of every line tagged #jude above.
    final RegExpMatch? tagTotal = _tagTotalRe.firstMatch(text);
    if (tagTotal != null) {
      final List<_Value>? tagged = ctx.tags[tagTotal[1]!.toLowerCase()];
      if (tagged != null) {
        try {
          return _valueResult(_sumOf(tagged.reversed.toList()).$1);
        } on FormatException {
          return (const CalQLineResult(CalQLineKind.text), null);
        }
      }
    }

    if (text.startsWith('#')) {
      return (const CalQLineResult(CalQLineKind.heading), null);
    }
    if (text.startsWith('//')) {
      return (const CalQLineResult(CalQLineKind.comment), null);
    }
    final int comment = text.indexOf('//');
    if (comment != -1) text = text.substring(0, comment).trim();

    // Inline tags: "Hotel $60 #jude".
    final List<String> tags = [];
    text = text.replaceAllMapped(_tagRe, (m) {
      tags.add(m[1]!.toLowerCase());
      return '';
    }).trim();

    String? varName;
    final RegExpMatch? assign = _assignRe.firstMatch(text);
    if (assign != null) {
      varName = assign[1]!.trim().toLowerCase();
      text = assign[2]!;
    } else {
      final RegExpMatch? label = _labelRe.firstMatch(text);
      if (label != null) text = label[2]!;
    }

    final _Value? value = _tryEvaluate(text, ctx);
    if (value == null) return (const CalQLineResult(CalQLineKind.text), null);
    if (varName != null) ctx.vars[varName] = value;
    for (final String tag in tags) {
      ctx.tags.putIfAbsent(tag, () => []).add(value);
    }
    try {
      return _valueResult(value);
    } on FormatException {
      return (const CalQLineResult(CalQLineKind.text), null);
    }
  }

  static _Value? _tryEvaluate(String text, _Ctx ctx) {
    final List<_Token> tokens;
    try {
      tokens = _tokenize(text, ctx);
    } on FormatException {
      return null;
    }
    if (tokens.isEmpty) return null;

    final _Value? direct = _attempt(tokens, ctx);
    if (direct != null) return direct;

    // "Lunch was $55 + 25% tip": drop words that carry no meaning here.
    final List<_Token> kept = [];
    final List<_Token> removed = [];
    for (int i = 0; i < tokens.length; i++) {
      final _Token t = tokens[i];
      bool drop = false;
      if (t.type == _T.ident) {
        final String key = t.text.toLowerCase();
        if (!_isKnown(key, ctx)) {
          drop = true;
        } else if (!ctx.vars.containsKey(key) &&
            (_units.containsKey(key) ||
                _currencyCodes.contains(key.toUpperCase()))) {
          drop = !_unitContext(tokens, i);
        }
      }
      (drop ? removed : kept).add(t);
    }
    if (removed.isEmpty || kept.isEmpty) return null;

    final _Value? v = _attempt(kept, ctx);
    if (v == null) return null;
    // "NVDA on June 1, 2018" is a stock query, not a date.
    if (v.date != null &&
        removed.any((t) => RegExp(r'^[A-Z]{3,5}$').hasMatch(t.text))) {
      return null;
    }
    final bool rich =
        v.unit != null ||
        v.currency != null ||
        v.perUnit != null ||
        v.date != null ||
        v.isPercent;
    // "Buy 2 apples" or "Room 101" must not produce a result.
    if (!rich && kept.length < 3) return null;
    return v;
  }

  /// A unit/currency word is meaningful right after a number, "/", "per", "in"…
  static bool _unitContext(List<_Token> tokens, int i) {
    if (i == 0) return false;
    final _Token prev = tokens[i - 1];
    if (prev.type == _T.number) return true;
    if (prev.type == _T.op && prev.text == '/') return true;
    return prev.type == _T.ident &&
        const {'per', 'in', 'to', 'into'}.contains(prev.text.toLowerCase());
  }

  static bool _isKnown(String key, _Ctx ctx) =>
      ctx.vars.containsKey(key) || isKeyword(key) || _lineRefRe.hasMatch(key);

  static _Value? _attempt(List<_Token> tokens, _Ctx ctx) {
    try {
      return _Parser(tokens, ctx).parse();
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------ arithmetic

  static String _signature(_Value v) =>
      '${v.currency}|${v.unit?.dim}|${v.perUnit?.name}|${v.isPercent}';

  /// Adds up compatible values (nearest first). Dates and values whose kind
  /// differs from the nearest one (other currency, other unit) are skipped.
  static (_Value, int) _sumOf(List<_Value> nearestFirst) {
    final List<_Value> candidates = nearestFirst
        .where((v) => v.date == null)
        .toList();
    if (candidates.isEmpty) throw const FormatException('nothing to add up');
    final String sig = _signature(candidates.first);
    final List<_Value> same = candidates
        .where((v) => _signature(v) == sig)
        .toList();
    _Value total = same.first;
    for (final _Value v in same.skip(1)) {
      total = _add(total, v, true);
    }
    return (total, same.length);
  }

  static _Value _dateValue(DateTime d) =>
      _Value(d.millisecondsSinceEpoch / 86400000, date: d);

  static _Value _add(_Value a, _Value b, bool plus) {
    final double sign = plus ? 1 : -1;
    if (a.date != null) return _dateShift(a, b, sign);
    if (b.date != null) {
      if (!plus) throw const FormatException('cannot subtract a date');
      return _dateShift(b, a, 1);
    }
    if (b.isPercent && !a.isPercent) {
      // 100 + 20% -> 120
      return a.copy(n: a.n * (1 + sign * b.n));
    }
    double bn = b.n;
    if (a.unit != null && b.unit != null) {
      if (a.unit!.dim != b.unit!.dim) throw const FormatException('units');
      bn = b.n * b.unit!.factor / a.unit!.factor;
    }
    return _Value(
      a.n + sign * bn,
      isPercent: a.isPercent && b.isPercent,
      currency: a.currency ?? b.currency,
      unit: a.unit ?? b.unit,
      label: a.unit != null ? a.label : b.label,
      perUnit: a.perUnit ?? b.perUnit,
    );
  }

  static _Value _dateShift(_Value d, _Value other, double sign) {
    final DateTime dt = d.date!;
    if (other.date != null) {
      if (sign > 0) throw const FormatException('cannot add dates');
      final double days = dt.difference(other.date!).inSeconds / 86400;
      return _Value(days, unit: _day, label: 'days');
    }
    final _Unit? u = other.unit;
    if (u != null && u.dim != 'time') throw const FormatException('units');

    final DateTime shifted;
    if (u == null) {
      shifted = dt.add(Duration(seconds: (sign * other.n * 86400).round()));
    } else if (u.name == 'month' || u.name == 'year') {
      final int months = (sign * other.n * (u.name == 'year' ? 12 : 1)).round();
      shifted = DateTime.utc(dt.year, dt.month + months, dt.day);
    } else {
      shifted = dt.add(Duration(seconds: (sign * other.n * u.factor).round()));
    }
    return _dateValue(shifted);
  }

  static _Value _mul(_Value a, _Value b) {
    if (a.date != null || b.date != null) {
      throw const FormatException('cannot multiply dates');
    }
    // rate x quantity: $85/hr x 8 hrs -> $680
    if (a.perUnit != null && b.unit != null && b.perUnit == null) {
      if (a.perUnit!.dim != b.unit!.dim) throw const FormatException('units');
      return _Value(
        a.n * b.n * b.unit!.factor / a.perUnit!.factor,
        currency: a.currency ?? b.currency,
      );
    }
    if (b.perUnit != null && a.unit != null && a.perUnit == null) {
      return _mul(b, a);
    }
    if (a.unit != null && b.unit != null) {
      throw const FormatException('unsupported unit product');
    }
    // "$65 x 4 days" -> $260 (the unit just counts, so it is dropped).
    final bool aMoney = a.currency != null && a.unit == null;
    final bool bMoney = b.currency != null && b.unit == null;
    _Unit? unit;
    String? label;
    if (a.unit != null && !bMoney) {
      unit = a.unit;
      label = a.label;
    } else if (b.unit != null && !aMoney) {
      unit = b.unit;
      label = b.label;
    }
    return _Value(
      a.n * b.n,
      currency: a.currency ?? b.currency,
      unit: unit,
      label: label,
      perUnit: a.perUnit ?? b.perUnit,
    );
  }

  static _Value _div(_Value a, _Value b) {
    if (a.date != null || b.date != null) {
      throw const FormatException('cannot divide dates');
    }
    if (b.n == 0) throw const FormatException('division by zero');
    if (a.unit != null && b.unit != null) {
      if (a.unit!.dim != b.unit!.dim) throw const FormatException('units');
      return _Value(a.n / (b.n * b.unit!.factor / a.unit!.factor));
    }
    // "$85 / hr" or "$680 / 8 hrs" -> a rate ($85/hr)
    if (b.unit != null && a.unit == null && a.perUnit == null) {
      return _Value(
        a.n / b.n,
        currency: a.currency ?? b.currency,
        perUnit: b.unit,
      );
    }
    if (a.currency != null && b.currency != null) return _Value(a.n / b.n);
    return _Value(
      a.n / b.n,
      currency: a.currency ?? b.currency,
      unit: a.unit,
      label: a.label,
      perUnit: a.perUnit,
    );
  }

  static _Value _convert(_Value v, String target) {
    final String key = target.toLowerCase();
    final _Unit? unit = _units[key];
    if (unit != null && v.unit != null) {
      if (v.unit!.dim != unit.dim) throw const FormatException('units');
      return _Value(v.n * v.unit!.factor / unit.factor, unit: unit, label: key);
    }
    final String code = target.toUpperCase();
    if (_currencyCodes.contains(code) && v.currency != null) {
      final String from = _symbolCodes[v.currency!] ?? v.currency!.trim();
      double rate(String c) => c == 'USD'
          ? 1
          : (CalQRates.perUsd[c] ?? (throw const FormatException('no rate')));
      return _Value(v.n / rate(from) * rate(code), currency: _symbolOf(code));
    }
    throw const FormatException('cannot convert');
  }

  // ---------------------------------------------------------------- tokens

  static final RegExp _thousandsRe = RegExp(
    r'\d{1,3}(?:,\d{3})+(?:\.\d+)?(?!\d)',
  );
  static final RegExp _numRe = RegExp(r'\d+(?:\.\d+)?|\.\d+');
  static final RegExp _suffixRe = RegExp(r'[kKmMbB](?![A-Za-z0-9_])');
  static final RegExp _identRe = RegExp(r'[A-Za-z_][A-Za-z0-9_]*');
  static const String _currencyChars = r'$€£¥₱₹';

  static bool _isWordChar(String c) => RegExp(r'\w').hasMatch(c);

  static List<_Token> _tokenize(String s, _Ctx ctx) {
    final List<_Token> tokens = [];
    final String lower = s.toLowerCase();
    // Multi-word variable names ("daily snack cost"), longest first.
    final List<String> multiWord =
        ctx.vars.keys.where((k) => k.contains(' ')).toList()
          ..sort((a, b) => b.length - a.length);

    int i = 0;
    while (i < s.length) {
      final String ch = s[i];
      if (ch.trim().isEmpty) {
        i++;
        continue;
      }

      final Match? numMatch =
          _thousandsRe.matchAsPrefix(s, i) ?? _numRe.matchAsPrefix(s, i);
      if (numMatch != null) {
        double v = double.parse(numMatch[0]!.replaceAll(',', ''));
        i = numMatch.end;
        final Match? suffix = _suffixRe.matchAsPrefix(s, i);
        if (suffix != null) {
          v *= switch (suffix[0]!.toLowerCase()) {
            'k' => 1e3,
            'm' => 1e6,
            _ => 1e9,
          };
          i = suffix.end;
        }
        tokens.add(_Token(_T.number, numMatch[0]!, v));
        continue;
      }

      bool matchedName = false;
      for (final String name in multiWord) {
        final int end = i + name.length;
        if (lower.startsWith(name, i) &&
            (end >= s.length || !_isWordChar(s[end]))) {
          tokens.add(_Token(_T.ident, name));
          i = end;
          matchedName = true;
          break;
        }
      }
      if (matchedName) continue;

      final Match? ident = _identRe.matchAsPrefix(s, i);
      if (ident != null) {
        tokens.add(_Token(_T.ident, ident[0]!));
        i = ident.end;
        continue;
      }

      switch (ch) {
        case '+' || '-' || '*' || '/' || '^':
          tokens.add(_Token(_T.op, ch));
        case '−' || '–' || '—':
          tokens.add(const _Token(_T.op, '-'));
        case '×':
          tokens.add(const _Token(_T.op, '*'));
        case '÷':
          tokens.add(const _Token(_T.op, '/'));
        case '(':
          tokens.add(const _Token(_T.lparen, '('));
        case ')':
          tokens.add(const _Token(_T.rparen, ')'));
        case ',':
          tokens.add(const _Token(_T.comma, ','));
        case '%':
          tokens.add(const _Token(_T.percent, '%'));
        default:
          if (_currencyChars.contains(ch)) {
            tokens.add(_Token(_T.currency, ch));
          } else {
            throw FormatException('unexpected "$ch"');
          }
      }
      i++;
    }
    return tokens;
  }
}

// ------------------------------------------------------------------- model

enum _T { number, ident, op, lparen, rparen, comma, percent, currency }

class _Token {
  const _Token(this.type, this.text, [this.value = 0]);

  final _T type;
  final String text;
  final double value;
}

class _Value {
  const _Value(
    this.n, {
    this.isPercent = false,
    this.currency,
    this.unit,
    this.label,
    this.perUnit,
    this.date,
  });

  final double n;
  final bool isPercent;

  /// Currency prefix, e.g. `$`, `€`, or `CHF `.
  final String? currency;
  final _Unit? unit;

  /// The unit word as typed (`nights`, `km`), shown after the number.
  final String? label;

  /// Denominator of a rate (`$85/hr` -> hr).
  final _Unit? perUnit;
  final DateTime? date;

  _Value copy({double? n, bool? isPercent, String? currency}) => _Value(
    n ?? this.n,
    isPercent: isPercent ?? this.isPercent,
    currency: currency ?? this.currency,
    unit: unit,
    label: label,
    perUnit: perUnit,
    date: n == null ? date : null,
  );

  String get display {
    if (date != null) return CalQFormat.date(date!);
    if (isPercent) return '${CalQFormat.number(n * 100)}%';
    String s = CalQFormat.number(n);
    String prefix = '';
    if (currency != null) {
      if (s.startsWith('-')) {
        prefix = '-';
        s = s.substring(1);
      }
      prefix += currency!;
    }
    String out = '$prefix$s';
    if (unit != null) out = '$out ${label ?? unit!.name}';
    if (perUnit != null) out = '$out/${perUnit!.name}';
    return out;
  }
}

/// State of the document above the line currently being evaluated.
class _Ctx {
  final Map<String, _Value> vars = {};
  final Map<String, List<_Value>> tags = {};
  final List<CalQLineKind> kinds = [];
  final List<_Value?> values = [];

  _Value? get prev {
    for (int i = values.length - 1; i >= 0; i--) {
      final _Value? v = values[i];
      if (v != null) return v;
    }
    return null;
  }

  /// Values above (nearest first), up to the nearest blank line or heading.
  List<_Value> get block {
    final List<_Value> out = [];
    for (int i = values.length - 1; i >= 0; i--) {
      final CalQLineKind k = kinds[i];
      if (k == CalQLineKind.blank || k == CalQLineKind.heading) break;
      final _Value? v = values[i];
      if (v != null) out.add(v);
    }
    return out;
  }
}

// ------------------------------------------------------------------ parser

class _Parser {
  _Parser(this.tokens, this.ctx);

  final List<_Token> tokens;
  final _Ctx ctx;
  int _pos = 0;

  _Token? get _peek => _pos < tokens.length ? tokens[_pos] : null;

  bool _isOp(String op) => _peek?.type == _T.op && _peek!.text == op;

  bool _isWord(String w) =>
      _peek?.type == _T.ident && _peek!.text.toLowerCase() == w;

  void _expect(_T type) {
    if (_peek?.type != type) throw const FormatException('unexpected token');
    _pos++;
  }

  void _consumePercentWord() {
    if (_peek?.type == _T.percent || _isWord('percent')) {
      _pos++;
    } else {
      throw const FormatException('expected %');
    }
  }

  _Value parse() {
    _Value v = _additive();

    if (_isWord('in') || _isWord('to') || _isWord('into')) {
      final bool isTo = _isWord('to');
      if (_pos + 2 == tokens.length && tokens[_pos + 1].type == _T.ident) {
        // "5 km in mi", "$100 in EUR"
        v = CalQEvaluator._convert(v, tokens[_pos + 1].text);
        _pos += 2;
      } else if (isTo) {
        // "$42,000 to $48,300 as %" -> percentage change
        _pos++;
        final _Value target = _additive();
        if (!_isWord('as')) throw const FormatException('expected "as %"');
        _pos++;
        _consumePercentWord();
        if (v.n == 0) throw const FormatException('division by zero');
        v = _Value((target.n - v.n) / v.n, isPercent: true);
      } else {
        throw const FormatException('unexpected "in"');
      }
    } else if (_isWord('as')) {
      // "0.15 as %" -> 15%
      _pos++;
      _consumePercentWord();
      v = v.copy(isPercent: true);
    }

    if (_pos != tokens.length) throw const FormatException('trailing tokens');
    if (!v.n.isFinite) throw const FormatException('not finite');
    return v;
  }

  _Value _additive() {
    _Value left = _term();
    while (_isOp('+') || _isOp('-')) {
      final bool plus = tokens[_pos++].text == '+';
      left = CalQEvaluator._add(left, _term(), plus);
    }
    return left;
  }

  _Value _term() {
    _Value left = _unary();
    while (true) {
      if (_isOp('*')) {
        _pos++;
        left = CalQEvaluator._mul(left, _unary());
      } else if (_isOp('/') || _isWord('per')) {
        _pos++;
        left = CalQEvaluator._div(left, _unary());
      } else if (_isWord('of')) {
        _pos++;
        final _Value right = _unary();
        left = right.copy(n: left.n * right.n, isPercent: false);
      } else if (_isWord('mod')) {
        _pos++;
        final _Value right = _unary();
        if (right.n == 0) throw const FormatException('mod by zero');
        left = left.copy(n: left.n % right.n);
      } else {
        return left;
      }
    }
  }

  _Value _unary() {
    if (_isOp('-')) {
      _pos++;
      final _Value v = _unary();
      if (v.date != null) throw const FormatException('negative date');
      return v.copy(n: -v.n);
    }
    if (_isOp('+')) {
      _pos++;
      return _unary();
    }
    if (_peek?.type == _T.currency) {
      final String symbol = tokens[_pos++].text;
      final _Value v = _unary();
      return v.copy(currency: v.currency ?? symbol);
    }
    return _power();
  }

  _Value _power() {
    final _Value base = _postfix();
    if (_isOp('^')) {
      _pos++;
      final _Value exp = _unary();
      final double r = math.pow(base.n, exp.n).toDouble();
      if (!r.isFinite) throw const FormatException('not finite');
      return base.copy(n: r);
    }
    return base;
  }

  _Value _postfix() {
    _Value v = _primary();
    while (_peek?.type == _T.percent) {
      _pos++;
      v = v.copy(n: v.n / 100, isPercent: true);
    }
    return v;
  }

  _Value _primary() {
    final _Token? t = _peek;
    if (t == null) throw const FormatException('unexpected end');
    switch (t.type) {
      case _T.number:
        {
          final _Value? date = _tryDate();
          if (date != null) return date;
          _pos++;
          // "8 hrs", "5 km", "1 EUR": a unit or currency code after a number.
          final _Token? next = _peek;
          if (next != null && next.type == _T.ident) {
            final String key = next.text.toLowerCase();
            final bool isCall =
                _pos + 1 < tokens.length && tokens[_pos + 1].type == _T.lparen;
            if (!isCall && !ctx.vars.containsKey(key)) {
              final _Unit? unit = _units[key];
              if (unit != null) {
                _pos++;
                return _Value(t.value, unit: unit, label: key);
              }
              final String code = key.toUpperCase();
              if (_currencyCodes.contains(code)) {
                _pos++;
                return _Value(t.value, currency: _symbolOf(code));
              }
            }
          }
          return _Value(t.value);
        }
      case _T.lparen:
        {
          _pos++;
          final _Value v = _additive();
          _expect(_T.rparen);
          return v;
        }
      case _T.ident:
        {
          final _Value? date = _tryDate();
          if (date != null) return date;
          _pos++;
          return _identifier(t.text);
        }
      default:
        throw FormatException('unexpected "${t.text}"');
    }
  }

  // ----------------------------------------------------------------- dates

  int? _intAt(int i) {
    if (i >= tokens.length || tokens[i].type != _T.number) return null;
    final double v = tokens[i].value;
    return v == v.roundToDouble() ? v.toInt() : null;
  }

  int? _monthAt(int i) {
    if (i >= tokens.length || tokens[i].type != _T.ident) return null;
    final String key = tokens[i].text.toLowerCase();
    if (ctx.vars.containsKey(key)) return null;
    return _months[key];
  }

  /// "May 5", "August 10", "June 1, 2018", "4 Jan 1999".
  _Value? _tryDate() {
    int p = _pos;
    final int? month;
    final int? day;
    if (_monthAt(p) != null) {
      month = _monthAt(p);
      day = _intAt(p + 1);
      p += 2;
    } else if (_intAt(p) != null && _monthAt(p + 1) != null) {
      day = _intAt(p);
      month = _monthAt(p + 1);
      p += 2;
    } else {
      return null;
    }
    if (month == null || day == null || day < 1 || day > 31) return null;

    int q = p;
    if (q < tokens.length && tokens[q].type == _T.comma) q++;
    int year = DateTime.now().year;
    final int? y = _intAt(q);
    if (y != null && y >= 1000 && y <= 9999) {
      year = y;
      p = q + 1;
    }

    final DateTime dt = DateTime.utc(year, month, day);
    if (dt.month != month || dt.day != day) return null; // e.g. Feb 30
    _pos = p;
    return CalQEvaluator._dateValue(dt);
  }

  DateTime _today() {
    final DateTime n = DateTime.now();
    return DateTime.utc(n.year, n.month, n.day);
  }

  // ------------------------------------------------------------ identifiers

  _Value _identifier(String name) {
    final String key = name.toLowerCase();

    if (_peek?.type == _T.lparen) {
      _pos++;
      final List<_Value> args = [];
      if (_peek?.type != _T.rparen) {
        args.add(_additive());
        while (_peek?.type == _T.comma) {
          _pos++;
          args.add(_additive());
        }
      }
      _expect(_T.rparen);
      return _call(key, args);
    }

    final _Value? variable = ctx.vars[key];
    if (variable != null) return variable;

    switch (key) {
      case 'pi':
        return const _Value(math.pi);
      case 'e':
        return const _Value(math.e);
      case 'prev' || 'ans':
        return ctx.prev ?? (throw const FormatException('no previous result'));
      case 'today' || 'now':
        return CalQEvaluator._dateValue(_today());
      case 'tomorrow':
        return CalQEvaluator._dateValue(_today().add(const Duration(days: 1)));
      case 'yesterday':
        return CalQEvaluator._dateValue(
          _today().subtract(const Duration(days: 1)),
        );
      case 'sum' || 'total' || 'avg' || 'average':
        {
          final (_Value total, int count) = CalQEvaluator._sumOf(ctx.block);
          if (key.startsWith('a')) {
            return CalQEvaluator._div(total, _Value(count.toDouble()));
          }
          return total;
        }
    }

    final RegExpMatch? ref = RegExp(r'^line(\d+)$').firstMatch(key);
    if (ref != null) {
      final int index = int.parse(ref[1]!) - 1;
      if (index >= 0 && index < ctx.values.length) {
        final _Value? v = ctx.values[index];
        if (v != null) return v;
      }
    }

    // A bare unit ("hr" in "$85/hr", "month" in "per month").
    final _Unit? unit = _units[key];
    if (unit != null) return _Value(1, unit: unit, label: key);

    throw FormatException('unknown name "$name"');
  }

  _Value _call(String name, List<_Value> args) {
    double arg(int i) => args[i].n;
    void expect(int count) {
      if (args.length != count) {
        throw FormatException('$name needs $count args');
      }
    }

    final double result;
    switch (name) {
      case 'sqrt':
        expect(1);
        result = math.sqrt(arg(0));
      case 'abs':
        expect(1);
        result = arg(0).abs();
      case 'floor':
        expect(1);
        result = arg(0).floorToDouble();
      case 'ceil':
        expect(1);
        result = arg(0).ceilToDouble();
      case 'round':
        if (args.length == 2) {
          final double f = math.pow(10, arg(1)).toDouble();
          result = (arg(0) * f).roundToDouble() / f;
        } else {
          expect(1);
          result = arg(0).roundToDouble();
        }
      case 'ln':
        expect(1);
        result = math.log(arg(0));
      case 'log':
        expect(1);
        result = math.log(arg(0)) / math.ln10;
      case 'exp':
        expect(1);
        result = math.exp(arg(0));
      case 'sin':
        expect(1);
        result = math.sin(arg(0));
      case 'cos':
        expect(1);
        result = math.cos(arg(0));
      case 'tan':
        expect(1);
        result = math.tan(arg(0));
      case 'asin':
        expect(1);
        result = math.asin(arg(0));
      case 'acos':
        expect(1);
        result = math.acos(arg(0));
      case 'atan':
        expect(1);
        result = math.atan(arg(0));
      case 'pow':
        expect(2);
        result = math.pow(arg(0), arg(1)).toDouble();
      case 'min' || 'max':
        if (args.isEmpty) throw FormatException('$name needs arguments');
        result = args
            .map((v) => v.n)
            .reduce((a, b) => name == 'min' ? math.min(a, b) : math.max(a, b));
      default:
        throw FormatException('unknown function "$name"');
    }
    if (!result.isFinite) throw const FormatException('not finite');
    if (args.isEmpty) return _Value(result);
    return args.first.copy(n: result, isPercent: false);
  }
}
