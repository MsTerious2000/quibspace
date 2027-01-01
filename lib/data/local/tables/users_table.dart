import 'package:drift/drift.dart';

class Users extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get name => text()
      .withLength(min: 1, max: 100)
      .withDefault(const Constant('Guest'))();
  TextColumn get email => text().nullable()();
  TextColumn get avatarUrl => text().nullable()();
  TextColumn get authProvider => text().withDefault(const Constant('guest'))();
  TextColumn get googleSubjectId => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
