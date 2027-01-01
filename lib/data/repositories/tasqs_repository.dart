import 'package:drift/drift.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/local/current_user.dart';
import 'package:uuid/uuid.dart';

class TasQWithItems {
  const TasQWithItems({required this.tasq, required this.items});

  final Tasq tasq;
  final List<TasqItem> items;
}

class TasQsRepository {
  final AppDatabase _db;
  final Uuid _uuid = const Uuid();

  TasQsRepository(this._db);

  Stream<List<TasQWithItems>> watchAll() {
    final query =
        _db.select(_db.tasqs).join([
            leftOuterJoin(
              _db.tasqItems,
              _db.tasqItems.tasqId.equalsExp(_db.tasqs.id) &
                  _db.tasqItems.deletedAt.isNull(),
            ),
          ])
          ..where(_db.tasqs.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.desc(_db.tasqs.createdAt),
            OrderingTerm.asc(_db.tasqItems.rowNo),
          ]);

    return query.watch().map((rows) {
      final result = <String, ({Tasq tasq, List<TasqItem> items})>{};
      for (final row in rows) {
        final tasq = row.readTable(_db.tasqs);
        final entry = result.putIfAbsent(
          tasq.id,
          () => (tasq: tasq, items: <TasqItem>[]),
        );
        final item = row.readTableOrNull(_db.tasqItems);
        if (item != null) entry.items.add(item);
      }
      return result.values
          .map((entry) => TasQWithItems(tasq: entry.tasq, items: entry.items))
          .toList();
    });
  }

  Future<void> saveTasq({
    String? id,
    required String title,
    List<String> descriptions = const [],
  }) async {
    final tasqId = id ?? _uuid.v7();
    final userId = await _db.currentUserId();
    await _db.transaction(() async {
      final now = DateTime.now();
      if (id == null) {
        await _db
            .into(_db.tasqs)
            .insert(
              TasqsCompanion.insert(
                id: tasqId,
                userId: userId,
                title: title.trim(),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        await (_db.update(_db.tasqs)..where((t) => t.id.equals(id))).write(
          TasqsCompanion(title: Value(title.trim()), updatedAt: Value(now)),
        );
        await (_db.update(
          _db.tasqItems,
        )..where((i) => i.tasqId.equals(id) & i.deletedAt.isNull())).write(
          TasqItemsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
        );
      }
      await _addItems(tasqId, descriptions, now);
    });
  }

  Future<void> add({
    required String title,
    List<String> descriptions = const [],
  }) {
    return saveTasq(title: title, descriptions: descriptions);
  }

  Future<void> update(String id, {String? title}) async {
    if (title == null) return;
    await (_db.update(_db.tasqs)..where((t) => t.id.equals(id))).write(
      TasqsCompanion(
        title: Value(title.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> replaceItems(String tasqId, List<String> descriptions) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      await (_db.update(
        _db.tasqItems,
      )..where((i) => i.tasqId.equals(tasqId) & i.deletedAt.isNull())).write(
        TasqItemsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
      );
      await (_db.update(_db.tasqs)..where((t) => t.id.equals(tasqId))).write(
        TasqsCompanion(updatedAt: Value(now)),
      );
      await _addItems(tasqId, descriptions, now);
    });
  }

  Future<void> addItems(String tasqId, List<String> descriptions) async {
    await _db.transaction(() async {
      final now = DateTime.now();
      await _addItems(tasqId, descriptions, now);
      await (_db.update(_db.tasqs)..where((t) => t.id.equals(tasqId))).write(
        TasqsCompanion(updatedAt: Value(now)),
      );
    });
  }

  Future<void> _addItems(
    String tasqId,
    List<String> descriptions,
    DateTime now,
  ) async {
    for (var i = 0; i < descriptions.length; i++) {
      final description = descriptions[i].trim();
      if (description.isEmpty) continue;
      await _db
          .into(_db.tasqItems)
          .insert(
            TasqItemsCompanion.insert(
              id: _uuid.v7(),
              tasqId: tasqId,
              rowNo: i + 1,
              description: description,
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    }
  }

  Future<void> updateItem(String itemId, {bool? isCompleted}) async {
    final now = DateTime.now();
    await _db.transaction(() async {
      final item = await (_db.select(
        _db.tasqItems,
      )..where((i) => i.id.equals(itemId))).getSingleOrNull();
      if (item == null) return;

      await (_db.update(
        _db.tasqItems,
      )..where((i) => i.id.equals(itemId))).write(
        TasqItemsCompanion(
          isCompleted: isCompleted != null
              ? Value(isCompleted)
              : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
      await (_db.update(_db.tasqs)..where((t) => t.id.equals(item.tasqId)))
          .write(TasqsCompanion(updatedAt: Value(now)));
    });
  }

  Future<void> softDelete(String id) {
    final now = DateTime.now();
    return (_db.update(_db.tasqs)..where((t) => t.id.equals(id))).write(
      TasqsCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  Future<void> hardDelete(String id) {
    return (_db.delete(_db.tasqs)..where((t) => t.id.equals(id))).go();
  }
}
