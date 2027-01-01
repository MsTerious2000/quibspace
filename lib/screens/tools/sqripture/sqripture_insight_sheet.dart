import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/ai/quib_ai_engine.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/theme/app_typography.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_controller.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_helpers.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

/// Opens the offline AI insight sheet for the currently selected verse(s).
Future<void> showSQriptureInsightSheet(
  BuildContext context,
  SQriptureController controller,
) {
  final BibleText? bibleText = controller.text;
  final BibleBook? book = controller.book;
  if (bibleText == null || book == null || controller.selectedVerses.isEmpty) {
    return Future<void>.value();
  }

  final List<int> sorted = controller.selectedVerses.toList()..sort();
  final List<String> chapterVerses = controller.verses;
  final String combinedText = [
    for (final i in sorted)
      if (i < chapterVerses.length) chapterVerses[i],
  ].join(' ');
  final String ref = referenceLabel(book.name, controller.chapterIndex, sorted);

  final SQriptureInsight insight = QuibAiEngine.analyze(
    bibleText: bibleText,
    bookIndex: controller.bookIndex,
    chapterIndex: controller.chapterIndex,
    sortedVerseIndices: sorted,
    reference: ref,
    combinedText: combinedText,
  );

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (BuildContext sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (BuildContext _, ScrollController scrollController) =>
          _SQriptureInsightBody(
            insight: insight,
            controller: controller,
            scrollController: scrollController,
          ),
    ),
  );
}

class _SQriptureInsightBody extends StatelessWidget {
  const _SQriptureInsightBody({
    required this.insight,
    required this.controller,
    required this.scrollController,
  });

  final SQriptureInsight insight;
  final SQriptureController controller;
  final ScrollController scrollController;

  Future<void> _copyInsight(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: insight.toShareText()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(insight.labels.copiedSnackbar),
          duration: const Duration(milliseconds: 1400),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;
    final Color primary = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final Color surface = isDark
        ? AppColors.surfaceDark
        : AppColors.surfaceLight;
    final Color border = isDark ? AppColors.borderDark : AppColors.borderLight;
    final Color fgSecondary = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        // Header
        Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: primary, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                insight.reference,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            IconButton(
              tooltip: insight.labels.copyTooltip,
              onPressed: () => _copyInsight(context),
              icon: const Icon(Icons.copy_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                insight.labels.badge,
                style: AppTypography.mono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: primary,
                ),
              ),
            ),
            if (controller.version != null) ...[
              const SizedBox(width: 8),
              Text(
                controller.version!.label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: fgSecondary,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),

        // Verse quote card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Text(
            '"${insight.verseText}"',
            style: theme.textTheme.bodyLarge?.copyWith(
              fontStyle: FontStyle.italic,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Detected themes
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final themeName in insight.themes)
              Chip(
                label: Text(themeName),
                visualDensity: VisualDensity.compact,
                side: BorderSide(color: primary.withValues(alpha: 0.35)),
              ),
          ],
        ),
        const SizedBox(height: 16),

        // Explanation
        _SectionTitle(
          label: insight.labels.explanationHeader,
          color: fgSecondary,
        ),
        const SizedBox(height: 6),
        Text(
          insight.explanation,
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        const SizedBox(height: 8),
        Text(
          insight.bookContext,
          style: theme.textTheme.bodySmall?.copyWith(
            color: fgSecondary,
            height: 1.45,
          ),
        ),

        // Word study
        if (insight.wordStudy.isNotEmpty) ...[
          const SizedBox(height: 18),
          _SectionTitle(
            label: insight.labels.wordStudyHeader,
            color: fgSecondary,
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              children: [
                for (int i = 0; i < insight.wordStudy.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: border),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 96,
                          child: Text(
                            insight.wordStudy[i].term,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            insight.wordStudy[i].note,
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],

        // Reflection questions
        const SizedBox(height: 18),
        _SectionTitle(
          label: insight.labels.reflectionHeader,
          color: fgSecondary,
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < insight.reflectionQuestions.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}.',
                  style: AppTypography.mono(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    insight.reflectionQuestions[i],
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
                  ),
                ),
              ],
            ),
          ),

        // Prayer starter
        const SizedBox(height: 10),
        _SectionTitle(
          label: insight.labels.prayerHeader,
          color: fgSecondary,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: primary.withValues(alpha: 0.25)),
          ),
          child: Text(
            insight.prayer,
            style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
          ),
        ),

        // Related verses (verified live from loaded translation)
        if (insight.relatedVerses.isNotEmpty) ...[
          const SizedBox(height: 18),
          _SectionTitle(
            label: insight.labels.relatedHeader,
            color: fgSecondary,
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(13),
              child: Column(
                children: [
                  for (int i = 0; i < insight.relatedVerses.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: border),
                    ListTile(
                      dense: true,
                      tileColor: Colors.transparent,
                      shape: const RoundedRectangleBorder(),
                      title: Text(
                        '${insight.relatedVerses[i].bookName} '
                        '${insight.relatedVerses[i].chapter + 1}:'
                        '${insight.relatedVerses[i].verse + 1}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        insight.relatedVerses[i].text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_rounded,
                        size: 18,
                      ),
                      onTap: () {
                        final hit = insight.relatedVerses[i];
                        Navigator.of(context).pop();
                        controller.goTo(
                          hit.bookIndex,
                          hit.chapter,
                          verse: hit.verse,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTypography.mono(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.9,
        color: color,
      ),
    );
  }
}
