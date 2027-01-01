import 'package:quibspace/data/local/app_database.dart';
import 'package:uuid/uuid.dart';

extension CurrentUserId on AppDatabase {
  Future<String> currentUserId() {
    return transaction(() async {
      final existing =
          await (select(users)
                ..where((u) => u.deletedAt.isNull())
                ..limit(1))
              .getSingleOrNull();

      if (existing != null) return existing.id;

      final id = const Uuid().v7();
      await into(users).insert(UsersCompanion.insert(id: id));
      return id;
    });
  }
}
