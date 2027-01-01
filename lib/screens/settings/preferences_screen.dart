import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/theme_mode_provider.dart';
import 'package:quibspace/core/utils/context_extensions.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text('Preferences')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Appearance', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          const _ThemeModeSetting(),
        ],
      ),
    );
  }
}

class _ThemeModeSetting extends ConsumerWidget {
  const _ThemeModeSetting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final themeModeState = ref.watch(themeModeProvider);
    final themeMode = themeModeState.asData?.value ?? ThemeMode.system;
    final isEnabled = !(themeModeState.isLoading && !themeModeState.hasValue);

    Future<void> onSelected(ThemeMode? mode) async {
      if (mode != null) await _saveThemeMode(context, ref, mode);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Theme', style: textTheme.bodyLarge),
        if (themeModeState.hasError)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Select a mode to replace the saved preference.',
              style: textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 4),
        RadioGroup<ThemeMode>(
          groupValue: themeMode,
          onChanged: onSelected,
          child: Column(
            children: [
              _ThemeOption('System', ThemeMode.system, isEnabled, onSelected),
              _ThemeOption('Light', ThemeMode.light, isEnabled, onSelected),
              _ThemeOption('Dark', ThemeMode.dark, isEnabled, onSelected),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _saveThemeMode(
    BuildContext context,
    WidgetRef ref,
    ThemeMode mode,
  ) async {
    try {
      // ThemeModeNotifier.setThemeMode already stamps sync metadata.
      await ref.read(themeModeProvider.notifier).setThemeMode(mode);
    } catch (_) {
      if (context.mounted) {
        context.showAppSnackBar('Unable to save theme preference. Please try again.');
      }
    }
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption(this.label, this.mode, this.isEnabled, this.onSelected);

  final String label;
  final ThemeMode mode;
  final bool isEnabled;
  final ValueChanged<ThemeMode?> onSelected;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isEnabled ? () => onSelected(mode) : null,
      child: Row(
        children: [
          Radio<ThemeMode>(value: mode, enabled: isEnabled),
          const SizedBox(width: 4),
          Text(label),
        ],
      ),
    );
  }
}
