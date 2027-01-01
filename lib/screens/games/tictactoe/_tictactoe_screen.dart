import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/confetti_layer.dart';
import 'package:quibspace/core/widgets/game_over_overlay.dart';
import 'package:quibspace/core/widgets/game_stat_pill.dart';
import 'package:quibspace/core/widgets/game_status_text.dart';
import 'package:quibspace/data/mixins/game_save_mixin.dart';
import 'package:quibspace/screens/games/tictactoe/models/tictactoe_hint.dart';
import 'package:quibspace/screens/games/tictactoe/models/tictactoe_mark.dart';
import 'package:quibspace/screens/games/tictactoe/models/tictactoe_snapshot.dart';
import 'package:quibspace/screens/games/tictactoe/painters/tictactoe_mark_painter.dart';
import 'package:quibspace/screens/games/tictactoe/painters/tictactoe_win_line_painter.dart';
import 'package:quibspace/screens/games/tictactoe/theme/tictactoe_palette.dart';
import 'package:quibspace/screens/games/tictactoe/widgets/tictactoe_pulse_glow.dart';
import 'package:quibspace/screens/games/tictactoe/widgets/tictactoe_turn_chip.dart';

class TicTacToeScreen extends StatefulWidget {
  const TicTacToeScreen({super.key});

  @override
  State<TicTacToeScreen> createState() => _TicTacToeScreenState();
}

const List<List<int>> _kLines = [
  [0, 1, 2],
  [3, 4, 5],
  [6, 7, 8],
  [0, 3, 6],
  [1, 4, 7],
  [2, 5, 8],
  [0, 4, 8],
  [2, 4, 6],
];

const Color _kHintColor = Color(0xFFFFB300);

class _TicTacToeScreenState extends State<TicTacToeScreen>
    with TickerProviderStateMixin, GameSaveMixin<TicTacToeScreen> {
  static const Duration _hintDelay = Duration(seconds: 10);

  final Random _random = Random();

  late final AnimationController _introController;
  late final AnimationController _pulseController;
  late final AnimationController _resultController;
  late final AnimationController _confettiController;
  late final List<ConfettiParticle> _confetti;

  List<TicTacToeMark?> _board = List.filled(9, null);
  final List<TictactoeSnapshot> _history = [];

  TicTacToeMark _turn = TicTacToeMark.x;
  TicTacToeMark _starter = TicTacToeMark.x;
  TicTacToeMark? _winner;
  List<int>? _winLine;
  bool _isDraw = false;
  bool _vsCpu = true;
  bool _cpuThinking = false;
  bool _hasUsedRewardedAd = false;
  bool _showResult = false;
  bool _resultDismissed = false;
  int _xWins = 0;
  int _oWins = 0;
  int _draws = 0;

  TicTacToeHint? _hint;
  String? _statusMessage;

  Timer? _idleTimer;
  Timer? _cpuTimer;
  Timer? _resultTimer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _confettiController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    _confetti = List.generate(70, (_) => ConfettiParticle.random(_random));
    loadSave();
  }

  @override
  void dispose() {
    disposeSaving();
    _idleTimer?.cancel();
    _cpuTimer?.cancel();
    _resultTimer?.cancel();
    _introController.dispose();
    _pulseController.dispose();
    _resultController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Game state
  // ---------------------------------------------------------------------------

  bool get _isOver => _winner != null || _isDraw;

  /// Confetti for a human win (either player in 2-player mode).
  bool get _celebrate =>
      _winner != null && (!_vsCpu || _winner == TicTacToeMark.x);

  bool get _cpuWon => _vsCpu && _winner == TicTacToeMark.o;

  Color _accentFor(TicTacToePalette p, {bool isCpu = false}) =>
      isCpu ? p.error : p.primary;

  List<int>? _lineFor(List<TicTacToeMark?> b) {
    for (final line in _kLines) {
      final a = b[line[0]];
      if (a != null && a == b[line[1]] && a == b[line[2]]) return line;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Save / restore
  // ---------------------------------------------------------------------------

  @override
  String get saveKey => 'tictactoe';

  // Score = the player's (X) wins on the scoreboard; high score = best ever.
  @override
  int get saveScore => _xWins;

  List<String?> _encodeBoard(List<TicTacToeMark?> b) => [
    for (final m in b) m?.name,
  ];

  @override
  Map<String, dynamic> encodeSave() => {
    'board': _encodeBoard(_board),
    'turn': _turn.name,
    'starter': _starter.name,
    'vsCpu': _vsCpu,
    'xWins': _xWins,
    'oWins': _oWins,
    'draws': _draws,
    'over': _isOver,
    'rewardedAdUsed': _hasUsedRewardedAd,
    'history': [
      for (final s in _history)
        {
          'board': _encodeBoard(s.board),
          'turn': s.turn.name,
          'xWins': s.xWins,
          'oWins': s.oWins,
          'draws': s.draws,
        },
    ],
  };

  TicTacToeMark? _decodeMark(Object? raw) {
    for (final m in TicTacToeMark.values) {
      if (m.name == raw) return m;
    }
    return null;
  }

  List<TicTacToeMark?>? _decodeBoard(Object? raw) {
    if (raw is! List || raw.length != 9) return null;
    return [for (final c in raw) _decodeMark(c)];
  }

  @override
  void onSaveLoaded(Map<String, dynamic>? data, int highScore) {
    if (data == null) {
      _startNewRound();
      setState(() => _ready = true);
      return;
    }

    // Scores and mode always carry over.
    _vsCpu = data['vsCpu'] != false;
    final x = data['xWins'];
    final o = data['oWins'];
    final d = data['draws'];
    if (x is int && o is int && d is int) {
      _xWins = x;
      _oWins = o;
      _draws = d;
    }
    final starter = _decodeMark(data['starter']) ?? TicTacToeMark.x;
    final turn = _decodeMark(data['turn']);
    final board = _decodeBoard(data['board']);

    if (data['over'] == true ||
        turn == null ||
        board == null ||
        !board.contains(null) ||
        _lineFor(board) != null) {
      // Finished (or unreadable) round: start the next one, alternating the
      // starter like "next round" does.
      _starter = data['over'] == true ? starter.other : starter;
      _startNewRound();
      setState(() => _ready = true);
      return;
    }

    final history = <TictactoeSnapshot>[];
    final rawHistory = data['history'];
    if (rawHistory is List) {
      for (final e in rawHistory) {
        if (e is! Map) continue;
        final b = _decodeBoard(e['board']);
        final t = _decodeMark(e['turn']);
        final sx = e['xWins'];
        final so = e['oWins'];
        final sd = e['draws'];
        if (b == null || t == null || sx is! int || so is! int || sd is! int) {
          continue;
        }
        history.add(
          TictactoeSnapshot(board: b, turn: t, xWins: sx, oWins: so, draws: sd),
        );
      }
    }

    _cpuTimer?.cancel();
    _resultTimer?.cancel();
    setState(() {
      _board = board;
      _turn = turn;
      _starter = starter;
      _history
        ..clear()
        ..addAll(history);
      _winner = null;
      _winLine = null;
      _isDraw = false;
      _cpuThinking = false;
      _hasUsedRewardedAd = data['rewardedAdUsed'] == true;
      _showResult = false;
      _resultDismissed = false;
      _statusMessage = null;
      _afterChange();
      _maybeScheduleCpu(); // resumes the CPU's move if it was O's turn
      _ready = true;
    });
    _pulseController.reset();
    _resultController.reset();
    _confettiController.reset();
    _introController.forward(from: 0);
  }

  void _startNewRound({bool resetScores = false}) {
    _cpuTimer?.cancel();
    _resultTimer?.cancel();
    final flipStarter = _isOver && !resetScores;
    setState(() {
      if (resetScores) {
        _xWins = 0;
        _oWins = 0;
        _draws = 0;
        _starter = TicTacToeMark.x;
      } else if (flipStarter) {
        _starter = _starter.other;
      }
      _board = List.filled(9, null);
      _history.clear();
      _turn = _starter;
      _winner = null;
      _winLine = null;
      _isDraw = false;
      _cpuThinking = false;
      _hasUsedRewardedAd = false;
      _showResult = false;
      _resultDismissed = false;
      _statusMessage = null;
      _afterChange();
      _maybeScheduleCpu();
    });
    _pulseController.reset();
    _resultController.reset();
    _confettiController.reset();
    _introController.forward(from: 0);
  }

  void _markRewardedAdUsed() {
    setState(() => _hasUsedRewardedAd = true);
    flushSave();
  }

  void _toggleMode() {
    setState(() => _vsCpu = !_vsCpu);
    _startNewRound(resetScores: true);
  }

  /// Places the current player's mark. Call inside setState.
  void _place(int idx) {
    _history.add(
      TictactoeSnapshot(
        board: List<TicTacToeMark?>.of(_board),
        turn: _turn,
        xWins: _xWins,
        oWins: _oWins,
        draws: _draws,
      ),
    );
    _board[idx] = _turn;
    _statusMessage = null;

    final line = _lineFor(_board);
    if (line != null) {
      _winner = _turn;
      _winLine = line;
      if (_turn == TicTacToeMark.x) {
        _xWins++;
      } else {
        _oWins++;
      }
    } else if (!_board.contains(null)) {
      _isDraw = true;
      _draws++;
    } else {
      _turn = _turn.other;
    }

    _afterChange();
    if (_isOver) _onRoundEnded();
    _maybeScheduleCpu();
  }

  void _onRoundEnded() {
    _resultController.forward(from: 0);
    if (_winner != null) _pulseController.repeat(reverse: true);
    _resultTimer?.cancel();
    // Let the win line finish drawing before the result overlay appears.
    _resultTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => _showResult = true);
      if (_celebrate && !_confettiController.isAnimating) {
        _confettiController.repeat();
      }
    });
  }

  void _onCellTap(int i) {
    if (_isOver || _cpuThinking) return;
    if (_vsCpu && _turn != TicTacToeMark.x) return;
    if (_board[i] != null) {
      setState(() => _statusMessage = 'That square is taken.');
      return;
    }
    setState(() => _place(i));
  }

  void _undo() {
    if (_history.isEmpty || _cpuThinking) return;
    _cpuTimer?.cancel();
    _resultTimer?.cancel();
    setState(() {
      var snap = _history.removeLast();
      // Against the CPU, undo both the CPU's reply and the player's move.
      if (_vsCpu && snap.turn == TicTacToeMark.o && _history.isNotEmpty) {
        snap = _history.removeLast();
      }
      _board = List<TicTacToeMark?>.of(snap.board);
      _turn = snap.turn;
      _xWins = snap.xWins;
      _oWins = snap.oWins;
      _draws = snap.draws;
      _winner = null;
      _winLine = null;
      _isDraw = false;
      _showResult = false;
      _resultDismissed = false;
      _statusMessage = null;
      _afterChange();
      _maybeScheduleCpu();
    });
    _pulseController.reset();
    _resultController.reset();
    _confettiController.reset();
  }

  // ---------------------------------------------------------------------------
  // CPU opponent (plays O). Mostly perfect, but slips up now and then so the
  // player can actually win.
  // ---------------------------------------------------------------------------

  void _maybeScheduleCpu() {
    _cpuTimer?.cancel();
    if (!_vsCpu || _isOver || _turn != TicTacToeMark.o) {
      _cpuThinking = false;
      return;
    }
    _cpuThinking = true;
    _cpuTimer = Timer(Duration(milliseconds: 450 + _random.nextInt(350)), () {
      if (!mounted) return;
      setState(() {
        _cpuThinking = false;
        final move = _chooseCpuMove();
        if (move != null) _place(move);
      });
    });
  }

  int? _chooseCpuMove() {
    final empty = [
      for (int i = 0; i < 9; i++)
        if (_board[i] == null) i,
    ];
    if (empty.isEmpty) return null;
    if (_random.nextDouble() < 0.2) {
      return empty[_random.nextInt(empty.length)];
    }
    final scores = _scoreMoves(_board, TicTacToeMark.o);
    final best = scores.values.reduce(max);
    final bestMoves = [
      for (final e in scores.entries)
        if (e.value == best) e.key,
    ];
    return bestMoves[_random.nextInt(bestMoves.length)];
  }

  /// Score of every legal move for [mark] (higher is better).
  Map<int, int> _scoreMoves(List<TicTacToeMark?> b, TicTacToeMark mark) {
    final result = <int, int>{};
    for (int i = 0; i < 9; i++) {
      if (b[i] != null) continue;
      final next = List<TicTacToeMark?>.of(b);
      next[i] = mark;
      result[i] = -_negamax(next, mark.other, 1);
    }
    return result;
  }

  int _negamax(List<TicTacToeMark?> b, TicTacToeMark turn, int depth) {
    // If someone already has a line, it was the player who just moved.
    if (_lineFor(b) != null) return depth - 10;
    if (!b.contains(null)) return 0;
    var best = -100;
    for (int i = 0; i < 9; i++) {
      if (b[i] != null) continue;
      final next = List<TicTacToeMark?>.of(b);
      next[i] = turn;
      best = max(best, -_negamax(next, turn.other, depth + 1));
    }
    return best;
  }

  // ---------------------------------------------------------------------------
  // Hints (shown when the player has been idle for a while)
  // ---------------------------------------------------------------------------

  /// Called after any state change. Call inside setState.
  void _afterChange() {
    _clearHint();
    _restartIdleTimer();
    scheduleSave();
  }

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    if (_isOver || _cpuThinking) return;
    _idleTimer = Timer(_hintDelay, _showHint);
  }

  void _showHint() {
    if (!mounted || _isOver || _cpuThinking) return;
    final hint = _findHint();
    if (hint == null) return;
    setState(() {
      _hint = hint;
      _statusMessage = hint.message;
    });
    _pulseController.repeat(reverse: true);
  }

  /// Clears the visible hint. Call inside setState (or where a rebuild follows).
  void _clearHint() {
    final hint = _hint;
    if (hint == null) return;
    if (_statusMessage == hint.message) _statusMessage = null;
    _hint = null;
    _pulseController.reset();
  }

  void _onUserActivity() {
    if (_isOver || _cpuThinking) return;
    if (_hint != null) setState(_clearHint);
    _restartIdleTimer();
  }

  TicTacToeHint? _findHint() {
    if (_isOver || _cpuThinking) return null;
    if (_vsCpu && _turn != TicTacToeMark.x) return null;
    final mark = _turn;

    int? findWinning(TicTacToeMark m) {
      for (int i = 0; i < 9; i++) {
        if (_board[i] != null) continue;
        final next = List<TicTacToeMark?>.of(_board);
        next[i] = m;
        if (_lineFor(next) != null) return i;
      }
      return null;
    }

    final win = findWinning(mark);
    if (win != null) {
      return TicTacToeHint(index: win, message: 'Hint: play here to win');
    }
    final block = findWinning(mark.other);
    if (block != null) {
      return TicTacToeHint(
        index: block,
        message: 'Hint: block ${mark.other.label} from winning',
      );
    }

    final scores = _scoreMoves(_board, mark);
    if (scores.isEmpty) return null;
    final best = scores.values.reduce(max);
    final bestMoves = [
      for (final e in scores.entries)
        if (e.value == best) e.key,
    ];
    const corners = [0, 2, 6, 8];
    final pick = bestMoves.contains(4)
        ? 4
        : bestMoves.firstWhere(corners.contains, orElse: () => bestMoves.first);
    final message = pick == 4
        ? 'Hint: the center is a strong square'
        : corners.contains(pick)
        ? 'Hint: corners are strong squares'
        : 'Hint: this is your safest square';
    return TicTacToeHint(index: pick, message: message);
  }

  // ---------------------------------------------------------------------------
  // Text helpers
  // ---------------------------------------------------------------------------

  String get _defaultStatus {
    if (_winner != null) {
      if (_vsCpu) return _winner == TicTacToeMark.x ? 'You win!' : 'CPU wins';
      return '${_winner!.label} wins!';
    }
    if (_isDraw) return "It's a draw";
    if (_cpuThinking) return 'CPU is thinking…';
    if (_vsCpu) return 'Your turn - tap a square';
    return "${_turn.label}'s turn - tap a square";
  }

  String get _resultTitle {
    if (_isDraw) return 'DRAW';
    final w = _winner;
    if (w == null) return '';
    if (_vsCpu) return w == TicTacToeMark.x ? 'YOU WIN!' : 'CPU WINS';
    return '${w.label} WINS!';
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final p = TicTacToePalette(isDark);
    final showOverlay = _showResult && !_resultDismissed;
    final xName = _vsCpu ? 'You' : 'X';
    final oName = _vsCpu ? 'CPU' : 'O';
    final winColor = _accentFor(p, isCpu: _cpuWon);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onUserActivity(),
      child: Scaffold(
        appBar: AppBar(title: const Text('TIC TAC TOE'), centerTitle: true),
        body: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GameStatPill(
                            label: xName.toUpperCase(),
                            value: '$_xWins',
                            surfaceColor: p.surface,
                            borderColor: p.border,
                            labelColor: p.fgSecondary,
                            valueColor: p.fgPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GameStatPill(
                            label: 'DRAWS',
                            value: '$_draws',
                            surfaceColor: p.surface,
                            borderColor: p.border,
                            labelColor: p.fgSecondary,
                            valueColor: p.fgPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GameStatPill(
                            label: oName.toUpperCase(),
                            value: '$_oWins',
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
                          child: TextButton(
                            onPressed: _toggleMode,
                            child: Text(
                              _vsCpu ? 'vs CPU' : '2 Players',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _history.isNotEmpty && !_cpuThinking
                                ? _undo
                                : null,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Icon(Icons.undo_rounded),
                                Text('${_history.length}'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Tooltip(
                            message: 'Restart',
                            child: FilledButton(
                              onPressed: _startNewRound,
                              child: const Icon(Icons.refresh_rounded),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Whose turn
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TicTacToeTurnChip(
                          label: '$xName (X)',
                          active: !_isOver && _turn == TicTacToeMark.x,
                          palette: p,
                        ),
                        const SizedBox(width: 12),
                        TicTacToeTurnChip(
                          label: '$oName (O)',
                          active: !_isOver && _turn == TicTacToeMark.o,
                          palette: p,
                          color: _vsCpu ? p.error : null,
                        ),
                      ],
                    ),

                    // Board
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final size = min(
                              constraints.maxWidth,
                              constraints.maxHeight,
                            );
                            return _buildBoard(size, p);
                          },
                        ),
                      ),
                    ),

                    // Status / hint text
                    GameStatusText(
                      text: _statusMessage ?? _defaultStatus,
                      style: theme.textTheme.bodySmall,
                      color: (_statusMessage != null || _isOver)
                          ? _accentFor(
                              p,
                              isCpu: _vsCpu && (_cpuThinking || _cpuWon),
                            )
                          : p.fgSecondary,
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),

              // Result overlay (win / lose / draw)
              GameOverOverlay(
                visible: showOverlay,
                isDark: isDark,
                animateScale: true,
                duration: const Duration(milliseconds: 260),
                backgroundAlpha: 0.94,
                backgroundColor: p.background,
                surfaceColor: p.surface,
                borderColor: p.border,
                primaryColor: p.primary,
                foregroundColor: p.fgPrimary,
                secondaryTextColor: p.fgSecondary,
                title: _resultTitle,
                titleColor: winColor,
                statsText:
                    '$xName: $_xWins  •  Draws: $_draws  •  $oName: $_oWins',
                rewardLabel: _history.isNotEmpty
                    ? 'Watch ad to undo the final move'
                    : null,
                onRewarded: _history.isNotEmpty ? _undo : null,
                onAdAttempted: _markRewardedAdUsed,
                hasUsedRewardedAd: _hasUsedRewardedAd,
                onUndo: _history.isNotEmpty ? _undo : null,
                undoLabel: 'Undo',
                restartLabel: 'Play Again',
                restartIcon: Icons.play_arrow_rounded,
                onRestart: _startNewRound,
                onDismiss: () => setState(() => _resultDismissed = true),
                dismissLabel: 'View board',
              ),

              // Confetti for a win
              if (showOverlay && _celebrate)
                ConfettiLayer(
                  animation: _confettiController,
                  particles: _confetti,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBoard(double size, TicTacToePalette p) {
    const gap = 10.0;
    const pad = 12.0;
    final cell = ((size - pad * 2 - gap * 2) / 3).floorToDouble();
    final boardSize = cell * 3 + gap * 2 + pad * 2;

    return AnimatedBuilder(
      animation: _resultController,
      // A draw gives the board a little shake.
      builder: (context, child) {
        var dx = 0.0;
        if (_isDraw) {
          final t = _resultController.value;
          dx = sin(t * pi * 6) * 8 * (1 - t);
        }
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Container(
        width: boardSize,
        height: boardSize,
        padding: const EdgeInsets.all(pad),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(color: p.border),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (int i = 0; i < 9; i++)
              Positioned(
                left: (i % 3) * (cell + gap),
                top: (i ~/ 3) * (cell + gap),
                width: cell,
                height: cell,
                child: _buildCell(i, cell, p),
              ),
            if (_winLine != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: TicTacToeWinLinePainter(
                      animation: _resultController,
                      line: _winLine!,
                      cell: cell,
                      gap: gap,
                      color: _accentFor(p, isCpu: _cpuWon),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCell(int i, double cell, TicTacToePalette p) {
    final mark = _board[i];
    final isWinCell = _winLine?.contains(i) ?? false;
    final dim = _winner != null && !isWinCell;
    final hinted = _hint?.index == i;
    final markColor = mark == TicTacToeMark.x
        ? p.primary
        : (_vsCpu ? p.error : p.fgPrimary);
    final winColor = _accentFor(p, isCpu: _cpuWon);

    return AnimatedBuilder(
      animation: _introController,
      // Cells pop in one after another when a round starts.
      builder: (context, child) {
        final start = i * 0.05;
        final t = Interval(
          start,
          min(1.0, start + 0.45),
          curve: Curves.easeOutCubic,
        ).transform(_introController.value);
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
        );
      },
      child: TicTacToePulseGlow(
        active: hinted || isWinCell,
        color: isWinCell ? winColor : _kHintColor,
        animation: _pulseController,
        radius: 5,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _onCellTap(i),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: dim ? 0.35 : 1.0,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: isWinCell
                    ? Color.alphaBlend(winColor.withValues(alpha: 0.14), p.cell)
                    : p.cell,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: isWinCell ? winColor : p.border,
                  width: isWinCell ? 2.0 : 1.0,
                ),
              ),
              child: mark == null
                  ? null
                  : TweenAnimationBuilder<double>(
                      key: ValueKey('m_${i}_${mark.name}'),
                      tween: Tween<double>(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 380),
                      builder: (context, t, _) {
                        final pop = Curves.easeOutBack.transform(t);
                        return Transform.scale(
                          scale: 0.7 + 0.3 * pop,
                          child: SizedBox.expand(
                            child: CustomPaint(
                              painter: TicTacToeMarkPainter(
                                mark: mark,
                                progress: Curves.easeOutCubic.transform(t),
                                color: markColor,
                                strokeWidth: cell * 0.09,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
