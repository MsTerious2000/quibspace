import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/local/current_user.dart';
import 'package:quibspace/data/providers/auth_providers.dart';
import 'package:uuid/uuid.dart';

/// Reads and writes CalQNote notes (the `calqnotes` table).
///
/// Deleting is soft (`deleted_at`), and every content change bumps
/// `updated_at`, so a row with `updated_at > synced_at` is waiting to sync.
class CalQNoteRepository {
  CalQNoteRepository(this._db);

  final AppDatabase _db;
  static const Uuid _uuid = Uuid();

  /// Active notes, most recently edited first.
  Stream<List<CalQNote>> watchAll() {
    final query = _db.select(_db.calQNotes)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.watch();
  }

  Future<CalQNote?> getById(String id) {
    final query = _db.select(_db.calQNotes)
      ..where((t) => t.id.equals(id) & t.deletedAt.isNull());
    return query.getSingleOrNull();
  }

  /// Creates a note and returns its id.
  Future<String> create({String content = ''}) async {
    final String id = _uuid.v4();
    final DateTime now = DateTime.now();
    final String userId = await _db.currentUserId();
    await _db
        .into(_db.calQNotes)
        .insert(
          CalQNotesCompanion.insert(
            id: id,
            userId: userId,
            content: Value(content),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  Future<void> saveContent(String id, String content) async {
    await (_db.update(_db.calQNotes)..where((t) => t.id.equals(id))).write(
      CalQNotesCompanion(
        content: Value(content),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> softDelete(String id) async {
    final DateTime now = DateTime.now();
    await (_db.update(_db.calQNotes)..where((t) => t.id.equals(id))).write(
      CalQNotesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  }

  Future<void> restore(String id) async {
    await (_db.update(_db.calQNotes)..where((t) => t.id.equals(id))).write(
      CalQNotesCompanion(
        deletedAt: const Value<DateTime?>(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}

final calqNoteRepositoryProvider = Provider<CalQNoteRepository>(
  (ref) => CalQNoteRepository(ref.watch(appDatabaseProvider)),
);

/// Live list of active notes for the list screen.
final calQNotesProvider = StreamProvider<List<CalQNote>>(
  (ref) => ref.watch(calqNoteRepositoryProvider).watchAll(),
);
