import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/confetti_layer.dart';
import 'package:quibspace/core/widgets/game_over_overlay.dart';
import 'package:quibspace/core/widgets/game_stat_pill.dart';
import 'package:quibspace/core/widgets/game_status_text.dart';
import 'package:quibspace/data/mixins/game_save_mixin.dart';
import 'package:quibspace/screens/games/sudoku/logic/sudoku_puzzle_generator.dart';
import 'package:quibspace/screens/games/sudoku/logic/sudoku_utils.dart';
import 'package:quibspace/screens/games/sudoku/models/sudoku_difficulty.dart';
import 'package:quibspace/screens/games/sudoku/models/sudoku_snapshot.dart';
import 'package:quibspace/screens/games/sudoku/theme/sudoku_palette.dart';
import 'package:quibspace/screens/games/sudoku/widgets/sudoku_pad_button.dart';
import 'package:quibspace/screens/games/sudoku/widgets/sudoku_board.dart';
import 'package:quibspace/screens/games/sudoku/widgets/sudoku_tool_button.dart';

class SudokuScreen extends StatefulWidget {
  const SudokuScreen({super.key});

  @override
  State<SudokuScreen> createState() => _SudokuScreenState();
}

class _SudokuScreenState extends State<SudokuScreen>
    with TickerProviderStateMixin, GameSaveMixin<SudokuScreen> {
  static const int _maxMistakes = 3;

  final Random _random = Random();

  late final AnimationController _introController;
  late final AnimationController _flashController;
  late final AnimationController _errorController;
  late final AnimationController _confettiController;
  late final Listenable _cellAnimation;
  late final List<ConfettiParticle> _confetti;

  List<int> _solution = List.filled(81, 0);
  List<bool> _given = List.filled(81, false);
  List<int> _values = List.filled(81, 0);
  List<int> _notes = List.filled(81, 0); // bitmask per cell (bit n = note n)
  final List<SudokuSnapshot> _history = [];

  SudokuDifficulty _difficulty = SudokuDifficulty.easy;
  int? _selected;
  bool _notesMode = false;
  int _mistakes = 0;
  int _elapsedSeconds = 0;
  bool _solved = false;
  bool _failed = false;
  bool _hasUsedRewardedAd = false;
  bool _showResult = false;
  bool _resultDismissed = false;

  int _errorIndex = -1;
  int _flashOrigin = 0;
  Set<int> _flashCells = {};

  String? _statusMessage;

  Timer? _timer;
  Timer? _resultTimer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _flashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _errorController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _cellAnimation = Listenable.merge([
      _introController,
      _flashController,
      _errorController,
    ]);
    _confetti = List.generate(70, (_) => ConfettiParticle.random(_random));
    loadSave();
  }

  @override
  void dispose() {
    disposeSaving();
    _timer?.cancel();
    _resultTimer?.cancel();
    _introController.dispose();
    _flashController.dispose();
    _errorController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Game state
  // ---------------------------------------------------------------------------

  bool get _isOver => _solved || _failed;

  String get _formattedTime {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Correct (or given) digits can't be changed.
  bool _isLocked(int i) => _given[i] || _values[i] == _solution[i];

  int _remaining(int n) {
    var placed = 0;
    for (int i = 0; i < 81; i++) {
      if (_values[i] == n && _values[i] == _solution[i]) placed++;
    }
    return max(0, 9 - placed);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _isOver) return;
      setState(() => _elapsedSeconds++);
    });
  }

  // ---------------------------------------------------------------------------
  // Save / restore
  // ---------------------------------------------------------------------------

  static const int _maxSavedHistory = 50;

  @override
  String get saveKey => 'sudoku';

  // Sudoku has no points; score/high score stay 0.
  @override
  int get saveScore => 0;

  @override
  Map<String, dynamic> encodeSave() {
    final history = _history.length > _maxSavedHistory
        ? _history.sublist(_history.length - _maxSavedHistory)
        : _history;
    return {
      'difficulty': _difficulty.name,
      'solution': _solution,
      'given': [for (final g in _given) g ? 1 : 0],
      'values': _values,
      'notes': _notes,
      'history': [for (final s in history) s.toJson()],
      'selected': _selected,
      'notesMode': _notesMode,
      'mistakes': _mistakes,
      'elapsed': _elapsedSeconds,
      'rewardedAdUsed': _hasUsedRewardedAd,
      'over': _isOver,
    };
  }

  @override
  void onSaveLoaded(Map<String, dynamic>? data, int highScore) {
    final diffName = data?['difficulty'];
    for (final d in SudokuDifficulty.values) {
      if (d.name == diffName) _difficulty = d;
    }

    final solution = decodeInts(data?['solution'], max: 9);
    final values = decodeInts(data?['values'], max: 9);
    final given = decodeInts(data?['given'], max: 1);
    final notes = decodeInts(data?['notes'], max: 0x3FE);
    final mistakes = data?['mistakes'];
    final elapsed = data?['elapsed'];

    if (data == null ||
        solution == null ||
        values == null ||
        given == null ||
        notes == null ||
        mistakes is! int ||
        elapsed is! int ||
        solution.contains(0) ||
        data['over'] == true) {
      _startNewGame();
      setState(() => _ready = true);
      return;
    }

    final history = <SudokuSnapshot>[];
    final rawHistory = data['history'];
    if (rawHistory is List) {
      for (final e in rawHistory) {
        final snapshot = SudokuSnapshot.tryDecode(e);
        if (snapshot != null) history.add(snapshot);
      }
    }

    final sel = data['selected'];
    _resultTimer?.cancel();
    setState(() {
      _solution = solution;
      _values = values;
      _given = [for (final g in given) g == 1];
      _notes = notes;
      _history
        ..clear()
        ..addAll(history);
      _selected = sel is int && sel >= 0 && sel < 81 ? sel : null;
      _notesMode = data['notesMode'] == true;
      _mistakes = mistakes;
      _elapsedSeconds = elapsed;
      _hasUsedRewardedAd = data['rewardedAdUsed'] == true;
      _solved = false;
      _failed = false;
      _showResult = false;
      _resultDismissed = false;
      _errorIndex = -1;
      _flashCells = {};
      _statusMessage = null;
      _ready = true;
    });
    _flashController.reset();
    _errorController.reset();
    _confettiController.reset();
    _introController.forward(from: 0);
    _startTimer();
    scheduleSave();
  }

  void _startNewGame() {
    _resultTimer?.cancel();
    final puzzle = generatePuzzle(_difficulty, _random);
    setState(() {
      _solution = puzzle.solution;
      _values = List<int>.of(puzzle.puzzle);
      _given = [for (final v in puzzle.puzzle) v != 0];
      _notes = List.filled(81, 0);
      _history.clear();
      _selected = null;
      _notesMode = false;
      _mistakes = 0;
      _elapsedSeconds = 0;
      _solved = false;
      _failed = false;
      _hasUsedRewardedAd = false;
      _showResult = false;
      _resultDismissed = false;
      _errorIndex = -1;
      _flashCells = {};
      _statusMessage = null;
    });
    _flashController.reset();
    _errorController.reset();
    _confettiController.reset();
    _introController.forward(from: 0);
    _startTimer();
    scheduleSave();
  }

  void _markRewardedAdUsed() {
    setState(() => _hasUsedRewardedAd = true);
    flushSave();
  }

  void _continueAfterReward() {
    if (!_failed || _solved) return;
    _resultTimer?.cancel();
    setState(() {
      _mistakes = _maxMistakes - 1;
      _failed = false;
      _showResult = false;
      _errorIndex = -1;
      _statusMessage = 'One mistake forgiven. Keep going!';
    });
    scheduleSave();
  }

  // ---------------------------------------------------------------------------
  // Moves
  // ---------------------------------------------------------------------------

  void _evaluate() {
    _failed = _mistakes >= _maxMistakes;
    var allCorrect = true;
    for (int i = 0; i < 81; i++) {
      if (_values[i] != _solution[i]) {
        allCorrect = false;
        break;
      }
    }
    _solved = !_failed && allCorrect;
  }

  void _pushSnapshot() {
    if (_history.length >= 200) _history.removeAt(0);
    _history.add(
      SudokuSnapshot(
        values: List<int>.of(_values),
        notes: List<int>.of(_notes),
        mistakes: _mistakes,
      ),
    );
    scheduleSave();
  }

  void _onCellTap(int i) {
    setState(() {
      _selected = i;
      _statusMessage = null;
    });
  }

  void _enterNumber(int n) {
    if (_isOver) return;
    final idx = _selected;
    if (idx == null) {
      setState(() => _statusMessage = 'Select a square first.');
      return;
    }
    if (_isLocked(idx)) {
      setState(() => _statusMessage = 'That square is already solved.');
      return;
    }

    if (_notesMode) {
      if (_values[idx] != 0) {
        setState(() => _statusMessage = 'Erase the number to add notes.');
        return;
      }
      setState(() {
        _pushSnapshot();
        _notes[idx] ^= (1 << n);
        _statusMessage = null;
      });
      return;
    }

    if (_values[idx] == n) return;

    setState(() {
      _pushSnapshot();
      _values[idx] = n;
      _notes[idx] = 0;
      _statusMessage = null;

      if (n != _solution[idx]) {
        _mistakes++;
        _errorIndex = idx;
        _errorController.forward(from: 0);
      } else {
        // The digit is placed, so its pencil marks in peers are obsolete.
        for (int j = 0; j < 81; j++) {
          if (sameUnit(idx, j)) _notes[j] &= ~(1 << n);
        }
        _flashCompletedUnits(idx);
      }

      _evaluate();
      if (_isOver) _onRoundEnded();
    });
  }

  void _erase() {
    final idx = _selected;
    if (_isOver || idx == null || _isLocked(idx)) return;
    if (_values[idx] == 0 && _notes[idx] == 0) return;
    setState(() {
      _pushSnapshot();
      _values[idx] = 0;
      _notes[idx] = 0;
      _statusMessage = null;
    });
  }

  void _undo() {
    if (_history.isEmpty) return;
    _resultTimer?.cancel();
    setState(() {
      final snap = _history.removeLast();
      _values = List<int>.of(snap.values);
      _notes = List<int>.of(snap.notes);
      _mistakes = snap.mistakes;
      _statusMessage = null;
      _errorIndex = -1;
      _showResult = false;
      _resultDismissed = false;
      _evaluate();
    });
    _flashController.reset();
    _confettiController.reset();
    scheduleSave();
  }

  /// Ripples a highlight through any row/column/box this move just finished.
  void _flashCompletedUnits(int idx) {
    bool complete(List<int> cells) =>
        cells.every((j) => _values[j] == _solution[j]);

    final r = idx ~/ 9;
    final c = idx % 9;
    final b = boxOf(idx);
    final row = [for (int k = 0; k < 9; k++) r * 9 + k];
    final col = [for (int k = 0; k < 9; k++) k * 9 + c];
    final box = [
      for (int j = 0; j < 81; j++)
        if (boxOf(j) == b) j,
    ];

    final cells = <int>{};
    if (complete(row)) cells.addAll(row);
    if (complete(col)) cells.addAll(col);
    if (complete(box)) cells.addAll(box);
    if (cells.isEmpty) return;

    _flashCells = cells;
    _flashOrigin = idx;
    _flashController.duration = const Duration(milliseconds: 800);
    _flashController.forward(from: 0);
  }

  void _onRoundEnded() {
    if (_solved) {
      _flashCells = {for (int i = 0; i < 81; i++) i};
      _flashOrigin = _selected ?? 40;
      _flashController.duration = const Duration(milliseconds: 1500);
      _flashController.forward(from: 0);
    }
    _resultTimer?.cancel();
    // Let the celebration / shake play before the result overlay appears.
    _resultTimer = Timer(Duration(milliseconds: _solved ? 1700 : 900), () {
      if (!mounted) return;
      setState(() => _showResult = true);
      if (_solved && !_confettiController.isAnimating) {
        _confettiController.repeat();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  String get _defaultStatus {
    if (_solved) return 'Solved! Nicely done.';
    if (_failed) return 'Too many mistakes.';
    if (_notesMode) return 'Notes on - tap numbers to pencil them in';
    if (_selected == null) return 'Tap a square to begin';
    return 'Pick a number for the selected square';
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final p = SudokuPalette(isDark);
    final showOverlay = _showResult && !_resultDismissed;
    final padEnabled = !_isOver;

    return Scaffold(
      appBar: AppBar(title: const Text('SUDOKU'), centerTitle: true),
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: GameStatPill(
                          label: 'MISTAKES',
                          value: '$_mistakes/$_maxMistakes',
                          valueColor: _mistakes > 0 ? p.error : p.fgPrimary,
                          surfaceColor: p.surface,
                          borderColor: p.border,
                          labelColor: p.fgSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GameStatPill(
                          label: 'TIME',
                          value: _formattedTime,
                          surfaceColor: p.surface,
                          borderColor: p.border,
                          labelColor: p.fgSecondary,
                          valueColor: p.fgPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return PopupMenuButton<SudokuDifficulty>(
                              tooltip: 'Difficulty',
                              initialValue: _difficulty,
                              position: PopupMenuPosition.under,
                              constraints: BoxConstraints.tightFor(
                                width: constraints.maxWidth,
                              ),
                              onSelected: (d) {
                                setState(() {
                                  _difficulty = d;
                                });
                                _startNewGame();
                              },
                              itemBuilder: (context) => [
                                for (final d in SudokuDifficulty.values)
                                  PopupMenuItem<SudokuDifficulty>(
                                    value: d,
                                    child: Text(d.label),
                                  ),
                              ],
                              child: IgnorePointer(
                                child: OutlinedButton(
                                  onPressed: () {},
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          _difficulty.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _startNewGame,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text(
                            'Restart',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Board
                  Expanded(
                    child: Center(
                      child: SudokuBoard(
                        values: _values,
                        notes: _notes,
                        solution: _solution,
                        given: _given,
                        selected: _selected,
                        flashCells: _flashCells,
                        flashOrigin: _flashOrigin,
                        errorIndex: _errorIndex,
                        introController: _introController,
                        flashController: _flashController,
                        errorController: _errorController,
                        cellAnimation: _cellAnimation,
                        palette: p,
                        onCellTap: _onCellTap,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Tools
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      SudokuToolButton(
                        icon: Icons.undo_rounded,
                        label: 'Undo',
                        palette: p,
                        enabled: _history.isNotEmpty,
                        onTap: _undo,
                      ),
                      SudokuToolButton(
                        icon: Icons.backspace_rounded,
                        label: 'Erase',
                        palette: p,
                        enabled: padEnabled,
                        onTap: _erase,
                      ),
                      SudokuToolButton(
                        icon: Icons.edit_rounded,
                        label: _notesMode ? 'Notes on' : 'Notes',
                        palette: p,
                        active: _notesMode,
                        enabled: padEnabled,
                        onTap: () => setState(() {
                          _notesMode = !_notesMode;
                          _statusMessage = null;
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Number pad
                  NumberPad(
                    remaining: _remaining,
                    enabled: padEnabled,
                    notesMode: _notesMode,
                    palette: p,
                    onNumber: _enterNumber,
                  ),
                  const SizedBox(height: 10),

                  // Status text
                  GameStatusText(
                    text: _statusMessage ?? _defaultStatus,
                    style: theme.textTheme.bodySmall,
                    color: (_statusMessage != null || _isOver)
                        ? p.primary
                        : p.fgSecondary,
                  ),
                ],
              ),
            ),

            // Result overlay (solved / game over)
            GameOverOverlay(
              visible: showOverlay,
              isDark: isDark,
              animateScale: true,
              duration: const Duration(milliseconds: 260),
              backgroundAlpha: 0.95,
              backgroundColor: p.background,
              surfaceColor: p.surface,
              borderColor: p.border,
              primaryColor: p.primary,
              foregroundColor: p.fgPrimary,
              secondaryTextColor: p.fgSecondary,
              title: _solved ? 'SOLVED!' : 'GAME OVER',
              subtitle: _solved
                  ? 'You cracked the ${_difficulty.label} puzzle'
                  : 'Too many mistakes',
              statsText:
                  'Time: $_formattedTime  •  Mistakes: $_mistakes/$_maxMistakes',
              rewardLabel: _failed ? 'Watch ad to forgive a mistake' : null,
              onRewarded: _failed ? _continueAfterReward : null,
              onAdAttempted: _markRewardedAdUsed,
              hasUsedRewardedAd: _hasUsedRewardedAd,
              onUndo: _history.isNotEmpty ? _undo : null,
              undoLabel: 'Undo',
              restartLabel: 'New Game',
              restartIcon: Icons.play_arrow_rounded,
              onRestart: _startNewGame,
              onDismiss: () => setState(() => _resultDismissed = true),
              dismissLabel: 'View board',
            ),

            // Confetti when solved
            if (showOverlay && _solved)
              ConfettiLayer(
                animation: _confettiController,
                particles: _confetti,
              ),
          ],
        ),
      ),
    );
  }
}
