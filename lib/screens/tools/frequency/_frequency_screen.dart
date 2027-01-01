import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/screens/tools/frequency/metronome_view.dart';
import 'package:quibspace/screens/tools/frequency/tuner_view.dart';

class FreQuencyScreen extends StatefulWidget {
  const FreQuencyScreen({super.key});

  @override
  State<FreQuencyScreen> createState() => _FreQuencyScreenState();
}

class _FreQuencyScreenState extends State<FreQuencyScreen>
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
    final Color primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.graphic_eq_rounded,
          segments: [
            TitleSegment.foreground('Fre'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('uency'),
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
                  Icon(Icons.tune_rounded),
                  SizedBox(width: 8),
                  Text('TUNER'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timer_rounded),
                  SizedBox(width: 8),
                  Text('METRONOME'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          TunerView(accentColor: primary),
          MetronomeView(accentColor: primary),
        ],
      ),
    );
  }
}
