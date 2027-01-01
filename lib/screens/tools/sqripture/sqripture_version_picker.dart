import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quibspace/screens/tools/sqripture/sqripture_models.dart';

Future<BibleVersion?> showVersionPicker(
  BuildContext context, {
  required List<BibleVersion> versions,
  String? selectedId,
  String title = 'Select version',
}) {
  return showModalBottomSheet<BibleVersion>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    clipBehavior: Clip.antiAlias,
    builder: (BuildContext _) => SQriptureVersionPickerSheet(
      versions: versions,
      selectedId: selectedId,
      title: title,
    ),
  );
}

class SQriptureVersionPickerSheet extends StatefulWidget {
  const SQriptureVersionPickerSheet({
    super.key,
    required this.versions,
    required this.title,
    this.selectedId,
  });

  final List<BibleVersion> versions;
  final String title;
  final String? selectedId;

  @override
  State<SQriptureVersionPickerSheet> createState() =>
      _SQriptureVersionPickerSheetState();
}

class _SQriptureVersionPickerSheetState
    extends State<SQriptureVersionPickerSheet> {
  final ScrollController _scrollController = ScrollController();
  String _query = '';
  Map<String, String> _fullNamesByAbbr = <String, String>{};

  @override
  void initState() {
    super.initState();
    _loadVersionIndex();
  }

  Future<void> _loadVersionIndex() async {
    try {
      final String raw = await rootBundle.loadString('assets/bible/index.json');
      final List<dynamic> decoded = jsonDecode(raw) as List<dynamic>;
      final Map<String, String> lookup = <String, String>{};

      for (final dynamic entry in decoded) {
        if (entry is Map<String, dynamic>) {
          final List<dynamic>? groupVersions =
              entry['versions'] as List<dynamic>?;
          if (groupVersions == null) continue;

          for (final dynamic v in groupVersions) {
            if (v is Map<String, dynamic>) {
              final String? abbr = (v['abbreviation'] as String?)?.trim();
              final String? name = (v['name'] as String?)?.trim();
              if (abbr != null &&
                  abbr.isNotEmpty &&
                  name != null &&
                  name.isNotEmpty) {
                lookup[abbr.toLowerCase()] = name;
              }
            }
          }
        }
      }

      if (mounted) {
        setState(() => _fullNamesByAbbr = lookup);
      }
    } catch (_) {
      // Falls back gracefully to v.label if index.json asset isn't found.
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _isIndexEntry(BibleVersion v) {
    final String normalizedId = v.id.trim().toLowerCase();
    return normalizedId == 'index' || normalizedId == 'index.json';
  }

  String _fullVersionName(BibleVersion v) {
    return _fullNamesByAbbr[v.id.trim().toLowerCase()] ?? v.label;
  }

  List<Object> _buildItems() {
    final String q = _query.trim().toLowerCase();

    final Iterable<BibleVersion> availableVersions = widget.versions.where(
      (BibleVersion v) => !_isIndexEntry(v),
    );

    final Iterable<BibleVersion> filtered = q.isEmpty
        ? availableVersions
        : availableVersions.where((BibleVersion v) {
            final String fullName = _fullVersionName(v).toLowerCase();
            return fullName.contains(q) ||
                v.label.toLowerCase().contains(q) ||
                v.id.toLowerCase().contains(q) ||
                v.languageName.toLowerCase().contains(q);
          });

    final List<Object> items = <Object>[];
    String? lastLanguage;
    for (final BibleVersion v in filtered) {
      if (v.languageName != lastLanguage) {
        lastLanguage = v.languageName;
        items.add(v.languageName);
      }
      items.add(v);
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme scheme = theme.colorScheme;
    final List<Object> items = _buildItems();

    return FractionallySizedBox(
      heightFactor: 0.85,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(widget.title, style: theme.textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: TextField(
              onChanged: (String v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search language or version',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                isDense: true,
              ),
            ),
          ),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
          Expanded(
            child: ClipRect(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        'No versions match "$_query"',
                        style: theme.textTheme.bodyLarge,
                      ),
                    )
                  : Scrollbar(
                      controller: _scrollController,
                      radius: const Radius.circular(8),
                      child: ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
                        itemCount: items.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Object item = items[index];
                          if (item is String) {
                            return Padding(
                              padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
                              child: Text(
                                item.toUpperCase(),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                  color: scheme.primary,
                                ),
                              ),
                            );
                          }

                          final BibleVersion v = item as BibleVersion;
                          final bool selected = v.id == widget.selectedId;
                          final String fullName = _fullVersionName(v);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Material(
                              color: selected
                                  ? Color.alphaBlend(
                                      scheme.primaryContainer.withValues(
                                        alpha: 0.45,
                                      ),
                                      scheme.surfaceContainerLow,
                                    )
                                  : Colors.transparent,
                              clipBehavior: Clip.antiAlias,
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                title: Text(
                                  fullName,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? scheme.primary
                                        : scheme.onSurface,
                                  ),
                                ),
                                subtitle: Text(
                                  '${v.label} • ${v.languageCode}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: selected
                                    ? Icon(
                                        Icons.check_rounded,
                                        color: scheme.primary,
                                      )
                                    : null,
                                onTap: () => Navigator.of(context).pop(v),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
