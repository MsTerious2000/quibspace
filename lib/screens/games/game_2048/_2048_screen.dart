import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/widgets/game_stat_pill.dart';
import 'package:quibspace/data/mixins/game_save_mixin.dart';
import 'package:quibspace/screens/games/game_2048/logic/game_2048_board_logic.dart';
import 'package:quibspace/screens/games/game_2048/logic/game_2048_tile_id_generator.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_animated_tile.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_move_direction.dart';
import 'package:quibspace/screens/games/game_2048/models/game_2048_undo_snapshot.dart';
import 'package:quibspace/screens/games/game_2048/widgets/game_2048_board.dart';

class Game2048Screen extends StatefulWidget {
  const Game2048Screen({super.key});

  @override
  State<Game2048Screen> createState() => _Game2048ScreenState();
}

class _Game2048ScreenState extends State<Game2048Screen>
    with GameSaveMixin<Game2048Screen> {
  static const int _maxUndos = 5;

  final Random _random = Random();
  final Game2048TileIdGenerator _ids = Game2048TileIdGenerator();
  final FocusNode _focusNode = FocusNode();

  List<List<int>> _board = Game2048BoardLogic.emptyBoard();
  bool _ready = false;
  int _moveEpoch = 0;
  List<Game2048AnimatedTile> _animatedTiles = [];

  int _score = 0;
  int _bestScore = 0;
  bool _isNewBest = false;
  bool _isGameOver = false;
  bool _hasUsedRewardedAd = false;

  // Up to 5 undo snapshots
  final List<Game2048UndoSnapshot> _undoHistory = [];

  @override
  void initState() {
    super.initState();
    loadSave();
  }

  @override
  void dispose() {
    disposeSaving();
    _focusNode.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Save / restore
  // ---------------------------------------------------------------------------

  @override
  String get saveKey => '2048';

  @override
  int get saveScore => _score;

  @override
  int get saveHighScore => _bestScore;

  @override
  Map<String, dynamic> encodeSave() => {
    'board': _board,
    'score': _score,
    'gameOver': _isGameOver,
    'rewardedAdUsed': _hasUsedRewardedAd,
    'undo': [for (final s in _undoHistory) s.toJson()],
  };

  @override
  void onSaveLoaded(Map<String, dynamic>? data, int highScore) {
    // The high score lives in its own column and survives finished games.
    if (highScore > _bestScore) _bestScore = highScore;

    final board = Game2048BoardLogic.decodeBoard(data?['board']);
    final score = data?['score'];
    if (data == null ||
        board == null ||
        score is! int ||
        data['gameOver'] == true ||
        !Game2048BoardLogic.canMove(board)) {
      _startNewGame();
      setState(() => _ready = true);
      return;
    }

    final undo = <Game2048UndoSnapshot>[];
    final rawUndo = data['undo'];
    if (rawUndo is List) {
      for (final e in rawUndo) {
        final snapshot = Game2048UndoSnapshot.tryDecode(e);
        if (snapshot != null) undo.add(snapshot);
      }
    }

    setState(() {
      _board = board;
      _score = score;
      _isNewBest = false;
      _isGameOver = false;
      _hasUsedRewardedAd = data['rewardedAdUsed'] == true;
      _undoHistory
        ..clear()
        ..addAll(
          undo.length > _maxUndos
              ? undo.sublist(undo.length - _maxUndos)
              : undo,
        );
      _moveEpoch++;
      _animatedTiles = Game2048BoardLogic.tilesFromBoard(_board, _ids);
      _ready = true;
    });
  }

  // ---------------------------------------------------------------------------
  // Game actions
  // ---------------------------------------------------------------------------

  void _startNewGame() {
    setState(() {
      final game = Game2048BoardLogic.newGame(_random, _ids);
      _board = game.board;
      _animatedTiles = game.tiles;
      _score = 0;
      _isNewBest = false;
      _isGameOver = false;
      _hasUsedRewardedAd = false;
      _undoHistory.clear();
      _moveEpoch++;
    });
    scheduleSave();
  }

  void _pushUndo(Game2048UndoSnapshot snapshot) {
    if (_undoHistory.length >= _maxUndos) _undoHistory.removeAt(0);
    _undoHistory.add(snapshot);
  }

  void _markRewardedAdUsed() {
    setState(() => _hasUsedRewardedAd = true);
    flushSave();
  }

  void _reviveAfterReward() {
    if (!_isGameOver) return;

    final cell = Game2048BoardLogic.lowestTileCell(_board);
    if (cell == null) return;

    setState(() {
      _pushUndo(
        Game2048UndoSnapshot(
          board: Game2048BoardLogic.cloneBoard(_board),
          score: _score,
          isGameOver: true,
        ),
      );
      _board[cell.$1][cell.$2] = 0;
      _isGameOver = false;
      _moveEpoch++;
      _animatedTiles = Game2048BoardLogic.tilesFromBoard(_board, _ids);
    });
    scheduleSave();
  }

  void _undoMove() {
    if (_undoHistory.isEmpty) return;
    final last = _undoHistory.removeLast();
    setState(() {
      _board = Game2048BoardLogic.cloneBoard(last.board);
      _score = last.score;
      _isGameOver = last.isGameOver;
      _moveEpoch++;
      _animatedTiles = Game2048BoardLogic.tilesFromBoard(_board, _ids);
    });
    scheduleSave();
  }

  void _move(Game2048MoveDirection direction) {
    if (_isGameOver) return;

    final result = Game2048BoardLogic.computeMove(
      board: _board,
      direction: direction,
      random: _random,
      ids: _ids,
    );
    if (result == null) return;

    final snapshot = Game2048UndoSnapshot(
      board: Game2048BoardLogic.cloneBoard(_board),
      score: _score,
      isGameOver: _isGameOver,
    );

    setState(() {
      _pushUndo(snapshot);

      _board = result.board;
      _animatedTiles = result.tiles;
      _moveEpoch++;
      _score += result.gainedScore;
      if (_score > _bestScore) {
        _bestScore = _score;
        _isNewBest = true;
      }

      if (!Game2048BoardLogic.canMove(result.board)) _isGameOver = true;
    });
    scheduleSave();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowUp:
      case LogicalKeyboardKey.keyW:
        _move(Game2048MoveDirection.up);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowDown:
      case LogicalKeyboardKey.keyS:
        _move(Game2048MoveDirection.down);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.keyA:
        _move(Game2048MoveDirection.left);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.keyD:
        _move(Game2048MoveDirection.right);
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyZ:
      case LogicalKeyboardKey.keyU:
        if (_undoHistory.isNotEmpty) {
          _undoMove();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      default:
        return KeyEventResult.ignored;
    }
  }

  // ---------------------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canUndo = _undoHistory.isNotEmpty;

    return Focus(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        appBar: AppBar(title: const Text('2048'), centerTitle: true),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: GameStatPill(
                        label: 'SCORE',
                        value: '$_score',
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: GameStatPill(
                        label: 'BEST',
                        value: '$_bestScore',
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: canUndo ? _undoMove : null,
                        icon: const Icon(Icons.undo_rounded),
                        label: Text('Undo (${_undoHistory.length})'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _startNewGame,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Restart'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Game2048Board(
                    tiles: _animatedTiles,
                    moveEpoch: _moveEpoch,
                    isDark: isDark,
                    isGameOver: _isGameOver,
                    score: _score,
                    isNewBest: _isNewBest,
                    hasUsedRewardedAd: _hasUsedRewardedAd,
                    onMove: _move,
                    onRewarded: _reviveAfterReward,
                    onAdAttempted: _markRewardedAdUsed,
                    onUndo: canUndo ? _undoMove : null,
                    onPlayAgain: _startNewGame,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
