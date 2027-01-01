import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/data/local/app_database.dart';
import 'package:quibspace/data/providers/auth_providers.dart';
import 'package:quibspace/screens/settings/account_screen.dart';
import 'package:quibspace/screens/settings/preferences_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final now = DateTime(2026);
  final profile = User(
    id: '00000000-0000-0000-0000-000000000001',
    name: 'Guest',
    authProvider: 'guest',
    createdAt: now,
    updatedAt: now,
  );

  testWidgets('account shows profile after loading', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileProvider.overrideWith((ref) async => profile)],
        child: const MaterialApp(home: AccountScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Guest'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('account saves the selected theme mode', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [profileProvider.overrideWith((ref) async => profile)],
        child: const MaterialApp(home: PreferencesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('theme_mode'), 'dark');
  });

  testWidgets('account load errors can be retried', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileProvider.overrideWith((ref) async {
            attempts++;
            if (attempts == 1) throw StateError('database unavailable');
            return profile;
          }),
        ],
        child: const MaterialApp(home: AccountScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('database unavailable'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Guest'), findsOneWidget);
  });
}
