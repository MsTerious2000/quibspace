import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/utils/date_time_util.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/repositories/calqnote_repository.dart';
import 'package:quibspace/screens/tools/calqnote/calqnote_controller.dart';
import 'package:quibspace/screens/tools/calqnote/calqnote_x.dart';

/// Entry screen of the CalQNote tool: the list of the user's notes.
class CalQNoteScreen extends ConsumerWidget {
  const CalQNoteScreen({super.key});

  Future<void> _create(
    BuildContext context,
    WidgetRef ref, {
    String content = '',
  }) async {
    final String id = await ref
        .read(calqNoteRepositoryProvider)
        .create(content: content);
    if (context.mounted) context.push('/calqnote/$id');
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    CalQNote note,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete note?'),
        content: Text(
          'Delete "${note.title}"? You can undo this from the snackbar.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final CalQNoteRepository repo = ref.read(calqNoteRepositoryProvider);
    await repo.softDelete(note.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Note deleted'),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repo.restore(note.id),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<List<CalQNote>> notes = ref.watch(calQNotesProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: TitleRichText(
          icon: Icons.calculate_rounded,
          segments: [
            TitleSegment.foreground('Cal'),
            TitleSegment.cyan('Q'),
            TitleSegment.foreground('Note'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'New note',
        onPressed: () => _create(context, ref),
        child: const Icon(Icons.add_rounded),
      ),
      body: notes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('Could not load notes. Please try again.'),
        ),
        data: (list) {
          if (list.isEmpty) {
            return _EmptyState(
              onCreate: () => _create(context, ref),
              onExample: () => _create(context, ref, content: kCalQSampleNote),
            );
          }
          return ListView.separated(
            // Bottom padding keeps the last note clear of the FAB.
            padding: const EdgeInsets.fromLTRB(15, 15, 15, 88),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, index) {
              final CalQNote note = list[index];
              return _NoteTile(
                note: note,
                onTap: () => context.push('/calqnote/${note.id}'),
                onDelete: () => _delete(context, ref, note),
              );
            },
          );
        },
      ),
    );
  }
}

class _NoteTile extends StatelessWidget {
  const _NoteTile({
    required this.note,
    required this.onTap,
    required this.onDelete,
  });

  final CalQNote note;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  String buildSubtitle(CalQNote calqnote) {
    final createdAt = calqnote.createdAt;
    final updatedAt = calqnote.updatedAt;

    final wasUpdated = !updatedAt.isAtSameMomentAs(createdAt);
    final timestamp = wasUpdated
        ? 'Updated ${formatTimestamp(updatedAt)}'
        : 'Created ${formatTimestamp(createdAt)}';

    return timestamp;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        title: Text(note.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(buildSubtitle(note)),
        trailing: IconButton(
          tooltip: 'Delete',
          icon: Icon(
            Icons.delete_outline_rounded,
            color: scheme.onSurfaceVariant,
          ),
          onPressed: onDelete,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate, required this.onExample});

  final VoidCallback onCreate;
  final VoidCallback onExample;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.calculate_rounded,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text('No notes yet', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(
              'Write math next to your notes, and results appear instantly.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onCreate, child: const Text('New note')),
            const SizedBox(height: 4),
            TextButton(
              onPressed: onExample,
              child: const Text('Try an example'),
            ),
          ],
        ),
      ),
    );
  }
}
