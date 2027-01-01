import 'package:quibspace/data/local/app_database.dart';

/// Display helpers: the first line is the note's title (like Apple Notes).
extension CalQNoteX on CalQNote {
  List<String> get _filledLines => content
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  /// First non-empty line, without a leading `#`.
  String get title {
    final List<String> lines = _filledLines;
    if (lines.isEmpty) return 'Untitled note';
    final String t = lines.first.replaceFirst(RegExp(r'^#+\s*'), '');
    return t.isEmpty ? 'Untitled note' : t;
  }

  /// The next couple of lines, for the list subtitle.
  String get preview => _filledLines
      .skip(1)
      .take(2)
      .map((l) => l.replaceFirst(RegExp(r'^#+\s*'), ''))
      .join(' · ');

  /// `14:05` for today, otherwise `Nov 24` (with the year if not this one).
  String get updatedLabel {
    const List<String> months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final DateTime now = DateTime.now();
    final DateTime d = updatedAt.toLocal();
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      final String hh = d.hour.toString().padLeft(2, '0');
      final String mm = d.minute.toString().padLeft(2, '0');
      return '$hh:$mm';
    }
    final String base = '${months[d.month - 1]} ${d.day}';
    return d.year == now.year ? base : '$base, ${d.year}';
  }
}
