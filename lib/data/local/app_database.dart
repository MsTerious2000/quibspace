import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:quibspace/data/local/tables/calqnote_table.dart';
import 'package:quibspace/data/local/tables/game_saves_table.dart';
import 'package:quibspace/data/local/tables/tasq_items_table.dart';
import 'package:quibspace/data/local/tables/tasqs_table.dart';
import 'package:quibspace/data/local/tables/users_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Users, Tasqs, CalQNotes, GameSaves, TasqItems])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'quibspace_db'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
