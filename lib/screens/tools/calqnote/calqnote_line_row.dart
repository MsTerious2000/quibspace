import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_typography.dart';

import 'calqnote_controller.dart';
import 'calqnote_text_controller.dart';

/// Flex split between the input column and the results column.
/// The editor draws the divider at `inputFlex / (inputFlex + resultFlex)`.
const int kCalQInputFlex = 5;
const int kCalQResultFlex = 3;

class CalQLineRow extends StatelessWidget {
  const CalQLineRow({super.key, required this.controller, required this.line});

  final CalQNoteController controller;
  final CalQLine line;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      controller.moveFocus(line, -1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      controller.moveFocus(line, 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextStyle inputStyle = AppTypography.mono(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: scheme.onSurface,
      height: 1.2,
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: kCalQInputFlex,
          child: Focus(
            canRequestFocus: false,
            skipTraversal: true,
            onKeyEvent: _onKey,
            child: TextField(
              controller: line.text,
              focusNode: line.focus,
              style: inputStyle,
              cursorColor: scheme.primary,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              textCapitalization: TextCapitalization.none,
              autocorrect: false,
              enableSuggestions: false,
              smartDashesType: SmartDashesType.disabled,
              smartQuotesType: SmartQuotesType.disabled,
              inputFormatters: const [CalQSelectionFormatter()],
              decoration: const InputDecoration(
                isDense: true,
                isCollapsed: true,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
              ),
              onChanged: (_) => controller.onLineChanged(line),
            ),
          ),
        ),
        Expanded(
          flex: kCalQResultFlex,
          child: _ResultCell(line: line),
        ),
      ],
    );
  }
}

class _ResultCell extends StatelessWidget {
  const _ResultCell({required this.line});

  final CalQLine line;

  void _copy(BuildContext context, String display) {
    final String value = display.replaceAll(',', '');
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $value'),
          duration: const Duration(seconds: 1),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final String? display = line.result.display;
    if (display == null) return const SizedBox.shrink();

    final ColorScheme scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _copy(context, display),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Align(
          alignment: Alignment.topRight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              display,
              maxLines: 1,
              style: AppTypography.mono(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
                height: 1.2,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
