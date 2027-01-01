import 'package:drift/drift.dart';
import 'package:quibspace/data/local/tables/users_table.dart';

class Tasqs extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get userId => text()
      .withLength(min: 36, max: 36)
      .references(Users, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().withLength(min: 1, max: 100)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
