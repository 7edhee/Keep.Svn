import 'package:flutter/material.dart';

import '../models/menu_item.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import '../widgets/app_dialog.dart';

class MenuCustomizeScreen extends StatefulWidget {
  const MenuCustomizeScreen({
    super.key,
    required this.isDark,
    required this.onBack,
    this.onSaved,
    required this.onNotify,
  });

  final bool isDark;
  final VoidCallback onBack;
  final VoidCallback? onSaved;
  final void Function(String msg) onNotify;

  @override
  State<MenuCustomizeScreen> createState() => _MenuCustomizeScreenState();
}

class _MenuCustomizeScreenState extends State<MenuCustomizeScreen> {
  final SettingsService _settings = SettingsService();
  List<MenuItemModel> _items = <MenuItemModel>[];
  bool _loading = true;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await _settings.load();
    if (!mounted) return;
    final items = settings.menuItems.toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  void _reindex() {
    _items = _items
        .asMap()
        .entries
        .map((MapEntry<int, MenuItemModel> e) =>
            e.value.copyWith(order: e.key))
        .toList();
  }

  Future<void> _save() async {
    _reindex();
    final settings = await _settings.load();
    await _settings.save(settings.copyWith(menuItems: _items.toList()));
    setState(() => _dirty = false);
    widget.onSaved?.call();
    widget.onNotify('Menu saved');
  }

  void _move(int from, int to) {
    if (to < 0 || to >= _items.length || from == to) return;
    setState(() {
      final item = _items.removeAt(from);
      _items.insert(to, item);
      _reindex();
      _dirty = true;
    });
  }

  Future<void> _rename(MenuItemModel item) async {
    final label = await showTextDialog(
      context,
      title: 'Rename menu item',
      value: item.label,
    );
    if (label == null || label.trim().isEmpty) return;
    setState(() {
      _items = _items
          .map((m) => m.id == item.id ? m.copyWith(label: label.trim()) : m)
          .toList();
      _dirty = true;
    });
  }

  Future<void> _pickIcon(MenuItemModel item) async {
    final name = await showAppDialog<String>(
      context: context,
      title: 'Choose icon',
      content: SizedBox(
        width: 300,
        child: GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
          ),
          itemCount: kMenuIcons.length,
          itemBuilder: (BuildContext context, int index) {
            final key = kMenuIcons.keys.elementAt(index);
            final active = item.iconName == key;
            return IconButton(
              tooltip: kMenuIconLabels[key] ?? key,
              icon: Icon(
                kMenuIcons[key],
                color: active ? KColors.accent : null,
              ),
              onPressed: () => Navigator.pop(context, key),
            );
          },
        ),
      ),
    );
    if (name == null) return;
    setState(() {
      _items = _items
          .map((m) => m.id == item.id ? m.copyWith(iconName: name) : m)
          .toList();
      _dirty = true;
    });
  }

  Future<void> _reset() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Reset menu?',
      message: 'Restore the default menu layout.',
      confirmLabel: 'Reset',
    );
    if (!ok) return;
    setState(() {
      _items = defaultMenuItems().toList();
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.isDark;
    return Scaffold(
      body: Container(
        color: dark ? KColors.darkBg : KColors.bg,
        child: SafeArea(
          child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: widget.onBack,
                  ),
                  Expanded(
                    child: Text(
                      'Customize menu',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: dark ? Colors.white : KColors.ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Reset to defaults',
                    icon: const Icon(Icons.restore, size: 20),
                    onPressed: _reset,
                  ),
                  IconButton(
                    tooltip: 'Save',
                    icon: Icon(
                      Icons.check,
                      color: _dirty ? KColors.accent : null,
                    ),
                    onPressed: _save,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text(
                'Drag or use arrows to reorder • tap the name to rename • '
                'tap the icon to change it • tap the eye to show/hide.',
                style: TextStyle(
                  fontSize: 11,
                  color: dark ? Colors.white54 : KColors.muted,
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      itemCount: _items.length,
                      onReorderItem: _move,
                      buildDefaultDragHandles: false,
                      itemBuilder: (BuildContext context, int index) {
                        final item = _items[index];
                        return _MenuRow(
                          key: ValueKey<String>(item.id),
                          item: item,
                          index: index,
                          count: _items.length,
                          isDark: dark,
                          onIcon: () => _pickIcon(item),
                          onRename: () => _rename(item),
                          onMoveUp: () => _move(index, index - 1),
                          onMoveDown: () => _move(index, index + 1),
                          onToggle: () => setState(() {
                            _items = _items
                                .map((m) => m.id == item.id
                                    ? m.copyWith(visible: !m.visible)
                                    : m)
                                .toList();
                            _dirty = true;
                          }),
                        );
                      },
                    ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this.item,
    required this.index,
    required this.count,
    required this.isDark,
    required this.onIcon,
    required this.onRename,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onToggle,
  });

  final MenuItemModel item;
  final int index;
  final int count;
  final bool isDark;
  final VoidCallback onIcon;
  final VoidCallback onRename;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? KColors.darkBorder : const Color(0x14000000),
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            tooltip: 'Change icon',
            icon: Icon(
              iconForName(item.iconName),
              color: item.visible
                  ? (isDark ? Colors.white : KColors.ink)
                  : Colors.grey,
            ),
            onPressed: onIcon,
          ),
          Expanded(
            child: InkWell(
              onTap: onRename,
              child: Text(
                item.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: item.visible
                      ? (isDark ? Colors.white : KColors.ink)
                      : (isDark ? Colors.white30 : const Color(0xFF999999)),
                  decoration: item.visible ? null : TextDecoration.lineThrough,
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.arrow_upward, size: 16),
            onPressed: index == 0 ? null : onMoveUp,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_downward, size: 16),
            onPressed: index == count - 1 ? null : onMoveDown,
          ),
          IconButton(
            tooltip: 'Rename',
            icon: const Icon(Icons.edit_outlined, size: 18),
            onPressed: onRename,
          ),
          IconButton(
            tooltip: item.visible ? 'Hide' : 'Show',
            icon: Icon(
              item.visible ? Icons.visibility : Icons.visibility_off,
              size: 18,
            ),
            onPressed: onToggle,
          ),
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.drag_handle),
            ),
          ),
        ],
      ),
    );
  }
}
