import 'package:flutter_test/flutter_test.dart';
import 'package:offline_personal_docs/models/menu_item.dart';

void main() {
  test('default menu has all customizable ids and is ordered', () {
    final items = defaultMenuItems();
    expect(items.map((m) => m.id), containsAll(kCustomizableMenuIds));
    for (var i = 0; i < items.length; i++) {
      expect(items[i].order, i);
    }
  });

  test('MenuItemModel JSON round-trip', () {
    final original = MenuItemModel(
      id: 'documents',
      label: 'My Docs',
      iconName: 'star',
      visible: false,
      order: 3,
    );
    final restored = MenuItemModel.fromJson(original.toJson());
    expect(restored.id, 'documents');
    expect(restored.label, 'My Docs');
    expect(restored.iconName, 'star');
    expect(restored.visible, isFalse);
    expect(restored.order, 3);
  });

  test('iconForName falls back to a circle', () {
    expect(iconForName('definitely-not-an-icon'), kMenuIcons['circle']);
  });
}
