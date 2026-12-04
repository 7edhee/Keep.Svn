import 'package:flutter/material.dart';

/// A single entry in the user-customizable app menu.
///
/// [id] is a stable identifier mapped to a built-in destination.
/// [iconName] is a key into [kMenuIcons] (icons are not JSON-serializable,
/// so we persist a name and resolve it back to an [IconData]).
class MenuItemModel {
  MenuItemModel({
    required this.id,
    required this.label,
    required this.iconName,
    required this.visible,
    required this.order,
  });

  final String id;
  String label;
  String iconName;
  bool visible;
  int order;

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

/// Curated set of icons users may choose from when customizing menu entries.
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
  'category': Icons.category,
  'search': Icons.search,
  'backup': Icons.backup,
  'info': Icons.info,
  'person': Icons.person,
  'work': Icons.work,
  'school': Icons.school,
  'receipt': Icons.receipt_long,
  'photo': Icons.photo,
  'article': Icons.article,
  'folder_special': Icons.folder_special,
  'circle': Icons.circle,
};

IconData iconForName(String name) => kMenuIcons[name] ?? Icons.circle;

/// Ids of built-in menu entries that can be customized.
const List<String> kCustomizableMenuIds = <String>[
  'documents',
  'add',
  'update',
  'customize',
  'settings',
];

/// Default menu layout, used on first run and on "reset".
List<MenuItemModel> defaultMenuItems() => <MenuItemModel>[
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
