import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter/widgets.dart';
import 'package:quibspace/data/repositories/game_save_repository.dart';

/// Adds "save game progress" (state + score + high score) to a game screen's
/// State.
///
/// Usage in the State class:
///  * `with GameSaveMixin<MyScreen>`
///  * implement [saveKey], [saveScore], [encodeSave] and [onSaveLoaded]
///  * call [loadSave] in `initState`, [scheduleSave] after state changes and
///    [disposeSaving] at the top of `dispose`.
mixin GameSaveMixin<T extends StatefulWidget> on State<T> {
  /// The game's id, e.g. `sudoku`. Used as the row id in `game_saves`.
  String get saveKey;

  /// Current score of the game in progress (0 if the game has no score).
  int get saveScore;

  /// Best score so far. Defaults to the current score; the repository keeps the
  /// max of this and the stored high score, so it never goes down.
  int get saveHighScore => saveScore;

  /// Snapshot of the current game as JSON-encodable data.
  Map<String, dynamic> encodeSave();

  /// Called once with the saved game (or null if there is none / it can't be
  /// read) and the stored all-time [highScore]. Restore the game, or start a
  /// fresh one.
  void onSaveLoaded(Map<String, dynamic>? data, int highScore);

  /// Optional hook invoked when the app moves away from [AppLifecycleState.resumed],
  /// right before [flushSave] runs.
  void onAppBackground() {}

  Timer? _saveTimer;
  bool _saveEnabled = false;
  bool _isSaving = false;
  bool _saveQueuedWhileBusy = false;
  _SaveLifecycleObserver? _lifecycleObserver;

  void _handleAppBackground() {
    if (!mounted || !_saveEnabled) return;
    onAppBackground();
    flushSave();
  }

  Future<void> loadSave() async {
    if (_lifecycleObserver == null) {
      _lifecycleObserver = _SaveLifecycleObserver(_handleAppBackground);
      WidgetsBinding.instance.addObserver(_lifecycleObserver!);
    }

    if (GameSaveRepository.shared == null) {
      _log(
        'GameSaveRepository.shared is not set, so "$saveKey" progress will '
        'NOT be saved. Set it where AppDatabase is created.',
      );
    }

    GameSaveData? saved;
    try {
      saved = await GameSaveRepository.shared?.load(saveKey);
    } catch (e) {
      _log('Loading "$saveKey" failed: $e');
      saved = null;
    }
    if (!mounted) return;

    final highScore = saved?.highScore ?? 0;
    try {
      onSaveLoaded(saved?.state, highScore);
    } catch (_) {
      // Unreadable/outdated save: fall back to a fresh game.
      onSaveLoaded(null, highScore);
    }
    _saveEnabled = true;
    scheduleSave();
  }

  /// Debounced save; safe to call as often as the state changes.
  void scheduleSave() {
    if (!_saveEnabled) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), flushSave);
  }

  /// Writes the current state right away.
  void flushSave() {
    _saveTimer?.cancel();
    _saveTimer = null;
    if (!_saveEnabled) return;
    final repo = GameSaveRepository.shared;
    if (repo == null) return; // already warned in loadSave

    if (_isSaving) {
      _saveQueuedWhileBusy = true;
      return;
    }

    _isSaving = true;
    try {
      final data = encodeSave();
      final score = saveScore;
      final highScore = saveHighScore;
      unawaited(
        repo
            .save(saveKey, data, score: score, highScore: highScore)
            .catchError((Object e) => _log('Saving "$saveKey" failed: $e'))
            .whenComplete(() {
              _isSaving = false;
              if (_saveQueuedWhileBusy) {
                _saveQueuedWhileBusy = false;
                if (_saveEnabled) flushSave();
              }
            }),
      );
    } catch (e) {
      _isSaving = false;
      _saveQueuedWhileBusy = false;
      // Never let a save problem break the game.
      _log('Encoding "$saveKey" failed: $e');
    }
  }

  void disposeSaving() {
    _saveTimer?.cancel();
    _saveTimer = null;
    flushSave();
    _saveEnabled = false;
    _saveQueuedWhileBusy = false;
    final observer = _lifecycleObserver;
    if (observer != null) {
      WidgetsBinding.instance.removeObserver(observer);
      _lifecycleObserver = null;
    }
  }
}

void _log(String message) {
  if (kDebugMode) debugPrint('[GameSave] $message');
}

class _SaveLifecycleObserver extends WidgetsBindingObserver {
  _SaveLifecycleObserver(this.onBackground);

  final VoidCallback onBackground;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) onBackground();
  }
}
