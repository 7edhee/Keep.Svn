import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/stored_document.dart';
import '../services/document_store.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../theme.dart';
import '../widgets/app_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.isDark,
    required this.onBack,
    required this.onOpenCustomize,
    required this.onVaultChanged,
    required this.onThemeChange,
    required this.onNotify,
  });

  final bool isDark;
  final VoidCallback onBack;
  final VoidCallback onOpenCustomize;
  final VoidCallback onVaultChanged;
  final void Function(String theme) onThemeChange;
  final void Function(String msg) onNotify;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settings = SettingsService();
  final DocumentStore _store = DocumentStore();

  String _theme = 'light';
  String _owner = '';
  String _repo = '';
  int _docCount = 0;
  int _totalBytes = 0;
  bool _loading = true;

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
    final settings = await _settings.load();
    final docs = await _store.list();
    final bytes = await _store.totalBytes();
    if (!mounted) return;
    setState(() {
      _theme = settings.theme;
      _owner = settings.updateRepoOwner;
      _repo = settings.updateRepoName;
      _ownerCtrl.text = _owner;
      _repoCtrl.text = _repo;
      _docCount = docs.length;
      _totalBytes = bytes;
      _loading = false;
    });
  }

  Future<void> _saveSource() async {
    final settings = await _settings.load();
    final defaults = AppSettings.defaults();
    await _settings.save(settings.copyWith(
      updateRepoOwner: _ownerCtrl.text.trim().isEmpty
          ? defaults.updateRepoOwner
          : _ownerCtrl.text.trim(),
      updateRepoName: _repoCtrl.text.trim().isEmpty
          ? defaults.updateRepoName
          : _repoCtrl.text.trim(),
    ));
    widget.onVaultChanged();
    widget.onNotify('Update source saved');
  }

  Future<void> _clear() async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete all documents?',
      message: 'This permanently removes every stored document from this device.',
    );
    if (!ok) return;
    await _store.clear();
    await _load();
    widget.onVaultChanged();
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.isDark;
    final textColor = dark ? Colors.white : KColors.ink;
    final muted = dark ? Colors.white54 : KColors.muted;

    return Scaffold(
      body: Container(
        color: dark ? KColors.darkBg : KColors.bg,
        child: Column(
          children: <Widget>[
            SizedBox(
              height: 56,
              child: Row(
                children: <Widget>[
                  IconButton(icon: const Icon(Icons.arrow_back), onPressed: widget.onBack),
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                      children: <Widget>[
                        _label('Appearance', muted),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: dark ? const Color(0xFF1A1C21) : const Color(0xFFECECE9),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: <Widget>[
                              for (final mode in <(String, String, IconData)>[
                                ('light', 'Light', Icons.wb_sunny_outlined),
                                ('dark', 'Dark', Icons.dark_mode_outlined),
                                ('system', 'System', Icons.monitor_outlined),
                              ])
                                Expanded(
                                  child: _themeButton(
                                    mode.$1,
                                    mode.$2,
                                    mode.$3,
                                    dark,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.tune, color: textColor),
                          title: Text(
                            'Customize menu',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                          subtitle: Text(
                            'Order, labels, icons, visibility',
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                          onTap: widget.onOpenCustomize,
                        ),
                        const Divider(),
                        const SizedBox(height: 12),
                        _label('GitHub update source', muted),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _ownerCtrl,
                          decoration: _input('Repository owner', dark),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _repoCtrl,
                          decoration: _input('Repository name', dark),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: _saveSource,
                            style: FilledButton.styleFrom(
                              backgroundColor: dark ? Colors.white : KColors.ink,
                              foregroundColor: dark ? KColors.ink : Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            child: const Text('Save', style: TextStyle(fontSize: 12)),
                          ),
                        ),
                        const Divider(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text('Stored documents', style: TextStyle(fontSize: 12, color: muted)),
                            Text(
                              '$_docCount · ${formatBytes(_totalBytes)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        TextButton.icon(
                          onPressed: _clear,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: const Text('Delete all documents',
                              style: TextStyle(fontSize: 12)),
                          style: TextButton.styleFrom(foregroundColor: KColors.accent),
                        ),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          'Keep.Svn $kAppVersion+$kAppBuild · '
                          'No accounts, no cloud sync.',
                          style: TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text, Color muted) => Text(
        text,
        style: TextStyle(fontSize: 12, color: muted),
      );

  InputDecoration _input(String hint, bool dark) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: dark ? const Color(0xFF1A1C21) : Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      );

  Widget _themeButton(
    String mode,
    String label,
    IconData icon,
    bool dark,
  ) {
    final selected = _theme == mode;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        setState(() => _theme = mode);
        widget.onThemeChange(mode);
        _settings.load().then((settings) {
          _settings.save(settings.copyWith(theme: mode));
        });
      },
      child: Container(
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? (dark ? KColors.ink : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 14, color: selected ? (dark ? Colors.white : KColors.ink) : null),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected
                    ? (dark ? Colors.white : KColors.ink)
                    : (dark ? Colors.white60 : const Color(0xFF666666)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
