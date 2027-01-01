import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';

class GreetingConst {
  const GreetingConst._();

  static String _periodForHour(int hour) {
    if (hour >= 5 && hour < 12) return 'morning';
    if (hour == 12) return 'noon';
    if (hour > 12 && hour < 18) return 'afternoon';
    return 'evening';
  }

  static Widget getGreeting(String? username) {
    final period = _periodForHour(DateTime.now().hour);
    final cleanName = username?.trim() ?? '';
    final hasName = cleanName.isNotEmpty;

    return TitleRichText(
      fontSize: TitleFontSize.sm,
      letterSpacing: 1,
      segments: [
        TitleSegment.foreground('Good $period${hasName ? ',' : ''}'),
        if (hasName) TitleSegment.cyan(' $cleanName'),
      ],
    );
  }
}
