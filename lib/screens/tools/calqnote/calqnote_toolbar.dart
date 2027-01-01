import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';

import 'calqnote_controller.dart';

/// Row of quick-insert keys (operators and keywords) that phone keyboards
/// make awkward to reach.
class CalQToolbar extends StatelessWidget {
  const CalQToolbar({super.key, required this.controller});

  final CalQNoteController controller;

  // (label shown, text inserted)
  static const List<(String, String)> _operators = [
    ('+', '+'),
    ('−', '-'),
    ('×', '*'),
    ('÷', '/'),
    ('(', '('),
    (')', ')'),
    ('%', '%'),
    ('^', '^'),
    ('=', ' = '),
    ('₱', '₱'),
  ];

  static const List<(String, String)> _words = [
    ('sum', 'sum'),
    ('avg', 'avg'),
    ('prev', 'prev'),
    ('of', ' of '),
    ('sqrt', 'sqrt('),
  ];

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            children: [
              for (final (label, insert) in _operators)
                _KeyButton(
                  label: label,
                  onTap: () => controller.insertAtCursor(insert),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                child: VerticalDivider(width: 1, color: scheme.outlineVariant),
              ),
              for (final (label, insert) in _words)
                _KeyButton(
                  label: label,
                  isWord: true,
                  onTap: () => controller.insertAtCursor(insert),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KeyButton extends StatelessWidget {
  const _KeyButton({
    required this.label,
    required this.onTap,
    this.isWord = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isWord;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final BorderRadius radius = BorderRadius.circular(8);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
      child: Material(
        color: isWord
            ? scheme.tertiary.withValues(alpha: 0.14)
            : scheme.primary.withValues(alpha: 0.14),
        borderRadius: radius,
        child: InkWell(
          // Never steal focus from the line being edited.
          canRequestFocus: false,
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.center,
            child: Text(
              label,
              style: AppTypography.mono(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isWord ? scheme.tertiary : scheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
