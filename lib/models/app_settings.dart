import 'menu_item.dart';

/// User preferences persisted to a local JSON file (offline).
class AppSettings {
  AppSettings({
    required this.menuItems,
    required this.updateRepoOwner,
    required this.updateRepoName,
  });

  /// Customizable menu entries.
  List<MenuItemModel> menuItems;

  /// GitHub repository owner/org that publishes app releases.
  String updateRepoOwner;

  /// GitHub repository name that publishes app releases.
  String updateRepoName;

  factory AppSettings.defaults() => AppSettings(
        menuItems: defaultMenuItems(),
        updateRepoOwner: '7edhee',
        updateRepoName: 'offline-personal-docs',
      );

  AppSettings copyWith({
    List<MenuItemModel>? menuItems,
    String? updateRepoOwner,
    String? updateRepoName,
  }) {
    return AppSettings(
      menuItems: menuItems ?? this.menuItems,
      updateRepoOwner: updateRepoOwner ?? this.updateRepoOwner,
      updateRepoName: updateRepoName ?? this.updateRepoName,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'menuItems': menuItems.map((MenuItemModel m) => m.toJson()).toList(),
        'updateRepoOwner': updateRepoOwner,
        'updateRepoName': updateRepoName,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rawItems =
        (json['menuItems'] as List<dynamic>?) ?? const <dynamic>[];
    var items = rawItems
        .whereType<Map<String, dynamic>>()
        .map(MenuItemModel.fromJson)
        .toList();

    // Merge in any defaults introduced in newer app versions.
    final known = items.map((MenuItemModel m) => m.id).toSet();
    for (final MenuItemModel d in defaultMenuItems()) {
      if (!known.contains(d.id)) {
        d.order = items.length;
        items.add(d);
      }
    }
    items.sort((MenuItemModel a, MenuItemModel b) => a.order.compareTo(b.order));
    // Re-pack order values to a contiguous 0..n-1 range.
    for (var i = 0; i < items.length; i++) {
      items[i].order = i;
    }

    final defaults = AppSettings.defaults();
    return AppSettings(
      menuItems: items.isEmpty ? defaults.menuItems : items,
      updateRepoOwner:
          (json['updateRepoOwner'] as String?) ?? defaults.updateRepoOwner,
      updateRepoName:
          (json['updateRepoName'] as String?) ?? defaults.updateRepoName,
    );
  }
}
