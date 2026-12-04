import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../models/app_settings.dart';
import '../services/document_store.dart';
import '../services/settings_service.dart';
import 'menu_customize_screen.dart';

/// App settings: customizable menu, update source, data management, about.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settingsService = SettingsService();
  final DocumentStore _store = DocumentStore();

  AppSettings _settings = AppSettings.defaults();
  bool _loading = true;
  String _version = '';
  int _docCount = 0;
  int _totalBytes = 0;

  late final TextEditingController _ownerCtrl;
  late final TextEditingController _repoCtrl;

  @override
  void initState() {
    super.initState();
    _ownerCtrl = TextEditingController();
    _repoCtrl = TextEditingController();
    _load();
  }

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _repoCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final settings = await _settingsService.load();
    final docs = await _store.list();
    final total = await _store.totalBytes();
    String version = '';
    try {
      final info = await PackageInfo.fromPlatform();
      version = '${info.version}+${info.buildNumber}';
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _settings = settings;
      _ownerCtrl.text = settings.updateRepoOwner;
      _repoCtrl.text = settings.updateRepoName;
      _docCount = docs.length;
      _totalBytes = total;
      _version = version;
      _loading = false;
    });
  }

  Future<void> _saveUpdateSource() async {
    _settings.updateRepoOwner = _ownerCtrl.text.trim();
    _settings.updateRepoName = _repoCtrl.text.trim();
    await _settingsService.save(_settings);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Update source saved')),
    );
  }

  Future<void> _clearDocuments() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Delete all documents?'),
        content: const Text(
          'This permanently removes every stored document from this device. '
          'Your menu and settings are kept.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete all'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _store.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                _section('Menu'),
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Customize menu'),
                  subtitle: const Text('Reorder, rename, hide, change icons'),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const MenuCustomizeScreen(),
                      ),
                    );
                    await _load();
                  },
                ),
                const Divider(),
                _section('Update source (GitHub)'),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'The Update menu checks this repository\'s GitHub Releases '
                    'for a newer app version.',
                  ),
                ),
                TextField(
                  controller: _ownerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Repository owner',
                    hintText: 'e.g. 7edhee',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _repoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Repository name',
                    hintText: 'e.g. offline-personal-docs',
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _saveUpdateSource,
                    icon: const Icon(Icons.save),
                    label: const Text('Save'),
                  ),
                ),
                const Divider(),
                _section('Data'),
                ListTile(
                  leading: const Icon(Icons.folder),
                  title: const Text('Stored documents'),
                  subtitle: Text('$_docCount documents • ${_formatBytes(_totalBytes)}'),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_forever, color: Colors.red),
                  title: const Text('Delete all documents'),
                  onTap: _clearDocuments,
                ),
                const Divider(),
                _section('About'),
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Offline Docs'),
                  subtitle: Text(
                    'Offline-first personal document vault.\n'
                    'No accounts, no analytics, no cloud sync.\n'
                    'Only the Update menu uses the internet.'
                    '${_version.isEmpty ? '' : '\nVersion $_version'}',
                  ),
                ),
              ],
            ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 4),
        child: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      );

  static String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
