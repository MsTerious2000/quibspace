import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/theme/app_colors.dart';
import 'package:quibspace/core/widgets/confetti_layer.dart';
import 'package:quibspace/core/widgets/game_over_overlay.dart';
import 'package:quibspace/core/widgets/game_stat_pill.dart';
import 'package:quibspace/core/widgets/game_status_text.dart';
import 'package:quibspace/data/mixins/game_save_mixin.dart';
import 'package:quibspace/screens/games/solitaire/logic/solitaire_board.dart';
import 'package:quibspace/screens/games/solitaire/logic/solitaire_hint_finder.dart';
import 'package:quibspace/screens/games/solitaire/logic/solitaire_move_analysis.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_hint.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_pile_zone.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_playing_card.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_selection.dart';
import 'package:quibspace/screens/games/solitaire/models/solitaire_snapshot.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_flying_cards_layer.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_result_summary.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_tableau_area.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_tableau_column.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_top_row.dart';
import 'package:quibspace/screens/games/solitaire/widgets/solitaire_win_overlay.dart';

class SolitaireScreen extends StatefulWidget {
  const SolitaireScreen({super.key});

  @override
  State<SolitaireScreen> createState() => _SolitaireScreenState();
}

class _SolitaireScreenState extends State<SolitaireScreen>
    with TickerProviderStateMixin, GameSaveMixin<SolitaireScreen> {
  static const Duration _hintDelay = Duration(seconds: 10);
  static const double _gridGap = 6.0;

  final Random _random = Random();

  // Keys used to compute exact source/destination rects for flying cards.
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _stockKey = GlobalKey();
  final GlobalKey _wasteKey = GlobalKey();
  final List<GlobalKey> _foundationKeys = List.generate(4, (_) => GlobalKey());
  final List<GlobalKey> _tableauKeys = List.generate(7, (_) => GlobalKey());

  late final AnimationController _dealController;
  late final AnimationController _hintController;
  late final AnimationController _confettiController;
  late final List<ConfettiParticle> _confetti;
  Timer? _idleTimer;
  Timer? _autoCompleteTimer;
  SolitaireHint? _hint;

  SolitaireBoard _board = SolitaireBoard.empty();
  final List<SolitaireSnapshot> _history = [];

  final List<SolitaireFlyingCard> _flights = [];
  final Set<String> _hiddenCardIds = {};
  int _nextFlightId = 0;

  SolitaireSelection? _selected;
  SolitaireSelection? _lastTapSelection;
  DateTime? _lastTapTime;
  String? _statusMessage;
  int _moves = 0;
  int _score = 0;
  int _elapsedSeconds = 0;
  bool _drawThree = false;
  bool _isGameOver = false;
  bool _gameOverDismissed = false;
  bool _hasUsedRewardedAd = false;
  bool _isAutoCompleting = false;
  Timer? _timer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _dealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _hintController = AnimationController(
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
    _timer?.cancel();
    _idleTimer?.cancel();
    _autoCompleteTimer?.cancel();
    _dealController.dispose();
    _hintController.dispose();
    _confettiController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _hasWon || _isGameOver) return;
      setState(() {
        _elapsedSeconds++;
      });
    });
  }

  String get _formattedTime {
    final mins = (_elapsedSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  bool get _hasWon => _board.hasWon;
  bool get _canUndo => _history.isNotEmpty;
  bool get _canAutoComplete =>
      !_hasWon && !_isGameOver && !_isAutoCompleting && _board.canAutoComplete;

  /// Recomputes [_isGameOver]. Call inside setState after any state change.
  /// (The "no productive move left" rules live in logic/solitaire_move_analysis.dart.)
  void _updateGameState() {
    _isGameOver = !_hasWon && !_board.hasProductiveMove(_drawThree);
    scheduleSave();
    _clearHint();
    _restartIdleTimer();
    if (_hasWon) {
      _stopAutoComplete();
      if (!_confettiController.isAnimating) _confettiController.repeat();
    } else if (_confettiController.isAnimating) {
      _confettiController.reset();
    }
  }

  // ---------------------------------------------------------------------------
  // Flying-card animation helpers
  // ---------------------------------------------------------------------------

  Rect? _localRectOf(GlobalKey key) {
    final stackBox =
        _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final targetBox = key.currentContext?.findRenderObject() as RenderBox?;
    if (stackBox == null || targetBox == null || !targetBox.hasSize) {
      return null;
    }
    final topLeft = targetBox.localToGlobal(Offset.zero, ancestor: stackBox);
    return topLeft & targetBox.size;
  }

  Rect? _wasteCardRect(int wasteLength, int cardIndexFromBottom) {
    final wasteArea = _localRectOf(_wasteKey);
    final stockRect = _localRectOf(_stockKey);
    if (wasteArea == null || stockRect == null) return null;

    final colWidth = stockRect.width;
    final cardHeight = stockRect.height;
    final visibleCount = _drawThree ? min(3, wasteLength) : 1;
    final fanStep = SolitaireTopRow.wasteFanStepFor(colWidth, _gridGap);
    final slotIndex = max(0, visibleCount - 1 - cardIndexFromBottom);
    final dx = _drawThree ? slotIndex * fanStep : 0.0;

    return Rect.fromLTWH(
      wasteArea.left + dx,
      wasteArea.top,
      colWidth,
      cardHeight,
    );
  }

  Rect? _tableauCardRect(int colIdx, int cardIdx, int pileLength) {
    final colRect = _localRectOf(_tableauKeys[colIdx]);
    final stockRect = _localRectOf(_stockKey);
    if (colRect == null || stockRect == null) return null;

    final colWidth = stockRect.width;
    final cardHeight = stockRect.height;
    final step = solitaireTableauStep(
      max(1, pileLength),
      colRect.height,
      cardHeight,
    );

    return Rect.fromLTWH(
      colRect.left,
      colRect.top + cardIdx * step,
      colWidth,
      cardHeight,
    );
  }

  void _launchFlight({
    required List<SolitairePlayingCard> cards,
    required Rect fromRect,
    required Rect toRect,
    double stackStep = 20.0,
    bool flipFromBack = false,
    Duration duration = const Duration(milliseconds: 240),
    Duration delay = Duration.zero,
    double arcLift = 14.0,
  }) {
    if (cards.isEmpty) return;
    final flightId = _nextFlightId++;
    final ids = cards.map((c) => c.id).toList();
    _hiddenCardIds.addAll(ids);

    _flights.add(
      SolitaireFlyingCard(
        flightId: flightId,
        cards: cards,
        fromRect: fromRect,
        toRect: toRect,
        cardWidth: fromRect.width,
        cardHeight: fromRect.height,
        stackStep: stackStep,
        flipFromBack: flipFromBack,
        duration: duration,
        delay: delay,
        arcLift: arcLift,
        onComplete: () {
          if (!mounted) return;
          setState(() {
            _flights.removeWhere((f) => f.flightId == flightId);
            for (final id in ids) {
              // Keep hidden only if another active flight still owns this card.
              final stillFlying = _flights.any(
                (f) => f.cards.any((c) => c.id == id),
              );
              if (!stillFlying) _hiddenCardIds.remove(id);
            }
          });
        },
      ),
    );
  }

  void _clearFlights() {
    _flights.clear();
    _hiddenCardIds.clear();
  }

  // ---------------------------------------------------------------------------
  // Auto-Complete (when all tableau cards are face-up and stock/waste are empty)
  // ---------------------------------------------------------------------------

  void _startAutoComplete() {
    if (!_canAutoComplete) return;
    _pushSnapshot();
    setState(() {
      _isAutoCompleting = true;
      _selected = null;
      _lastTapSelection = null;
      _lastTapTime = null;
      _statusMessage = 'Auto-Completing...';
      _clearHint();
    });
    _idleTimer?.cancel();
    _stepAutoComplete();
  }

  void _stopAutoComplete() {
    _autoCompleteTimer?.cancel();
    _autoCompleteTimer = null;
    _isAutoCompleting = false;
  }

  void _stepAutoComplete() {
    if (!mounted || !_isAutoCompleting) return;
    final move = _board.nextAutoCompleteMove();
    if (move == null) {
      setState(() {
        _stopAutoComplete();
        _updateGameState();
      });
      return;
    }

    setState(() {
      _executeMove(
        move.from,
        SolitairePileZone.foundation,
        move.foundationIndex,
        recordSnapshot: false,
        animateFlight: true,
        flightDuration: const Duration(milliseconds: 220),
        flightArcLift: 20.0,
      );
    });

    if (_hasWon || !_isAutoCompleting) return;
    _autoCompleteTimer = Timer(
      const Duration(milliseconds: 105),
      _stepAutoComplete,
    );
  }

  // ---------------------------------------------------------------------------
  // Hints (shown when the player has been idle for a while)
  // ---------------------------------------------------------------------------

  void _restartIdleTimer() {
    _idleTimer?.cancel();
    if (_isAutoCompleting || _hasWon || _isGameOver) return;
    _idleTimer = Timer(_hintDelay, _showHint);
  }

  void _showHint() {
    if (!mounted || _hasWon || _isGameOver || _isAutoCompleting) return;
    final hint = _board.findHint(_drawThree);
    if (hint == null) return;
    setState(() {
      _hint = hint;
      _statusMessage = hint.message;
    });
    _hintController.repeat(reverse: true);
  }

  /// Clears the visible hint. Call inside setState (or where a rebuild follows).
  void _clearHint() {
    final hint = _hint;
    if (hint == null) return;
    if (_statusMessage == hint.message) _statusMessage = null;
    _hint = null;
    _hintController.reset();
  }

  void _onUserActivity() {
    if (_isAutoCompleting) return;
    if (_hint != null) setState(_clearHint);
    _restartIdleTimer();
  }

  // ---------------------------------------------------------------------------
  // Undo
  // ---------------------------------------------------------------------------

  void _pushSnapshot() {
    if (_history.length >= 30) {
      _history.removeAt(0);
    }
    _history.add(
      SolitaireSnapshot(board: _board.clone(), moves: _moves, score: _score),
    );
  }

  void _undo() {
    if (_history.isEmpty) return;
    _stopAutoComplete();
    final snap = _history.removeLast();
    setState(() {
      _clearFlights();
      _board = snap.board;
      _moves = snap.moves;
      _score = snap.score;
      _selected = null;
      _lastTapSelection = null;
      _lastTapTime = null;
      _statusMessage = null;
      _gameOverDismissed = false;
      _updateGameState();
    });
  }

  // ---------------------------------------------------------------------------
  // Save / restore
  // ---------------------------------------------------------------------------

  @override
  String get saveKey => 'solitaire';

  @override
  int get saveScore => _score;

  @override
  Map<String, dynamic> encodeSave() => {
    ..._board.toJson(),
    'history': [for (final s in _history) s.toJson()],
    'moves': _moves,
    'score': _score,
    'elapsed': _elapsedSeconds,
    'drawThree': _drawThree,
    'rewardedAdUsed': _hasUsedRewardedAd,
    'over': _hasWon || _isGameOver,
  };

  @override
  void onSaveLoaded(Map<String, dynamic>? data, int highScore) {
    if (data == null) {
      _startNewGame();
      setState(() => _ready = true);
      return;
    }

    _drawThree = data['drawThree'] == true;
    final board = SolitaireBoard.tryDecode(data);
    final moves = data['moves'];
    final score = data['score'];
    final elapsed = data['elapsed'];

    if (board == null ||
        moves is! int ||
        score is! int ||
        elapsed is! int ||
        board.totalCards != 52 ||
        data['over'] == true) {
      // Finished or unreadable: deal a new game (keeps the draw-1/3 choice).
      _startNewGame();
      setState(() => _ready = true);
      return;
    }

    final history = <SolitaireSnapshot>[];
    final rawHistory = data['history'];
    if (rawHistory is List) {
      for (final e in rawHistory) {
        final snapshot = SolitaireSnapshot.tryDecode(e);
        if (snapshot != null) history.add(snapshot);
      }
    }

    setState(() {
      _clearFlights();
      _board = board;
      _history
        ..clear()
        ..addAll(history);
      _selected = null;
      _lastTapSelection = null;
      _lastTapTime = null;
      _statusMessage = null;
      _moves = moves;
      _score = score;
      _elapsedSeconds = elapsed;
      _gameOverDismissed = false;
      _hasUsedRewardedAd = data['rewardedAdUsed'] == true;
      _updateGameState();
      _ready = true;
    });
    _startTimer();
    _dealController.forward(from: 0);
  }

  void _startNewGame() {
    _stopAutoComplete();
    setState(() {
      _clearFlights();
      _board = SolitaireBoard.deal(_random);
      _history.clear();
      _selected = null;
      _lastTapSelection = null;
      _lastTapTime = null;
      _statusMessage = null;
      _moves = 0;
      _score = 0;
      _elapsedSeconds = 0;
      _gameOverDismissed = false;
      _hasUsedRewardedAd = false;
      _updateGameState();
    });
    _startTimer();
    _dealController.forward(from: 0);
  }

  void _markRewardedAdUsed() {
    setState(() => _hasUsedRewardedAd = true);
    flushSave();
  }

  // ---------------------------------------------------------------------------
  // Moves and taps
  // ---------------------------------------------------------------------------

  void _onStockTap() {
    if (_isAutoCompleting) return;
    setState(() {
      _selected = null;
      _lastTapSelection = null;
      _lastTapTime = null;
      _statusMessage = null;
      if (_board.stock.isNotEmpty) {
        _pushSnapshot();
        final stockRect = _localRectOf(_stockKey);
        final count = min(_drawThree ? 3 : 1, _board.stock.length);
        final drawn = <SolitairePlayingCard>[];
        for (int i = 0; i < count; i++) {
          final card = _board.stock.removeLast().copyWith(faceUp: true);
          _board.waste.add(card);
          drawn.add(card);
        }

        if (stockRect != null) {
          for (int i = 0; i < drawn.length; i++) {
            final indexFromBottom = drawn.length - 1 - i;
            final toRect = _wasteCardRect(_board.waste.length, indexFromBottom);
            if (toRect != null) {
              _launchFlight(
                cards: [drawn[i]],
                fromRect: stockRect,
                toRect: toRect,
                flipFromBack: true,
                duration: const Duration(milliseconds: 260),
                delay: Duration(milliseconds: i * 45),
                arcLift: 10.0,
              );
            }
          }
        }
        _moves++;
      } else if (_board.waste.isNotEmpty) {
        _pushSnapshot();
        _board.stock = _board.waste.reversed
            .map((c) => c.copyWith(faceUp: false))
            .toList();
        _board.waste.clear();
        _moves++;
        _score = max(0, _score - 15);
      }
      _updateGameState();
    });
  }

  bool _executeMove(
    SolitaireSelection from,
    SolitairePileZone toZone,
    int toIdx, {
    bool recordSnapshot = true,
    bool animateFlight = true,
    Duration flightDuration = const Duration(milliseconds: 230),
    double flightArcLift = 14.0,
  }) {
    if (from.zone == toZone && from.pileIndex == toIdx) return false;
    final moving = _board.movingCardsFor(from);
    if (moving.isEmpty) return false;

    if (toZone == SolitairePileZone.foundation) {
      if (moving.length != 1) return false;
      if (!_board.canPlaceOnFoundation(moving.first, toIdx)) return false;
    } else if (toZone == SolitairePileZone.tableau) {
      if (!_board.canPlaceOnTableau(moving.first, toIdx)) return false;
    } else {
      return false;
    }

    // Measure source geometry BEFORE mutating the board.
    Rect? fromRect;
    double sourceStep = 20.0;
    if (animateFlight) {
      if (from.zone == SolitairePileZone.waste) {
        fromRect = _wasteCardRect(_board.waste.length, 0);
      } else if (from.zone == SolitairePileZone.foundation) {
        fromRect = _localRectOf(_foundationKeys[from.pileIndex]);
      } else if (from.zone == SolitairePileZone.tableau) {
        final colRect = _localRectOf(_tableauKeys[from.pileIndex]);
        final stockRect = _localRectOf(_stockKey);
        final pileLen = _board.tableau[from.pileIndex].length;
        if (colRect != null && stockRect != null) {
          sourceStep = solitaireTableauStep(
            pileLen,
            colRect.height,
            stockRect.height,
          );
        }
        fromRect = _tableauCardRect(from.pileIndex, from.cardIndex, pileLen);
      }
    }

    if (recordSnapshot) {
      _pushSnapshot();
    }

    int deltaScore = 0;
    if (from.zone == SolitairePileZone.waste) {
      _board.waste.removeLast();
      if (toZone == SolitairePileZone.foundation) deltaScore += 10;
      if (toZone == SolitairePileZone.tableau) deltaScore += 5;
    } else if (from.zone == SolitairePileZone.foundation) {
      _board.foundations[from.pileIndex].removeLast();
      if (toZone == SolitairePileZone.tableau) deltaScore -= 15;
    } else if (from.zone == SolitairePileZone.tableau) {
      final sourcePile = _board.tableau[from.pileIndex];
      sourcePile.removeRange(from.cardIndex, sourcePile.length);
      if (sourcePile.isNotEmpty && !sourcePile.last.faceUp) {
        sourcePile.last = sourcePile.last.copyWith(faceUp: true);
        deltaScore += 5;
      }
      if (toZone == SolitairePileZone.foundation) deltaScore += 10;
    }

    final int destStartIdx;
    if (toZone == SolitairePileZone.foundation) {
      destStartIdx = _board.foundations[toIdx].length;
      _board.foundations[toIdx].add(moving.first.copyWith(faceUp: true));
    } else {
      destStartIdx = _board.tableau[toIdx].length;
      _board.tableau[toIdx].addAll(moving);
    }

    if (animateFlight && fromRect != null) {
      Rect? toRect;
      if (toZone == SolitairePileZone.foundation) {
        toRect = _localRectOf(_foundationKeys[toIdx]);
      } else {
        final destLen = _board.tableau[toIdx].length;
        toRect = _tableauCardRect(toIdx, destStartIdx, destLen);
      }
      if (toRect != null) {
        _launchFlight(
          cards: moving.map((c) => c.copyWith(faceUp: true)).toList(),
          fromRect: fromRect,
          toRect: toRect,
          stackStep: sourceStep,
          duration: flightDuration,
          arcLift: flightArcLift,
        );
      }
    }

    _moves++;
    _score = max(0, _score + deltaScore);
    _selected = null;
    _lastTapSelection = null;
    _lastTapTime = null;
    if (!_isAutoCompleting) {
      _statusMessage = null;
    }
    if (_hasWon) {
      _timer?.cancel();
    }
    _updateGameState();
    return true;
  }

  bool _tryAutoFoundation(SolitaireSelection sel) {
    if (sel.zone == SolitairePileZone.foundation) return false;
    final moving = _board.movingCardsFor(sel);
    if (moving.length != 1) return false;
    for (int f = 0; f < 4; f++) {
      if (_board.canPlaceOnFoundation(moving.first, f)) {
        return _executeMove(sel, SolitairePileZone.foundation, f);
      }
    }
    return false;
  }

  void _handleCardTap(SolitaireSelection sel) {
    if (_isAutoCompleting) return;
    final now = DateTime.now();
    final isDoubleTap =
        _lastTapSelection != null &&
        _lastTapSelection!.zone == sel.zone &&
        _lastTapSelection!.pileIndex == sel.pileIndex &&
        _lastTapSelection!.cardIndex == sel.cardIndex &&
        _lastTapTime != null &&
        now.difference(_lastTapTime!) < const Duration(milliseconds: 320);

    _lastTapSelection = sel;
    _lastTapTime = now;

    if (isDoubleTap) {
      final moving = _board.movingCardsFor(sel);
      if (moving.length == 1 && sel.zone != SolitairePileZone.foundation) {
        if (_board.canGoToAnyFoundation(moving.first)) {
          setState(() {
            _tryAutoFoundation(sel);
          });
          return;
        }
      }
    }

    if (sel.zone == SolitairePileZone.waste) {
      _onWasteTap();
    } else if (sel.zone == SolitairePileZone.tableau) {
      _onTableauCardTap(sel.pileIndex, sel.cardIndex);
    }
  }

  void _onWasteTap() {
    if (_board.waste.isEmpty || _isAutoCompleting) return;
    setState(() {
      _statusMessage = null;
      if (_selected?.zone == SolitairePileZone.waste) {
        _selected = null;
      } else {
        _selected = const SolitaireSelection(
          zone: SolitairePileZone.waste,
          pileIndex: 0,
        );
      }
    });
  }

  void _onFoundationTap(int fIdx) {
    if (_isAutoCompleting) return;
    setState(() {
      _statusMessage = null;
      _lastTapSelection = null;
      _lastTapTime = null;
      if (_selected != null) {
        if (_executeMove(_selected!, SolitairePileZone.foundation, fIdx)) {
          return;
        }
      }
      if (_board.foundations[fIdx].isNotEmpty) {
        final already =
            _selected?.zone == SolitairePileZone.foundation &&
            _selected?.pileIndex == fIdx;
        _selected = already
            ? null
            : SolitaireSelection(
                zone: SolitairePileZone.foundation,
                pileIndex: fIdx,
              );
      } else {
        _selected = null;
      }
    });
  }

  void _onTableauCardTap(int colIdx, int cardIdx) {
    if (_isAutoCompleting) return;
    final pile = _board.tableau[colIdx];
    if (pile.isEmpty) {
      _onTableauEmptyTap(colIdx);
      return;
    }

    final tapped = pile[cardIdx];
    if (!tapped.faceUp) return;

    setState(() {
      _statusMessage = null;
      if (_selected != null) {
        if (_selected!.zone == SolitairePileZone.tableau &&
            _selected!.pileIndex == colIdx &&
            _selected!.cardIndex == cardIdx) {
          _selected = null;
          return;
        }
        if (_executeMove(_selected!, SolitairePileZone.tableau, colIdx)) {
          return;
        }
      }
      _selected = SolitaireSelection(
        zone: SolitairePileZone.tableau,
        pileIndex: colIdx,
        cardIndex: cardIdx,
      );
    });
  }

  void _onTableauEmptyTap(int colIdx) {
    if (_selected == null || _isAutoCompleting) return;
    setState(() {
      _lastTapSelection = null;
      _lastTapTime = null;
      if (!_executeMove(_selected!, SolitairePileZone.tableau, colIdx)) {
        _statusMessage = 'Only a King can start an empty column.';
      }
    });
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
    final primary = isDark ? AppColors.primaryDark : AppColors.primaryLight;
    final fgSecondary = isDark
        ? AppColors.foregroundSecondaryDark
        : AppColors.foregroundSecondaryLight;

    final showGameOver = _isGameOver && !_gameOverDismissed;
    final showAutoComplete = _canAutoComplete;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _onUserActivity(),
      child: Scaffold(
        appBar: AppBar(title: const Text('SOLITAIRE'), centerTitle: true),
        body: SafeArea(
          child: Stack(
            key: _stackKey,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GameStatPill(
                            label: 'SCORE',
                            value: '$_score',
                            isDark: isDark,
                            animateChanges: false,
                            tabularFigures: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GameStatPill(
                            label: 'MOVES',
                            value: '$_moves',
                            isDark: isDark,
                            animateChanges: false,
                            tabularFigures: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GameStatPill(
                            label: 'TIME',
                            value: _formattedTime,
                            isDark: isDark,
                            animateChanges: false,
                            tabularFigures: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _isAutoCompleting
                                ? null
                                : () {
                                    setState(() {
                                      _drawThree = !_drawThree;
                                      _selected = null;
                                      _updateGameState();
                                    });
                                  },
                            child: Text(_drawThree ? 'Draw 3' : 'Draw 1'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _history.isNotEmpty ? _undo : null,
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
                              onPressed: _startNewGame,
                              child: const Icon(Icons.refresh_rounded),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Stock, waste (fanned up to 3 in Draw 3 mode) and the four foundations
                    SolitaireTopRow(
                      stock: _board.stock,
                      waste: _board.waste,
                      foundations: _board.foundations,
                      selected: _selected,
                      hint: _hint,
                      hintAnimation: _hintController,
                      isDark: isDark,
                      drawThree: _drawThree,
                      stockKey: _stockKey,
                      wasteKey: _wasteKey,
                      foundationKeys: _foundationKeys,
                      hiddenCardIds: _hiddenCardIds,
                      canPlaceOnFoundation: _board.canPlaceOnFoundation,
                      onStockTap: _onStockTap,
                      onWasteTap: () => _handleCardTap(
                        const SolitaireSelection(
                          zone: SolitairePileZone.waste,
                          pileIndex: 0,
                        ),
                      ),
                      onWasteDragStarted: () {
                        if (_isAutoCompleting) return;
                        setState(() {
                          _selected = const SolitaireSelection(
                            zone: SolitairePileZone.waste,
                            pileIndex: 0,
                          );
                        });
                      },
                      onFoundationTap: _onFoundationTap,
                      onFoundationDrop: (f) {
                        if (_isAutoCompleting) return;
                        setState(() {
                          if (_selected != null) {
                            _executeMove(
                              _selected!,
                              SolitairePileZone.foundation,
                              f,
                              animateFlight: false,
                            );
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 12),

                    // 7 tableau columns
                    Expanded(
                      child: SolitaireTableauArea(
                        tableau: _board.tableau,
                        selected: _selected,
                        hint: _hint,
                        hintAnimation: _hintController,
                        dealAnimation: _dealController,
                        isDark: isDark,
                        tableauKeys: _tableauKeys,
                        hiddenCardIds: _hiddenCardIds,
                        canPlaceOnTableau: _board.canPlaceOnTableau,
                        onDrop: (col) {
                          if (_isAutoCompleting) return;
                          setState(() {
                            if (_selected != null) {
                              _executeMove(
                                _selected!,
                                SolitairePileZone.tableau,
                                col,
                                animateFlight: false,
                              );
                            }
                          });
                        },
                        onCardTap: (col, cardIdx) => _handleCardTap(
                          SolitaireSelection(
                            zone: SolitairePileZone.tableau,
                            pileIndex: col,
                            cardIndex: cardIdx,
                          ),
                        ),
                        onEmptyTap: _onTableauEmptyTap,
                        onDragStarted: (col, cardIdx) {
                          if (_isAutoCompleting) return;
                          setState(() {
                            _selected = SolitaireSelection(
                              zone: SolitairePileZone.tableau,
                              pileIndex: col,
                              cardIndex: cardIdx,
                            );
                          });
                        },
                      ),
                    ),

                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: showAutoComplete
                          ? Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: FilledButton.icon(
                                onPressed: _startAutoComplete,
                                icon: const Icon(Icons.auto_awesome_rounded),
                                label: const Text('Auto-Complete'),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 4),
                    GameStatusText(
                      text:
                          _statusMessage ??
                          'Tap or double-tap a card, tap a pile to move, or drag cards',
                      style: theme.textTheme.bodySmall,
                      color: _statusMessage != null ? primary : fgSecondary,
                    ),
                  ],
                ),
              ),

              // Flying card animations rendered cleanly above the board
              SolitaireFlyingCardsLayer(flights: _flights, isDark: isDark),

              SolitaireWinOverlay(
                hasWon: _hasWon,
                isDark: isDark,
                score: _score,
                moves: _moves,
                time: _formattedTime,
                onPlayAgain: _startNewGame,
              ),

              // Confetti while the win screen is showing
              if (_hasWon)
                ConfettiLayer(
                  animation: _confettiController,
                  particles: _confetti,
                ),

              // Game-over overlay: no productive moves left
              GameOverOverlay(
                visible: showGameOver,
                isDark: isDark,
                title: 'GAME OVER',
                subtitle: 'No more moves available',
                statsWidget: SolitaireResultSummary(
                  score: _score,
                  moves: _moves,
                  time: _formattedTime,
                  isDark: isDark,
                ),
                rewardLabel: _canUndo ? 'Watch ad to undo one move' : null,
                onRewarded: _canUndo ? _undo : null,
                onAdAttempted: _canUndo ? _markRewardedAdUsed : null,
                hasUsedRewardedAd: _hasUsedRewardedAd,
                onUndo: _canUndo ? _undo : null,
                undoLabel: 'Undo',
                restartLabel: 'New Game',
                restartIcon: Icons.play_arrow_rounded,
                onRestart: _startNewGame,
                onDismiss: () => setState(() => _gameOverDismissed = true),
                dismissLabel: 'View board',
                duration: const Duration(milliseconds: 260),
                backgroundAlpha: 0.92,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
