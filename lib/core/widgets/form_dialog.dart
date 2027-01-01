import 'package:material_ui/material_ui.dart';

class DialogField {
  const DialogField({
    required this.key,
    required this.label,
    this.initialValue = '',
    this.isRequired = false,
    this.maxLength,
    this.maxLines = 1,
  });

  final String key;
  final String label;
  final String initialValue;
  final bool isRequired;
  final int? maxLength;
  final int maxLines;
}

Future<void> showFormDialog(
  BuildContext context, {
  required String title,
  required List<DialogField> fields,
  required Future<void> Function(Map<String, String> values) onSubmit,
  String submitLabel = 'Save',
}) {
  return showDialog(
    context: context,
    builder: (_) => FormDialog(
      title: title,
      fields: fields,
      onSubmit: onSubmit,
      submitLabel: submitLabel,
    ),
  );
}

class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.onSubmit,
    this.submitLabel = 'Save',
  });

  final String title;
  final List<DialogField> fields;
  final Future<void> Function(Map<String, String> values) onSubmit;
  final String submitLabel;

  @override
  State<FormDialog> createState() => _FormDialogState();
}

class _FormDialogState extends State<FormDialog> {
  late final Map<String, TextEditingController> _controllers = {
    for (final f in widget.fields)
      f.key: TextEditingController(text: f.initialValue),
  };

  final Map<String, String> _errors = {};
  String? _submitError;
  bool _isSaving = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    _errors.clear();
    for (final f in widget.fields) {
      if (f.isRequired && _controllers[f.key]!.text.trim().isEmpty) {
        _errors[f.key] = '${f.label} is required';
      }
    }
    if (_errors.isNotEmpty) {
      setState(() {});
      return;
    }

    setState(() {
      _isSaving = true;
      _submitError = null;
    });

    try {
      await widget.onSubmit({
        for (final e in _controllers.entries) e.key: e.value.text.trim(),
      });
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _submitError = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.fields.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _controllers[widget.fields[i].key],
                  enabled: !_isSaving,
                  autofocus: i == 0,
                  maxLength: widget.fields[i].maxLength,
                  maxLines: widget.fields[i].maxLines,
                  decoration: InputDecoration(
                    labelText: widget.fields[i].label,
                    errorText: _errors[widget.fields[i].key],
                  ),
                ),
              ),
            if (_submitError != null)
              Text(
                _submitError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _submit,
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }
}
