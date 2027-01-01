import 'package:flutter_test/flutter_test.dart';
import 'package:quibspace/data/recent_items.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'records recent items in most-recent-first order and persists them',
    () async {
      final recentItems = RecentItems();
      const tool = RecentItem(
        id: '/calqnote',
        type: RecentItemType.tool,
        title: 'CalQNote',
        subtitle: 'Calculator x Notepad',
        route: '/calqnote',
        iconName: 'calculate_rounded',
      );
      const game = RecentItem(
        id: '/2048',
        type: RecentItemType.game,
        title: '2048',
        subtitle: 'Game',
        route: '/2048',
        iconName: 'sports_esports_rounded',
      );

      await recentItems.record(tool);
      await recentItems.record(game);
      await recentItems.record(tool);

      expect(recentItems.items.map((item) => item.id), [
        '/calqnote',
        '/2048',
      ]);

      final restoredItems = RecentItems();
      await restoredItems.load();
      expect(restoredItems.items.map((item) => item.id), [
        '/calqnote',
        '/2048',
      ]);
    },
  );
}
