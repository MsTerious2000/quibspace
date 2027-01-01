import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';

// (example, description)
typedef _Entry = (String, String);

const List<(String, List<_Entry>)> _sections = [
  (
    'Basics',
    [
      ('12 + 3 * (4 - 1)', 'Standard operators: + - * / ^'),
      ('17 mod 5', 'Remainder'),
      ('5k  2.5M  1b', 'Suffixes for thousand, million, billion'),
      ('\$49.99 * 3', 'Currency symbols carry through: \$ € £ ₱ ¥ ₹'),
    ],
  ),
  (
    'Percentages',
    [
      ('100 + 20%', 'Adds 20% of 100 → 120'),
      ('100 - 15%', 'Subtracts 15% of 100 → 85'),
      ('15% of 80', '→ 12'),
    ],
  ),
  (
    'Variables & labels',
    [
      ('rent = 1100', 'Define a variable (single word)'),
      ('rent * 12', 'Use it on any line below'),
      ('Groceries: 420 + 85', 'Text before a colon is just a label'),
      ('monthly rent = \$2.5k', 'Variable names can have several words'),
      ('Lunch was \$55 + 25% tip', 'Words without meaning are ignored'),
    ],
  ),
  (
    'Dates, units & rates',
    [
      ('May 5 + 43 days', 'Date math; also today, tomorrow, "4 Jan 1999"'),
      ('Aug 20 - Aug 10', 'Difference between dates → 10 days'),
      ('8,849 m in ft', 'Convert length, mass, volume and time units'),
      ('\$85/hr × 8 hrs', 'Rates cancel their unit → \$680'),
      ('\$50 per day × 30 days', '"per" works like "/"'),
      ('\$3,740 in EUR', 'Needs exchange rates (CalQRates.perUsd)'),
      ('\$42k to \$48.3k as %', 'Percentage change → 15%'),
    ],
  ),
  (
    'Tags',
    [
      ('Hotel \$60 #jude', 'Tag a line with #name'),
      ('#jude total', 'Sum of every line tagged #jude above'),
    ],
  ),
  (
    'Totals & references',
    [
      ('sum  /  total', 'Add up the lines above (stops at a blank line or #)'),
      ('avg', 'Average of the lines above'),
      ('prev  /  ans', 'Previous result'),
      ('line3 * 2', 'Result of line 3'),
    ],
  ),
  (
    'Functions',
    [
      ('sqrt abs floor ceil', 'e.g. sqrt(144)'),
      ('round(3.14159, 2)', 'Optional decimal places'),
      ('min(1, 2)  max(1, 2)', 'Several arguments'),
      ('ln log exp pow', 'log is base 10'),
      ('sin cos tan asin acos atan', 'Radians; constants: pi, e'),
    ],
  ),
  (
    'Text',
    [
      ('# Heading', 'Heading, also ends a sum block'),
      ('// comment', 'Ignored; works at the end of a line too'),
      ('Tap a result', 'Copies it to the clipboard'),
    ],
  ),
];

Future<void> showCalQHelpSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) =>
          _HelpContent(scrollController: scrollController),
    ),
  );
}

class _HelpContent extends StatelessWidget {
  const _HelpContent({required this.scrollController});

  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text('CalQNote syntax', style: theme.textTheme.headlineSmall),
        const SizedBox(height: 4),
        Text(
          'Type math on any line, results appear on the right.',
          style: theme.textTheme.bodyMedium,
        ),
        for (final (title, entries) in _sections) ...[
          const SizedBox(height: 20),
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 6),
          for (final (example, description) in entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: Text(
                      example,
                      style: AppTypography.mono(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: Text(description, style: theme.textTheme.bodyLarge),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
