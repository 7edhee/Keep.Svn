import 'menu_item.dart';

/// Persisted preferences (all local; no network).
class AppSettings {
  const AppSettings({
    required this.menuItems,
    required this.updateRepoOwner,
    required this.updateRepoName,
    required this.theme,
    required this.logoStyle,
    required this.appIcon,
  });

  final List<MenuItemModel> menuItems;
  final String updateRepoOwner;
  final String updateRepoName;

  /// 'light', 'dark' or 'system'.
  final String theme;

  /// Header logo style: 'black', 'monochrome' or 'chrome'.
  final String logoStyle;

  /// Selected launcher/app icon key (see [kAppIcons]).
  final String appIcon;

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
        logoStyle: 'chrome',
        appIcon: 'default',
      );

  AppSettings copyWith({
    List<MenuItemModel>? menuItems,
    String? updateRepoOwner,
    String? updateRepoName,
    String? theme,
    String? logoStyle,
    String? appIcon,
  }) {
    return AppSettings(
      menuItems: menuItems ?? this.menuItems,
      updateRepoOwner: updateRepoOwner ?? this.updateRepoOwner,
      updateRepoName: updateRepoName ?? this.updateRepoName,
      theme: theme ?? this.theme,
      logoStyle: logoStyle ?? this.logoStyle,
      appIcon: appIcon ?? this.appIcon,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'menuItems': menuItems.map((MenuItemModel m) => m.toJson()).toList(),
        'updateRepoOwner': updateRepoOwner,
        'updateRepoName': updateRepoName,
        'theme': theme,
        'logoStyle': logoStyle,
        'appIcon': appIcon,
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
    final logoStyle = json['logoStyle'] as String? ?? defaults.logoStyle;
    final appIcon = json['appIcon'] as String? ?? defaults.appIcon;
    return AppSettings(
      menuItems: items.isEmpty ? defaults.menuItems : items,
      updateRepoOwner:
          (json['updateRepoOwner'] as String?) ?? defaults.updateRepoOwner,
      updateRepoName:
          (json['updateRepoName'] as String?) ?? defaults.updateRepoName,
      theme: (theme == 'dark' || theme == 'system') ? theme : 'light',
      logoStyle: const <String>{'black', 'monochrome', 'chrome'}
              .contains(logoStyle)
          ? logoStyle
          : defaults.logoStyle,
      appIcon: const <String>{
            'default',
            'black',
            'monochrome',
            'chrome',
            'ember',
            'gold',
            'rose',
            'ocean',
            'sky',
            'mint',
            'forest',
            'violet',
            'midnight',
          }.contains(appIcon)
          ? appIcon
          : defaults.appIcon,
    );
  }
}
