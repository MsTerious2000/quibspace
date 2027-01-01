import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:quibspace/core/constants/storage_keys.dart';
import 'package:quibspace/data/remote/sync_metadata.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum RecentItemType { tool, game }

class RecentItem {
  const RecentItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.route,
    required this.iconName,
  });

  final String id;
  final RecentItemType type;
  final String title;
  final String subtitle;
  final String route;
  final String iconName;

  IconData get icon => switch (iconName) {
    'calculate_rounded' => Icons.calculate_rounded,
    'cloud_rounded' => Icons.cloud_rounded,
    'graphic_eq_rounded' => Icons.graphic_eq_rounded,
    'color_lens_rounded' => Icons.color_lens_rounded,
    'explore_rounded' => Icons.explore_rounded,
    'wifi_rounded' => Icons.wifi_rounded,
    'swap_horiz_rounded' => Icons.swap_horiz_rounded,
    'qr_code_scanner_rounded' => Icons.qr_code_scanner_rounded,
    'auto_stories_rounded' => Icons.auto_stories_rounded,
    'checklist_rounded' => Icons.checklist_rounded,
    'sports_esports_rounded' => Icons.sports_esports_rounded,
    _ => Icons.apps_rounded,
  };

  Map<String, Object> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'subtitle': subtitle,
    'route': route,
    'iconName': iconName,
  };

  factory RecentItem.fromJson(Map<String, dynamic> json) => RecentItem(
    id: json['id'] as String,
    type: RecentItemType.values.byName(json['type'] as String),
    title: json['title'] as String,
    subtitle: json['subtitle'] as String,
    route: json['route'] as String,
    iconName: json['iconName'] as String,
  );
}

class RecentItems extends ChangeNotifier {
  RecentItems();

  static final instance = RecentItems();
  static const _storageKey = StorageKeys.recentItems;
  static const maxPerType = 3;

  List<RecentItem> _items = [];
  Future<void>? _loadFuture;

  List<RecentItem> get items => List.unmodifiable(_items);

  List<RecentItem> _capPerType(Iterable<RecentItem> source) {
    final result = <RecentItem>[];
    int toolCount = 0;
    int gameCount = 0;
    for (final item in source) {
      if (item.type == RecentItemType.tool) {
        if (toolCount >= maxPerType) continue;
        toolCount++;
      } else {
        if (gameCount >= maxPerType) continue;
        gameCount++;
      }
      result.add(item);
    }
    return result;
  }

  Future<void> load() async {
    final existingLoad = _loadFuture;
    if (existingLoad != null) {
      await existingLoad;
      return;
    }

    final load = _loadItems();
    _loadFuture = load;
    try {
      await load;
    } catch (_) {
      _loadFuture = null;
      rethrow;
    }
  }

  Future<void> _loadItems() async {
    final preferences = await SharedPreferences.getInstance();
    final storedItems = preferences.getString(_storageKey);
    if (storedItems == null) return;

    final decoded = jsonDecode(storedItems) as List<dynamic>;
    _items = _capPerType(
      decoded.map((item) => RecentItem.fromJson(item as Map<String, dynamic>)),
    );
    notifyListeners();
  }

  Future<void> record(RecentItem item) async {
    await load();
    _items = _capPerType([
      item,
      ..._items.where(
        (existing) => existing.id != item.id || existing.type != item.type,
      ),
    ]);
    notifyListeners();

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      _storageKey,
      jsonEncode(_items.map((item) => item.toJson()).toList()),
    );
    await markAppStateChanged(preferences);
  }
}
