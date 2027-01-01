import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/remote/cloud_sync_service.dart';
import 'package:quibspace/data/remote/laravel_auth_api.dart';
import 'package:quibspace/data/repositories/game_save_repository.dart';
import 'package:quibspace/data/repositories/users_repository.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  final gameSaveRepository = GameSaveRepository(db);
  GameSaveRepository.shared = gameSaveRepository;
  ref.onDispose(() {
    if (identical(GameSaveRepository.shared, gameSaveRepository)) {
      GameSaveRepository.shared = null;
    }
  });
  ref.onDispose(db.close);
  return db;
});

final usersRepositoryProvider = Provider<UsersRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return UsersRepository(db);
});

final profileProvider = FutureProvider<User>((ref) {
  final repo = ref.watch(usersRepositoryProvider);
  return repo.getOrCreateProfile().timeout(const Duration(seconds: 15));
});

final laravelAuthApiProvider = Provider<LaravelAuthApi>(
  (ref) => LaravelAuthApi(),
);

final accountSessionProvider = FutureProvider<AccountSession?>(
  (ref) => ref.watch(laravelAuthApiProvider).restoreSession(),
);

final cloudSyncServiceProvider = Provider<CloudSyncService>((ref) {
  final service = CloudSyncService(
    database: ref.watch(appDatabaseProvider),
    api: ref.watch(laravelAuthApiProvider),
  );
  service.startAutomaticSync(
    () => ref.read(accountSessionProvider).asData?.value,
  );
  ref.onDispose(service.dispose);
  return service;
});
