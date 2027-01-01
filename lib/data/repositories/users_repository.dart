import 'package:drift/drift.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/local/current_user.dart';

class UsersRepository {
  final AppDatabase _db;

  UsersRepository(this._db);

  // Returns the local profile, creating a guest one on first launch.
  Future<User> getOrCreateProfile() async {
    final id = await _db.currentUserId();
    return (_db.select(_db.users)..where((u) => u.id.equals(id))).getSingle();
  }

  // Watches the single profile. Emits null only before it's created.
  Stream<User?> watchProfile() {
    return (_db.select(_db.users)
          ..where((u) => u.deletedAt.isNull())
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<void> updateName(String id, String name) {
    return (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        name: Value(name.trim()),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> attachGoogleAccount(
    String id, {
    required String name,
    required String email,
    String? avatarUrl,
    required String googleSubjectId,
  }) {
    return (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        name: Value(name),
        email: Value(email),
        avatarUrl: Value(avatarUrl),
        authProvider: const Value('google'),
        googleSubjectId: Value(googleSubjectId),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> detachGoogleAccount(String id) {
    return (_db.update(_db.users)..where((u) => u.id.equals(id))).write(
      UsersCompanion(
        name: const Value('Guest'),
        email: const Value(null),
        avatarUrl: const Value(null),
        authProvider: const Value('guest'),
        googleSubjectId: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }
}
