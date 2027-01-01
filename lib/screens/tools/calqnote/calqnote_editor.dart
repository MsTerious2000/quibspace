import 'package:material_ui/material_ui.dart';

import 'calqnote_controller.dart';
import 'calqnote_line_row.dart';

/// Scrollable list of note lines with a divider between the input column and
/// the results column.
class CalQEditor extends StatelessWidget {
  const CalQEditor({super.key, required this.controller});

  final CalQNoteController controller;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double dividerX =
            constraints.maxWidth *
            kCalQInputFlex /
            (kCalQInputFlex + kCalQResultFlex);

        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.only(top: 4),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 4,
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 0,
                      bottom: 0,
                      left: dividerX,
                      width: 1,
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: scheme.outlineVariant.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final line in controller.lines)
                          CalQLineRow(
                            key: ObjectKey(line),
                            controller: controller,
                            line: line,
                          ),
                        // Tapping the empty area below focuses the last line.
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: controller.focusEnd,
                          child: const SizedBox(height: 200),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
