import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/menu_item.dart';
import '../services/settings_service.dart';

/// Let the user reorder, show/hide, rename and re-icon menu entries.
class MenuCustomizeScreen extends StatefulWidget {
  const MenuCustomizeScreen({super.key});

  @override
  State<MenuCustomizeScreen> createState() => _MenuCustomizeScreenState();
}

class _MenuCustomizeScreenState extends State<MenuCustomizeScreen> {
  final SettingsService _settingsService = SettingsService();

  List<MenuItemModel> _items = <MenuItemModel>[];
  String _owner = '';
  String _repo = '';
  bool _loading = true;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await _settingsService.load();
    if (!mounted) return;
    setState(() {
      _items = settings.menuItems.map((MenuItemModel m) => m.copyWith()).toList()
        ..sort((MenuItemModel a, MenuItemModel b) => a.order.compareTo(b.order));
      _owner = settings.updateRepoOwner;
      _repo = settings.updateRepoName;
      _loading = false;
    });
  }

  Future<void> _save() async {
    _reindex();
    final settings = await _settingsService.load();
    settings.menuItems = _items.map((MenuItemModel m) => m.copyWith()).toList();
    await _settingsService.save(settings);
    if (!mounted) return;
    setState(() => _dirty = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Menu saved')),
    );
  }

  void _reindex() {
    for (var i = 0; i < _items.length; i++) {
      _items[i].order = i;
    }
  }

  void _onReorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
      _reindex();
      _dirty = true;
    });
  }

  Future<void> _rename(MenuItemModel item) async {
    final ctrl = TextEditingController(text: item.label);
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Rename menu item'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final label = ctrl.text.trim();
    if (label.isEmpty) return;
    setState(() {
      item.label = label;
      _dirty = true;
    });
  }

  Future<void> _pickIcon(MenuItemModel item) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Choose icon'),
        content: SizedBox(
          width: 300,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
            ),
            itemCount: kMenuIcons.length,
            itemBuilder: (BuildContext context, int index) {
              final name = kMenuIcons.keys.elementAt(index);
              return IconButton(
                icon: Icon(kMenuIcons[name]),
                onPressed: () => Navigator.pop(context, name),
              );
            },
          ),
        ),
      ),
    );
    if (chosen == null) return;
    setState(() {
      item.iconName = chosen;
      _dirty = true;
    });
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Reset menu?'),
        content: const Text('Restore the default menu layout.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _items = defaultMenuItems();
      _dirty = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customize menu'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Reset to defaults',
            icon: const Icon(Icons.restore),
            onPressed: _reset,
          ),
          IconButton(
            tooltip: 'Save',
            icon: const Icon(Icons.check),
            onPressed: _save,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: <Widget>[
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Drag to reorder • tap eye to show/hide • tap name to rename • tap icon to change.',
                  ),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    itemCount: _items.length,
                    onReorder: _onReorder,
                    itemBuilder: (BuildContext context, int index) {
                      final item = _items[index];
                      return ListTile(
                        key: ValueKey<String>(item.id),
                        leading: IconButton(
                          icon: Icon(iconForName(item.iconName)),
                          onPressed: () => _pickIcon(item),
                        ),
                        title: Text(item.label),
                        subtitle: Text(item.id),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            IconButton(
                              tooltip: 'Rename',
                              icon: const Icon(Icons.edit),
                              onPressed: () => _rename(item),
                            ),
                            IconButton(
                              tooltip: item.visible ? 'Hide' : 'Show',
                              icon: Icon(
                                item.visible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () => setState(() {
                                item.visible = !item.visible;
                                _dirty = true;
                              }),
                            ),
                            const Icon(Icons.drag_handle),
                          ],
                        ),
                        onTap: () => _rename(item),
                      );
                    },
                  ),
                ),
              ],
            ),
      floatingActionButton: _dirty
          ? FloatingActionButton.extended(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: const Text('Save'),
            )
          : null,
    );
  }
}
