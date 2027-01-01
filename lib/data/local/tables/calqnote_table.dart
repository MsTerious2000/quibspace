import 'package:drift/drift.dart';
import 'package:quibspace/data/local/tables/users_table.dart';

class CalQNotes extends Table {
  @override
  String get tableName => 'calqnotes';
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get userId => text()
      .withLength(min: 36, max: 36)
      .references(Users, #id, onDelete: KeyAction.cascade)();
  TextColumn get content => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
