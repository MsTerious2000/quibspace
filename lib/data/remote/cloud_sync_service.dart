import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';
import 'package:quibspace/core/constants/storage_keys.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/local/current_user.dart';
import 'package:quibspace/data/remote/laravel_auth_api.dart';
import 'package:quibspace/data/remote/sync_metadata.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CloudSyncService {
  CloudSyncService({
    required this._database,
    required this._api,
    Connectivity? connectivity,
  }) : _connectivity = connectivity ?? Connectivity();

  static const lastSuccessfulSyncKey = StorageKeys.cloudLastSuccessfulSync;
  static const _appStateRecordId = 'snapshot';
  static const _minute = Duration(minutes: 1);

  final AppDatabase _database;
  final LaravelAuthApi _api;
  final Connectivity _connectivity;
  Timer? _timer;
  bool _isSyncing = false;

  void dispose() {
    _timer?.cancel();
  }

  void startAutomaticSync(AccountSession? Function() currentSession) {
    if (_timer != null) return;
    unawaited(_syncAutomatically(currentSession));
    _timer = Timer.periodic(
      _minute,
      (_) => unawaited(_syncAutomatically(currentSession)),
    );
  }

  Future<void> syncNow(AccountSession session) async {
    if (_isSyncing) {
      throw StateError('A data sync is already running.');
    }
    _isSyncing = true;
    try {
      await _ensureOnline();
      final refreshedSession = await _api.refreshAccount(session);
      if (!refreshedSession.isPro) {
        throw StateError('Cloud sync is available to QuibSpace Pro members.');
      }
      await _syncProAccount(refreshedSession);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncAutomatically(
    AccountSession? Function() currentSession,
  ) async {
    if (_isSyncing ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final session = currentSession();
    if (session == null) return;

    _isSyncing = true;
    try {
      await _ensureOnline();
      final refreshedSession = await _api.refreshAccount(session);
      if (refreshedSession.isPro) {
        await _syncProAccount(refreshedSession);
      }
    } catch (error, stackTrace) {
      debugPrint('Automatic cloud sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _syncProAccount(AccountSession session) async {
    final preferences = await SharedPreferences.getInstance();
    // Drift stores dates with second precision, so back off by a second to
    // avoid marking a row that was edited mid-sync as already synced.
    final cutoff = DateTime.now().subtract(const Duration(seconds: 1));
    final localData = await _collectLocalData(preferences);
    final remoteData = await _api.syncData(session, localData);
    await _applyRemoteData(remoteData, preferences);
    await _markLocalRowsSynced(cutoff);
    final saved = await preferences.setInt(
      lastSuccessfulSyncKey,
      DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    if (!saved) throw StateError('Unable to record the sync completion time.');
  }

  /// Stamps `synced_at` on every local row that was pushed in this sync, so
  /// `updated_at > synced_at` only matches rows with unsynced changes.
  Future<void> _markLocalRowsSynced(DateTime cutoff) async {
    final syncedAt = DateTime.now();
    await _database.transaction(() async {
      await (_database.update(_database.tasqs)
            ..where((t) => t.updatedAt.isSmallerOrEqualValue(cutoff)))
          .write(TasqsCompanion(syncedAt: Value(syncedAt)));
      await (_database.update(_database.tasqItems)
            ..where((t) => t.updatedAt.isSmallerOrEqualValue(cutoff)))
          .write(TasqItemsCompanion(syncedAt: Value(syncedAt)));
      await (_database.update(_database.calQNotes)
            ..where((t) => t.updatedAt.isSmallerOrEqualValue(cutoff)))
          .write(CalQNotesCompanion(syncedAt: Value(syncedAt)));
      await (_database.update(_database.gameSaves)
            ..where((t) => t.updatedAt.isSmallerOrEqualValue(cutoff)))
          .write(GameSavesCompanion(syncedAt: Value(syncedAt)));
    });
  }

  Future<void> _ensureOnline() async {
    final results = await _connectivity.checkConnectivity();
    if (!results.any((result) => result != ConnectivityResult.none)) {
      throw StateError('Cloud sync requires an internet connection.');
    }
  }

  Future<Map<String, dynamic>> _collectLocalData(
    SharedPreferences preferences,
  ) async {
    final now = DateTime.now().toUtc();
    var appStateUpdatedAt = preferences.getInt(cloudAppStateUpdatedAtKey);
    if (appStateUpdatedAt == null) {
      appStateUpdatedAt = now.millisecondsSinceEpoch;
      final saved = await preferences.setInt(
        cloudAppStateUpdatedAtKey,
        appStateUpdatedAt,
      );
      if (!saved) throw StateError('Unable to track local app settings.');
    }
    return <String, dynamic>{
      'tasqs': (await _database.select(_database.tasqs).get())
          .map(
            (row) => {
              'id': row.id,
              'title': row.title,
              'created_at': row.createdAt.toUtc().toIso8601String(),
              'updated_at': row.updatedAt.toUtc().toIso8601String(),
              'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'tasq_items': (await _database.select(_database.tasqItems).get())
          .map(
            (row) => {
              'id': row.id,
              'tasq_id': row.tasqId,
              'row_no': row.rowNo,
              'description': row.description,
              'is_completed': row.isCompleted,
              'created_at': row.createdAt.toUtc().toIso8601String(),
              'updated_at': row.updatedAt.toUtc().toIso8601String(),
              'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'calqnotes': (await _database.select(_database.calQNotes).get())
          .map(
            (row) => {
              'id': row.id,
              'content': row.content,
              'created_at': row.createdAt.toUtc().toIso8601String(),
              'updated_at': row.updatedAt.toUtc().toIso8601String(),
              'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'game_saves': (await _database.select(_database.gameSaves).get())
          .map(
            (row) => {
              'id': row.id,
              'game_key': row.gameKey,
              'state_json': row.stateJson,
              'score': row.score,
              'high_score': row.highScore,
              'created_at': row.createdAt.toUtc().toIso8601String(),
              'updated_at': row.updatedAt.toUtc().toIso8601String(),
              'deleted_at': row.deletedAt?.toUtc().toIso8601String(),
            },
          )
          .toList(),
      'app_state': [
        {
          'id': _appStateRecordId,
          'updated_at': DateTime.fromMillisecondsSinceEpoch(
            appStateUpdatedAt,
            isUtc: true,
          ).toIso8601String(),
          'data': _readAppState(preferences),
        },
      ],
    };
  }

  Map<String, Object?> _readAppState(SharedPreferences preferences) => {
    'recent_items': preferences.getString(StorageKeys.recentItems),
    'theme_mode': preferences.getString(StorageKeys.themeMode),
    'sqripture_version': preferences.getString(StorageKeys.sqriptureVersion),
    'sqripture_book': preferences.getInt(StorageKeys.sqriptureBook) ?? 0,
    'sqripture_chapter': preferences.getInt(StorageKeys.sqriptureChapter) ?? 0,
    'sqripture_font_size':
        preferences.getDouble(StorageKeys.sqriptureFontSize) ?? 18,
    'sqripture_serif': preferences.getBool(StorageKeys.sqriptureSerif) ?? false,
    'sqripture_bookmarks':
        preferences.getString(StorageKeys.sqriptureBookmarks),
  };

  Future<void> _applyRemoteData(
    Map<String, dynamic> data,
    SharedPreferences preferences,
  ) async {
    final userId = await _database.currentUserId();
    await _database.transaction(() async {
      await _mergeIfNewer<Tasq>(
        records: _readRecords(data, 'tasqs'),
        findLocal: (id) => (_database.select(_database.tasqs)
              ..where((row) => row.id.equals(id)))
            .getSingleOrNull(),
        localUpdatedAt: (row) => row.updatedAt,
        upsert: (id, record, updatedAt, _) => _database
            .into(_database.tasqs)
            .insertOnConflictUpdate(
              TasqsCompanion.insert(
                id: id,
                userId: userId,
                title: record['title'] as String,
                createdAt: Value(_parseDate(record['created_at'])),
                updatedAt: Value(updatedAt),
                syncedAt: Value(DateTime.now()),
                deletedAt: Value(_nullableDate(record['deleted_at'])),
              ),
            ),
      );
      await _mergeIfNewer<TasqItem>(
        records: _readRecords(data, 'tasq_items'),
        findLocal: (id) => (_database.select(_database.tasqItems)
              ..where((row) => row.id.equals(id)))
            .getSingleOrNull(),
        localUpdatedAt: (row) => row.updatedAt,
        upsert: (id, record, updatedAt, _) => _database
            .into(_database.tasqItems)
            .insertOnConflictUpdate(
              TasqItemsCompanion.insert(
                id: id,
                tasqId: record['tasq_id'] as String,
                rowNo: record['row_no'] as int,
                description: record['description'] as String,
                isCompleted: Value(_asBool(record['is_completed'])),
                createdAt: Value(_parseDate(record['created_at'])),
                updatedAt: Value(updatedAt),
                syncedAt: Value(DateTime.now()),
                deletedAt: Value(_nullableDate(record['deleted_at'])),
              ),
            ),
      );
      await _mergeIfNewer<CalQNote>(
        records: _readRecords(data, 'calqnotes'),
        findLocal: (id) => (_database.select(_database.calQNotes)
              ..where((row) => row.id.equals(id)))
            .getSingleOrNull(),
        localUpdatedAt: (row) => row.updatedAt,
        upsert: (id, record, updatedAt, _) => _database
            .into(_database.calQNotes)
            .insertOnConflictUpdate(
              CalQNotesCompanion.insert(
                id: id,
                userId: userId,
                content: Value((record['content'] as String?) ?? ''),
                createdAt: Value(_parseDate(record['created_at'])),
                updatedAt: Value(updatedAt),
                syncedAt: Value(DateTime.now()),
                deletedAt: Value(_nullableDate(record['deleted_at'])),
              ),
            ),
      );
      await _mergeIfNewer<GameSave>(
        records: _readRecords(data, 'game_saves'),
        findLocal: (id) => (_database.select(_database.gameSaves)
              ..where((row) => row.id.equals(id)))
            .getSingleOrNull(),
        localUpdatedAt: (row) => row.updatedAt,
        upsert: (id, record, updatedAt, local) {
          final gameKey =
              (record['game_key'] as String?) ?? local?.gameKey ?? '';
          return _database
              .into(_database.gameSaves)
              .insertOnConflictUpdate(
                GameSavesCompanion.insert(
                  id: id,
                  gameKey: gameKey,
                  userId: Value(userId),
                  stateJson: record['state_json'] as String,
                  score: Value(record['score'] as int),
                  highScore: Value(record['high_score'] as int),
                  createdAt: Value(_parseDate(record['created_at'])),
                  updatedAt: Value(updatedAt),
                  syncedAt: Value(DateTime.now()),
                  deletedAt: Value(_nullableDate(record['deleted_at'])),
                ),
              );
        },
      );
    });

    final appStates = _readRecords(data, 'app_state');
    if (appStates.isEmpty) return;
    final appState = appStates.first;
    final remoteUpdatedAt = _parseDate(appState['updated_at']);
    final localUpdatedAt = DateTime.fromMillisecondsSinceEpoch(
      preferences.getInt(cloudAppStateUpdatedAtKey) ?? 0,
      isUtc: true,
    );
    if (remoteUpdatedAt.isBefore(localUpdatedAt)) return;

    final values = appState['data'] as Map<String, dynamic>;
    await _writeOptionalString(
      preferences,
      StorageKeys.recentItems,
      values['recent_items'] as String?,
    );
    await _writeOptionalString(
      preferences,
      StorageKeys.themeMode,
      values['theme_mode'] as String?,
    );
    await _writeOptionalString(
      preferences,
      StorageKeys.sqriptureVersion,
      values['sqripture_version'] as String?,
    );
    await preferences.setInt(
      StorageKeys.sqriptureBook,
      values['sqripture_book'] as int,
    );
    await preferences.setInt(
      StorageKeys.sqriptureChapter,
      values['sqripture_chapter'] as int,
    );
    await preferences.setDouble(
      StorageKeys.sqriptureFontSize,
      (values['sqripture_font_size'] as num).toDouble(),
    );
    await preferences.setBool(
      StorageKeys.sqriptureSerif,
      values['sqripture_serif'] as bool,
    );
    await _writeOptionalString(
      preferences,
      StorageKeys.sqriptureBookmarks,
      values['sqripture_bookmarks'] as String?,
    );
    await preferences.setInt(
      cloudAppStateUpdatedAtKey,
      remoteUpdatedAt.millisecondsSinceEpoch,
    );
  }

  /// Applies last-write-wins merging across any synced Drift table.
  Future<void> _mergeIfNewer<T>({
    required List<Map<String, dynamic>> records,
    required Future<T?> Function(String id) findLocal,
    required DateTime Function(T row) localUpdatedAt,
    required Future<void> Function(
      String id,
      Map<String, dynamic> record,
      DateTime updatedAt,
      T? local,
    )
    upsert,
  }) async {
    for (final record in records) {
      final id = record['id'] as String;
      final local = await findLocal(id);
      final updatedAt = _parseDate(record['updated_at']);
      if (local != null && updatedAt.isBefore(localUpdatedAt(local).toUtc())) {
        continue;
      }
      await upsert(id, record, updatedAt, local);
    }
  }

  List<Map<String, dynamic>> _readRecords(
    Map<String, dynamic> data,
    String key,
  ) {
    final records = data[key];
    if (records == null) return const [];
    return (records as List<dynamic>)
        .map((record) => record as Map<String, dynamic>)
        .toList();
  }

  // MySQL booleans can arrive as 0/1 unless the Laravel model casts them.
  bool _asBool(Object? value) => value == true || value == 1 || value == '1';

  DateTime _parseDate(Object? value) => DateTime.parse(value as String).toUtc();

  DateTime? _nullableDate(Object? value) =>
      value == null ? null : _parseDate(value);

  Future<void> _writeOptionalString(
    SharedPreferences preferences,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await preferences.remove(key);
    } else {
      await preferences.setString(key, value);
    }
  }
}
