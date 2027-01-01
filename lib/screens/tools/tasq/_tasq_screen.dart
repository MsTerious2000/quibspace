import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/utils/date_time_util.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/data/providers/tasqs_providers.dart';
import 'package:quibspace/data/repositories/tasqs_repository.dart';
import 'package:quibspace/screens/tools/tasq/tasq_dialog.dart';

class TasQScreen extends ConsumerStatefulWidget {
  const TasQScreen({super.key});

  @override
  ConsumerState<TasQScreen> createState() => _TasQScreenState();
}

class _TasQScreenState extends ConsumerState<TasQScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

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
    final tasqsAsync = ref.watch(tasqsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color indicatorColor = isDark
        ? AppColors.primaryDark
        : AppColors.primaryLight;
    final Color unselectedColor = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;

    String buildSubtitle(TasQWithItems tasq) {
      final meta = tasq.tasq;
      final createdAt = meta.createdAt;
      final updatedAt = meta.updatedAt;

      final wasUpdated = !updatedAt.isAtSameMomentAs(createdAt);
      final timestamp = wasUpdated
          ? 'Updated ${formatTimestamp(updatedAt)}'
          : 'Created ${formatTimestamp(createdAt)}';

      if (tasq.items.isEmpty) {
        return timestamp;
      }

      final completedCount = tasq.items
          .where((item) => item.isCompleted)
          .length;
      return '$completedCount/${tasq.items.length} completed · $timestamp';
    }

    return Scaffold(
      appBar: AppBar(
        title: TitleRichText(
          onAppBar: true,
          icon: Icons.checklist_rounded,
          segments: [TitleSegment.foreground('Tas'), TitleSegment.cyan('Q')],
        ),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: indicatorColor,
          indicatorWeight: 3,
          labelColor: indicatorColor,
          unselectedLabelColor: unselectedColor,
          labelStyle: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
          unselectedLabelStyle: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.pending_actions_rounded),
                  SizedBox(width: 8),
                  Text('PENDING'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.task_alt_rounded),
                  SizedBox(width: 8),
                  Text('COMPLETED'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: tasqsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Could not load your tasks. Please try again.'),
        ),
        data: (tasqs) {
          final pendingTasqs = tasqs
              .where(
                (tasq) =>
                    tasq.items.isEmpty ||
                    tasq.items.any((item) => !item.isCompleted),
              )
              .toList();
          final completedTasqs = tasqs
              .where(
                (tasq) =>
                    tasq.items.isNotEmpty &&
                    tasq.items.every((item) => item.isCompleted),
              )
              .toList();

          Widget buildList(List<TasQWithItems> items, String emptyMessage) {
            if (items.isEmpty) return Center(child: Text(emptyMessage));

            return ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final tasq = items[index];

                return Dismissible(
                  key: ValueKey(tasq.tasq.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: Theme.of(context).colorScheme.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: Icon(Icons.delete, color: Colors.white),
                  ),
                  onDismissed: (_) => ref
                      .read(tasqsRepositoryProvider)
                      .softDelete(tasq.tasq.id),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 3),
                    child: ExpansionTile(
                      dense: true,
                      title: Text(tasq.tasq.title),
                      subtitle: Text(buildSubtitle(tasq)),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () =>
                            showTasQDialog(context, ref, tasq: tasq),
                      ),
                      children: [
                        for (final item in tasq.items)
                          CheckboxListTile(
                            dense: true,
                            value: item.isCompleted,
                            onChanged: (value) => ref
                                .read(tasqsRepositoryProvider)
                                .updateItem(
                                  item.id,
                                  isCompleted: value ?? false,
                                ),
                            title: Text(
                              item.description,
                              style: item.isCompleted
                                  ? const TextStyle(
                                      decoration: TextDecoration.lineThrough,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              buildList(pendingTasqs, 'Nothing to do. Tap + to add one.'),
              buildList(completedTasqs, 'No completed TasQs yet.'),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showTasQDialog(context, ref),
        child: Icon(Icons.add),
      ),
    );
  }
}
