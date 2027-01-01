import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/screens/tools/sqan/sqan_generator_tab.dart';
import 'package:quibspace/screens/tools/sqan/sqan_scanner_tab.dart';

class SQanScreen extends StatefulWidget {
  const SQanScreen({super.key});

  @override
  State<SQanScreen> createState() => _SQanScreenState();
}

class _SQanScreenState extends State<SQanScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.qr_code_scanner_rounded,
          segments: [
            TitleSegment.foreground('S'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('an'),
          ],
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: isDark
              ? AppColors.primaryDark
              : AppColors.primaryLight,
          indicatorWeight: 3,
          labelColor: isDark ? AppColors.primaryDark : AppColors.primaryLight,
          unselectedLabelColor: isDark
              ? AppColors.foregroundSecondaryDark
              : AppColors.foregroundSecondaryLight,
          labelStyle: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
          unselectedLabelStyle: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.qr_code_scanner_rounded),
                  SizedBox(width: 8),
                  Text('SCAN'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.qr_code_2_rounded),
                  SizedBox(width: 8),
                  Text('GENERATE'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          SQanScannerTab(),
          SQanGeneratorTab(),
        ],
      ),
    );
  }
}
