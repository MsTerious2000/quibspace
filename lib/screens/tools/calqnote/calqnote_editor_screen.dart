import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/title_rich_text.dart';
import 'package:quibspace/data/repositories/calqnote_repository.dart';
import 'package:quibspace/screens/tools/calqnote/calqnote_editor.dart';

import 'calqnote_controller.dart';
import 'calqnote_help_sheet.dart';
import 'calqnote_toolbar.dart';

enum _MenuAction { copyAll, clear, delete }

/// Edits one note. Changes are saved automatically (debounced), when the app
/// goes to the background, and when leaving the screen.
class CalQNoteEditorScreen extends ConsumerStatefulWidget {
  const CalQNoteEditorScreen({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<CalQNoteEditorScreen> createState() =>
      _CalQNoteEditorScreenState();
}

class _CalQNoteEditorScreenState extends ConsumerState<CalQNoteEditorScreen>
    with WidgetsBindingObserver {
  static const Duration _saveDelay = Duration(milliseconds: 600);

  late final CalQNoteRepository _repo;
  CalQNoteController? _controller;
  Timer? _debounce;
  String _lastSaved = '';
  bool _notFound = false;
  bool _deleted = false;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(calqNoteRepositoryProvider);
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  String _formatNewNoteHeader(DateTime now) {
    final String mm = now.month.toString().padLeft(2, '0');
    final String dd = now.day.toString().padLeft(2, '0');
    final String yyyy = now.year.toString().padLeft(4, '0');

    final int hour12 = now.hour % 12 == 0 ? 12 : now.hour % 12;
    final String hh = hour12.toString().padLeft(2, '0');
    final String min = now.minute.toString().padLeft(2, '0');
    final String period = now.hour >= 12 ? 'PM' : 'AM';

    return '# CalQNote $mm/$dd/$yyyy $hh:$min $period\n';
  }

  Future<void> _load() async {
    final note = await _repo.getById(widget.noteId);
    if (!mounted) return;
    if (note == null) {
      setState(() => _notFound = true);
      return;
    }
    _lastSaved = note.content;

    final String initialText = note.content.isEmpty
        ? _formatNewNoteHeader(DateTime.now())
        : note.content;

    final CalQNoteController controller = CalQNoteController(
      initialText: initialText,
    )..addListener(_onChanged);
    setState(() => _controller = controller);

    if (note.content.isEmpty) {
      // Persist the initial header immediately so it's saved even on fast exit.
      await _flush();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.lines.last.focus.requestFocus();
      });
    }
  }

  void _onChanged() {
    _debounce?.cancel();
    _debounce = Timer(_saveDelay, _flush);
  }

  Future<void> _flush() async {
    _debounce?.cancel();
    final CalQNoteController? controller = _controller;
    if (controller == null || _deleted) return;
    final String content = controller.content;
    if (content == _lastSaved) return;
    _lastSaved = content;
    try {
      await _repo.saveContent(widget.noteId, content);
    } catch (e, st) {
      debugPrint('Failed to save CalQNote (${widget.noteId}): $e\n$st');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _flush();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _debounce?.cancel();
    final CalQNoteController? controller = _controller;
    if (controller != null) {
      if (!_deleted) {
        final String content = controller.content;
        if (content != _lastSaved) {
          unawaited(
            _repo.saveContent(widget.noteId, content).catchError((
              Object e,
              StackTrace st,
            ) {
              debugPrint(
                'Failed to save CalQNote on dispose (${widget.noteId}): $e\n$st',
              );
            }),
          );
        }
      }
      controller
        ..removeListener(_onChanged)
        ..dispose();
    }
    super.dispose();
  }

  Future<void> _onMenu(_MenuAction action) async {
    final CalQNoteController controller = _controller!;
    switch (action) {
      case _MenuAction.copyAll:
        await Clipboard.setData(ClipboardData(text: controller.toPlainText()));
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text('Note copied'),
              duration: Duration(seconds: 1),
            ),
          );
      case _MenuAction.clear:
        if (await _confirm(
          'Clear note?',
          'This removes every line.',
          'Clear',
        )) {
          controller.clear();
          await _flush();
        }
      case _MenuAction.delete:
        if (await _confirm(
          'Delete note?',
          'You can undo this from the notes list.',
          'Delete',
        )) {
          _deleted = true;
          _debounce?.cancel();
          await _repo.softDelete(widget.noteId);
          if (mounted) context.pop();
        }
    }
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  PreferredSizeWidget _appBar({bool withActions = false}) {
    return AppBar(
      title: TitleRichText(
        icon: Icons.calculate_rounded,
        segments: [
          TitleSegment.foreground('Cal'),
          TitleSegment.cyan('Q'),
          TitleSegment.foreground('Note'),
        ],
      ),
      actions: withActions
          ? [
              IconButton(
                tooltip: 'Syntax help',
                icon: const Icon(Icons.help_outline_rounded),
                onPressed: () => showCalQHelpSheet(context),
              ),
              PopupMenuButton<_MenuAction>(
                onSelected: _onMenu,
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: _MenuAction.copyAll,
                    child: Text('Copy note'),
                  ),
                  PopupMenuItem(value: _MenuAction.clear, child: Text('Clear')),
                  PopupMenuItem(
                    value: _MenuAction.delete,
                    child: Text('Delete note'),
                  ),
                ],
              ),
            ]
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_notFound) {
      return Scaffold(
        appBar: _appBar(),
        body: const Center(child: Text('This note no longer exists.')),
      );
    }
    final CalQNoteController? controller = _controller;
    if (controller == null) {
      return Scaffold(
        appBar: _appBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _flush();
      },
      child: Scaffold(
        appBar: _appBar(withActions: true),
        body: Column(
          children: [
            Expanded(child: CalQEditor(controller: controller)),
            CalQToolbar(controller: controller),
          ],
        ),
      ),
    );
  }
}
