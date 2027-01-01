import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Shared pause and 3-second resume countdown state machine for real-time
/// arcade games (e.g. Flappy Bird, T-Rex Runner).
mixin GamePauseMixin<T extends StatefulWidget> on State<T> {
  bool _paused = false;
  int? _resumeCountdown;
  Timer? _countdownTimer;

  bool get isGamePaused => _paused;
  int? get resumeCountdown => _resumeCountdown;
  bool get isCountingDown => _resumeCountdown != null;

  /// Whether the game can currently enter the paused state.
  bool get canPauseNow;

  /// Called when pause state changes so the host screen can save state.
  @protected
  void onPauseStateChanged(bool paused) {}

  /// Called just before entering pause (e.g. to release held buttons).
  @protected
  void onEnteringPause() {}

  void setPausedDirect(bool value) {
    cancelPauseCountdown();
    _paused = value;
  }

  void cancelPauseCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    _resumeCountdown = null;
  }

  void togglePause() {
    if (isCountingDown) return;

    if (!_paused) {
      if (!canPauseNow) return;
      onEnteringPause();
      setState(() => _paused = true);
      onPauseStateChanged(true);
      return;
    }

    cancelPauseCountdown();
    setState(() => _resumeCountdown = 3);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final current = _resumeCountdown;
      if (current == null) {
        timer.cancel();
        return;
      }
      if (current > 1) {
        setState(() => _resumeCountdown = current - 1);
      } else {
        timer.cancel();
        _countdownTimer = null;
        setState(() {
          _resumeCountdown = null;
          _paused = false;
        });
        onPauseStateChanged(false);
      }
    });
  }

  void disposePauseMixin() {
    cancelPauseCountdown();
  }
}
