import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quibspace/data/providers/auth_providers.dart';
import 'package:quibspace/data/repositories/tasqs_repository.dart';

final tasqsRepositoryProvider = Provider<TasQsRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return TasQsRepository(db);
});

final tasqsProvider = StreamProvider<List<TasQWithItems>>((ref) {
  return ref.watch(tasqsRepositoryProvider).watchAll();
});
