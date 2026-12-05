import 'menu_item.dart';

/// Persisted preferences (all local; no network).
class AppSettings {
  const AppSettings({
    required this.menuItems,
    required this.updateRepoOwner,
    required this.updateRepoName,
    required this.theme,
  });

  final List<MenuItemModel> menuItems;
  final String updateRepoOwner;
  final String updateRepoName;

  /// 'light', 'dark' or 'system'.
  final String theme;

  factory AppSettings.defaults() => const AppSettings(
        menuItems: <MenuItemModel>[
          MenuItemModel(
            id: 'documents',
            label: 'Documents',
            iconName: 'folder',
            visible: true,
            order: 0,
          ),
          MenuItemModel(
            id: 'add',
            label: 'Add document',
            iconName: 'note_add',
            visible: true,
            order: 1,
          ),
          MenuItemModel(
            id: 'update',
            label: 'Update',
            iconName: 'system_update',
            visible: true,
            order: 2,
          ),
          MenuItemModel(
            id: 'customize',
            label: 'Customize menu',
            iconName: 'tune',
            visible: true,
            order: 3,
          ),
          MenuItemModel(
            id: 'settings',
            label: 'Settings',
            iconName: 'settings',
            visible: true,
            order: 4,
          ),
        ],
        updateRepoOwner: '7edhee',
        updateRepoName: 'Keep.Svn',
        theme: 'light',
      );

  AppSettings copyWith({
    List<MenuItemModel>? menuItems,
    String? updateRepoOwner,
    String? updateRepoName,
    String? theme,
  }) {
    return AppSettings(
      menuItems: menuItems ?? this.menuItems,
      updateRepoOwner: updateRepoOwner ?? this.updateRepoOwner,
      updateRepoName: updateRepoName ?? this.updateRepoName,
      theme: theme ?? this.theme,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'menuItems': menuItems.map((MenuItemModel m) => m.toJson()).toList(),
        'updateRepoOwner': updateRepoOwner,
        'updateRepoName': updateRepoName,
        'theme': theme,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final defaults = AppSettings.defaults();
    final rawItems = (json['menuItems'] as List<dynamic>?) ?? const <dynamic>[];
    final items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(MenuItemModel.fromJson)
        .where((MenuItemModel m) => m.id.isNotEmpty)
        .toList();

    // Merge defaults introduced in newer versions.
    final known = items.map((MenuItemModel m) => m.id).toSet();
    for (final MenuItemModel d in defaults.menuItems) {
      if (!known.contains(d.id)) items.add(d);
    }
    items.sort((MenuItemModel a, MenuItemModel b) => a.order.compareTo(b.order));
    for (var i = 0; i < items.length; i++) {
      items[i] = items[i].copyWith(order: i);
    }

    final theme = json['theme'] as String? ?? 'light';
    return AppSettings(
      menuItems: items.isEmpty ? defaults.menuItems : items,
      updateRepoOwner:
          (json['updateRepoOwner'] as String?) ?? defaults.updateRepoOwner,
      updateRepoName:
          (json['updateRepoName'] as String?) ?? defaults.updateRepoName,
      theme: (theme == 'dark' || theme == 'system') ? theme : 'light',
    );
  }
}
