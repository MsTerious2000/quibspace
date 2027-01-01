import 'package:drift/drift.dart';
import 'package:quibspace/data/local/tables/users_table.dart';

class GameSaves extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get gameKey => text()();
  TextColumn get userId => text()
      .withLength(min: 36, max: 36)
      .nullable()
      .references(Users, #id, onDelete: KeyAction.cascade)();
  TextColumn get stateJson => text()();
  IntColumn get score => integer().withDefault(const Constant(0))();
  IntColumn get highScore => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
