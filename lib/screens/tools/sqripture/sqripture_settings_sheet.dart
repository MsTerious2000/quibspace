import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_verse_tile.dart';

Future<void> showReadingSettings(
  BuildContext context,
  SQriptureController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    builder: (BuildContext _) => SQriptureSettingsSheet(controller: controller),
  );
}

class SQriptureSettingsSheet extends StatelessWidget {
  const SQriptureSettingsSheet({super.key, required this.controller});

  final SQriptureController controller;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      child: ListenableBuilder(
        listenable: controller,
        builder: (BuildContext context, Widget? _) {
          final double clampedSize = controller.fontSize.clamp(
            SQriptureController.minFontSize,
            SQriptureController.maxFontSize,
          );
          final TextStyle style = verseTextStyle(
            context,
            fontSize: clampedSize,
            serif: controller.useSerif,
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Reading settings', style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text('Text size', style: theme.textTheme.titleMedium),
                    Text(
                      '${clampedSize.round()}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: <Widget>[
                    const Icon(Icons.text_fields_rounded, size: 16),
                    Expanded(
                      child: Slider(
                        min: SQriptureController.minFontSize,
                        max: SQriptureController.maxFontSize,
                        divisions: 10,
                        value: clampedSize,
                        label: clampedSize.round().toString(),
                        onChanged: controller.setFontSize,
                      ),
                    ),
                    const Icon(Icons.text_fields_rounded, size: 28),
                  ],
                ),
                const SizedBox(height: 8),
                Text('Font', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: const <ButtonSegment<bool>>[
                    ButtonSegment<bool>(value: false, label: Text('Sans')),
                    ButtonSegment<bool>(value: true, label: Text('Serif')),
                  ],
                  selected: <bool>{controller.useSerif},
                  onSelectionChanged: (Set<bool> s) =>
                      controller.setSerif(s.first),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text.rich(
                    buildVerseSpan(
                      number: 1,
                      text: 'The Lord is my shepherd; I shall not want.',
                      style: style,
                      numberColor: scheme.primary,
                    ),
                    style: style,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
