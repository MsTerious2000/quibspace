import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/data/providers/tasqs_providers.dart';
import 'package:quibspace/data/repositories/tasqs_repository.dart';

Future<void> showTasQDialog(
  BuildContext context,
  WidgetRef ref, {
  TasQWithItems? tasq,
}) {
  return showDialog(
    context: context,
    builder: (_) =>
        _TasQDialog(tasq: tasq, repository: ref.read(tasqsRepositoryProvider)),
  );
}

class _TasQDialog extends StatefulWidget {
  const _TasQDialog({required this.repository, this.tasq});

  final TasQsRepository repository;
  final TasQWithItems? tasq;

  @override
  State<_TasQDialog> createState() => _TasQDialogState();
}

class _TasQDialogState extends State<_TasQDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.tasq?.tasq.title ?? '',
  );
  late final List<TextEditingController> _itemControllers =
      widget.tasq?.items
          .map((item) => TextEditingController(text: item.description))
          .toList() ??
      [TextEditingController()];
  String? _titleError;
  String? _saveError;
  bool _isSaving = false;

  bool get _hasBlankItem =>
      _itemControllers.isNotEmpty && _itemControllers.last.text.trim().isEmpty;

  @override
  void initState() {
    super.initState();
    for (final controller in _itemControllers) {
      controller.addListener(_onItemChanged);
    }
  }

  void _onItemChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (final controller in _itemControllers) {
      controller.removeListener(_onItemChanged);
      controller.dispose();
    }
    super.dispose();
  }

  void _addItem() {
    if (_hasBlankItem) return;

    final controller = TextEditingController()..addListener(_onItemChanged);
    setState(() => _itemControllers.add(controller));
  }

  void _removeItem(int index) {
    final controller = _itemControllers.removeAt(index);
    controller.removeListener(_onItemChanged);
    controller.dispose();
    setState(() {});
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleError = 'Title is required');
      return;
    }

    setState(() {
      _titleError = null;
      _saveError = null;
      _isSaving = true;
    });

    try {
      await widget.repository.saveTasq(
        id: widget.tasq?.tasq.id,
        title: title,
        descriptions: _itemControllers
            .map((controller) => controller.text.trim())
            .where((description) => description.isNotEmpty)
            .toList(),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _saveError = error.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.tasq == null ? 'New TasQ' : 'Edit TasQ'),
      content: SizedBox(
        width: 420,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.6,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _titleController,
                  enabled: !_isSaving,
                  autofocus: true,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: 'Title',
                    errorText: _titleError,
                  ),
                ),
                const SizedBox(height: 8),
                for (var index = 0; index < _itemControllers.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: TextField(
                      controller: _itemControllers[index],
                      enabled: !_isSaving,
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'TasQ ${index + 1}',
                        suffixIcon: IconButton(
                          tooltip: 'Remove item',
                          onPressed: _isSaving
                              ? null
                              : () => _removeItem(index),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: (_isSaving || _hasBlankItem) ? null : _addItem,
                    icon: const Icon(Icons.add),
                    label: const Text('Add item'),
                  ),
                ),
                if (_saveError != null)
                  Text(
                    _saveError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
