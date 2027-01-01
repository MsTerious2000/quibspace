import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quibspace/data/providers/auth_providers.dart';
import 'package:quibspace/data/repositories/game_save_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('app database provider initializes game saves', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    container.read(appDatabaseProvider);
    expect(GameSaveRepository.shared, isNotNull);
  });
}
