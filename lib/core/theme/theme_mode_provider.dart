import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/constants/storage_keys.dart';
import 'package:quibspace/data/remote/sync_metadata.dart';
import 'package:shared_preferences/shared_preferences.dart';

final themeModeProvider = AsyncNotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

class ThemeModeNotifier extends AsyncNotifier<ThemeMode> {
  static const _preferenceKey = StorageKeys.themeMode;

  @override
  Future<ThemeMode> build() async {
    final preferences = await SharedPreferences.getInstance();
    final savedMode = preferences.getString(_preferenceKey);
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == savedMode,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(_preferenceKey, mode.name);
    if (!saved) {
      throw StateError('Unable to save the appearance preference.');
    }
    await markAppStateChanged(preferences);
    state = AsyncData(mode);
  }
}
