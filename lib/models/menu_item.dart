import 'package:flutter/material.dart';

/// A single customizable menu entry. [id] maps to a built-in destination;
/// [iconName] is a key into [kMenuIcons] so it can be persisted as JSON.
class MenuItemModel {
  const MenuItemModel({
    required this.id,
    required this.label,
    required this.iconName,
    required this.visible,
    required this.order,
  });

  final String id;
  final String label;
  final String iconName;
  final bool visible;
  final int order;

  MenuItemModel copyWith({
    String? id,
    String? label,
    String? iconName,
    bool? visible,
    int? order,
  }) {
    return MenuItemModel(
      id: id ?? this.id,
      label: label ?? this.label,
      iconName: iconName ?? this.iconName,
      visible: visible ?? this.visible,
      order: order ?? this.order,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'label': label,
        'iconName': iconName,
        'visible': visible,
        'order': order,
      };

  factory MenuItemModel.fromJson(Map<String, dynamic> json) {
    return MenuItemModel(
      id: (json['id'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      iconName: (json['iconName'] as String?) ?? 'circle',
      visible: (json['visible'] as bool?) ?? true,
      order: (json['order'] as int?) ?? 0,
    );
  }
}

/// Curated Material icon set used by the icon picker (Lucide equivalents).
const Map<String, IconData> kMenuIcons = <String, IconData>{
  'folder': Icons.folder,
  'note_add': Icons.note_add,
  'description': Icons.description,
  'system_update': Icons.system_update,
  'tune': Icons.tune,
  'settings': Icons.settings,
  'star': Icons.star,
  'favorite': Icons.favorite,
  'lock': Icons.lock,
  'cloud_off': Icons.cloud_off,
  'home': Icons.home,
  'category': Icons.grid_view,
  'search': Icons.search,
  'backup': Icons.backup,
  'info': Icons.info,
  'person': Icons.person,
  'work': Icons.work,
  'school': Icons.school,
  'receipt': Icons.receipt_long,
  'photo': Icons.image,
  'article': Icons.article,
  'folder_special': Icons.folder_special,
  'circle': Icons.circle,
};

const Map<String, String> kMenuIconLabels = <String, String>{
  'folder': 'Folder',
  'note_add': 'Add note',
  'description': 'Document',
  'system_update': 'Update',
  'tune': 'Customize',
  'settings': 'Settings',
  'star': 'Star',
  'favorite': 'Favorite',
  'lock': 'Lock',
  'cloud_off': 'Offline',
  'home': 'Home',
  'category': 'Category',
  'search': 'Search',
  'backup': 'Backup',
  'info': 'Info',
  'person': 'Person',
  'work': 'Work',
  'school': 'School',
  'receipt': 'Receipt',
  'photo': 'Photo',
  'article': 'Article',
  'folder_special': 'Special folder',
  'circle': 'Circle',
};

IconData iconForName(String name) => kMenuIcons[name] ?? Icons.circle;

const List<String> kCustomizableMenuIds = <String>[
  'documents',
  'add',
  'update',
  'customize',
  'settings',
];

List<MenuItemModel> defaultMenuItems() => const <MenuItemModel>[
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
    ];
