import 'package:drift/drift.dart';
import 'package:quibspace/data/local/tables/tasqs_table.dart';

class TasqItems extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get tasqId =>
      text().references(Tasqs, #id, onDelete: KeyAction.cascade)();
  IntColumn get rowNo => integer()();
  TextColumn get description => text()();
  BoolColumn get isCompleted =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get syncedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
