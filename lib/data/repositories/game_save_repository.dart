import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/local/current_user.dart';
import 'package:uuid/uuid.dart';

class GameSaveData {
  const GameSaveData({this.state, this.score = 0, this.highScore = 0});

  final Map<String, dynamic>? state;
  final int score;
  final int highScore;
}

class GameSaveRepository {
  GameSaveRepository(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  static GameSaveRepository? shared;

  String _rowIdForKey(String saveKey) {
    // If already a 36-char UUID, keep it; otherwise derive a deterministic
    // UUIDv5, so every call (and every device) maps a game to the same row.
    if (saveKey.length == 36) return saveKey;
    return _uuid.v5(Namespace.url.value, 'quibspace.game/$saveKey');
  }

  Future<GameSave?> _row(String saveKey) {
    final String id = _rowIdForKey(saveKey);
    return (_db.select(
      _db.gameSaves,
    )..where((g) => g.id.equals(id))).getSingleOrNull();
  }

  Future<GameSaveData?> load(String saveKey) async {
    final row = await _row(saveKey);
    if (row == null) return null;

    Map<String, dynamic>? state;
    if (row.deletedAt == null) {
      try {
        final decoded = jsonDecode(row.stateJson);
        if (decoded is Map<String, dynamic>) state = decoded;
      } catch (e) {
        state = null;
        throw Exception('Cannot load game data! $e');
      }
    }

    return GameSaveData(
      state: state,
      score: row.score,
      highScore: row.highScore,
    );
  }

  Future<void> save(
    String saveKey,
    Map<String, dynamic> state, {
    int score = 0,
    int highScore = 0,
  }) async {
    final String id = _rowIdForKey(saveKey);
    final existing = await _row(saveKey);
    final userId = await _db.currentUserId();
    final best = max(max(highScore, score), existing?.highScore ?? 0);
    await _db
        .into(_db.gameSaves)
        .insertOnConflictUpdate(
          GameSavesCompanion(
            id: Value(id),
            gameKey: Value(saveKey),
            userId: Value(userId),
            stateJson: Value(jsonEncode(state)),
            score: Value(score),
            highScore: Value(best),
            updatedAt: Value(DateTime.now()),
            syncedAt: const Value<DateTime?>(null),
            deletedAt: const Value<DateTime?>(null),
          ),
        );
  }

  Future<void> clear(String saveKey) async {
    final String id = _rowIdForKey(saveKey);
    await (_db.update(_db.gameSaves)..where((t) => t.id.equals(id))).write(
      GameSavesCompanion(
        deletedAt: Value(DateTime.now()),
        updatedAt: Value(DateTime.now()),
        syncedAt: const Value<DateTime?>(null),
      ),
    );
  }
}
