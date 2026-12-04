import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/menu_item.dart';
import '../services/document_store.dart';
import '../services/settings_service.dart';
import 'documents_screen.dart';
import 'menu_customize_screen.dart';
import 'settings_screen.dart';
import 'update_screen.dart';

/// Home screen rendering the user's customizable menu.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final SettingsService _settingsService = SettingsService();
  final DocumentStore _store = DocumentStore();

  AppSettings _settings = AppSettings.defaults();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final settings = await _settingsService.load();
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _loading = false;
    });
  }

  List<MenuItemModel> get _visibleItems {
    final items = _settings.menuItems.where((MenuItemModel m) => m.visible).toList()
      ..sort((MenuItemModel a, MenuItemModel b) => a.order.compareTo(b.order));
    return items;
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    await _reload();
  }

  Future<void> _onSelect(MenuItemModel item) async {
    switch (item.id) {
      case 'documents':
        await _push(DocumentsScreen(store: _store));
        break;
      case 'add':
        await _push(DocumentsScreen(store: _store, autoAddOnStart: true));
        break;
      case 'update':
        await _push(UpdateScreen(settings: _settings));
        break;
      case 'customize':
        await _push(const MenuCustomizeScreen());
        break;
      case 'settings':
        await _push(const SettingsScreen());
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Offline Docs'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Customize menu',
            icon: const Icon(Icons.tune),
            onPressed: () => _push(const MenuCustomizeScreen()),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings),
            onPressed: () => _push(const SettingsScreen()),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8, left: 4),
                      child: Text(
                        'Everything is stored on this device. No account, no cloud.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                    Expanded(
                      child: _visibleItems.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  const Text('Your menu is empty.'),
                                  const SizedBox(height: 8),
                                  FilledButton.icon(
                                    icon: const Icon(Icons.tune),
                                    label: const Text('Customize menu'),
                                    onPressed: () =>
                                        _push(const MenuCustomizeScreen()),
                                  ),
                                ],
                              ),
                            )
                          : GridView.builder(
                              gridDelegate:
                                  const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 1.6,
                              ),
                              itemCount: _visibleItems.length,
                              itemBuilder: (BuildContext context, int index) {
                                final item = _visibleItems[index];
                                return _MenuTile(
                                  item: item,
                                  onTap: () => _onSelect(item),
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

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.item, required this.onTap});

  final MenuItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(iconForName(item.iconName), size: 32, color: scheme.primary),
              const SizedBox(height: 8),
              Text(
                item.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
