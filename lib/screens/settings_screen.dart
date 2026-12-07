import 'package:flutter/material.dart';

import '../models/app_icon.dart';
import '../models/stored_document.dart';
import '../services/app_icon_service.dart';
import '../services/document_store.dart';
import '../services/settings_service.dart';
import '../services/update_service.dart';
import '../theme.dart';
import '../widgets/app_dialog.dart';
import '../widgets/app_logo.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.isDark,
    required this.onBack,
    required this.onOpenCustomize,
    required this.onVaultChanged,
    required this.onThemeChange,
    required this.onLogoChange,
    required this.onNotify,
  });

  final bool isDark;
  final VoidCallback onBack;
  final VoidCallback onOpenCustomize;
  final VoidCallback onVaultChanged;
  final void Function(String theme) onThemeChange;
  final void Function(String style) onLogoChange;
  final void Function(String msg) onNotify;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SettingsService _settings = SettingsService();
  final DocumentStore _store = DocumentStore();
  final AppIconService _appIcons = const AppIconService();

  String _theme = 'light';
  String _logoStyle = 'chrome';
  String _appIcon = 'default';
  int _docCount = 0;
  int _totalBytes = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final settings = await _settings.load();
    final docs = await _store.list();
    final bytes = await _store.totalBytes();
    if (!mounted) return;
    setState(() {
      _theme = settings.theme;
      _logoStyle = settings.logoStyle;
      _appIcon = settings.appIcon;
      _docCount = docs.length;
      _totalBytes = bytes;
      _loading = false;
    });
  }

  Future<void> _selectLogo(String style) async {
    setState(() => _logoStyle = style);
    widget.onLogoChange(style);
    widget.onNotify('Logo style saved');
  }

  Future<void> _selectAppIcon(String key) async {
    final settings = await _settings.load();
    await _settings.save(settings.copyWith(appIcon: key));
    final ok = await _appIcons.setIcon(key);
    if (!mounted) return;
    setState(() => _appIcon = key);
    widget.onNotify(
      ok ? 'App icon changed — check your home screen' : 'App icon saved',
    );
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
        child: SafeArea(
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
                        const SizedBox(height: 20),
                        _label('Logo style', muted),
                        const SizedBox(height: 10),
                        Row(
                          children: <Widget>[
                            for (final style in <String>[
                              'black',
                              'monochrome',
                              'chrome'
                            ])
                              Expanded(child: _logoButton(style, dark)),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _label('App icon (${kAppIcons.length} themes)', muted),
                        const SizedBox(height: 10),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 0.78,
                          ),
                          itemCount: kAppIcons.length,
                          itemBuilder: (BuildContext context, int index) {
                            final option = kAppIcons[index];
                            final selected = option.key == _appIcon;
                            return _appIconTile(option, selected);
                          },
                        ),
                        const Divider(height: 32),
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
                        const Divider(height: 32),
                        _label('Credits', muted),
                        const SizedBox(height: 10),
                        Text(
                          'Built with Flutter and Dart. Icons by the Material '
                          'Design team. Your documents stay on your device.',
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _label(String text, Color muted) => Text(
        text,
        style: TextStyle(fontSize: 12, color: muted),
      );

  Widget _appIconTile(AppIconOption option, bool selected) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _selectAppIcon(option.key),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: option.color,
              borderRadius: BorderRadius.circular(14),
              border: selected
                  ? Border.all(color: KColors.accent, width: 3)
                  : null,
            ),
            child: const Text(
              'K',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: selected ? FontWeight.w700 : FontWeight.normal,
              color: widget.isDark ? Colors.white70 : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoButton(String style, bool dark) {
    final selected = _logoStyle == style;
    final label = switch (style) {
      'black' => 'Black',
      'monochrome' => 'Mono',
      _ => 'Chrome',
    };
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _selectLogo(style),
      child: Container(
        height: 58,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: selected
              ? (dark ? KColors.ink : Colors.white)
              : (dark ? const Color(0xFF1A1C21) : const Color(0xFFECECE9)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            AppLogo(style: style, isDark: selected ? dark : !dark, fontSize: 11),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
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
