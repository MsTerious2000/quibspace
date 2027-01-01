import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/routes/app_routes.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/utils/context_extensions.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/data/recent_items.dart';

class ToolItem {
  final IconData icon;
  final String iconName;
  final String name;
  final Widget title;
  final String subtitle;
  final String? route;

  const ToolItem({
    required this.icon,
    required this.iconName,
    required this.name,
    required this.title,
    required this.subtitle,
    this.route,
  });
}

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final toolsList = [
      ToolItem(
        icon: Icons.calculate_rounded,
        iconName: 'calculate_rounded',
        name: 'CalQNote',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [
            TitleSegment.foreground('Cal'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('Note'),
          ],
        ),
        subtitle: 'Calculator x Notepad',
        route: AppRoutes.calqnote,
      ),
      ToolItem(
        icon: Icons.cloud_rounded,
        iconName: 'cloud_rounded',
        name: 'ForeQast',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [
            TitleSegment.foreground('Fore'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('ast'),
          ],
        ),
        subtitle: 'Weather Tool',
        route: AppRoutes.foreqast,
      ),
      ToolItem(
        icon: Icons.graphic_eq_rounded,
        iconName: 'graphic_eq_rounded',
        name: 'FreQuency',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [
            TitleSegment.foreground('Fre'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('uency'),
          ],
        ),
        subtitle: 'Tuner / Metronome',
        route: AppRoutes.frequency,
      ),
      ToolItem(
        icon: Icons.color_lens_rounded,
        iconName: 'color_lens_rounded',
        name: 'Qolor',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [TitleSegment.cyan('Q'), TitleSegment.foreground('olor')],
        ),
        subtitle: 'Color picker (HEX, RGB, HSV, HSL, OKLCH)',
        route: AppRoutes.qolor,
      ),
      ToolItem(
        icon: Icons.explore_rounded,
        iconName: 'explore_rounded',
        name: 'Qompass',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [TitleSegment.cyan('Q'), TitleSegment.foreground('ompass')],
        ),
        subtitle: 'Compass Tool',
        route: AppRoutes.qompass,
      ),
      ToolItem(
        icon: Icons.wifi_rounded,
        iconName: 'wifi_rounded',
        name: 'Qonnection',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('onnection'),
          ],
        ),
        subtitle: 'Internet Speed Tester',
        route: AppRoutes.qonnection,
      ),
      ToolItem(
        icon: Icons.swap_horiz_rounded,
        iconName: 'swap_horiz_rounded',
        name: 'Qonvert',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [TitleSegment.cyan('Q'), TitleSegment.foreground('onvert')],
        ),
        subtitle: 'Unit & Currency Converter',
        route: AppRoutes.qonvert,
      ),
      ToolItem(
        icon: Icons.qr_code_scanner_rounded,
        iconName: 'qr_code_scanner_rounded',
        name: 'SQan',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [
            TitleSegment.foreground('S'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('an'),
          ],
        ),
        subtitle: 'QR & Barcode Scanner/Generator',
        route: AppRoutes.sqan,
      ),
      ToolItem(
        icon: Icons.auto_stories_rounded,
        iconName: 'auto_stories_rounded',
        name: 'SQripture',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [
            TitleSegment.foreground('S'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('ripture'),
          ],
        ),
        subtitle: 'Multi-Version Holy Bible',
        route: AppRoutes.sqripture,
      ),
      ToolItem(
        icon: Icons.checklist_rounded,
        iconName: 'checklist_rounded',
        name: 'TasQ',
        title: TitleRichText(
          fontSize: TitleFontSize.sm,
          segments: [TitleSegment.foreground('Tas'), TitleSegment.cyan('Q')],
        ),
        subtitle: 'To-Do List',
        route: AppRoutes.tasq,
      ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.all(15),
      itemCount: toolsList.length,
      separatorBuilder: (_, _) => const SizedBox(height: 3),
      itemBuilder: (context, index) {
        final tool = toolsList[index];

        return ToolListTile(
          icon: tool.icon,
          title: tool.title,
          subtitle: tool.subtitle,
          route: tool.route,
          recentItem: tool.route == null
              ? null
              : RecentItem(
                  id: tool.route!,
                  type: RecentItemType.tool,
                  title: tool.name,
                  subtitle: tool.subtitle,
                  route: tool.route!,
                  iconName: tool.iconName,
                ),
        );
      },
    );
  }
}

class ToolListTile extends StatelessWidget {
  final IconData icon;
  final Widget title;
  final String subtitle;
  final String? route;
  final RecentItem? recentItem;

  const new({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.route,
    this.recentItem,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isDark = theme.brightness == Brightness.dark;

    return ListTile(
      leading: Icon(
        icon,
        color: isDark ? AppColors.primaryDark : AppColors.primaryLight,
      ),
      title: Opacity(opacity: route != null ? 1 : 0.5, child: title),
      subtitle: Text(
        subtitle,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: isDark
            ? AppColors.foregroundSecondaryDark
            : AppColors.foregroundSecondaryLight,
      ),
      onTap: route == null
          ? null
          : () async {
              try {
                if (recentItem != null) {
                  await RecentItems.instance.record(recentItem!);
                }
              } catch (_) {
                if (context.mounted) {
                  context.showAppSnackBar('Could not save recent item.');
                }
              }
              if (context.mounted) context.push(route!);
            },
      enabled: route != null,
      dense: true,
    );
  }
}
